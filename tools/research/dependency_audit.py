"""Inventory resolved Flutter packages and generate native audio notices offline.

Run after flutter pub get. --check exits nonzero on stale output or unknown evidence.
"""
import argparse
import hashlib
import json
import re
from pathlib import Path
from urllib.parse import unquote, urlparse
from urllib.request import url2pathname


ROOT = Path(__file__).resolve().parents[2]
AUDIO_PACKAGE_VERSION = "5.3.2"
# Compared to upstream v5.3.2 commit 966f09613ef2df8aba9a0f7d867a08fdb18d8a56.
WEB_RUNTIME_SHA256 = {
    "init_soloud.js": "8ebb131216d41de5e7e1e761a29dc23525b243ba1710cbe768318ad05123ca1b",
    "libflutter_soloud_plugin.js": "b3d68b71117bfb4dcb92ab4396ad1c4e96d2082d8a36aa410e08435552db60f3",
    "libflutter_soloud_plugin.wasm": "6891c3a9f147b59729c482863c387e2f3f18423db1a629879bcaccc40672c6e0",
    "libflutter_soloud_plugin_mt.js": "62ea7547021c3a202cede650264cbe1a893523e0b617bde8df1f460383412ffa",
    "libflutter_soloud_plugin_mt.wasm": "2ff48738cce9c5f42196d6aca7aef377a39025d9caf67fc6a6c36a09ea9403c4",
    "worker.dart.js": "0ffb9cc4ab73480392796ab8c385f995c156403acd6afb3f0e924788a5f42d3d",
}
CODECS = {
    "ogg": ("db5c7a4", "COPYING", "d2ab5758336489da61c12cc5bb757da5339c4ae9001f9bb0562b4370249af814"),
    "opus": ("c79a9bd", "COPYING", "01e1167d54a096d123cf6dfbbeb19587278845c6481d2d66d545669846079551"),
    "vorbis": ("84c0236", "COPYING", "ec1815db59fcd302846df949d7424876cb2e2dc5ed1606c5fb0b36787b1cf43a"),
    "flac": ("9547dbc", "COPYING.Xiph", "7866ee98760fc1f0156b4fe6bf530257e02be487ab3fd94e2b63799dd32d6b2c"),
}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def license_family(name, data):
    if name == "sky_engine":
        return "Flutter engine aggregate notices"
    body = " ".join(data.decode("utf-8-sig").lower().split())
    if "apache license version 2.0" in body:
        return "Apache-2.0"
    if "redistribution and use" in body and "endorse or promote" in body:
        return "BSD-3-Clause family"
    if body.startswith("bsd 2-clause license") and "redistribution and use" in body:
        return "BSD-2-Clause"
    if "permission is hereby granted, free of charge" in body:
        return "MIT family"
    if body.startswith("mozilla public license version 2.0"):
        # dbus (Linux-only transitive of the notifications plugin): never in the Android or Apple build.
        return "MPL-2.0"
    raise ValueError(f"{name}: unrecognized license. Review before updating the inventory.")


def packages():
    config = ROOT / ".dart_tool/package_config.json"
    deps = json.loads(config.read_text(encoding="utf-8"))["packages"]
    paths = {}
    for dep in deps:
        uri = urlparse(dep["rootUri"])
        if uri.scheme == "file":
            path = Path(url2pathname(uri.path))
        elif not uri.scheme:
            path = (config.parent / unquote(uri.path)).resolve()
        else:
            raise ValueError(f"Unexpected package URI scheme for {dep['name']}")
        paths[dep["name"]] = path
    graph = json.loads((config.parent / "package_graph.json").read_text(encoding="utf-8"))
    by_name = {pkg["name"]: pkg for pkg in graph["packages"]}
    roots = set(graph["roots"])
    pending = list(roots)
    runtime = set()
    while pending:
        name = pending.pop()
        if name not in runtime:
            runtime.add(name)
            pending.extend(by_name[name].get("dependencies", []))
    return paths, by_name, runtime, roots


