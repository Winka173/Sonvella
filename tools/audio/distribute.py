"""Turn the local source archive into store distribution FLACs and registry rows.

Run with Python 3.11+ (numpy, scipy, soundfile, pyloudnorm, imageio-ffmpeg):

    python -X utf8 tools/audio/distribute.py [--workers 8] [--only ID ...]

Every source in content/source-manifest.json is decoded, checked and either
excluded with a reason or written to content/distribution/<family>/<sub>/<id>.flac
as stereo 16-bit FLAC at 44.1 or 48 kHz. FLAC is lossless, so no source is
re-encoded to a worse codec, and SoLoud decodes it natively (dr_flac) without
the Xiph libraries this app leaves out. Results go to
content/distribution-manifest.json, which plan_release.py turns into registry
rows and the pack plan. Audio files stay out of Git.
"""
import argparse
from concurrent.futures import ProcessPoolExecutor, as_completed
from datetime import date, datetime
import hashlib
import json
import math
from pathlib import Path
import re
import subprocess
import sys

import numpy as np
import pyloudnorm
import soundfile as sf
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "content/source-manifest.json"
RESULT = ROOT / "content/distribution-manifest.json"
REGISTRY = ROOT / "assets/registry/audio.json"
TOOL_VERSION = 1

# Integrated loudness targets (LUFS) per family for beds; events and music differ.
# V2 asks for conservative -28 to -32 LUFS beds; music sits a little higher.
TARGET = {"natural": -30.0, "cozy": -30.0, "immersive": -28.0, "noise-frequency": -30.0,
          "asmr": -30.0, "music": -24.0}
EVENT_TARGET = -26.0
TRUE_PEAK_CEILING = -1.5   # dBTP; the validator rejects anything above -1
MAX_GAIN_DB = 20.0
EVENT_ROLES = {"short scene event", "short sensory event"}
SUBCATEGORY = {
    "Recorded rain": "rain", "Recorded rain on a roof and gutter": "rain", "Fireplace": "fireplace",
    "Wood-burning fireplace": "fireplace", "Ambient": "ambient", "Cinematic": "cinematic-ambient",
    "Lo-fi": "lo-fi", "Medieval": "medieval-celtic", "Piano": "soft-piano",
    "Solo classical piano": "soft-piano", "Dark cavern": "dark-fantasy", "Apartment tone": "home",
    "Clock and house tone": "home", "Canvas shelter storm": "home", "Ventilation": "machines-fans",
    "Captain log atmosphere": "science-fiction", "Containment room atmosphere": "science-fiction",
    "Control room": "science-fiction", "Dark science-fiction atmosphere": "science-fiction",
    "Unsettling sci-fi atmosphere": "science-fiction", "Cyberpunk city": "cyberpunk",
    "Dungeon": "dark-fantasy", "Enchanted forest ambience candidate": "high-fantasy",
    "Steampunk boiler": "science-fiction", "Swamp ambience": "dark-fantasy",
    "Evening birds": "birds-animals", "Forest brook": "ocean-water", "Ocean surf": "ocean-water",
    "Recorded wind": "wind-weather", "Thunderstorm": "thunder-storm",
}


def subcategory(entry):
    value = SUBCATEGORY.get(entry["subcategory"], entry["subcategory"])
    if not re.fullmatch(r"[a-z][a-z-]{1,40}", value):
        raise ValueError(f"Unmapped subcategory {entry['subcategory']!r}")
    return value


