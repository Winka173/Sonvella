# /// script
# requires-python = ">=3.14,<3.15"
# dependencies = ["numpy==2.4.4","scipy==1.17.1","soundfile==0.13.1"]
# ///
"""Generate an incremental listening queue and screen for near duplicates."""
import argparse
import json
from itertools import combinations
from pathlib import Path

import numpy as np
from scipy import signal
import soundfile as sf

from validate import ROOT, check_digest


def fingerprint(data, rate):
    """Time/frequency pattern, insensitive to constant gain; one bin per three semitones."""
    mono = data.mean(axis=1)
    _, _, z = signal.stft(mono, rate, nperseg=1024, noverlap=512, boundary=None, padded=False)
    hz = np.fft.rfftfreq(1024, 1 / rate)
    indices = np.clip(np.floor(4 * np.log2(np.maximum(hz, 62.5) / 62.5)).astype(int), 0, 31)
    bands = np.zeros((32, z.shape[1]))
    np.add.at(bands, indices, np.abs(z) ** 2)
    binned = np.stack([chunk.mean(axis=1) for chunk in np.array_split(bands, 64, axis=1)], axis=1)
    logs = np.log(np.maximum(binned, binned.max() * 1e-8))
    # Weight changes in the score as well as its long-run spectral envelope.
    return (logs - .70 * np.mean(logs, axis=1, keepdims=True) - .30 * logs.mean()).astype("float32")


def similarity(a, b):
    best = 0.
    # Exclude wraparound in frequency; allow circular offsets in the loop edition.
    for offset in (-1, 0, 1):
        x = a[1:31]
        y = b[1 + offset:31 + offset]
        den = max(1e-8, float(np.linalg.norm(x) * np.linalg.norm(y)))
        for position in range(x.shape[1]):
            best = max(best, float(np.sum(x * np.roll(y, position, axis=1))) / den)
    return min(1., best)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, default=ROOT / "build/qa/audio-review.json")
    args = parser.parse_args()
    rows = json.loads((ROOT / "assets/registry/audio.json").read_text(encoding="utf8"))["assets"]
    cache = ROOT / "build/qa/fingerprints-v1"
    cache.mkdir(parents=True, exist_ok=True)
    prints = {}
    for r in rows:
        path = check_digest(ROOT, r["file"], r["sha256"])
        cached = cache / f"{r['sha256']}.npy"
        if not cached.exists():
            pcm, rate = sf.read(path, always_2d=True, dtype="float32")
            np.save(cached, fingerprint(pcm, rate), allow_pickle=False)
        prints[r["id"]] = np.load(cached, allow_pickle=False)
    pairs = []
    for (a, x), (b, y) in combinations(prints.items(), 2):
        score = similarity(x, y)
        pairs.append({"assets": [a, b], "similarity": round(score, 5), "flag": score >= .985})
    def approved(r):
        return (r["qualityReview"] == r["licenseReview"] == "approved"
                and r["commercialUse"] == r["redistribution"] == "verified" and not r["placeholder"])
    report = {
        "audioTarget": 600, "registered": len(rows), "processed": sum("analysis" in r for r in rows),
        "rejected": sum("rejected" in (r["qualityReview"], r["licenseReview"]) for r in rows),
        "licensed": sum(r["licenseReview"] == "approved" for r in rows),
        "releaseReady": sum(approved(r) for r in rows), "pairs": pairs,
        "listeningQueue": [{"id": r["id"], "sha256": r["sha256"], "title": r["title"],
                            "qualityReview": r["qualityReview"], "licenseReview": r["licenseReview"]}
                           for r in rows if not approved(r)],
    }
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(report, indent=2) + "\n", encoding="utf8")
    print(f"{len(rows)} candidates, {len(report['listeningQueue'])} requiring review, "
          f"{sum(p['flag'] for p in pairs)} similarity flags, {report['releaseReady']} ready")


if __name__ == "__main__":
    main()
