"""Synthesizes the Silbón's whistle: do-re-mi-fa-sol-la-si going up, breathy
and wavering. Writes a far (quiet, echoing) and a near (loud, dry) version.
Run from the project folder: python tools/make_whistle.py

NOTE: the game now uses the user's own recorded whistles in those two files.
Running this overwrites them; only use it to get the synthesized ones back.
"""
import math
import random
import struct
import wave

RATE = 22050
NOTES = [523.25, 587.33, 659.25, 698.46, 783.99, 880.00, 987.77]  # C5..B5
random.seed(7)


def whistle(volume, echo):
    out = []
    phase = 0.0
    for i, f in enumerate(NOTES):
        length = 0.32 if i < len(NOTES) - 1 else 0.8
        n = int(RATE * length)
        for k in range(n):
            t = k / RATE
            # A little slide into each note, vibrato, and breath noise.
            slide = 1.0 - 0.04 * math.exp(-t * 25)
            vib = 1.0 + 0.012 * math.sin(2 * math.pi * 5.5 * t)
            phase += 2 * math.pi * f * slide * vib / RATE
            env = min(1.0, t / 0.03) * min(1.0, (length - t) / 0.06)
            out.append(volume * env * (math.sin(phase) * 0.85 + random.uniform(-0.15, 0.15)))
    out += [0.0] * int(RATE * 1.2)
    if echo:
        d = int(RATE * 0.23)
        for k in range(d, len(out)):
            out[k] += out[k - d] * 0.45
    return out


def save(path, samples):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))


save("assets/audio/sfx/silbon_far.wav", whistle(0.12, True))
save("assets/audio/sfx/silbon_near.wav", whistle(0.55, False))
print("whistles written")
