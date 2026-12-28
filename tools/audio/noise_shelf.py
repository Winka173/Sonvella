"""Cut the noise shelf's three bundled loops from approved recordings.

White, pink and brown noise play from the first second without a download, so
a 40 s loop of each ships in the app. The input is the exact approved FLAC of
the store library (checked by hash); nothing is synthesised. A 1 s equal-power
overlap closes the loop. FLAC rather than WAV: the three take about 8 MB
instead of 21, and SoLoud decodes them with dr_flac like the store packs.

    python tools/audio/noise_shelf.py --source <folder holding content/distribution>

Writes assets/audio/noise_*.flac (git-ignored, like all audio) and their rows
in assets/registry/audio.json. Run validate.py --credits afterwards.
"""
import argparse
import copy
import json
from pathlib import Path

import numpy as np
import soundfile as sf

from distribute import analyse, digest

ROOT = Path(__file__).resolve().parents[2]
REGISTRY = ROOT / "assets/registry/audio.json"
START, SECONDS, OVERLAP = 20.0, 40.0, 1.0
NOISES = (
    ("noise_white", "sfxjar-white-noise", "White noise (built in)"),
    ("noise_pink", "sfxjar-pink-noise", "Pink noise (built in)"),
    ("noise_brown", "sfxjar-brown-noise-smooth", "Smooth brown noise (built in)"),
)


def cut(source):
    data, rate = sf.read(str(source), dtype="float64", always_2d=True)
    a, n, o = int(START * rate), int(SECONDS * rate), int(OVERLAP * rate)
    if len(data) < a + n + o:
        raise ValueError(f"{source.name} is too short")
    loop = data[a:a + n].copy()
    t = (np.arange(o) + .5) / o
    # The tail that follows the loop fades out under the loop's own start.
    loop[:o] = loop[:o] * np.sin(t * np.pi / 2)[:, None] + data[a + n:a + n + o] * np.cos(t * np.pi / 2)[:, None]
    return np.clip(np.round(loop * 32768), -32768, 32767).astype("int16"), rate


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT)
    args = parser.parse_args()
    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    rows = {row["id"]: row for row in registry["assets"]}
    for name, source_id, title in NOISES:
        master = rows[source_id]
        source = args.source / master["file"]
        if digest(source) != master["sha256"]:
            raise SystemExit(f"{source_id}: not the approved recording")
        pcm, rate = cut(source)
        rel = f"assets/audio/{name}.flac"
        path = ROOT / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        sf.write(str(path), pcm, rate, format="FLAC", subtype="PCM_16", compression_level=1.0)
        stats = analyse(path)
        row = copy.deepcopy(master)
        row.pop("entitlement", None)
        row.pop("sourceManifestId", None)
        row.update(
            id=name, title=title, file=rel, sha256=digest(path), bytes=path.stat().st_size, analysis=stats,
            modifications=[*master["modifications"],
                           f"Cut {SECONDS:g} s from {START:g} s of {master['file']} and closed the loop with "
                           f"{OVERLAP:g} s of equal-power overlap (tools/audio/noise_shelf.py)."],
            loop={"startFrame": 0, "endFrameExclusive": stats["frames"],
                  "method": "equal-power overlap with the recorded tail"},
            listeningReview="excerpt of an approved recording; excerpt not auditioned by a person",
        )
        rows[name] = row
        print(name, f"{row['bytes'] / 1e6:.2f} MB", "LUFS", stats["integratedLUFS"], "wrap", stats["wrapDelta"],
              "limit", stats["wrapDeltaLimit"])
    order = [row["id"] for row in registry["assets"]]
    registry["assets"] = [rows[i] for i in [*order, *(n for n, _, _ in NOISES if n not in order)]]
    REGISTRY.write_text(json.dumps(registry, indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
