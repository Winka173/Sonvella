"""Seal a Flutter web build for offline starter playback. Run after flutter build web."""
import base64
import hashlib
import json
from pathlib import Path
import argparse

ROOT = Path(__file__).resolve().parents[2]
REGISTRATION = '<script>if ("serviceWorker" in navigator) window.addEventListener("load", () => navigator.serviceWorker.register(new URL("sonvella-sw.js", document.baseURI)).catch(console.error));</script>'

def seal(folder):
    index = folder / "index.html"
    if not index.exists() or not (folder / "main.dart.js").is_file():
        raise ValueError("Build a JavaScript Flutter web app first")
    page = index.read_text(encoding="utf-8")
    if REGISTRATION not in page:
        if "</body>" not in page:
            raise ValueError("Missing body in generated index")
        index.write_text(page.replace("</body>", REGISTRATION + "\n</body>"), encoding="utf-8")
    paths = [p for p in sorted(folder.rglob("*")) if p.is_file() and
             p.name not in {"sonvella-sw.js", "flutter_service_worker.js", ".last_build_id"} and
             p.suffix not in {".symbols", ".map"}]
    manifest = {}
    for path in paths:
        with path.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").digest()
        manifest[path.relative_to(folder).as_posix()] = "sha256-" + base64.b64encode(digest).decode()
    template = (ROOT / "tools/project/offline_worker.js").read_text(encoding="utf-8")
    payload = json.dumps(manifest, sort_keys=True, separators=(",", ":"))
    version = hashlib.sha256((payload + template).encode()).hexdigest()[:24]
    script = template.replace("__FILES__", payload).replace("__VERSION__", version)
    (folder / "sonvella-sw.js").write_text(script, encoding="utf-8")
    print(f"Offline build {version}: {len(paths)} resources, {sum(p.stat().st_size for p in paths):,} bytes")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build/web")
    seal(parser.parse_args().build.resolve())
