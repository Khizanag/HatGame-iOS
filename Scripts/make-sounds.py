#!/usr/bin/env python3
"""Synthesizes Hat Game's sound effects into HatGame/HatGame/Resources.

Every effect is built here from sine partials and shaped noise, so the app
ships no third-party audio. Writes 44.1 kHz mono WAV, then converts each to
CAF with `afconvert` (macOS). Run from the repository root; name effects to
write only those:

    python3 -I Scripts/make-sounds.py
    python3 -I Scripts/make-sounds.py word-changed
"""

import math
import os
import random
import struct
import subprocess
import sys
import tempfile
import wave

RATE = 44_100
OUT = os.path.join("HatGame", "HatGame", "Resources")


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def tone(freq, seconds, gain=0.5, attack=0.004, decay=6.0, partials=((1, 1.0),), glide=0.0):
    """A plucked or struck tone: sine partials under a fast attack and an
    exponential decay. `glide` bends the pitch by that many semitones."""
    samples = []
    count = int(RATE * seconds)
    phase = [0.0] * len(partials)
    for index in range(count):
        t = index / RATE
        envelope = min(1.0, t / attack) * math.exp(-decay * t)
        bend = 2 ** (glide * (t / seconds) / 12)
        value = 0.0
        for slot, (multiple, weight) in enumerate(partials):
            phase[slot] += 2 * math.pi * freq * multiple * bend / RATE
            value += weight * math.sin(phase[slot])
        samples.append(gain * envelope * value)
    return samples


def noise(seconds, gain=0.3, low=0.05, high=0.5, attack=0.02, decay=8.0, seed=7):
    """Noise swept from a dull to a bright filter: a short whoosh."""
    rng = random.Random(seed)
    samples = []
    count = int(RATE * seconds)
    smoothed = 0.0
    for index in range(count):
        t = index / RATE
        progress = index / max(1, count - 1)
        cutoff = low + (high - low) * math.sin(math.pi * progress)
        smoothed += cutoff * (rng.uniform(-1, 1) - smoothed)
        envelope = min(1.0, t / attack) * math.exp(-decay * t)
        samples.append(gain * envelope * smoothed)
    return samples


def mix(*layers):
    length = max(len(layer) for layer in layers)
    out = [0.0] * length
    for layer in layers:
        for index, value in enumerate(layer):
            out[index] += value
    return out


def sequence(*parts):
    """Lays parts one after another; a part is (offset_seconds, samples)."""
    length = max(int(offset * RATE) + len(samples) for offset, samples in parts)
    out = [0.0] * length
    for offset, samples in parts:
        start = int(offset * RATE)
        for index, value in enumerate(samples):
            out[start + index] += value
    return out


def note(name):
    """The frequency of a note such as "A4" or "G#6"."""
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    octave = int(name[-1])
    sharp = 1 if "#" in name else 0
    return 440 * 2 ** ((names[name[0]] + sharp + 12 * (octave - 4)) / 12)


BELL = ((1, 1.0), (2, 0.35), (3, 0.12), (4.2, 0.05))
SOFT = ((1, 1.0), (2, 0.2))

EFFECTS = {
    # A bright blip for each of 3, 2, 1.
    "countdown": tone(note("A5"), 0.18, gain=0.42, decay=18, partials=SOFT),
    # Go: a rising two-note chime.
    "go": sequence(
        (0.0, tone(note("E6"), 0.16, gain=0.38, decay=14, partials=BELL)),
        (0.07, tone(note("A6"), 0.45, gain=0.42, decay=6, partials=BELL)),
    ),
    # The last seconds of a turn: a dry woodblock tick.
    "tick": mix(
        tone(1_650, 0.05, gain=0.32, attack=0.001, decay=90, partials=((1, 1.0), (2.7, 0.3))),
        noise(0.03, gain=0.12, low=0.4, high=0.9, attack=0.001, decay=140),
    ),
    # Got It: a quick, happy upward pair.
    "got-it": sequence(
        (0.0, tone(note("C6"), 0.14, gain=0.34, decay=16, partials=BELL)),
        (0.06, tone(note("G6"), 0.36, gain=0.36, decay=8, partials=BELL)),
    ),
    # Skip: a soft whoosh with a little falling tone under it.
    "skip": mix(
        noise(0.26, gain=0.5, low=0.03, high=0.35, attack=0.03, decay=9),
        tone(note("E5"), 0.22, gain=0.12, decay=10, glide=-5),
    ),
    # The hat is empty: an arpeggio up to a ringing top note.
    "round-complete": sequence(
        (0.00, tone(note("C5"), 0.3, gain=0.3, decay=8, partials=BELL)),
        (0.09, tone(note("E5"), 0.3, gain=0.3, decay=8, partials=BELL)),
        (0.18, tone(note("G5"), 0.3, gain=0.3, decay=8, partials=BELL)),
        (0.27, tone(note("C6"), 0.9, gain=0.36, decay=3.2, partials=BELL)),
    ),
    # The winner: a short fanfare that lands on a full chord.
    "win": sequence(
        (0.00, tone(note("G4"), 0.22, gain=0.26, decay=7, partials=BELL)),
        (0.14, tone(note("C5"), 0.22, gain=0.26, decay=7, partials=BELL)),
        (0.28, tone(note("E5"), 0.22, gain=0.26, decay=7, partials=BELL)),
        (0.46, mix(
            tone(note("C5"), 1.6, gain=0.2, decay=1.8, partials=BELL),
            tone(note("E5"), 1.6, gain=0.18, decay=1.8, partials=BELL),
            tone(note("G5"), 1.6, gain=0.18, decay=1.8, partials=BELL),
            tone(note("C6"), 1.6, gain=0.22, decay=1.6, partials=BELL),
        )),
    ),
    # The word on the card changed: a soft swell with a quick sparkle on top.
    "word-changed": mix(
        noise(0.42, gain=0.22, low=0.05, high=0.3, attack=0.16, decay=7),
        sequence(
            (0.05, tone(note("E6"), 0.2, gain=0.2, decay=14, partials=BELL)),
            (0.10, tone(note("G#6"), 0.2, gain=0.2, decay=14, partials=BELL)),
            (0.15, tone(note("B6"), 0.2, gain=0.22, decay=12, partials=BELL)),
            (0.20, tone(note("E7"), 0.55, gain=0.26, decay=5, partials=BELL)),
        ),
    ),
}


def write(name, samples):
    peak = max(abs(value) for value in samples) or 1.0
    scale = min(1.0, 0.89 / peak)
    fade = int(RATE * 0.01)
    frames = bytearray()
    for index, value in enumerate(samples):
        tail = min(1.0, (len(samples) - index) / fade)
        frames += struct.pack("<h", int(max(-1.0, min(1.0, value * scale * tail)) * 32_767))
    with tempfile.TemporaryDirectory() as folder:
        wav = os.path.join(folder, f"{name}.wav")
        with wave.open(wav, "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(bytes(frames))
        caf = os.path.join(OUT, f"{name}.caf")
        subprocess.run(["afconvert", "-f", "caff", "-d", "LEI16", wav, caf], check=True)
    print(caf)


def main(names):
    unknown = [name for name in names if name not in EFFECTS]
    if unknown:
        raise SystemExit(f"Unknown effects: {', '.join(unknown)}. Known: {', '.join(EFFECTS)}")
    os.makedirs(OUT, exist_ok=True)
    for name, samples in EFFECTS.items():
        if not names or name in names:
            write(name, silence(0.005) + samples)


if __name__ == "__main__":
    main(sys.argv[1:])
