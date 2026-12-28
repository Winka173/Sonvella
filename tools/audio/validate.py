"""Validate registered bundle assets and generate deterministic credits using stdlib."""
import argparse
from datetime import date
import hashlib
import json
import math
from pathlib import Path, PurePosixPath
import re
import sys
import wave

# Store packs carry stereo 16-bit FLAC (lossless; SoLoud decodes it with dr_flac).
# Bundled starter audio stays PCM16 WAV, but for the noise shelf's three loops
# (tools/audio/noise_shelf.py): FLAC there saves 14 MB of download.
FLAC_ROOTS = ("content/distribution/", "assets/audio/noise_")
ATTRIBUTION_LICENSES = {"CC-BY-4.0", "CC-BY-3.0"}


def flac_streaminfo(path):
    """Read the mandatory STREAMINFO block: (rate, channels, bits, total frames)."""
    with open(path, "rb") as stream:
        head = stream.read(42)
    if len(head) < 42 or head[:4] != b"fLaC" or head[4] & 0x7F != 0 or int.from_bytes(head[5:8], "big") != 34:
        raise ValueError("Expected a FLAC stream with STREAMINFO first")
    info = int.from_bytes(head[18:26], "big")
    rate = info >> 44
    channels = ((info >> 41) & 0x7) + 1
    bits = ((info >> 36) & 0x1F) + 1
    frames = info & 0xFFFFFFFFF
    return rate, channels, bits, frames


ROOT = Path(__file__).resolve().parents[2]
ALLOWED = {
    "LicenseRef-Sonvella-Original", "OFL-1.1", "CC0-1.0", "CC-BY-4.0", "CC-BY-3.0",
    "Public-Domain-Verified", "LicenseRef-Commercial-Audio-Distribution",
    "LicenseRef-OpenAI-Output",
}
KINDS = {"audio", "art", "icon", "font", "shader", "impulse", "sample", "other"}
KEYS = """
id title kind category subcategory sourceType sourceUrl author license licenseEvidence
commercialUse redistribution attributionRequired attribution acquired verified originalFile
originalSha256 file sha256 modifications model version prompt seed qualityReview licenseReview
reviewer restrictions placeholder
""".split()


def safe_file(root, value):
    if not isinstance(value, str) or not value or "\\" in value or ":" in value:
        raise ValueError(f"Invalid project path {value!r}")
    rel = PurePosixPath(value)
    if rel.is_absolute() or ".." in rel.parts:
        raise ValueError(f"Invalid project path {value!r}")
    path = (root / rel).resolve(strict=True)
    if not path.is_relative_to(root) or not path.is_file():
        raise ValueError(f"Path is outside project or not a file: {value!r}")
    return path


def check_digest(root, value, expected):
    path = safe_file(root, value)
    if not isinstance(expected, str) or not re.fullmatch("[0-9a-f]{64}", expected):
        raise ValueError(f"Expected SHA-256 for {value}")
    with path.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha256").hexdigest()
    if expected != actual:
        raise ValueError(f"SHA-256 mismatch for {value}")
    return path


def audio_checks(root, entry, path):
    stats = entry["analysis"]
    required = ("integratedLUFS", "truePeakDBTP", "samplePeakDBFS", "spectralCentroidHz",
                "monoFoldDownLossDB", "maxAbsDc", "wrapDelta", "wrapDeltaLimit")
    if not all(isinstance(stats.get(k), (float, int)) and math.isfinite(stats[k]) for k in required):
        raise ValueError("Missing numeric DSP analysis")
    if entry["codec"] == "flac":
        if not entry["file"].startswith(FLAC_ROOTS) or path.suffix != ".flac":
            raise ValueError("FLAC is the profile of store packs and the noise shelf")
        rate, channels, bits, frames = flac_streaminfo(path)
        if (channels, bits) != (2, 16) or rate not in (44100, 48000):
            raise ValueError("Expected the stereo 16-bit FLAC distribution profile")
    elif entry["codec"] == "pcm_s16le":
        with wave.open(str(path), "rb") as wav:
            frames, rate = wav.getnframes(), wav.getframerate()
            if (wav.getsampwidth(), wav.getnchannels(), wav.getcomptype()) != (2, 2, "NONE"):
                raise ValueError("Expected the stereo PCM16 distribution profile")
    else:
        raise ValueError("Unexpected codec")
    if (stats["frames"], stats["sampleRate"], stats["channels"]) != (frames, rate, 2):
        raise ValueError("PCM metadata and registry disagree")
    if frames <= 0 or rate <= 0 or abs(stats["duration"] - frames / rate) > .0001:
        raise ValueError("Invalid duration")
    loop = entry["loop"]
    if not 0 <= loop["startFrame"] < loop["endFrameExclusive"] <= frames:
        raise ValueError("Loop outside decoded audio")
    if entry["channelLayout"] != "stereo":
        raise ValueError("Unexpected channel layout")
    if stats["truePeakDBTP"] > -1 or stats["wrapDelta"] > stats["wrapDeltaLimit"]:
        raise ValueError("Peak or loop discontinuity exceeds QA limit")
    if entry.get("midiFile"):
        check_digest(root, entry["midiFile"], entry["midiSha256"])


