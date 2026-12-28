"""Generate deterministic Google Play and Apple content-pack inputs from the audio registry."""

import argparse
from collections import defaultdict
from hashlib import file_digest, sha256
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

from validate import ROOT, validate_entry

ID = re.compile(r"[a-z][a-z0-9_]{0,49}")
HASH = re.compile(r"[a-f0-9]{64}")
MAX_AUDIO = 32 * 1024 * 1024
# Long beds and music ship as lossless stereo 16-bit FLAC, streamed from disk by SoLoud.
MAX_FLAC = 512 * 1024 * 1024
CODECS = {"pcm_s16le": (".wav", "audio/wav", MAX_AUDIO), "flac": (".flac", "audio/flac", MAX_FLAC)}
ROLES = {"loop", "event", "track"}
MAX_PLAY_PACK = 1_500_000_000
MAX_PLAY_OPTIONAL = 30_000_000_000
MAX_APPLE_TOTAL = 200_000_000_000
MAX_PACKS = 100
DEVELOPMENT = {
    "version": 1,
    "packs": [
        {"id": "rain_terrace", "title": "Terrace rain", "assets": ["rain_terrace"]},
        {"id": "rain_window", "title": "Window rain", "assets": ["rain_window"],
         "dependencies": ["rain_terrace"]},
    ],
}


