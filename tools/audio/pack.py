"""Build deterministic, integrity-checked starter audio archives from the registry."""
import argparse
import hashlib
import json
from pathlib import Path
from tempfile import NamedTemporaryFile
from zipfile import ZIP_STORED, ZipFile, ZipInfo

from validate import ROOT, credits_payload, validate_entry


def build(root, output, development):
    rows = json.loads((root / "assets/registry/audio.json").read_text(encoding="utf8"))["assets"]
    if not rows:
        raise ValueError("Pack cannot be empty")
    files, ids, hashes = {}, set(), set()
    manifest = []
    for entry in sorted(rows, key=lambda e: e["id"]):
        validate_entry(root, entry, not development)
        if entry["id"] in ids or entry["sha256"] in hashes or entry["file"] in files:
            raise ValueError("Duplicate pack identity or payload")
        files[entry["file"]] = root / entry["file"]
        files[entry["licenseEvidence"]] = root / entry["licenseEvidence"]
        ids.add(entry["id"])
        hashes.add(entry["sha256"])
        manifest.append({"id": entry["id"], "path": entry["file"], "sha256": entry["sha256"],
                         "bytes": files[entry["file"]].stat().st_size, "loop": entry["loop"],
                         "sampleRate": entry["analysis"]["sampleRate"]})
    data = {"schemaVersion": 1, "pack": "rain-observatory", "edition": "development" if development else "release",
            "assets": manifest, "credits": credits_payload(sorted(rows, key=lambda r: r["id"]))}
    body = (json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n").encode()
    # Keep timestamps and ordering canonical across builds. Preserve a previously
    # built pack when validation, writing, or the final readback fails.
    output.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=output.parent, prefix="pack-", delete=False) as handle:
        stage = Path(handle.name)
    try:
        with ZipFile(stage, "w", compression=ZIP_STORED) as bundle:
            bundle.writestr(ZipInfo("manifest.json"), body)
            for name in sorted(files):
                info = ZipInfo(name)
                with files[name].open("rb") as src, bundle.open(info, "w") as dst:
                    while chunk := src.read(262144):
                        dst.write(chunk)
        with ZipFile(stage) as bundle:
            bad = bundle.testzip()
            if bad:
                raise ValueError(f"Pack read-back failed for {bad}")
            for item in manifest:
                with bundle.open(item["path"]) as stream:
                    if hashlib.file_digest(stream, "sha256").hexdigest() != item["sha256"]:
                        raise ValueError(f"Payload integrity mismatch: {item['id']}")
        stage.replace(output)
    finally:
        stage.unlink(missing_ok=True)
    return len(manifest)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="Destination outside the application source and assets")
    parser.add_argument("--development", action="store_true", help="Build a labeled local listening-review pack")
    args = parser.parse_args()
    output = args.output.resolve()
    if output.is_relative_to(ROOT) and not output.is_relative_to(ROOT / "build"):
        parser.error("Use build/ or an external path for generated archives")
    count = build(ROOT, output, args.development)
    with output.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    print(f"{count} audio loops; {output.stat().st_size} bytes; SHA-256 {digest}")


if __name__ == "__main__":
    main()
