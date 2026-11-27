"""Build and verify the local source inventory for catalog review."""

import argparse
from collections import Counter
from hashlib import file_digest
import json
from pathlib import Path
import re
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
EVIDENCE = ROOT / "content/provenance/catalog-intake"
MANIFEST = ROOT / "content/source-manifest.json"
LICENSES = {
    "CC0-1.0": "https://creativecommons.org/publicdomain/zero/1.0/",
    "CC-BY-3.0": "https://creativecommons.org/licenses/by/3.0/",
    "CC-BY-4.0": "https://creativecommons.org/licenses/by/4.0/",
    "Public-Domain-Verified": None,
}
CONTENT_TYPES = {".wav": "audio/wav", ".ogg": "audio/ogg", ".mp3": "audio/mpeg", ".flac": "audio/flac"}
FAMILY_TARGETS = {"natural": 150, "cozy": 100, "immersive": 100, "noise-frequency": 80, "asmr": 70, "music": 100}


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def local_file(relative):
    path = (ROOT / relative).resolve()
    if not path.is_relative_to(ROOT / "content") or not path.is_file():
        raise ValueError(f"Missing source or evidence file: {relative}")
    return path


def core_candidates():
    for profile in sorted((ROOT / "content/import_profiles").glob("*.json")):
        entry = read(profile)
        if not entry["sourceFile"].startswith("content/sources/benchmark-v2/"):
            continue
        category = entry["category"]
        family = {"Nature": "natural", "Cozy": "cozy", "Music": "music"}.get(category, "immersive")
        yield {
            "id": entry["id"], "title": entry["title"], "author": entry["author"], "family": family,
            "subcategory": entry["subcategory"], "sourceKind": entry["recordingMethod"],
            "sourceUrl": entry["sourceUrl"], "mediaUrl": entry["mediaUrl"], "license": entry["license"],
            "licenseEvidence": entry["licenseEvidence"], "sourceFile": entry["sourceFile"],
            "sha256": entry["originalSha256"], "credit": entry["author"],
            "reviewRole": "source comparison" if entry.get("referenceOnly") else "benchmark reference" if family == "music" else "environment candidate",
        }

    intake = read(ROOT / "docs/evidence/benchmark-source-intake.json")
    for alternate in intake["retainedAuthorAlternate"]:
        entry = read(ROOT / "content/import_profiles" / (alternate["id"] + ".json"))
        yield {
            "id": entry["id"] + "-alternate", "title": entry["title"] + " (author alternate)",
            "author": entry["author"], "family": "immersive", "subcategory": entry["subcategory"],
            "sourceKind": "author-published alternate", "sourceUrl": entry["sourceUrl"],
            "license": entry["license"], "licenseEvidence": alternate["licenseEvidence"],
            "sourceFile": alternate["file"], "sha256": alternate["sha256"], "credit": entry["author"],
            "reviewRole": "source comparison",
        }

    for entry in read(ROOT / "assets/registry/audio.json")["assets"]:
        family = "music" if entry["category"] == "Music" else "natural"
        yield {
            "id": entry["id"], "title": entry["title"], "author": entry["author"], "family": family,
            "subcategory": entry["subcategory"], "sourceKind": entry["sourceType"],
            "sourceUrl": entry["sourceUrl"], "mediaUrl": entry.get("mediaUrl"), "license": entry["license"],
            "licenseEvidence": entry["licenseEvidence"], "sourceFile": entry["originalFile"],
            "sha256": entry["originalSha256"], "credit": entry.get("attribution") or entry["author"],
            "reviewRole": "development source",
        }


def build():
    unique = {}
    duplicates = []
    inputs = [*core_candidates()]
    for index in sorted(EVIDENCE.glob("*/candidates*.json")):
        inputs.extend(read(index))

    for row in inputs:
        identifier = row["id"]
        family = row["family"]
        if not re.fullmatch(r"[a-z0-9_-]+", identifier) or family not in FAMILY_TARGETS:
            raise ValueError(f"Invalid source ID or family for {identifier}")
        if row["license"] not in LICENSES or not row.get("credit"):
            raise ValueError(f"Invalid license or credit for {identifier}")
        source = urlsplit(row["sourceUrl"])
        if source.scheme != "https" or not source.hostname:
            raise ValueError(f"Invalid source URL for {identifier}")
        local_file(row["licenseEvidence"])
        if row.get("sourceEvidence"):
            local_file(row["sourceEvidence"])
        path = local_file(row["sourceFile"])
        suffix = path.suffix.lower()
        if suffix not in CONTENT_TYPES:
            raise ValueError(f"Unsupported source format: {path.name}")
        with path.open("rb") as stream:
            sha = file_digest(stream, "sha256").hexdigest()
        if sha != row["sha256"]:
            raise ValueError(f"Source integrity mismatch: {row['sourceFile']}")
        if sha in unique:
            if unique[sha]["sourceFile"] != row["sourceFile"]:
                duplicates.append({"sourceFile": row["sourceFile"], "sameBytesAs": unique[sha]["sourceFile"]})
            continue
        unique[sha] = {
            **row,
            "bytes": path.stat().st_size,
            "licenseUrl": LICENSES[row["license"]],
            "reviewRole": row.get("reviewRole", "external music reference" if family == "music" else "sourced candidate"),
            "publisherReview": "pending",
            "contentType": CONTENT_TYPES[suffix],
            "archivePath": f"sonvella/source-archive/v1/{family}/{sha}{suffix}",
        }
    files = sorted(unique.values(), key=lambda row: (row["family"], row["subcategory"], row["id"], row["sha256"]))
    if len(files) != len({row["id"] for row in files}):
        raise ValueError("Duplicate inventory ID for different source files")
    totals = Counter(row["family"] for row in files)
    return {
        "schema": 1,
        "purpose": "local source archive for catalog review",
        "filesCount": len(files),
        "totalBytes": sum(row["bytes"] for row in files),
        "sourceFilesByFamily": {family: totals[family] for family in FAMILY_TARGETS},
        "productionTargetsByFamily": FAMILY_TARGETS,
        "publisherApproved": 0,
        "exactByteAliases": duplicates,
        "files": files,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify the files and check the stored manifest.")
    args = parser.parse_args()
    report = build()
    if args.check:
        if read(MANIFEST) != report:
            raise SystemExit("Source manifest is stale. Rebuild it from the verified local files.")
    else:
        temporary = MANIFEST.with_suffix(".json.tmp")
        temporary.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        temporary.replace(MANIFEST)
    print(f"{report['filesCount']} distinct source files, {report['totalBytes']} bytes; {report['sourceFilesByFamily']}")


if __name__ == "__main__":
    main()
