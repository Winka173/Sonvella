# /// script
# requires-python = ">=3.14,<3.15"
# dependencies = ["numpy==2.4.4","scipy==1.17.1","soundfile==0.13.1","mido==1.3.3","imageio-ffmpeg==0.6.0"]
# ///
"""Run with uv run tools/audio/produce.py. Render originals and write evidence."""
import argparse
from datetime import date
import json
from pathlib import Path
import re
import subprocess

import imageio_ffmpeg
import numpy as np
import soundfile as sf
from scipy import signal

from score import TRACKS, compose, read_midi, write_midi
from synthesis import RATE, air, music, rain
from publish import digest, production_lock, stage


ROOT = Path(__file__).resolve().parents[2]
RECIPE = Path(__file__).resolve().parent
SPECS = {
    "rain_glass": ("Dome rain", "Nature", "Rain on glass", 19632, -30, .23),
    "mountain_air": ("Mountain air", "Nature", "Mountain wind", 30115, -33, .19),
    "sidereal_hours": ("Sidereal Hours", "Music", "Ambient", 20410, -23, .48),
}
REGISTRY = ROOT / "assets/registry/audio.json"
EVIDENCE = "assets/registry/evidence/original-audio.md"


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    data = json.dumps(value, indent=2, ensure_ascii=False, allow_nan=False) + "\n"
    tmp = path.with_suffix(".tmp")
    tmp.write_text(data, encoding="utf-8")
    tmp.replace(path)


def write_audio(path, data, subtype):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.stem + ".tmp" + path.suffix)
    sf.write(tmp, data, RATE, subtype=subtype)
    tmp.replace(path)


def loudness(path):
    cmd = [imageio_ffmpeg.get_ffmpeg_exe(), "-nostdin", "-hide_banner", "-i", str(path),
           "-af", "loudnorm=print_format=json", "-f", "null", "-"]
    result = subprocess.run(cmd, capture_output=True, check=True, text=True)
    body = json.loads(re.findall(r'\{[^{}]*"input_i"[^{}]*\}', result.stderr)[-1])
    return {key: float(body[key]) for key in ("input_i", "input_tp", "input_lra")}


def db(amplitude):
    return round(float(20 * np.log10(max(amplitude, 1e-12))), 4)