def digest(path):
    with open(path, "rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def db(value):
    return round(float(20 * math.log10(max(float(value), 1e-12))), 4)


def ffmpeg_decode(path):
    import imageio_ffmpeg
    command = [imageio_ffmpeg.get_ffmpeg_exe(), "-nostdin", "-v", "error", "-i", str(path),
               "-ac", "2", "-ar", "48000", "-f", "f32le", "-acodec", "pcm_f32le", "-"]
    data = subprocess.run(command, capture_output=True, check=True).stdout
    return np.frombuffer(data, dtype="<f4").reshape(-1, 2).copy(), 48000, "ffmpeg"


def decode(path):
    try:
        x, rate = sf.read(str(path), dtype="float32", always_2d=True)
        decoder = "libsndfile"
    except Exception:  # noqa: BLE001 - any libsndfile failure falls back to ffmpeg
        x, rate, decoder = ffmpeg_decode(path)
    return x, rate, decoder


def to_stereo(x):
    if x.shape[1] == 1:
        return np.repeat(x, 2, axis=1), "duplicated the mono channel to both sides"
    if x.shape[1] > 2:
        return x[:, :2].copy(), f"kept the first two of {x.shape[1]} channels"
    return x, None


def resample(x, rate):
    if rate in (44100, 48000):
        return x, rate, None
    target = 48000 if rate in (16000, 24000, 32000, 96000, 192000) or rate > 48000 else 44100
    g = math.gcd(rate, target)
    y = signal.resample_poly(x, target // g, rate // g, axis=0).astype("float32")
    return y, target, f"resampled {rate} Hz to {target} Hz (polyphase)"


def block_rms(x, rate, seconds=.05):
    size = max(1, int(rate * seconds))
    count = len(x) // size
    if count == 0:
        return np.sqrt(np.mean(x.astype("float64") ** 2, axis=0, keepdims=True)).max(axis=1)
    blocks = x[:count * size].reshape(count, size, x.shape[1]).astype("float64")
    return np.sqrt(np.mean(blocks ** 2, axis=1)).max(axis=1)


def clipped_fraction(x):
    """Share of samples inside runs of three or more at full scale."""
    flagged = 0
    for channel in x.T:
        hot = np.abs(channel) >= .99
        if not hot.any():
            continue
        padded = np.concatenate(([0], hot.astype("int8"), [0]))
        edges = np.flatnonzero(np.diff(padded))
        runs = edges[1::2] - edges[::2]
        flagged += int(runs[runs >= 3].sum())
    return flagged / x.size


def true_peak(x, rate):
    """4x oversampled peak in chunks so long files stay small in memory."""
    peak = 0.0
    chunk = rate * 10
    pad = 64
    for start in range(0, len(x), chunk):
        piece = x[max(0, start - pad):start + chunk + pad]
        up = signal.resample_poly(piece, 4, 1, axis=0)
        peak = max(peak, float(np.abs(up).max()))
    return peak


def loudness(x, rate):
    duration = len(x) / rate
    block = .4 if duration >= .8 else max(duration * .9, .01)
    meter = pyloudnorm.Meter(rate, block_size=block)
    value = meter.integrated_loudness(x.astype("float64"))
    if not math.isfinite(value):
        value = db(np.sqrt(np.mean(x.astype("float64") ** 2))) - .691
    return float(value)


def wrap_limit(x):
    slopes = np.abs(np.diff(x[::1], axis=0))
    step = max(1, len(slopes) // 2_000_000)
    return max(.002, float(np.quantile(slopes[::step], .9999)) * 1.15)


def seam(x):
    return float(np.abs(x[0].astype("float64") - x[-1].astype("float64")).max())


def make_loop(x, rate):
    """Equal-power overlap of the tail into the head; length shrinks by the overlap."""
    frames = len(x)
    overlap = int(min(max(.1 * frames / rate, .25), 3.0) * rate)
    overlap = min(overlap, frames // 3)
    # The join lands between x[N-L-1] and x[N-L]: pick the quietest step near it.
    window = min(2000, overlap // 2)
    steps = np.abs(np.diff(x[frames - overlap - window:frames - overlap + 1], axis=0)).max(axis=1)
    overlap += window - int(np.argmin(steps))
    t =(np.arange(overlap, dtype="float64") + .5) / overlap
    fade_in = np.sin(t * np.pi / 2)[:, None]
    fade_out = np.cos(t * np.pi / 2)[:, None]
    head = x[frames - overlap:].astype("float64") * fade_out + x[:overlap].astype("float64") * fade_in
    y = np.concatenate([head.astype("float32"), x[overlap:frames - overlap]])
    return y, overlap / rate


def edge_fades(x, rate, attack, release):
    y = x.copy()
    a = max(1, int(rate * attack))
    r = max(1, int(rate * release))
    y[:a] *= np.linspace(0, 1, a, dtype="float32")[:, None]
    y[-r:] *= np.linspace(1, 0, r, dtype="float32")[:, None]
    return y


def quantize(x, seed):
    rng = np.random.default_rng(seed)
    lsb = 1 / 32768
    noise = (rng.random(x.shape, dtype="float32") - rng.random(x.shape, dtype="float32")) * lsb
    return np.clip(np.round((x + noise) * 32767), -32768, 32767).astype("int16")


def analyse(path):
    data, rate = sf.read(str(path), dtype="float32", always_2d=True)
    info = sf.info(str(path))
    frames = len(data)
    x64mean = data.mean(axis=0, dtype="float64")
    mono = data.mean(axis=1)
    stereo_rms = float(np.sqrt(np.mean(data.astype("float64") ** 2)))
    mono_rms = float(np.sqrt(np.mean(mono.astype("float64") ** 2)))
    window = mono[: rate * 120]
    freq, power = signal.welch(window, rate, nperseg=min(4096, len(window)))
    centroid = float(np.sum(freq * power) / max(np.sum(power), 1e-20))
    sub = data[:: max(1, frames // 2_000_000)]
    corr = float(np.corrcoef(sub.T)[0, 1]) if np.std(sub[:, 0]) > 0 and np.std(sub[:, 1]) > 0 else 1.0
    rms = block_rms(data, rate, .5)
    return {
        "duration": round(frames / rate, 6), "frames": frames, "sampleRate": rate, "channels": 2,
        "bitsPerSample": 16 if info.subtype == "PCM_16" else None,
        "integratedLUFS": round(loudness(data, rate), 2),
        "truePeakDBTP": db(true_peak(data, rate)), "samplePeakDBFS": db(np.abs(data).max()),
        "rmsDBFS": db(stereo_rms), "quietestHalfSecondRmsDBFS": db(rms.min()),
        "maxAbsDc": round(float(np.abs(x64mean).max()), 7),
        "monoFoldDownLossDB": db(mono_rms / max(stereo_rms, 1e-12)) if stereo_rms > 0 else 0.0,
        "stereoCorrelation": round(corr if math.isfinite(corr) else 1.0, 5),
        "spectralCentroidHz": round(centroid, 1),
        "wrapDelta": round(seam(data), 7), "wrapDeltaLimit": round(wrap_limit(data), 7),
    }


def process(entry, starter_hashes, aliases, force_overlap=False):
    source = ROOT / entry["sourceFile"]
    base = {"sourceId": entry["id"], "sourceFile": entry["sourceFile"], "family": entry["family"]}
    if entry["sourceFile"] in aliases:
        return {**base, "excluded": f"exact byte duplicate of {aliases[entry['sourceFile']]}"}
    if entry.get("sameDecodedAudioAs"):
        return {**base, "excluded": f"same decoded audio as {entry['sameDecodedAudioAs']}"}
    if entry["sha256"] in starter_hashes:
        return {**base, "excluded": f"original of bundled starter audio {starter_hashes[entry['sha256']]}"}
    if entry["sourceFile"].startswith("content/quarantine/"):
        return {**base, "excluded": "quarantined source"}
    if not source.is_file() or digest(source) != entry["sha256"]:
        return {**base, "excluded": "source file missing or its SHA-256 differs from the manifest"}
    try:
        x, rate, decoder = decode(source)
    except Exception as error:  # noqa: BLE001
        return {**base, "excluded": f"undecodable ({type(error).__name__})"}
    if len(x) < 64 or not np.isfinite(x).all():
        return {**base, "excluded": "undecodable (no finite samples)"}
    steps = [f"Decoded {Path(entry['sourceFile']).suffix.lstrip('.').upper()} with {decoder}."]
    x, note = to_stereo(x)
    if note:
        steps.append(note[0].upper() + note[1:] + ".")
    x, rate, note = resample(x, rate)
    if note:
        steps.append(note[0].upper() + note[1:] + ".")
    rms = block_rms(x, rate)
    silent = float(np.mean(rms < 1e-3))
    if silent > .99 or float(np.abs(x).max()) < 1e-4:
        return {**base, "excluded": f"more than 99% silence ({silent:.1%} of 50 ms blocks below -60 dBFS)"}
    clipped = clipped_fraction(x)
    if clipped > .001:
        return {**base, "excluded": f"clipping beyond repair ({clipped:.2%} of samples in flat full-scale runs)"}
    if clipped > 0:
        steps.append(f"Left {clipped:.4%} of samples in short full-scale runs unchanged (below the 0.1% repair bound).")
    offsets = x.mean(axis=0, dtype="float64").astype("float32")
    x = x - offsets
    steps.append("Removed per-channel DC.")
    family = entry["family"]
    duration = len(x) / rate
    if entry.get("reviewRole") in EVENT_ROLES or duration < 3:
        role = "event"
    elif family == "music":
        role = "track"
    else:
        role = "loop"
    loop_method = "whole file"
    limit = wrap_limit(x)
    if role == "loop":
        if seam(x) <= limit and not force_overlap:
            loop_method = "publisher edit already wraps within the slope limit; kept whole"
        else:
            x, overlap = make_loop(x, rate)
            loop_method = f"equal-power overlap of the last {overlap:.2f} s into the start"
            steps.append(f"Wrapped a seamless loop with {overlap:.2f} s of equal-power overlap.")
    elif seam(x) > limit:
        attack, release = (.002, .02) if role == "event" else (.005, .25)
        x = edge_fades(x, rate, attack, release)
        loop_method = f"whole file with {attack * 1000:.0f} ms fade-in and {release * 1000:.0f} ms fade-out"
        steps.append(f"Added a {attack * 1000:.0f} ms fade-in and {release * 1000:.0f} ms fade-out so a repeat cannot click.")
    measured = loudness(x, rate)
    target = EVENT_TARGET if role == "event" else TARGET[family]
    peak = true_peak(x, rate)
    gain_db = min(target - measured, TRUE_PEAK_CEILING - db(peak), MAX_GAIN_DB)
    x = x * np.float32(10 ** (gain_db / 20))
    reason = ("loudness target" if gain_db == target - measured else
              "true-peak ceiling" if gain_db == TRUE_PEAK_CEILING - db(peak) else "gain cap")
    steps.append(f"Applied constant {gain_db:+.2f} dB gain ({reason}; target {target:.0f} LUFS, "
                 f"ceiling {TRUE_PEAK_CEILING} dBTP).")
    seed = int(entry["sha256"][:8], 16)
    pcm = quantize(x, seed)
    steps.append(f"Encoded stereo 16-bit FLAC at {rate} Hz with TPDF dither (lossless).")
    sub = subcategory(entry)
    out = ROOT / "content/distribution" / family / sub / f"{entry['id'].lower()}.flac"
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = out.with_name(out.stem + ".tmp.flac")
    sf.write(str(tmp), pcm, rate, format="FLAC", subtype="PCM_16", compression_level=1.0)
    tmp.replace(out)
    stats = analyse(out)
    if stats["truePeakDBTP"] > -1:
        out.unlink()
        return {**base, "excluded": f"true peak {stats['truePeakDBTP']} dBTP after gain"}
    if stats["wrapDelta"] > stats["wrapDeltaLimit"]:
        out.unlink()
        if role == "loop" and not force_overlap:
            # A near-limit publisher join can tip over after gain and dither: wrap it instead.
            return process(entry, starter_hashes, aliases, force_overlap=True)
        return {**base, "excluded": f"loop seam {stats['wrapDelta']} above limit {stats['wrapDeltaLimit']}"}
    return {**base, "subcategory": sub, "role": role, "file": out.relative_to(ROOT).as_posix(),
            "sha256": digest(out), "bytes": out.stat().st_size, "analysis": stats,
            "modifications": steps, "loopMethod": loop_method, "sourceDecoder": decoder,
            "sourceLUFS": round(measured, 2)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--workers", type=int, default=8)
    parser.add_argument("--only", nargs="*")
    args = parser.parse_args()
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    aliases = {row["sourceFile"]: row["sameBytesAs"] for row in manifest["exactByteAliases"]}
    starters = {row["originalSha256"]: row["id"]
                for row in json.loads(REGISTRY.read_text(encoding="utf-8"))["assets"]}
    previous = json.loads(RESULT.read_text(encoding="utf-8")) if RESULT.exists() else {"files": []}
    done = {row["sourceId"]: row for row in previous["files"]}
    entries = [e for e in manifest["files"] if not args.only or e["id"] in args.only]
    # Largest first so the long noise beds do not finish last on one core.
    entries.sort(key=lambda e: -e["bytes"])
    results = dict(done)
    failures = 0
    with ProcessPoolExecutor(args.workers) as pool:
        jobs = {pool.submit(process, e, starters, aliases): e for e in entries}
        for count, job in enumerate(as_completed(jobs), 1):
            entry = jobs[job]
            try:
                results[entry["id"]] = job.result()
            except Exception as error:  # noqa: BLE001
                failures += 1
                print(f"ERROR {entry['id']}: {error}", file=sys.stderr)
            if count % 100 == 0:
                print(f"{count}/{len(entries)}", flush=True)
    rows = sorted(results.values(), key=lambda row: row["sourceId"])
    body = {"schema": 1, "tool": "tools/audio/distribute.py", "toolVersion": TOOL_VERSION,
            "generated": date.today().isoformat(), "files": rows}
    tmp = RESULT.with_suffix(".tmp")
    tmp.write_text(json.dumps(body, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    tmp.replace(RESULT)
    shipped = [r for r in rows if "excluded" not in r]
    print(f"{len(shipped)} distributed, {len(rows) - len(shipped)} excluded, {failures} errors; "
          f"{sum(r['bytes'] for r in shipped) / 1e9:.2f} GB")


if __name__ == "__main__":
    main()