def apple_pack_id(name):
    """App Store Connect takes letters, digits and hyphens in an asset pack ID; a dotted
    `sonvella.asmr.textures` came back as HTTP 400 / -19243 from Transporter (Mac, 29/11)."""
    return "sonvella-" + re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def canonical(value):
    return (json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n").encode()


def registry():
    return {row["id"]: row for row in json.loads((ROOT / "assets/registry/audio.json").read_bytes())["assets"]}


def distribution_row(entry, pack):
    source = ROOT / entry["file"]
    analysis = entry["analysis"]
    size = source.stat().st_size
    version = entry.get("contentVersion", 1)
    codec = entry.get("codec")
    suffix, mime, limit = CODECS.get(codec, (None, None, 0))
    if (not re.fullmatch(r"[a-z0-9][a-z0-9._-]{0,79}", entry["id"])
            or not 44 <= size <= limit or analysis["sampleRate"] not in (44100, 48000)
            or source.suffix.lower() != suffix or type(version) is not int or version < 1):
        raise ValueError(f"Unsupported distribution profile: {entry['id']}")
    if entry["loop"].get("startFrame") != 0 or entry["loop"].get("endFrameExclusive") != analysis["frames"]:
        raise ValueError(f"Full-file loop required: {entry['id']}")
    return {
        "id": entry["id"], "version": version, "pack": pack,
        "title": entry["title"], "category": entry["category"], "subcategory": entry["subcategory"],
        "sha256": entry["sha256"], "bytes": size,
        "codec": codec, "mime": mime, "channels": 2,
        "sampleRate": analysis["sampleRate"], "frames": analysis["frames"],
        "author": entry["author"], "credit": entry["attribution"] or entry["author"],
        "source": entry["sourceUrl"], "license": entry["license"],
        **({"role": entry["role"]} if entry.get("role") in ROLES else {}),
        **({"titleVi": entry["titleVi"]} if entry.get("titleVi") else {}),
        **({"art": entry["art"]} if entry.get("art") else {}),
    }


def audio_path(row):
    return f"sonvella/audio/{row['sha256']}{CODECS[row['codec']][0]}"


def paths(catalog):
    return {row["id"]: audio_path(row) for row in catalog["assets"]}


def check_dependencies(packs):
    def visit(name, branch, visited):
        if name in branch:
            raise ValueError(f"Pack dependency cycle at {name}")
        if name in visited:
            return
        if name not in packs:
            raise ValueError(f"Unknown pack dependency: {name}")
        for dependency in packs[name]["dependencies"]:
            target = packs.get(dependency)
            if target and target.get("productId") not in (None, packs[name].get("productId")):
                raise ValueError(f"Incompatible pack entitlements: {name}/{dependency}")
            visit(dependency, branch | {name}, visited)
        visited.add(name)

    visited = set()
    for name in packs:
        visit(name, set(), visited)


def catalog_for(plan, development):
    version = plan["version"]
    rows = plan["packs"]
    if type(version) is not int or version < 1 or not 1 <= len(rows) <= MAX_PACKS:
        raise ValueError("Invalid release version or pack count")
    minimum = plan.get("minAppVersion", "0.1.0")
    if not re.fullmatch(r"\d{1,6}\.\d{1,6}\.\d{1,6}", minimum):
        raise ValueError("Invalid minimum app version")
    registered = registry()
    packs, assets, sources = {}, [], {}
    hashes = set()
    for pack in sorted(rows, key=lambda row: row["id"]):
        name = pack["id"]
        title = pack["title"]
        mode = pack.get("mode", "on-demand")
        product = pack.get("productId")
        base_plan = pack.get("basePlanId")
        dependencies = sorted(set(pack.get("dependencies", [])))
        titles = pack.get("titles")
        art = pack.get("art")
        family = pack.get("family")
        if titles is not None and (not isinstance(titles, dict) or set(titles) != {"en", "vi"}
                                   or not all(isinstance(v, str) and v.strip() and len(v) <= 160
                                              for v in titles.values())):
            raise ValueError(f"Pack titles need en and vi: {name}")
        if art is not None and not re.fullmatch(r"[a-z][a-z0-9.-]{0,39}", art):
            raise ValueError(f"Invalid pack art slot: {name}")
        if family is not None and not re.fullmatch(r"[a-z][a-z-]{0,39}", family):
            raise ValueError(f"Invalid pack family: {name}")
        if (not ID.fullmatch(name) or name in packs or not title.strip() or len(title) > 160
                or mode not in ("on-demand", "fast-follow")
                or (product is not None and (not re.fullmatch(r"[a-zA-Z0-9._-]{1,100}", product)
                    or not base_plan or not re.fullmatch(r"[a-z0-9-]{1,63}", base_plan) or mode != "on-demand"))
                or (product is None and base_plan is not None)):
            raise ValueError(f"Invalid pack: {name}")
        if development and product is not None:
            raise ValueError("Development packs cannot grant premium access")
        pack_size = 0
        for asset_id in sorted(pack["assets"]):
            if asset_id in sources:
                raise ValueError(f"Repeated logical asset: {asset_id}")
            entry = registered[asset_id]
            validate_entry(ROOT, entry, release=not development)
            if not development and not entry["file"].startswith("content/distribution/"):
                raise ValueError(f"Register optional WAVs under content/distribution/: {asset_id}")
            row = distribution_row(entry, name)
            if row["sha256"] in hashes:
                raise ValueError(f"Duplicate audio bytes: {asset_id}")
            hashes.add(row["sha256"])
            pack_size += row["bytes"]
            assets.append(row)
            sources[asset_id] = ROOT / entry["file"]
        if not 1 <= pack_size <= MAX_PLAY_PACK:
            raise ValueError(f"Pack exceeds the conservative local size bound: {name}")
        packs[name] = {
            "id": name, "apple": apple_pack_id(name), "android": name, "title": title,
            "mode": mode, "bytes": pack_size, "dependencies": dependencies, "productId": product,
            **({"basePlanId": base_plan} if base_plan else {}),
            **({"titles": titles} if titles else {}), **({"art": art} if art else {}),
            **({"family": family} if family else {}),
        }
    check_dependencies(packs)
    total = sum(pack["bytes"] for pack in packs.values())
    if total > min(MAX_PLAY_OPTIONAL, MAX_APPLE_TOTAL) or len(assets) > 20_000:
        raise ValueError("Optional content exceeds local planning limits")
    catalog = {"schema": 2, "version": version, "mode": "development" if development else "store",
               "minAppVersion": minimum, "packs": list(packs.values()), "assets": assets}
    if plan.get("appleCatalogUpdates") is True:
        catalog["appleCatalogUpdates"] = True
    return catalog, sources


def copy_verified(source, destination, expected):
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.is_file():
        with destination.open("rb") as stream:
            if file_digest(stream, "sha256").hexdigest() == expected:
                return
    temporary = destination.with_suffix(".tmp")
    shutil.copyfile(source, temporary)
    with temporary.open("rb") as stream:
        if file_digest(stream, "sha256").hexdigest() != expected:
            temporary.unlink()
            raise ValueError(f"Asset changed during packaging: {source.name}")
    temporary.replace(destination)


def write(path, contents):
    path.parent.mkdir(parents=True, exist_ok=True)
    if not path.exists() or path.read_bytes() != contents:
        temporary = path.with_suffix(".tmp")
        temporary.write_bytes(contents)
        temporary.replace(path)


def report_for(catalog, previous=None):
    packs = catalog["packs"]
    prev = {item["id"]: item for item in (previous or {}).get("assets", [])}
    assets = {item["id"]: item for item in catalog["assets"]}
    shared = {key for pack in packs for key in pack["dependencies"]}
    total = sum(pack["bytes"] for pack in packs)
    changed_packs = {
        asset["pack"] for identifier, asset in assets.items() if prev.get(identifier) != asset
    }
    return {
        "packs": len(packs), "audioAssets": len(assets), "rawOptionalBytes": total,
        "fastFollowBytes": sum(pack["bytes"] for pack in packs if pack["mode"] == "fast-follow"),
        "onDemandBytes": sum(pack["bytes"] for pack in packs if pack["mode"] == "on-demand"),
        "smallestPackBytes": min(pack["bytes"] for pack in packs),
        "largestPackBytes": max(pack["bytes"] for pack in packs),
        "sharedDependencyBytes": sum(pack["bytes"] for pack in packs if pack["id"] in shared),
        "duplicateBytes": 0, "playRemainingPackSlots": MAX_PACKS - len(packs),
        "playRemainingPlanningBytes": MAX_PLAY_OPTIONAL - total,
        "appleRemainingPackSlots": 200 - len(packs) - int(bool(catalog.get("appleCatalogUpdates"))),
        "appleRemainingPlanningBytes": MAX_APPLE_TOTAL - total,
        "estimatedChangedPackBytes": sum(pack["bytes"] for pack in packs if pack["id"] in changed_packs),
        "addedAssets": sorted(assets.keys() - prev.keys()),
        "removedAssets": sorted(prev.keys() - assets.keys()),
        "storeCompressedSizesVerified": False,
    }


def optimize(rows, target_bytes, previous=None):
    if not 1 <= target_bytes <= MAX_PLAY_PACK:
        raise ValueError("Invalid target pack size")
    groups = defaultdict(list)
    for item in rows:
        groups[item["category"], item["subcategory"], item.get("productId"), item.get("basePlanId")].append(item)
    old = {item["id"]: item["pack"] for item in (previous or {}).get("assets", [])}
    result = []
    for (category, subcategory, product, base_plan), items in sorted(groups.items(), key=lambda group: str(group[0])):
        title = subcategory or category
        slug = re.sub(r"[^a-z0-9]+", "_", title.lower()).strip("_")[:27].rstrip("_") or "audio"
        prefix = f"pack_{slug}_{sha256(canonical([category, subcategory, product, base_plan])).hexdigest()[:6]}_"
        slots = {}
        remaining = []
        for item in sorted(items, key=lambda row: row["id"]):
            if not 1 <= item["bytes"] <= MAX_PLAY_PACK:
                raise ValueError(f"Asset exceeds pack limit: {item['id']}")
            past = old.get(item["id"], "")
            if not past.startswith(prefix) or not re.fullmatch(r"[0-9]{3}", past[len(prefix):]):
                remaining.append(item)
                continue
            size, members = slots.setdefault(past, (0, []))
            if size + item["bytes"] > MAX_PLAY_PACK:
                remaining.append(item)
                continue
            slots[past] = (size + item["bytes"], [*members, item["id"]])
        next_slot = 1
        for item in remaining:
            name = next((key for key, (size, _) in sorted(slots.items())
                         if size + item["bytes"] <= target_bytes), None)
            if name is None:
                while f"{prefix}{next_slot:03d}" in slots:
                    next_slot += 1
                name = f"{prefix}{next_slot:03d}"
            size, members = slots.get(name, (0, []))
            members.append(item["id"])
            slots[name] = (size + item["bytes"], members)
        for name, (_, members) in sorted(slots.items()):
            result.append({"id": name, "title": title, "productId": product, "basePlanId": base_plan, "assets": members})
    if len(result) > MAX_PACKS:
        raise ValueError("Optimizer exceeds Play's 100-pack limit. Review collection grouping and target size.")
    return result


def approved_pack_rows():
    for entry in registry().values():
        if (entry["file"].startswith("content/distribution/") and entry["qualityReview"] == "approved"
                and entry["licenseReview"] == "approved"):
            yield {**entry, "bytes": (ROOT / entry["file"]).stat().st_size}


def play_key(path):
    """The app's public Play licensing key (base64 X.509 RSA), never a signing secret."""
    import base64
    text = path.read_text(encoding="ascii").strip()
    der = base64.b64decode(text, validate=True)
    if not 200 <= len(der) <= 1000 or der[0] != 0x30 or bytes.fromhex("2a864886f70d010101") not in der:
        raise ValueError("The Play key must be the base64 RSA public key from Play Console")
    return (text + chr(10)).encode()


def materialize(output, catalog, sources, apple_tool, key=None):
    catalog_bytes = canonical(catalog)
    # A different catalog can never leave obsolete media in a pack input directory.
    revision = sha256(catalog_bytes).hexdigest()[:16]
    output = output / revision
    write(output / "mode.txt", (catalog["mode"] + "\n").encode())
    write(output / "android/packs.txt", ("\n".join(pack["android"] for pack in catalog["packs"]) + "\n").encode())
    write(output / "android/base/sonvella/catalog.json", catalog_bytes)
    if key:
        write(output / "android/base/sonvella/play-verification-key.txt", key)
    write(output / "apple/base/store-catalog.json", catalog_bytes)
    relative = paths(catalog)
    for pack in catalog["packs"]:
        name = pack["id"]
        android = output / "android/packs" / pack["android"]
        apple = output / "apple/packs" / pack["apple"]
        gradle = ('plugins { id("com.android.asset-pack") }\n'
                  f'assetPack {{\n  packName.set("{pack["android"]}")\n'
                  f'  dynamicDelivery {{ deliveryType.set("{pack["mode"]}") }}\n}}\n')
        write(android / "build.gradle.kts", gradle.encode())
        files = []
        for row in catalog["assets"]:
            if row["pack"] != name:
                continue
            asset_path = relative[row["id"]]
            files.append({"file": asset_path})
            for destination in (android / "src/main/assets" / asset_path, apple / asset_path):
                copy_verified(sources[row["id"]], destination, row["sha256"])
        policy = {"onDemand": {}} if pack["mode"] == "on-demand" else {
            "prefetch": {"installationEventTypes": ["firstInstallation"]},
        }
        manifest = {"assetPackID": pack["apple"], "downloadPolicy": policy,
                    "fileSelectors": files, "platforms": ["iOS", "macOS"]}
        write(apple / "Manifest.json", canonical(manifest))
    if catalog.get("appleCatalogUpdates"):
        directory = output / "apple/packs/sonvella-catalog"
        path = "sonvella/catalog.json"
        write(directory / path, catalog_bytes)
        write(directory / "Manifest.json", canonical({
            "assetPackID": "sonvella-catalog", "downloadPolicy": {"onDemand": {}},
            "fileSelectors": [{"file": path}], "platforms": ["iOS", "macOS"],
        }))
    if apple_tool:
        for directory in sorted((output / "apple/packs").iterdir()):
            archive = output / "apple/archives" / f"{directory.name}.aar"
            archive.parent.mkdir(parents=True, exist_ok=True)
            if not archive.exists():
                subprocess.run([*apple_tool, "Manifest.json", "-o", str(archive)], cwd=directory, check=True)
    write(output / "credits.json", canonical([
        {key: row[key] for key in ("id", "title", "author", "credit", "license", "source")}
        for row in catalog["assets"]
    ]))
    return output


def verify_plan(folder, development):
    base = folder / "android/base/sonvella/catalog.json"
    catalog = json.loads(base.read_bytes())
    if catalog["mode"] != ("development" if development else "store"):
        raise ValueError("Asset-pack plan mode does not match the build")
    if (folder / "mode.txt").read_text(encoding="utf-8").strip() != catalog["mode"]:
        raise ValueError("Gradle pack mode does not match the validated catalog")
    plan = {"version": catalog["version"], "minAppVersion": catalog["minAppVersion"],
            "appleCatalogUpdates": catalog.get("appleCatalogUpdates"), "packs": [
        {**row, "assets": [item["id"] for item in catalog["assets"] if item["pack"] == row["id"]]}
        for row in catalog["packs"]
    ]}
    expected, _ = catalog_for(plan, development)
    if catalog != expected or base.read_bytes() != (folder / "apple/base/store-catalog.json").read_bytes():
        raise ValueError("Generated catalog differs from the validated source registry")
    if (folder / "android/packs.txt").read_text(encoding="utf-8").splitlines() != [pack["android"] for pack in catalog["packs"]]:
        raise ValueError("The module list does not match the approved catalog")
    if catalog.get("appleCatalogUpdates"):
        catalog_pack = folder / "apple/packs/sonvella-catalog/sonvella/catalog.json"
        if catalog_pack.read_bytes() != base.read_bytes():
            raise ValueError("Independent Apple catalog input differs from the base catalog")
    for pack in catalog["packs"]:
        pack_files = {audio_path(row): row["sha256"]
                      for row in catalog["assets"] if row["pack"] == pack["id"]}
        for directory in (folder / "android/packs" / pack["android"] / "src/main/assets",
                          folder / "apple/packs" / pack["apple"]):
            files = {path.relative_to(directory).as_posix(): path for path in directory.rglob("*")
                     if path.is_file() and path.name != "Manifest.json"}
            if files.keys() != pack_files.keys():
                raise ValueError(f"Unexpected or missing pack files: {pack['id']}")
            for name, path in files.items():
                with path.open("rb") as stream:
                    if file_digest(stream, "sha256").hexdigest() != pack_files[name]:
                        raise ValueError(f"Pack payload differs from registry: {name}")
    print(f"Verified {len(catalog['packs'])} pack inputs and {len(catalog['assets'])} audio digests")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--development", action="store_true")
    mode.add_argument("--plan", type=Path)
    mode.add_argument("--auto", action="store_true", help="Group approved optional WAVs by subcategory and entitlement")
    mode.add_argument("--verify", type=Path, help="Revalidate a generated plan before a store build")
    parser.add_argument("--output", type=Path, default=ROOT / "build/store-content")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--previous", type=Path)
    parser.add_argument("--version", type=int, default=1, help="Catalog version for --auto")
    parser.add_argument("--target-mb", type=int, default=120, help="Preferred optional pack size for --auto")
    parser.add_argument("--apple-catalog", action="store_true", help="Generate the optional additive Apple catalog pack")
    parser.add_argument("--apple-archives", action="store_true", help="Use the installed official ba-package tool")
    parser.add_argument("--verify-development", action="store_true", help="Expect a debug-only plan when using --verify")
    parser.add_argument("--play-key", type=Path, help="The app's public Play licensing key (base64)")
    args = parser.parse_args()
    output = args.output.resolve()
    if not output.is_relative_to(ROOT / "build"):
        parser.error("Pack outputs must be under build/")
    try:
        if args.verify:
            verify_plan(args.verify.resolve(), args.verify_development)
            return
        previous = json.loads(args.previous.read_bytes()) if args.previous else None
        if args.auto:
            plan = {"version": args.version, "packs": optimize(approved_pack_rows(), args.target_mb * 1_000_000, previous)}
            if not plan["packs"]:
                raise ValueError("No approved optional audio is registered under content/distribution/")
        else:
            plan = DEVELOPMENT if args.development else json.loads(args.plan.read_bytes())
        if args.apple_catalog:
            plan = {**plan, "appleCatalogUpdates": True}
        catalog, sources = catalog_for(plan, args.development)
        if previous and previous != catalog and catalog["version"] <= previous["version"]:
            raise ValueError("Increase the catalog version when its contents change")
        if previous and catalog.get("appleCatalogUpdates"):
            for key in ("packs", "assets"):
                current = {item["id"]: item for item in catalog[key]}
                if any(current.get(item["id"]) != item for item in previous[key]):
                    raise ValueError("An independent Apple update must retain prior packs and assets unchanged")
        report = report_for(catalog, previous)
        if not args.dry_run:
            apple_tool = None
            if args.apple_archives:
                if shutil.which("xcrun"):
                    apple_tool = ["xcrun", "ba-package"]
                elif shutil.which("ba-package"):
                    apple_tool = ["ba-package"]
                else:
                    raise ValueError("Install Xcode or Apple's Managed Background Assets Developer Tools first")
            key = play_key(args.play_key) if args.play_key else None
            if key is None and any(pack["productId"] for pack in catalog["packs"]) and not args.development:
                print("Warning: premium packs without --play-key; Android entitlement checks will deny access",
                      file=sys.stderr)
            folder = materialize(output, catalog, sources, apple_tool, key)
            write(folder / "pack-report.json", canonical(report))
            print(f"Asset pack plan {folder}")
        print(canonical(report).decode().strip())
    except (ValueError, OSError, KeyError, TypeError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
