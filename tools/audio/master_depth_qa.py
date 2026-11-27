# /// script
# requires-python = ">=3.14,<3.15"
# dependencies = ["numpy==2.4.4","scipy==1.17.1","soundfile==0.13.1","mido==1.3.3","imageio-ffmpeg==0.6.0"]
# ///
"""Level-match measured browser output while preserving its spectral and stereo differences."""
import json
import math

import numpy as np
from scipy.signal import correlate, resample_poly, welch
import soundfile as sf

from produce import ROOT, loudness
from publish import digest

FOLDER = ROOT / "build/qa/depth-captures"


def compare_music():
    path = FOLDER / "aria.wav"
    if not path.exists():
        return None
    capture, rate = sf.read(path, always_2d=True)
    with sf.SoundFile(ROOT / "assets/audio/goldberg_aria.wav") as master:
        source_rate = master.samplerate
        reference = master.read(source_rate * 30, always_2d=True)
    if source_rate != rate:
        common = math.gcd(source_rate, rate)
        reference = resample_poly(reference, rate // common, source_rate // common, axis=0)
    offsets = correlate(reference.mean(axis=1), capture.mean(axis=1), mode="valid", method="fft")
    start = int(np.argmax(offsets))
    reference = reference[start:start + len(capture)]
    gains = (capture * reference).sum(axis=0) / (reference**2).sum(axis=0)
    channel_match = [round(float(np.corrcoef(reference[:, i], capture[:, i])[0, 1]), 4) for i in range(2)]
    if min(channel_match) < .95:
        raise ValueError(f"Aria channel transfer differed from its delivered recording: {channel_match}")
    settings = json.loads((FOLDER / "music-capture.json").read_text(encoding="utf-8"))[0]
    return {"captureFile": path.relative_to(ROOT).as_posix(), "sampleRate": rate,
            "audioBackend": settings.get("audioBackend"),
            "durationSeconds": len(capture) / rate, "sourceOffsetSeconds": start / rate,
            "sourceChannelAgreement": channel_match,
            "playbackGainDb": [round(20 * math.log10(float(gain)), 2) for gain in gains],
            "stereo": stereo_metrics(capture, rate)}


def stereo_metrics(samples, rate):
    freq, power = welch(samples, fs=rate, axis=0, nperseg=8192)
    energy = power.mean(axis=1)
    mono = samples.mean(axis=1)
    return {
        "stereoCorrelation": round(float(np.corrcoef(samples.T)[0, 1]), 4),
        "monoFoldDownLossDb": round(10 * float(np.log10(np.mean(mono**2) / np.mean(samples**2))), 2),
        "spectralCentroidHz": round(float((freq * energy).sum() / energy.sum()), 1),
        "twoToSixKhzEnergyPercent": round(100 * float(energy[(freq >= 2000) & (freq < 6000)].sum() / energy.sum()), 2),
        "clippedSamples": int(np.count_nonzero(np.abs(samples) >= .999)),
    }


def main():
    captures = json.loads((FOLDER / "captures.json").read_text(encoding="utf-8"))
    for row in captures:
        row["raw"] = loudness(ROOT / row["file"])
    target = min(row["raw"]["input_i"] for row in captures)
    for row in captures:
        src = ROOT / row["file"]
        samples, rate = sf.read(src, dtype="float64", always_2d=True)
        if samples.shape[1] != 2:
            raise ValueError("Expected stereo browser capture")
        row["stereo"] = stereo_metrics(samples, rate)
        if row["stereo"]["clippedSamples"]:
            raise ValueError("Browser output clipped")
        samples *= 10**((target - row["raw"]["input_i"]) / 20)
        output = FOLDER / (src.stem + "-matched.wav")
        sf.write(output, samples, rate, subtype="PCM_16")
        row["matched"] = loudness(output)
        row["matchedFile"] = output.relative_to(ROOT).as_posix()
        row["matchedSha256"] = digest(output)
    if max(row["matched"]["input_i"] for row in captures) - min(row["matched"]["input_i"] for row in captures) > .15:
        raise ValueError("Capture pair is not sufficiently level-matched")
    report = {"targetLUFS": target, "captures": captures, "musicTransfer": compare_music()}
    (ROOT / "docs/evidence/depth-listening.json").write_text(
        json.dumps(report, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(report))


if __name__ == "__main__":
    main()
