"""Original sample-free instruments and stereo Rain Observatory atmospheres."""
import numpy as np
from scipy import signal

from score import BARS, BPM


RATE = 32000
TAU = 2 * np.pi
LEVEL = (0.65, 0.38, 0.66, 0.47, 0.42)
PAN = (-.18, .06, 0, .08, .32)


def place(buffer, samples, start):
    """Add to the circular loop, retaining the tail across frame zero."""
    start %= len(buffer)
    first = min(len(samples), len(buffer) - start)
    buffer[start:start + first] += samples[:first]
    if first < len(samples):
        buffer[:len(samples) - first] += samples[first:]


def voice(note):
    gate = note.gate * 60 / BPM
    release = (.85, 1.65, .38, .85, .65)[note.part]
    time = np.arange(round((gate + release) * RATE)) / RATE
    freq = 440 * 2 ** ((note.pitch - 69) / 12)
    phase = TAU * freq * time
    strength = (note.velocity / 100) ** 1.7
    attack = (.011, .76, .024, .16, .007)[note.part]
    env = (1 - np.exp(-time * 3 / attack)) * np.exp(-8 * np.maximum(time - gate, 0) / release)
    if note.part == 0:
        # Inharmonic strike and damped tines, with a quiet beating partner.
        index = (1.1 + strength) * np.exp(-time * 5)
        tone = (.73 * np.sin(phase + index * np.sin(phase * 2.001))
                + .18 * np.sin(phase * 1.0016) + .09 * np.sin(phase * 2.997))
        env *= np.exp(-time * .88)
    elif note.part == 1:
        shimmer = np.sin(TAU * .21 * time + note.pitch * .87)
        tone = (.51 * np.sin(phase + .08 * shimmer)
                + .29 * np.sin(phase * 1.0014 - .1 * shimmer)
                + .14 * np.sin(phase * .9983) + .06 * np.sin(phase * 2.002))
        env *= .90 + .10 * shimmer
    elif note.part == 2:
        tone = (.72 * np.sin(phase) + .22 * np.sin(2 * phase) * np.exp(-time * .9)
                + .06 * np.sin(phase * 3.002) * np.exp(-time * 3))
        env *= np.exp(-time * .58)
    elif note.part == 3:
        vibrato = .13 * np.sin(TAU * 4.6 * time) * (1 - np.exp(-time * 1.8))
        core = phase + vibrato
        tone = (.84 * np.sin(core) + .11 * np.sin(core * 2)
                + .05 * np.sin(core * 3) * np.exp(-time * 1.2))
        env *= (.84 + .16 * np.sin(np.pi * np.minimum(time / gate, 1))) * np.exp(-time * .14)
    else:
        tone = (np.sin(phase) + .41 * np.sin(phase * 2.002) * np.exp(-time * 3)
                + .18 * np.sin(phase * 3.006) * np.exp(-time * 6)) / 1.48
        env *= np.exp(-time * 2.55)
    return (tone * env * LEVEL[note.part] * strength).astype("float32")


def room(stereo, seed):
    """A stereo, original synthetic room IR with early reflections and a diffuse tail."""
    rng = np.random.default_rng(seed)
    tail = np.arange(round(.96 * RATE)) / RATE
    impulse = np.zeros((len(tail), 2), dtype="float32")
    for ch in (0, 1):
        diffuse = signal.sosfilt(signal.butter(2, 3050 - 150 * ch, fs=RATE, output="sos"),
                                 rng.normal(size=len(tail)))
        impulse[:, ch] = .0027 * diffuse * np.exp(-tail * 7.6) * (1 - np.exp(-tail * 32))
        for delay, amplitude in ((.027, .055), (.044, .041), (.071, .036), (.105, .024)):
            impulse[round((delay + ch * .0021) * RATE), ch] += amplitude
        wet = signal.oaconvolve(stereo[:, ch], impulse[:, ch])
        place(stereo[:, ch], wet[:len(stereo)], 0)
        place(stereo[:, ch], wet[len(stereo):], 0)
    return stereo


