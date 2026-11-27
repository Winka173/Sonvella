"""The written score for Sidereal Hours. Beat positions are quarter notes."""
from dataclasses import dataclass
from math import sin

import mido
import numpy as np


BPM = 54
BARS = 36
TRACKS = ("Felt tines", "Cloud strings", "Upright bass", "Glass reed", "Wire harp")
PROGRAMS = (4, 89, 32, 78, 46)

# Close positions move by common tones. The pedal bass is written separately.
VOICINGS = {
    "Dadd9": (38, (57, 62, 64, 66)), "A/C#": (37, (57, 61, 64, 71)),
    "Bm7": (35, (57, 59, 62, 66)), "Gmaj9": (31, (54, 57, 59, 62)),
    "Em9": (40, (55, 59, 62, 66)), "D/F#": (42, (57, 62, 64, 66)),
    "Asus": (33, (55, 57, 62, 64)), "A6": (33, (54, 57, 61, 64)),
    "F#m7": (42, (57, 61, 64, 68)), "G6": (43, (55, 59, 62, 64)),
    "Em/G": (43, (55, 59, 64, 66)), "D/A": (33, (57, 62, 66, 69)),
}
HARMONY = """
Dadd9 A/C# Bm7 Gmaj9 D/F# Em9 Asus A6
Dadd9 A/C# Bm7 G6 Em9 D/F# Gmaj9 Asus
Bm7 F#m7 Gmaj9 D/A Em/G Bm7 Em9 A6
Gmaj9 Em9 D/F# Bm7 G6 D/A Asus A6
Gmaj9 Em/G Asus Dadd9
""".split()

# Each (beat, pitch, gate) is a distinct lead gesture; spaces between gestures
# give the sustained voices time to answer. The central phrase climbs to B5.
MELODY = [
    [], [], [(2, 69, .8), (3, 71, 1.5)], [],
    [(1.5, 69, 1), (2.75, 66, .9)], [(1, 64, 2.5)], [], [(3, 64, .8)],
    [(0, 66, 1.4), (1.75, 69, .7), (2.75, 73, 1.7)],
    [(1, 71, 1), (2.5, 69, 1.4)], [(0, 66, 2.5), (3, 62, .7)], [(0, 64, 2.8)],
    [(1, 67, .8), (2, 71, 1.8)], [(0, 69, 1.5), (2.5, 66, 1)],
    [(0, 62, 2.25), (2.75, 64, .8)], [(0, 64, 1.8)],
    [(0, 71, 1), (1.5, 73, .6), (2.25, 74, 1.5)],
    [(0, 73, 2.3), (3, 69, .7)], [(0, 71, 1.4), (2, 74, 1.6)],
    [(1, 76, .6), (2, 78, 1.7)], [(0, 79, 2), (2.75, 78, .8)],
    [(0, 83, 1.25), (1.75, 78, 1.8)], [(0, 76, 1.5), (2, 71, 1.4)],
    [(0, 73, 1), (1.75, 69, 1.8)],
    [(1, 67, 2.2)], [], [(0, 66, 1.25), (1.75, 69, .75), (3, 74, 1.2)],
    [(1.25, 71, 2)], [(0, 69, 1.4), (2, 67, .7), (3, 64, .7)],
    [(0, 66, 2.75)], [(1, 64, 2)], [],
    [(1.5, 62, 1.4)], [(1, 64, 2)], [(0, 62, 1), (2, 61, 1.2)],
    [(0, 62, 2.8)],
]


@dataclass(frozen=True)
class Note:
    part: int
    beat: float
    pitch: int
    gate: float
    velocity: int


def compose(seed):
    rng = np.random.default_rng(seed)
    notes = []

    def play(part, start, pitch, gate, velocity):
        start = max(0, start + rng.uniform(-.012, .014))
        velocity = int(np.clip(velocity + rng.integers(-3, 4), 1, 120))
        notes.append(Note(part, start, pitch, gate, velocity))

    for bar, chord in enumerate(HARMONY):
        bass, tones = VOICINGS[chord]
        down = 4 * bar
        intensity = .45 + .55 * sin(np.pi * (bar + .5) / BARS) ** 2
        for i, pitch in enumerate(tones):
            play(1, down + .03 * i, pitch, 3.7, 35 + 18 * intensity)
        play(2, down, bass, 2.5 if 8 <= bar < 24 else 3.3, 53 + 16 * intensity)
        if 16 <= bar < 24 and bar % 2 == 0:
            play(2, down + 3.1, bass + 7, .7, 42)
        pattern = ((.10, 0), (1.65, 2), (2.5, 1)) if bar % 2 == 0 else ((.3, 1), (2, 3))
        for pos, index in pattern:
            play(0, down + pos, tones[index], 1.55, 38 + 19 * intensity)
        for pos, pitch, gate in MELODY[bar]:
            play(3, down + pos, pitch, gate, 55 + 19 * intensity)
        if 8 <= bar < 24 or 26 <= bar < 30:
            pulse = ((.75, 0), (2.25, 1), (3.5, 2)) if bar % 2 == 0 else ((1.25, 2), (3, 1))
            for pos, i in pulse:
                play(4, down + pos, tones[i] + 12, .7, 42 + 13 * intensity)
    return notes


def write_midi(path, notes):
    midi = mido.MidiFile(type=1, ticks_per_beat=480)
    conductor = midi.add_track("Sidereal Hours")
    conductor.extend([
        mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(BPM)),
        mido.MetaMessage("time_signature", numerator=4, denominator=4),
        mido.MetaMessage("key_signature", key="D"),
    ])
    for bar, title in ((0, "Rain on the dome"), (8, "Meridian"), (16, "Transit"),
                       (24, "Afterglow"), (32, "Return")):
        delta = 0 if bar == 0 else 8 * 4 * 480
        conductor.append(mido.MetaMessage("marker", text=title, time=delta))
    conductor.append(mido.MetaMessage("end_of_track", time=4 * 4 * 480))
    for part, name in enumerate(TRACKS):
        track = midi.add_track(name)
        track.append(mido.Message("program_change", channel=part, program=PROGRAMS[part]))
        events = []
        for n in notes:
            if n.part == part:
                events.extend([(round(480 * n.beat), 1, n.pitch, n.velocity),
                               (round(480 * (n.beat + n.gate)), 0, n.pitch, 0)])
        previous = 0
        for tick, on, pitch, velocity in sorted(events):
            track.append(mido.Message("note_on" if on else "note_off", channel=part,
                                      note=pitch, velocity=velocity, time=tick - previous))
            previous = tick
    midi.save(path)


def read_midi(path):
    """Render exactly the exported performance, including MIDI timing and gates."""
    midi = mido.MidiFile(path)
    notes = []
    for track in midi.tracks[1:]:
        active = {}
        tick = 0
        for message in track:
            tick += message.time
            if message.type == "note_on" and message.velocity:
                key = (message.channel, message.note)
                active.setdefault(key, []).append((tick, message.velocity))
            elif message.type in ("note_off", "note_on"):
                start, velocity = active[message.channel, message.note].pop(0)
                ppq = midi.ticks_per_beat
                notes.append(Note(message.channel, start / ppq, message.note,
                                  (tick - start) / ppq, velocity))
    return notes