def inspect(path, expected_rate=RATE, musical_rests=False):
    x, rate = sf.read(path, dtype="float32", always_2d=True)
    frames, channels = x.shape
    if channels != 2 or rate != expected_rate or frames < rate or not np.isfinite(x).all():
        raise ValueError(f"Invalid audio format in {path.name}")
    peak = float(np.abs(x).max())
    offsets = x.mean(axis=0, dtype="float64")
    seam = float(np.abs(x[0] - x[-1]).max())
    slopes = np.abs(np.diff(x, axis=0))
    slope_limit = max(.002, float(np.quantile(slopes[::8], .9999)) * 1.15)
    measurement = loudness(path)
    block_count = frames // (rate // 2)
    blocks = x[:block_count * (rate // 2)].reshape(block_count, rate // 2, 2)
    rms = np.sqrt(np.mean(blocks ** 2, axis=(1, 2), dtype="float64"))
    corr = float(np.corrcoef(x[::4].T)[0, 1])
    mono = x.mean(axis=1)
    mono_loss = db(np.sqrt(np.mean(mono ** 2)) / np.sqrt(np.mean(x ** 2)))
    freq, power = signal.welch(mono, rate, nperseg=4096, noverlap=2048)
    centroid = float(np.sum(freq * power) / np.sum(power))
    if peak >= .99 or measurement["input_tp"] > -1 or np.max(np.abs(offsets)) > .0002:
        raise ValueError(f"Clipping, peak or DC check failed for {path.name}")
    silence = rms.max() < .0001 or (not musical_rests and rms.min() < .0001)
    if seam > slope_limit or silence or corr < -.25 or mono_loss < -5:
        raise ValueError(f"Loop, silence or stereo check failed for {path.name}: {seam, slope_limit, rms.min(), corr, mono_loss}")
    return {
        "duration": frames / rate, "frames": frames, "sampleRate": rate, "channels": channels,
        "integratedLUFS": measurement["input_i"], "truePeakDBTP": measurement["input_tp"],
        "samplePeakDBFS": db(peak), "loudnessRangeLU": measurement["input_lra"],
        "rmsDBFS": db(np.sqrt(np.mean(x ** 2))), "quietestHalfSecondRmsDBFS": db(rms.min()),
        "maxAbsDc": round(float(np.max(np.abs(offsets))), 7), "monoFoldDownLossDB": mono_loss,
        "stereoCorrelation": round(corr, 5), "spectralCentroidHz": round(centroid, 1),
        "wrapDelta": round(seam, 7), "wrapDeltaLimit": round(slope_limit, 7),
    }


def render(asset_id, save_stems, stamp, dest):
    title, category, subcategory, seed, target_lufs, peak_budget = SPECS[asset_id]
    source = dest / f"content/production_masters/{asset_id}.flac"
    wav = dest / f"assets/audio/{asset_id}.wav"
    midi = None
    if asset_id == "sidereal_hours":
        midi = dest / "content/midi/sidereal_hours.mid"
        midi.parent.mkdir(parents=True, exist_ok=True)
        write_midi(midi, compose(seed))

        def stem(part, data):
            if save_stems:
                name = TRACKS[part].lower().replace(" ", "_")
                write_audio(dest / f"content/production_stems/sidereal_hours/{name}.flac", data, "PCM_24")

        x = music(read_midi(midi), seed, stem)
    else:
        x = (rain if asset_id == "rain_glass" else air)(seed)
    x -= x.mean(axis=0, dtype="float64").astype("float32")
    # Leave source headroom and retain a lossless 24-bit production master.
    x *= .80 / float(np.max(np.abs(x)))
    write_audio(source, x, "PCM_24")
    before = loudness(source)
    gain = min(10 ** ((target_lufs - before["input_i"]) / 20),
               peak_budget / 10 ** (before["input_tp"] / 20))
    write_audio(wav, x * gain, "PCM_16")
    stats = inspect(wav)
    return {
        "id": asset_id, "title": title, "kind": "audio", "category": category, "subcategory": subcategory,
        "sourceType": "Original score and original synthesis" if midi else "Original environmental synthesis",
        "sourceUrl": None, "author": "Sonvella project", "license": "LicenseRef-Sonvella-Original",
        "licenseEvidence": EVIDENCE, "commercialUse": "pending", "redistribution": "pending",
        "attributionRequired": False, "attribution": None, "acquired": stamp, "verified": None,
        "originalFile": source.relative_to(dest).as_posix(), "originalSha256": digest(source),
        "file": wav.relative_to(dest).as_posix(), "sha256": digest(wav),
        "modifications": ["Original stereo synthesis", "Remove channel DC and retain PCM24 FLAC",
                          "Category loudness target with true-peak budget", "PCM16 WAV loop edition"],
        "model": None, "version": None, "prompt": None, "seed": seed,
        "recipe": {p.name: digest(p) for p in [RECIPE / "produce.py", RECIPE / "score.py", RECIPE / "synthesis.py"]},
        "midiFile": midi.relative_to(dest).as_posix() if midi else None,
        "midiSha256": digest(midi) if midi else None,
        "codec": "pcm_s16le", "channelLayout": "stereo", "analysis": stats,
        "loop": {"startFrame": 0, "endFrameExclusive": stats["frames"],
                 "method": "circular score and room tails" if midi else "equal-power circular overlap"},
        "qualityReview": "pending", "licenseReview": "pending", "reviewer": "Automated DSP checks only",
        "restrictions": ["Publisher rights review and subjective listening sign-off pending"],
        "placeholder": False,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["render", "inspect"])
    parser.add_argument("ids", nargs="*", help="Asset IDs, default all")
    args = parser.parse_args()
    if args.command == "render":
        parser.error("Sonvella currently uses existing recordings only. Use import_recording.py.")
    registered = json.loads(REGISTRY.read_text(encoding="utf8"))["assets"]
    by_id = {entry["id"]: entry for entry in registered}
    ids = args.ids or list(by_id)
    invalid = set(ids).difference(by_id)
    if invalid:
        parser.error(f"Unknown asset IDs: {', '.join(sorted(invalid))}")
    for asset_id in ids:
        entry = by_id[asset_id]
        analysis = inspect(
            ROOT / entry["file"],
            expected_rate=entry["analysis"]["sampleRate"],
            musical_rests=entry.get("productionProfile") == "whole-performance",
        )
        print(asset_id, json.dumps(analysis, indent=2))


def render_batch(ids, args, cache):
    existing = json.loads(REGISTRY.read_text(encoding="utf8"))["assets"] if REGISTRY.exists() else []
    by_id = {entry["id"]: entry for entry in existing}
    for asset_id in ids:
        if asset_id in by_id and not args.force:
            row = by_id[asset_id]
            for path_key, hash_key in (("file", "sha256"), ("originalFile", "originalSha256")):
                if digest(ROOT / row[path_key]) != row[hash_key]:
                    raise ValueError(f"{asset_id}: retained {path_key} differs; inspect before using --force")
            print(f"{asset_id}: retained existing render")
        else:
            with stage(ROOT, cache) as dest:
                by_id[asset_id] = render(asset_id, args.stems, args.date, dest)
                write_json(dest / REGISTRY.relative_to(ROOT), {"schemaVersion": 1, "assets": list(by_id.values())})
            print(f"{asset_id}: rendered and measured", flush=True)


if __name__ == "__main__":
    main()