def music(notes, seed, write_stem):
    frames = round(BARS * 4 * 60 / BPM * RATE)
    mix = np.zeros((frames, 2), dtype="float32")
    for part, pan in enumerate(PAN):
        stem = np.zeros_like(mix)
        for note in (n for n in notes if n.part == part):
            samples = voice(note)
            width = pan + .085 * np.sin(note.pitch * .46)
            theta = (width + 1) * np.pi / 4
            start = round(note.beat * 60 / BPM * RATE)
            place(stem[:, 0], samples * np.cos(theta), start)
            place(stem[:, 1], samples * np.sin(theta), start)
        room(stem, seed + part)
        write_stem(part, stem)
        mix += stem
    return mix


def seamless(extended, duration, overlap):
    frames = round(duration * RATE)
    window = round(overlap * RATE)
    out = extended[:frames].copy()
    phase = np.linspace(0, np.pi / 2, window, endpoint=True)[:, None]
    out[:window] = np.sin(phase) * out[:window] + np.cos(phase) * extended[frames:frames + window]
    return out


def filtered_noise(rng, frames, low, high):
    return signal.sosfilt(signal.butter(2, [low, high], btype="bandpass", fs=RATE, output="sos"),
                          rng.normal(size=frames))


def rain(seed):
    rng = np.random.default_rng(seed)
    duration, overlap = 37, 2
    frames = (duration + overlap) * RATE
    time = np.arange(frames) / RATE
    shared = filtered_noise(rng, frames, 380, 5000)
    stereo = np.zeros((frames, 2), dtype="float32")
    for ch in (0, 1):
        wash = shared * .43 + filtered_noise(rng, frames, 540, 6400) * .57
        patter = 1 + .17 * np.sin(TAU * time / 9.3 + .05 * ch) + .09 * np.cos(TAU * time / 5.7)
        stereo[:, ch] = .36 * patter * wash
    # Shallow, widely dispersed resonances describe individual drops striking glass.
    for _ in range(round(duration * 27)):
        start = rng.integers(0, frames - RATE // 6)
        freq = rng.uniform(480, 2950)
        t = np.arange(round(RATE * rng.uniform(.045, .13))) / RATE
        phase = TAU * freq * t
        drop = (np.sin(phase * (1 + .018 * np.exp(-t * 48))) + .24 * np.sin(phase * 2.38))
        drop *= (1 - np.exp(-t * 1000)) * np.exp(-t * rng.uniform(57, 150)) * rng.uniform(.035, .16)
        theta = rng.uniform(.05, np.pi / 2 - .05)
        stereo[start:start + len(t)] += drop[:, None] * [np.cos(theta), np.sin(theta)]
    return seamless(stereo, duration, overlap)


def air(seed):
    rng = np.random.default_rng(seed)
    duration, overlap = 43, 3
    frames = (duration + overlap) * RATE
    time = np.arange(frames) / RATE
    shared = filtered_noise(rng, frames, 83, 1460)
    stereo = np.zeros((frames, 2), dtype="float32")
    for ch in (0, 1):
        gust = .53 + .20 * np.sin(TAU * time / 11.5 + ch * .07) + .13 * np.cos(TAU * time / 7.6)
        far = .62 * shared + .38 * filtered_noise(rng, frames, 90, 1840)
        near = filtered_noise(rng, frames, 520, 2350)
        # Wind through the dome's opening excites two broad, drifting resonances.
        passages = np.maximum(0, np.sin(TAU * time / 14 - .9)) ** 2
        breath = .012 * np.sin(TAU * (198 * time + .8 * np.sin(TAU * time / 8) + ch * .07))
        breath += .007 * np.sin(TAU * (304 * time + 1.1 * np.cos(TAU * time / 7)))
        stereo[:, ch] = gust * far + .06 * passages * near + passages * breath
    return seamless(stereo, duration, overlap)
