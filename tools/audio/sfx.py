"""Generates the Milestone 3 and section 4B store sound effects as small 16-bit mono WAVs.

    python tools/audio/sfx.py

All sounds are synthesized here (original, no samples), so they can be tweaked
and regenerated. Output: assets/audio/sfx/*.wav
"""
import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")


def _env(i, n, attack=0.01, release=0.6):
    t = i / n
    a = min(1.0, t / attack) if attack > 0 else 1.0
    r = 1.0 - max(0.0, (t - (1 - release)) / release)
    return a * max(0.0, r)


def _tone(freq_from, freq_to, dur, vol=0.5, wave_kind="sine", release=0.7):
    n = int(RATE * dur)
    out, phase = [], 0.0
    for i in range(n):
        f = freq_from + (freq_to - freq_from) * i / n
        phase += 2 * math.pi * f / RATE
        s = math.sin(phase) if wave_kind == "sine" else (1.0 if math.sin(phase) > 0 else -1.0) * 0.5
        out.append(s * vol * _env(i, n, 0.02, release))
    return out


def _noise(dur, vol=0.5, smooth=0.6, seed=1, release=0.8):
    rng = random.Random(seed)
    n = int(RATE * dur)
    out, last = [], 0.0
    for i in range(n):
        last = last * smooth + rng.uniform(-1, 1) * (1 - smooth)
        out.append(last * vol * 3 * _env(i, n, 0.005, release))
    return out


def _mix(*parts):
    n = max(len(p) for p, _ in parts)
    out = [0.0] * n
    for p, offset in parts:
        start = int(offset * RATE)
        for i, s in enumerate(p):
            if start + i < n + start and start + i < len(out):
                out[start + i] += s
            elif start + i >= len(out):
                out.append(s)
    return out


def _save(name, samples):
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32000)) for s in samples))


def main():
    # Cardboard flaps: two soft noise rips and a low thump.
    _save("box_open", _mix((_noise(0.09, 0.35, 0.55, 3), 0.0), (_noise(0.12, 0.4, 0.5, 7), 0.08),
                           (_tone(140, 90, 0.08, 0.35), 0.0)))
    # Picking something up: a quick soft upward blip.
    _save("pickup", _tone(520, 780, 0.07, 0.3))
    # Putting something on a shelf: a small low tap.
    _save("place", _mix((_tone(330, 260, 0.06, 0.32), 0.0), (_noise(0.03, 0.15, 0.3, 11), 0.0)))
    # A shelf row filled: two bright notes.
    _save("stock", _mix((_tone(784, 784, 0.09, 0.22), 0.0), (_tone(1047, 1047, 0.14, 0.22), 0.07)))
    # Order sent from the terminal: three little beeps.
    _save("order", _mix((_tone(880, 880, 0.05, 0.2, "square"), 0.0), (_tone(880, 880, 0.05, 0.2, "square"), 0.08),
                        (_tone(1175, 1175, 0.08, 0.2, "square"), 0.16)))
    # Refused action: a soft low double bump.
    _save("deny", _mix((_tone(220, 200, 0.06, 0.3), 0.0), (_tone(196, 180, 0.08, 0.3), 0.08)))
    # Section 4B. Lifting a whole box: a cardboard shuffle and a soft rising note.
    _save("box_lift", _mix((_noise(0.07, 0.3, 0.6, 21), 0.0), (_tone(300, 420, 0.08, 0.25), 0.02)))
    # Setting a box down: a dull cardboard thud.
    _save("box_drop", _mix((_tone(150, 80, 0.1, 0.4), 0.0), (_noise(0.06, 0.25, 0.4, 23), 0.0)))
    # Hotbar slot chosen: a tiny click.
    _save("select", _tone(1320, 1180, 0.03, 0.18, "square", release=0.5))
    # Lifting furniture: a short low scrape.
    _save("furniture_lift", _mix((_noise(0.16, 0.25, 0.75, 31), 0.0), (_tone(110, 140, 0.12, 0.2), 0.0)))
    # Furniture set down: a heavier thump with a little rattle.
    _save("furniture_place", _mix((_tone(120, 70, 0.14, 0.45), 0.0), (_noise(0.08, 0.2, 0.3, 37), 0.03)))
    print("SFX generated in", OUT)


if __name__ == "__main__":
    main()
