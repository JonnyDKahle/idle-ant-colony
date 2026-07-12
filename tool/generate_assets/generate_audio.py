"""Generate subtle, original, offline WAV audio using the Python standard
library only (``wave`` + ``struct`` + ``math``). No external samples.

All sounds are low-amplitude and calm by design. The ambience loop is
seam-matched so it loops without a click.
"""
from __future__ import annotations

import math
import os
import struct
import wave

AUDIO_DIR = os.path.join(os.path.dirname(__file__), "..", "..",
                         "assets", "audio")
RATE = 22050


def _write(name: str, samples: list[float]):
    os.makedirs(AUDIO_DIR, exist_ok=True)
    path = os.path.join(AUDIO_DIR, name)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames += struct.pack("<h", int(v * 32767))
        w.writeframes(bytes(frames))
    print(f"  audio/{name}  ({len(samples) / RATE:.2f}s)")


def _env(i, n, atk=0.01, rel=0.2):
    a = int(n * atk) or 1
    r = int(n * rel) or 1
    if i < a:
        return i / a
    if i > n - r:
        return max(0.0, (n - i) / r)
    return 1.0


def tone(freq, dur, vol=0.3, atk=0.01, rel=0.3, harm=1.0):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        s = math.sin(2 * math.pi * freq * t)
        s += harm * 0.3 * math.sin(2 * math.pi * freq * 2 * t)
        out.append(s * vol * _env(i, n, atk, rel))
    return out


def noise_burst(dur, vol=0.3, atk=0.005, rel=0.1, seed=1):
    n = int(RATE * dur)
    out = []
    x = seed
    for i in range(n):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        r = (x / 0x7FFFFFFF) * 2 - 1
        out.append(r * vol * _env(i, n, atk, rel))
    return out


def ambience(dur=6.0):
    """Low underground drone + slow filtered noise, seam-matched loop."""
    n = int(RATE * dur)
    out = []
    x = 7
    lp = 0.0
    for i in range(n):
        t = i / RATE
        drone = 0.10 * math.sin(2 * math.pi * 55 * t)
        drone += 0.06 * math.sin(2 * math.pi * 82.4 * t + 0.5)
        drone *= 0.8 + 0.2 * math.sin(2 * math.pi * 0.1 * t)
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        r = (x / 0x7FFFFFFF) * 2 - 1
        lp += 0.02 * (r - lp)
        out.append(drone + lp * 0.05)
    # cross-fade tail into head for a clickless loop
    xf = int(RATE * 0.4)
    for i in range(xf):
        a = i / xf
        out[i] = out[i] * a + out[n - xf + i] * (1 - a)
    return out[: n - xf]


def main():
    print("Generating audio...")
    _write("ambience.wav", ambience())
    _write("egg_lay.wav", tone(220, 0.25, 0.22, rel=0.5))
    _write("egg_hatch.wav", tone(660, 0.18, 0.20) + tone(880, 0.12, 0.18))
    _write("walk.wav", noise_burst(0.05, 0.10, seed=3))
    _write("dig.wav", noise_burst(0.18, 0.22, atk=0.01, rel=0.3, seed=9))
    _write("dirt.wav", noise_burst(0.09, 0.14, seed=15))
    _write("termite.wav", tone(110, 0.5, 0.24, atk=0.05, rel=0.5, harm=0.6))
    _write("combat.wav",
            noise_burst(0.10, 0.24, seed=21) + tone(180, 0.06, 0.18))
    _write("destroy.wav",
            tone(140, 0.4, 0.3, rel=0.6) + noise_burst(0.6, 0.28, rel=0.5,
                                                       seed=33))
    _write("highscore.wav",
            tone(523, 0.14, 0.22) + tone(659, 0.14, 0.22) +
            tone(784, 0.22, 0.24))
    print("Audio done.")


if __name__ == "__main__":
    main()
