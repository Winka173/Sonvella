"""Assemble the local listening lab using existing audio files only. Python 3.11+."""
import argparse
import hashlib
import json
import os
import shutil
import tempfile
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / "build/qa/quality-lab"
GROUPS = {
    "Rain": 5, "Nature": 5, "Cozy": 5, "Fantasy": 5, "Science fiction": 5,
    "Piano": 3, "Lo-fi": 3, "Medieval": 3, "Ambient music": 3, "Cinematic": 3,
    "Living Worlds": 5, "Infinite Music": 3, "Spatial demonstrations": 3,
}


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def checked_path(relative):
    path = (ROOT / relative).resolve()
    if not path.is_relative_to(ROOT) or not path.is_file():
        raise ValueError(f"Missing or invalid audio source: {relative}")
    return path


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def asset(path, expected):
    path = checked_path(path)
    if digest(path) != expected:
        raise ValueError(f"Audio digest changed: {path.name}. Update evidence before testing this edition.")
    filename = expected + path.suffix.lower()
    destination = OUT / "audio" / filename
    if not destination.exists() or digest(destination) != expected:
        with tempfile.NamedTemporaryFile(dir=destination.parent, delete=False) as temp:
            with path.open("rb") as stream:
                shutil.copyfileobj(stream, temp)
        os.replace(temp.name, destination)
    return "audio/" + filename


def archive_clips():
    measurements = read(ROOT / "docs/evidence/rain-comparison.json")["samples"]
    for row in read(HERE / "references.json"):
        path = ROOT / "build/qa/rain-comparison" / (row["id"] + ".wav")
        if not path.exists():
            print(f"Archived excerpt unavailable: {row['id']}")
            continue
        values = measurements[row["id"]]
        recording = bool(row["sources"])
        yield {
            **row, "url": asset(path, row["sha256"]), "duration": 20,
            "method": "Field-recording comparison excerpt" if recording else "Archived synthesis comparison",
            "rights": "CC0 source preview; local comparison" if recording else "Internal diagnostic",
            "status": "Comparison only", "category": "Comparison", "slot": None,
            "lufs": values["measurement"]["input_i"], "peak": values["measurement"]["input_tp"],
            "range": values["measurement"]["input_lra"], "correlation": values["stereoCorrelation"],
        }


def depth_clips():
    report = ROOT / "docs/evidence/depth-listening.json"
    if not report.exists():
        return
    for row in read(report)["captures"]:
        path = ROOT / row["matchedFile"]
        if not path.is_file():
            continue
        yield {
            "id": "depth-" + path.stem, "title": row["mode"] + " · matched browser output",
            "author": "Sonvella playback QA", "sources": [],
            "method": "Stereo browser output normalized for listening comparison",
            "rights": "Derived from documented CC0 field recordings", "status": "Comparison only",
            "category": "Comparison", "kind": "Runtime comparison", "slot": None,
            "sha256": row["matchedSha256"], "url": asset(row["matchedFile"], row["matchedSha256"]),
            "duration": row["seconds"], "lufs": row["matched"]["input_i"], "peak": row["matched"]["input_tp"],
            "range": row["matched"]["input_lra"], "correlation": row["stereo"]["stereoCorrelation"],
        }


def recorded_group(row):
    if row["license"] not in {"CC0-1.0", "CC-BY-4.0", "Public-Domain-Verified"}:
        return None
    sub = row["subcategory"].casefold()
    if row["category"].casefold() in {"music", "original music"}:
        for clue, name in (("piano", "Piano"), ("lo-fi", "Lo-fi"), ("medieval", "Medieval"),
                           ("cinematic", "Cinematic"), ("ambient", "Ambient music")):
            if clue in sub:
                return name
    elif "rain" in sub:
        return "Rain"
    elif row["category"].casefold() in {"nature", "natural", "natural sounds"}:
        return "Nature"
    elif row["category"] in GROUPS:
        return row["category"]
    return None


def active_assets():
    for row in read(ROOT / "assets/registry/audio.json")["assets"]:
        stats = row["analysis"]
        link = row.get("sourceUrl")
        sources = [link] if link and urlsplit(link).scheme == "https" else []
        origin = {
            "title": row["title"], "author": row["author"], "sources": sources,
            "method": row["sourceType"], "rights": f"{row['license']} · license review {row['licenseReview']}",
            "status": f"Listening review {row['qualityReview']}", "category": row["category"],
        }
        group = recorded_group(row)
        music_reference = row["category"].casefold() == "music"
        yield {
            **origin, "id": row["id"], "kind": "Runtime layer",
            "slot": None if music_reference else group,
            "referenceGroup": group if music_reference else None,
            "sha256": row["sha256"], "url": asset(row["file"], row["sha256"]),
            "duration": stats["duration"], "lufs": stats["integratedLUFS"], "peak": stats["truePeakDBTP"],
            "range": stats["loudnessRangeLU"], "correlation": stats["stereoCorrelation"],
        }
        if row["originalSha256"] != row["sha256"] and Path(row["originalFile"]).suffix.lower() in {".wav",".flac",".mp3",".ogg",".m4a"}:
            yield {
                **origin, "id": row["id"]+"-source", "title": row["title"]+" · registered source",
                "kind":"Original or master", "slot":None, "sha256":row["originalSha256"],
                "url":asset(row["originalFile"],row["originalSha256"]),
                "lufs":None, "peak":None, "range":None, "duration":None, "correlation":None,
            }