def inventory(paths, by_name, runtime, roots):
    rows = []
    for name in sorted(paths.keys() - roots):
        source = paths[name] / "LICENSE"
        for alt in ("LICENSE.md", "LICENSE.txt", "COPYING"):
            if not source.exists():
                source = paths[name] / alt
        if not source.exists() and paths[name].parent == paths["flutter"].parent:
            source = paths["flutter"].parent.parent / "LICENSE"
        # LF only, so a Windows checkout (CRLF) and the Mac give one digest.
        data = source.read_bytes().replace(b"\r\n", b"\n")
        version = by_name[name]["version"]
        family = license_family(name, data)
        scope = "runtime tree" if name in runtime else "development"
        rows.append(f"| {name} | {version} | {scope} | {family} | `{digest(data)}` |")
    intro = """# Locked dependency inventory

Generated with `py tools/research/dependency_audit.py` after `flutter pub get`. Use `--check` to detect stale inventory and notices. Raw SHA-256 identifies the exact local evidence in the resolved SDK/package cache. Runtime tree includes target-specific implementation packages and build hooks. The lockfile identifies hosted archives. Flutter SDK subpackages may inherit the root Flutter license. License families describe root evidence; nested notices and bundled binaries require reconciliation for each released target.

| Package | Resolved version | Scope | Root evidence | License file SHA-256 |
|---|---|---|---|---|"""
    return intro + "\n" + "\n".join(rows) + "\n"


def native_notices(soloud):
    sections = []
    native_files = {
        "SoLoud engine": "src/soloud/LICENSE",
        "Signalsmith Linear": "src/filters/signalsmith-linear/LICENSE.txt",
        "Signalsmith Stretch": "src/filters/signalsmith-stretch/LICENSE.txt",
        "PFFFT / FFTPACK": "src/pffft/pffft.c",
        "miniaudio": "src/soloud/src/backend/miniaudio/miniaudio.h",
    }
    for header in ("dr_wav", "dr_mp3", "dr_flac"):
        native_files[header] = f"src/soloud/src/audiosource/wav/{header}.h"
    for name, filename in native_files.items():
        body = (soloud / filename).read_text(encoding="utf-8-sig")
        if name == "PFFFT / FFTPACK":
            match = re.match(r"/\*(.*?)\*/", body, re.S)
            if not match or "Redistributions in binary form" not in match[1]:
                raise ValueError("Unexpected PFFFT license header")
            body = match[1]
        if name == "miniaudio" or name.startswith("dr_"):
            marker = "ALTERNATIVE 2 - MIT No Attribution"
            if marker not in body:
                raise ValueError(f"Missing selected MIT-0 option for {name}")
            body = body[body.rindex(marker):].split("*/", 1)[0]
        sections.append(f"{name}\nSource: flutter_soloud {AUDIO_PACKAGE_VERSION}, {filename}\n\n{body.strip()}")
    for name, (commit, filename, checksum) in CODECS.items():
        path = Path(__file__).parent / "licenses" / f"{name}.txt"
        # Git on Windows may check text notices out with CRLF.
        data = path.read_bytes().replace(b"\r\n", b"\n")
        if digest(data) != checksum:
            raise ValueError(f"{name}: archived upstream notice differs")
        url = f"https://raw.githubusercontent.com/xiph/{name}/{commit}/{filename}"
        sections.append(f"Xiph {name}\nSource: {url}\n\n{data.decode('utf-8').strip()}")
    return "\n\n" + ("\n\n" + "=" * 68 + "\n\n").join(sections) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--web-bundle", type=Path, help="Check SoLoud assets inside this built Flutter web root")
    args = parser.parse_args()
    paths, by_name, runtime, roots = packages()
    if by_name["flutter_soloud"]["version"] != AUDIO_PACKAGE_VERSION:
        raise SystemExit("Review native source, prebuild provenance and notices for this flutter_soloud upgrade.")
    web_dirs = [paths["flutter_soloud"] / "web"]
    if args.web_bundle:
        web_dirs.append(args.web_bundle / "assets/packages/flutter_soloud/web")
    for directory in web_dirs:
        for name, checksum in WEB_RUNTIME_SHA256.items():
            path = directory / name
            if not path.is_file() or digest(path.read_bytes()) != checksum:
                raise SystemExit(f"Audio runtime missing or differs from the reviewed upstream release: {path}")
    outputs = {
        ROOT / "docs/DEPENDENCY_INVENTORY.md": inventory(paths, by_name, runtime, roots),
        ROOT / "assets/registry/native_notices.txt": native_notices(paths["flutter_soloud"]).lstrip(),
    }
    for path, content in outputs.items():
        if path.exists() and path.read_text(encoding="utf-8") == content:
            continue
        if args.check:
            raise SystemExit(f"Stale or missing: {path.relative_to(ROOT)}")
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8", newline="\n")
    print(f"{len(paths) - len(roots)} package licenses and native notices checked")


if __name__ == "__main__":
    main()
