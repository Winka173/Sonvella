# /// script
# requires-python = ">=3.14,<3.15"
# dependencies = ["numpy==2.4.4","scipy==1.17.1","soundfile==0.13.1","mido==1.3.3","imageio-ffmpeg==0.6.0"]
# ///
"""Measure rain realism and render level-matched, local evaluation clips."""
import json
import math
from pathlib import Path
import shutil

import numpy as np
import soundfile as sf
from scipy import signal

from produce import ROOT, RATE, loudness

OUTPUT = ROOT / "build/qa/rain-comparison"
REFERENCES = ROOT / "build/qa/field-reference"
DURATION = 20
TARGET = -27


def segment(path: Path, start: int) -> np.ndarray:
    with sf.SoundFile(path) as source:
        source.seek(source.samplerate * start)
        frames = source.read(DURATION * source.samplerate, dtype="float32", always_2d=True)
        rate = source.samplerate
    if frames.shape != (DURATION * rate, 2):
        raise ValueError(f"Need {DURATION} seconds of stereo source: {path}")
    divisor = math.gcd(RATE, rate)
    return signal.resample_poly(frames, RATE // divisor, rate // divisor)


def distribution(data: np.ndarray) -> dict:
    frames = data.reshape(-1, RATE // 2, 2)
    rms = np.sqrt(np.mean(frames**2, axis=(1, 2), dtype="float64"))
    lower, upper = np.percentile(rms, [10, 90])
    f, psd = signal.welch(data, RATE, axis=0, nperseg=8192)
    energy = psd.mean(axis=1)
    return {
        "halfSecondLevelVariationDb": round(20 * np.log10(upper / lower), 2),
        "bandSharePercent": {
            f"{lower}-{upper}Hz": round(float(100 * energy[(f >= lower) & (f < upper)].sum() / energy.sum()), 2)
            for lower, upper in [(0, 125), (125, 500), (500, 2000), (2000, 6000), (6000, RATE // 2)]
        },
        "stereoCorrelation": round(float(np.corrcoef(data.T)[0, 1]), 2),
    }


def render(key: str, data: np.ndarray) -> dict:
    path = OUTPUT / f"{key}.wav"
    sf.write(path, data, RATE, subtype="FLOAT")
    original = loudness(path)
    gain = min(10**((TARGET - original["input_i"]) / 20), 10**((-3 - original["input_tp"]) / 20))
    data = data * gain
    fade = np.linspace(0, 1, RATE // 5)
    data[:len(fade)] *= fade[:, None]
    data[-len(fade):] *= fade[::-1, None]
    sf.write(path, data, RATE, subtype="PCM_16")
    return {"measurement": loudness(path), "priorLufs": original["input_i"], **distribution(data)}


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    rain, air, score = [
        segment(ROOT / f"content/quarantine/pre-v2/audio/{asset}.wav", 9)
        for asset in ("rain_glass", "mountain_air", "sidereal_hours")
    ]
    indoor = segment(REFERENCES / "window_aderumoro.hq.ogg", 12)
    window = segment(REFERENCES / "window_signature.hq.ogg", 8)
    trees = segment(REFERENCES / "wind_akacie.hq.ogg", 15)
    # Treat the outdoor layer as coming through the glass and keep its gusts behind the rain.
    hpf = signal.butter(2, 85, fs=RATE, btype="highpass", output="sos")
    lpf = signal.butter(2, 1300, fs=RATE, output="sos")
    distant = signal.sosfilt(lpf, signal.sosfilt(hpf, trees, axis=0), axis=0)
    distant *= .27 * np.sqrt(np.mean(indoor**2) / np.mean(distant**2))
    gains = np.array([.77, .42, .62])
    weighted = [layer * gain for layer, gain in zip((rain, air, score), gains)]
    mix = sum(weighted)
    energies = np.array([np.mean(layer**2) for layer in weighted])
    report = {
        "segmentSeconds": DURATION,
        "rate": RATE,
        "targetLufs": TARGET,
        "currentMixIsolatedLayerEnergyPercent": {
            key: round(float(value), 1)
            for key, value in zip(("rain", "wind", "score"), 100 * energies / energies.sum())
        },
        "samples": {
            key: render(key, sample) for key, sample in {
                "a-observatory-current": mix * .68,
                "b-observatory-no-score": sum(weighted[:2]) * .68,
                "c-field-recording-trial": indoor + distant,
                "reference-current-rain": rain,
                "reference-window-aderumoro": indoor,
                "reference-window-signature": window,
                "reference-wind-akacie": trees,
            }.items()
        },
    }
    (ROOT / "docs/evidence/rain-comparison.json").write_text(
        json.dumps(report, indent=2) + "\n", encoding="utf-8"
    )
    shutil.copyfile(Path(__file__).with_name("rain-comparison.html"), OUTPUT / "index.html")
    print(f"Rendered {len(report['samples'])} level-matched clips at {OUTPUT}")
    print(report["currentMixIsolatedLayerEnergyPercent"])


if __name__ == "__main__":
    main()