def acquisition_profiles(existing):
    hashes = {entry["sha256"] for entry in existing}
    for profile in sorted((ROOT / "content/import_profiles").glob("*.json")):
        row = read(profile)
        original = row["originalSha256"]
        if original in hashes:
            continue
        group = recorded_group(row)
        if not group or urlsplit(row["sourceUrl"]).scheme != "https":
            raise ValueError(f"Unsupported acquisition profile: {profile.name}")
        checked_path(row["licenseEvidence"])
        music = row["category"].casefold() == "music"
        hashes.add(original)
        source_entry = {
            "id": row["id"] + "-source", "title": row["title"] + " · source",
            "author": row["author"], "sources": [row["sourceUrl"]],
            "method": row["recordingMethod"], "rights": row["license"],
            "status": row.get("listeningNote", "Awaiting owner listening review"), "category": row["category"],
            "kind": "Acquired source", "slot": None if music or row.get("referenceOnly") else group,
            "referenceGroup": group if music else None,
            "sha256": original, "url": asset(row["sourceFile"], original),
            "duration": None, "lufs": None, "peak": None, "range": None, "correlation": None,
        }
        evidence_path = ROOT / "build/qa/imports" / row["id"] / "asset.json"
        if not row.get("referenceOnly") and evidence_path.is_file():
            edition = read(evidence_path)
            if (edition.get("profileSha256") == digest(profile) and edition["originalSha256"] == original
                    and edition.get("automatedValidationStatus") == "passed"):
                prepared = evidence_path.parent / edition["file"]
                if prepared.is_file():
                    analysis = edition["analysis"]
                    yield {
                        **source_entry, "id": row["id"], "title": row["title"] + " · prepared",
                        "kind": "Prepared music reference" if music else "Prepared candidate",
                        "referenceSource": original if music else None, "sha256": edition["sha256"],
                        "url": asset(prepared, edition["sha256"]),
                        "duration": analysis["duration"], "lufs": analysis["integratedLUFS"],
                        "peak": analysis["truePeakDBTP"], "range": analysis["loudnessRangeLU"],
                        "correlation": analysis["stereoCorrelation"],
                    }
                    source_entry["slot"] = None
        yield source_entry


def staged_music(existing):
    catalog = ROOT / "content/acquired_music/lab_candidates.json"
    if not catalog.is_file():
        return
    hashes = {entry["sha256"] for entry in existing}
    for row in read(catalog):
        if row["sha256"] in hashes:
            continue
        if row["license"] not in {"CC0-1.0", "CC-BY-4.0", "Public-Domain-Verified"}:
            raise ValueError(f"Music license needs review: {row['id']}")
        checked_path(row["licenseEvidence"])
        if row["benchmarkGroup"] not in {"Piano", "Lo-fi", "Medieval", "Ambient music", "Cinematic"}:
            raise ValueError(f"Unknown music group: {row['benchmarkGroup']}")
        if urlsplit(row["sourceUrl"]).scheme != "https":
            raise ValueError(f"Unverified source URL for {row['id']}")
        hashes.add(row["sha256"])
        yield {
            "id": row["id"], "title": row["title"], "author": row["author"],
            "sha256": row["sha256"], "url": asset(row["file"], row["sha256"]),
            "rights": row["license"], "sources": [row["sourceUrl"]],
            "method": "Acquired recording", "status": "Awaiting owner listening review",
            "kind": "Acquired music reference", "category": "Music", "slot": None,
            "referenceGroup": row["benchmarkGroup"], "lufs": None, "peak": None,
            "range": None, "correlation": None, "duration": None,
        }


def build():
    (OUT/"audio").mkdir(parents=True, exist_ok=True)
    entries = [*depth_clips(), *archive_clips(), *active_assets()]
    entries.extend(list(acquisition_profiles(entries)))
    entries.extend(list(staged_music(entries)))
    if len({entry["id"] for entry in entries}) != len(entries):
        raise ValueError("Duplicate listening edition ID")
    manifest = {"schema":1, "groups":GROUPS, "entries":entries}
    for filename in ["index.html","lab.css","lab.js"]:
        shutil.copyfile(HERE / filename, OUT / filename)
    with tempfile.NamedTemporaryFile(dir=OUT, mode="w", encoding="utf-8", delete=False) as stream:
        json.dump(manifest, stream, ensure_ascii=False, indent=2)
    os.replace(stream.name, OUT/"manifest.json")
    print(f"Listening lab: {len(entries)} playable editions, {sum(v['slot'] is not None for v in entries)} catalog candidates; {sum(GROUPS.values())} target items.",flush=True)


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command",choices=("build","serve"))
    parser.add_argument("--port",type=int,default=8782)
    args=parser.parse_args()
    build()
    if args.command=="serve":
        handler=partial(SimpleHTTPRequestHandler,directory=OUT)
        with ThreadingHTTPServer(("127.0.0.1",args.port),handler) as server:
            print(f"http://127.0.0.1:{server.server_port}/",flush=True)
            server.serve_forever()