def validate_entry(root, entry, release):
    missing = set(KEYS).difference(entry)
    if missing:
        raise ValueError(f"Missing fields {', '.join(sorted(missing))}")
    for key in ("id", "title", "category", "subcategory", "sourceType", "author", "reviewer"):
        if not isinstance(entry[key], str) or not entry[key].strip():
            raise ValueError(f"Missing {key}")
    if entry["title"].strip().isdigit():
        raise ValueError("Title is only a number; name it from the source page")
    if entry["kind"] not in KINDS or entry["license"] not in ALLOWED:
        raise ValueError("Unknown asset kind or license outside reviewed policy")
    if not isinstance(entry["modifications"], list) or not entry["modifications"]:
        raise ValueError("Missing modification history")
    if not isinstance(entry["restrictions"], list) or not all(isinstance(s, str) for s in entry["restrictions"]):
        raise ValueError("Invalid restrictions list")
    for key in ("originalFile", "file"):
        if not isinstance(entry[key], str) or entry[key] != PurePosixPath(entry[key]).as_posix():
            raise ValueError(f"Noncanonical {key}")
    if type(entry["attributionRequired"]) is not bool or type(entry["placeholder"]) is not bool:
        raise ValueError("Expected boolean attributionRequired and placeholder")
    for key in ("commercialUse", "redistribution"):
        if entry[key] not in ("pending", "verified", "denied"):
            raise ValueError(f"Invalid {key} status")
    for key in ("qualityReview", "licenseReview"):
        if entry[key] not in ("pending", "approved", "rejected"):
            raise ValueError(f"Invalid {key} status")
    if entry["license"] in ATTRIBUTION_LICENSES and not entry["attributionRequired"]:
        raise ValueError("CC BY requires attribution")
    if entry["attributionRequired"] and not str(entry["attribution"] or "").strip():
        raise ValueError("Required attribution is missing")
    if entry["license"] in {*ATTRIBUTION_LICENSES, "CC0-1.0", "OFL-1.1", "Public-Domain-Verified"}:
        if not isinstance(entry["sourceUrl"], str) or not entry["sourceUrl"].startswith("https://"):
            raise ValueError("Upstream provenance URL required")
    if not safe_file(root, entry["licenseEvidence"]).stat().st_size:
        raise ValueError("Empty evidence")
    date.fromisoformat(entry["acquired"])
    if entry["verified"] is not None:
        if date.fromisoformat(entry["verified"]) < date.fromisoformat(entry["acquired"]):
            raise ValueError("Verification precedes acquisition")
    check_digest(root, entry["originalFile"], entry["originalSha256"])
    path = check_digest(root, entry["file"], entry["sha256"])
    if entry["kind"] == "audio":
        if entry["sourceType"] not in {"Licensed field recording", "Licensed existing performance",
                                       "Licensed existing sound design"}:
            raise ValueError("Bundled audio must come from an existing licensed recording")
        if entry["license"] not in {"CC0-1.0", *ATTRIBUTION_LICENSES, "Public-Domain-Verified",
                                     "LicenseRef-Commercial-Audio-Distribution"}:
            raise ValueError("Bundled recordings require currently supported source evidence")
        if entry["commercialUse"] != "verified" or entry["redistribution"] != "verified" or not entry["verified"]:
            raise ValueError("Bundled recordings require documented commercial and redistribution rights")
        if not str(entry.get("mediaUrl", "")).startswith("https://") or not safe_file(root, entry.get("licenseText")).stat().st_size:
            raise ValueError("Missing exact media URL or archived license text")
        audio_checks(root, entry, path)
    if release:
        require_release_approval(entry)


