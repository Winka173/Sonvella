"""The collections for Windows: their catalog, and a check of the files on R2.

The Microsoft Store has no pack service, so the Windows app downloads the same
recordings as plain files (lib/content/windows_packs.dart). The files and the
manifest that lists them (`{recordings: {id: {file, bytes, sha256, format}},
packs: {pack: [ids]}}`) were made once; a recording is an MP3 where the
difference stays under the masking threshold and the original FLAC otherwise.
MP3 because SoLoud plays it without the Xiph libraries this app leaves out,
and drops the encoder's delay and padding, so loops keep their exact length.

    python -X utf8 tools/audio/windows_packs.py catalog --plan <store plan> --manifest <manifest.json>
    python -X utf8 tools/audio/windows_packs.py verify [--full]

catalog  writes windows/content/catalog.json (in git) from the catalog of the
         Android build and the manifest.
verify   asks for every file of the catalog at the address in
         windows/content/source.txt (not in git: this repository is public)
         and compares its size, or with --full its SHA-256 (3.2 GB).
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from hashlib import file_digest
import json
from pathlib import Path
import time
import urllib.request

CONTENT = Path(__file__).resolve().parents[2] / "windows/content"
CODECS = {"mp3": ("mp3", "audio/mpeg"), "flac": ("flac", "audio/flac")}


def catalog(plan, manifest):
    data = json.loads((plan / "android/base/sonvella/catalog.json").read_text("utf8"))
    listed = json.loads(manifest.read_text("utf8"))
    recordings = listed["recordings"]
    # Only what can be downloaded is offered.
    data["assets"] = [row for row in data["assets"] if row["id"] in recordings]
    sizes = {}
    for row in data["assets"]:
        served = recordings[row["id"]]
        codec, mime = CODECS[served["format"]]
        if served["file"] != f"{served['sha256']}.{served['format']}" or row["id"] not in listed["packs"][row["pack"]]:
            raise SystemExit(f"{row['id']}: the manifest and the plan disagree")
        if codec == "flac" and served["sha256"] != row["sha256"]:
            raise SystemExit(f"{row['id']}: not the recording of the plan")
        row |= {"codec": codec, "mime": mime, "bytes": served["bytes"], "sha256": served["sha256"]}
        sizes[row["pack"]] = sizes.get(row["pack"], 0) + row["bytes"]
    data["packs"] = [pack for pack in data["packs"] if pack["id"] in sizes]
    for pack in data["packs"]:
        pack["windows"] = pack["id"]
        pack["bytes"] = sizes[pack["id"]]
        for other in ("android", "apple", "mode"):
            pack.pop(other, None)
    CONTENT.mkdir(parents=True, exist_ok=True)
    text = json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n"
    (CONTENT / "catalog.json").write_text(text, "utf8", newline="\n")
    print(len(data["packs"]), "collections,", len(data["assets"]), "recordings,", sum(sizes.values()), "bytes")


def verify(full):
    base = (CONTENT / "source.txt").read_text("utf8").strip()
    rows = json.loads((CONTENT / "catalog.json").read_text("utf8"))["assets"]

    def check(row):
        name = f"{row['sha256']}.{row['codec']}"
        why = ""
        for _ in range(3):
            try:
                request = urllib.request.Request(base + name, method="GET" if full else "HEAD",
                                                 headers={"User-Agent": "Sonvella"})
                with urllib.request.urlopen(request, timeout=120) as response:
                    if int(response.headers["Content-Length"]) != row["bytes"]:
                        why = "wrong size"
                    elif full and file_digest(response, "sha256").hexdigest() != row["sha256"]:
                        why = "wrong content"
                    else:
                        return True
            except OSError as error:
                why = type(error).__name__
            time.sleep(2)
        print(row["id"], why)
        return False

    with ThreadPoolExecutor(8) as pool:
        good = sum(pool.map(check, rows))
    print(good, "of", len(rows), "files match")
    if good != len(rows):
        raise SystemExit(1)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("step", choices=("catalog", "verify"))
    parser.add_argument("--plan", type=Path)
    parser.add_argument("--manifest", type=Path)
    parser.add_argument("--full", action="store_true")
    args = parser.parse_args()
    if args.step == "verify":
        verify(args.full)
    elif args.plan and args.manifest:
        catalog(args.plan, args.manifest)
    else:
        parser.error("catalog needs --plan and --manifest")


if __name__ == "__main__":
    main()