def require_release_approval(entry):
    for key, expected in [("commercialUse", "verified"), ("redistribution", "verified"),
                          ("licenseReview", "approved"), ("qualityReview", "approved"),
                          ("placeholder", False)]:
        if entry[key] != expected:
            raise ValueError(f"Release requires {key}={expected!r}; found {entry[key]!r}")
    if not entry["verified"]:
        raise ValueError("Missing verification date")


def collect(root, release):
    root = root.resolve()
    folder = root / "assets/registry"
    registries = sorted(folder.glob("*.json"))
    entries, ids, files, digests, evidence = [], set(), set(), set(), set()
    issues = []
    for registry in registries:
        if registry.name in ("sound_credits.json", "asset_credits.json"):
            continue
        try:
            payload = json.loads(registry.read_text(encoding="utf-8-sig"))
            if payload["schemaVersion"] != 1 or not isinstance(payload["assets"], list):
                raise ValueError("Invalid registry version or assets array")
        except (TypeError, KeyError, ValueError) as exc:
            issues.append(f"{registry.name}: {exc}")
            continue
        for item in payload["assets"]:
            try:
                if not isinstance(item, dict):
                    raise ValueError("Expected asset object")
                validate_entry(root, item, False)
                file_key = item["file"].casefold()
                if item["id"] in ids or file_key in files:
                    raise ValueError("Duplicate ID or bundle path")
                if item["kind"] == "audio" and item["sha256"] in digests:
                    raise ValueError("Duplicate audio payload")
                ids.add(item["id"])
                files.add(file_key)
                digests.add(item["sha256"])
                evidence.add(item["licenseEvidence"].casefold())
                if release:
                    require_release_approval(item)
                entries.append(item)
            except (KeyError, TypeError, ValueError, OSError, wave.Error, EOFError) as exc:
                identifier = item.get("id", "?") if isinstance(item, dict) else "?"
                issues.append(f"{registry.name}/{identifier}: {exc}")
    if not any(x["kind"] == "audio" for x in entries) and not issues:
        issues.append("No registered starter audio")
    # Application assets must be listed even if a new asset subfolder is introduced.
    for item in (root / "assets").rglob("*"):
        if item.is_file() and not item.is_relative_to(folder):
            rel = item.relative_to(root).as_posix().casefold()
            if item.parent == root / "assets/l10n" and item.suffix == ".json":
                try:
                    messages = json.loads(item.read_text(encoding="utf-8-sig"))
                    if not isinstance(messages, dict) or not messages or not all(
                            isinstance(v, str) and v.strip() for v in messages.values()):
                        raise ValueError("expected a dictionary of translated strings")
                except (ValueError, OSError) as exc:
                    issues.append(f"{rel}: {exc}")
                continue
            if rel not in files and rel not in evidence:
                issues.append(f"Unregistered bundle asset: {rel}")
    platform_resources = ("android/app/src/main/res/mipmap-*/ic_launcher*.png",
                          "ios/Runner/Assets.xcassets/*/*.png", "web/icons/*.png",
                          "macos/Runner/Assets.xcassets/*/*.png", "web/favicon.png", "windows/runner/resources/*.ico")
    for pattern in platform_resources:
        for icon in root.glob(pattern):
            key = icon.relative_to(root).as_posix().casefold()
            if key not in files:
                issues.append(f"Unregistered platform image: {key}")
    return sorted(entries, key=lambda item: item["id"]), issues


def credits_payload(entries):
    return [{key: item[key] for key in ("id", "title", "author", "license", "attribution", "sourceUrl")}
            for item in entries]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--release", action="store_true", help="Require publisher rights and quality approval")
    parser.add_argument("--credits", action="store_true", help="Write generated credit files after validation")
    args = parser.parse_args()
    entries, issues = collect(ROOT, args.release)
    if issues:
        sys.exit("\n".join(issues))
    for name, items in (("sound_credits", [x for x in entries if x["kind"] == "audio"]),
                        ("asset_credits", entries)):
        path = ROOT / f"assets/registry/{name}.json"
        body = json.dumps(credits_payload(items), indent=2, ensure_ascii=False) + "\n"
        if args.credits:
            tmp = path.with_suffix(".tmp")
            tmp.write_text(body, encoding="utf8")
            tmp.replace(path)
        elif (args.release or path.exists()) and (not path.exists() or path.read_text(encoding="utf8") != body):
            sys.exit(f"Stale credits: {path.name}; run with --credits")
    print(f"{len(entries)} assets validated ({'release' if args.release else 'development'})")


if __name__ == "__main__":
    main()
