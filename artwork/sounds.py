#!/usr/bin/env python3
"""ROK OS sound theme "rok" (ROK Glass, 2026-12-16): soft glass tones, synthesised from scratch.

Every sound is made here from sine partials (a glass-like bell timbre), a slow pad and a small
reverb, so the theme is entirely our own work (no samples, no Microsoft or other OS sounds).
Notes come from D major pentatonic, so any two sounds that play together still agree.

Run (needs only the Python standard library; oggenc from vorbis-tools for the .oga files):
    python3 artwork/sounds.py            # writes system_files/usr/share/sounds/rok/
    python3 artwork/sounds.py --wav DIR  # also keeps the .wav files in DIR, to listen on any PC
Missing events fall back to Ocean (Plasma's theme) through Inherits=, then to freedesktop.
"""
import argparse
import math
import os
import random
import shutil
import struct
import subprocess
import sys
import tempfile
import wave

RATE = 48000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "system_files", "usr", "share", "sounds", "rok")

N = {  # note frequencies (Hz)
    "D3": 146.83, "A3": 220.00, "D4": 293.66, "F#4": 369.99, "A4": 440.00, "B4": 493.88,
    "D5": 587.33, "E5": 659.25, "F#5": 739.99, "A5": 880.00, "B5": 987.77, "D6": 1174.66,
    "E6": 1318.51, "F#6": 1479.98,
}

# Glass timbre: (frequency ratio, level, decay factor). The slightly stretched upper partials give
# the "glass" colour; they die away fast so the tone settles into a pure sine.
GLASS = ((1.0, 1.0, 1.0), (2.0, 0.30, 0.55), (3.01, 0.10, 0.35), (4.18, 0.05, 0.22), (5.43, 0.02, 0.15))


class Mix:
    def __init__(self, seconds):
        self.n = int(seconds * RATE)
        self.l = [0.0] * self.n
        self.r = [0.0] * self.n

    def add(self, start, samples, pan=0.0, gain=1.0):
        """Add mono samples at time start (s); pan -1 (left) .. 1 (right), constant power."""
        a = (pan + 1) * math.pi / 4
        gl, gr = math.cos(a) * gain, math.sin(a) * gain
        i0 = int(start * RATE)
        for i, s in enumerate(samples):
            j = i0 + i
            if j >= self.n:
                break
            self.l[j] += s * gl
            self.r[j] += s * gr


def glass(freq, decay, length=None, level=1.0, attack=0.004, detune=0.0):
    """One struck glass note: decay is the time (s) for the fundamental to fall by 1/e."""
    length = length or min(decay * 5, 4.0)
    out = []
    parts = [(freq * ratio * (1 + detune), lvl, decay * df) for ratio, lvl, df in GLASS]
    na = max(1, int(attack * RATE))
    for i in range(int(length * RATE)):
        t = i / RATE
        s = 0.0
        for f, lvl, d in parts:
            s += lvl * math.exp(-t / d) * math.sin(2 * math.pi * f * t)
        if i < na:
            s *= 0.5 - 0.5 * math.cos(math.pi * i / na)
        out.append(s * level)
    return out


def pad(freqs, length, attack, release, level=1.0):
    """A soft sustained chord (sine + a little second harmonic, slow vibrato)."""
    out = []
    n = int(length * RATE)
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / attack) if attack else 1.0
        tail = length - t
        if tail < release:
            env *= max(0.0, tail / release) ** 2
        vib = 1 + 0.0025 * math.sin(2 * math.pi * 4.8 * t)
        s = 0.0
        for k, f in enumerate(freqs):
            ph = 2 * math.pi * f * vib * t + k
            s += math.sin(ph) + 0.18 * math.sin(2 * ph)
        out.append(s * env * level / len(freqs))
    return out


def whoosh(length, f_from, f_to, level=1.0, seed=7):
    """Noise through a sweeping resonant band-pass (for the bin)."""
    rnd = random.Random(seed)
    out, y1, y2 = [], 0.0, 0.0
    n = int(length * RATE)
    for i in range(n):
        p = i / n
        f = f_from * (f_to / f_from) ** p
        w = 2 * math.pi * f / RATE
        q = 4.0
        alpha = math.sin(w) / (2 * q)
        b0, a0, a1, a2 = alpha, 1 + alpha, -2 * math.cos(w), 1 - alpha
        x = rnd.uniform(-1, 1)
        y = (b0 * x - a1 * y1 - a2 * y2) / a0
        y2, y1 = y1, y
        env = math.sin(math.pi * p) ** 1.5
        out.append(y * env * level * 3)
    return out


def reverb(mix, wet):
    """Small Schroeder room (4 damped combs + 2 all-passes per side, sides slightly apart)."""
    def side(x, spread):
        combs = [int((ms + spread) * RATE / 1000) for ms in (29.7, 37.1, 41.1, 43.7)]
        out = [0.0] * len(x)
        for d in combs:
            buf, idx, low = [0.0] * d, 0, 0.0
            for i, s in enumerate(x):
                y = buf[idx]
                low = y * 0.7 + low * 0.3
                buf[idx] = s + low * 0.80
                idx = (idx + 1) % d
                out[i] += y * 0.25
        for ms in (5.0, 1.7):
            d = int((ms + spread / 4) * RATE / 1000)
            buf, idx = [0.0] * d, 0
            for i in range(len(out)):
                b = buf[idx]
                y = -out[i] + b
                buf[idx] = out[i] + b * 0.5
                out[i] = y
                idx = (idx + 1) % d
        return out
    rl, rr = side(mix.l, 0.0), side(mix.r, 0.8)
    mix.l = [d + w * wet for d, w in zip(mix.l, rl)]
    mix.r = [d + w * wet for d, w in zip(mix.r, rr)]


def finish(mix, peak_db):
    """Normalise to peak_db, fade the last 120 ms to silence, 16-bit stereo frames."""
    peak = max(max(map(abs, mix.l)), max(map(abs, mix.r))) or 1.0
    g = 10 ** (peak_db / 20) / peak
    fade = int(0.12 * RATE)
    frames = bytearray()
    for i in range(mix.n):
        k = g * (min(1.0, (mix.n - i) / fade))
        frames += struct.pack("<hh", int(max(-1, min(1, mix.l[i] * k)) * 32767),
                              int(max(-1, min(1, mix.r[i] * k)) * 32767))
    return bytes(frames)


def seq(notes, step, decay, seconds, pans=None, levels=None, wet=0.3, peak=-4.0, extra=None):
    """A short melody of glass notes; extra(mix) can add pads or noise."""
    # Long enough for the last note and the room to die away (about -45 dB) instead of being cut.
    seconds = max(seconds, (len(notes) - 1) * step + 5 * decay + 0.25)
    m = Mix(seconds)
    for k, name in enumerate(notes):
        pan = pans[k] if pans else 0.0
        lvl = levels[k] if levels else 1.0
        m.add(k * step, glass(N[name], decay, level=lvl), pan=pan)
        m.add(k * step + 0.006, glass(N[name], decay * 0.8, level=lvl * 0.25, detune=0.002), pan=-pan)
    if extra:
        extra(m)
    reverb(m, wet)
    return finish(m, peak)


def login():
    def extra(m):
        m.add(0.30, pad([N["D4"], N["A4"], N["F#5"]], 2.9, 0.6, 1.6, level=0.55), pan=0.0)
        m.add(0.0, pad([N["D3"]], 2.4, 0.5, 1.4, level=0.35))
        m.add(0.62, glass(N["D6"], 0.9, level=0.25), pan=0.5)
    return seq(["D4", "A4", "D5", "F#5", "A5"], 0.12, 0.9, 3.4, pans=[-0.4, -0.15, 0.1, 0.3, 0.45],
               levels=[0.9, 0.85, 0.8, 0.75, 0.6], wet=0.4, peak=-3.0, extra=extra)


def logout():
    def extra(m):
        m.add(0.25, pad([N["D4"], N["A4"]], 1.5, 0.2, 1.0, level=0.4))
    return seq(["A5", "F#5", "D5", "A4"], 0.11, 0.6, 2.0, pans=[0.4, 0.15, -0.15, -0.4],
               levels=[0.6, 0.7, 0.8, 0.85], wet=0.4, peak=-4.0, extra=extra)


def bin_empty():
    def extra(m):
        m.add(0.0, whoosh(0.55, 2500, 500, level=0.8), pan=0.2)
        m.add(0.42, glass(N["D4"], 0.2, level=0.6), pan=-0.1)
    m = Mix(1.3)
    extra(m)
    reverb(m, 0.25)
    return finish(m, -5.0)


def alarm():
    m = Mix(3.2)
    for r in range(3):
        for k, name in enumerate(("A5", "D6")):
            m.add(r * 0.8 + k * 0.12, glass(N[name], 0.35, level=0.9), pan=(-0.2, 0.2)[k])
    reverb(m, 0.3)
    return finish(m, -3.0)


SOUNDS = {
    # name in the freedesktop sound naming spec: (maker, what it is for)
    "desktop-login": (login, "start of the desktop (the ROK startup sound)"),
    "desktop-logout": (logout, "log out (off by default, like Plasma)"),
    "dialog-information": (lambda: seq(["E5", "B5"], 0.09, 0.32, 1.0, pans=[-0.15, 0.15], peak=-5.0), "information"),
    "message": (lambda: seq(["E5", "B5"], 0.09, 0.32, 1.0, pans=[-0.15, 0.15], peak=-5.0), "message"),
    "message-new-instant": (lambda: seq(["B5", "E6"], 0.08, 0.30, 1.0, pans=[-0.15, 0.15], peak=-5.0), "new chat message"),
    "message-new-email": (lambda: seq(["D5", "A5", "E6"], 0.08, 0.30, 1.1, pans=[-0.2, 0.0, 0.2], peak=-5.0), "new e-mail"),
    "dialog-question": (lambda: seq(["D5", "A5"], 0.10, 0.32, 1.0, pans=[-0.15, 0.15], peak=-5.0), "question"),
    "dialog-warning": (lambda: seq(["A5", "F#5"], 0.11, 0.34, 1.0, pans=[0.15, -0.15], peak=-4.0), "warning"),
    "dialog-warning-auth": (lambda: seq(["D5", "F#5"], 0.10, 0.30, 0.9, peak=-5.0), "password needed"),
    "dialog-error": (lambda: seq(["A4", "D4"], 0.10, 0.36, 1.1, levels=[0.9, 1.0], peak=-4.0), "error"),
    "dialog-error-serious": (lambda: seq(["A4", "D4", "A3"], 0.10, 0.40, 1.3, peak=-3.5), "serious error"),
    "dialog-error-critical": (lambda: seq(["A4", "D4", "A3", "D3"], 0.10, 0.45, 1.5, peak=-3.0), "critical error"),
    "device-added": (lambda: seq(["D5", "A5"], 0.07, 0.25, 0.8, pans=[-0.3, 0.3], peak=-5.0), "USB device plugged in"),
    "device-removed": (lambda: seq(["A5", "D5"], 0.07, 0.25, 0.8, pans=[0.3, -0.3], peak=-5.0), "USB device removed"),
    "power-plug": (lambda: seq(["D5", "F#5", "A5"], 0.06, 0.22, 0.8, pans=[-0.3, 0.0, 0.3], peak=-6.0), "charger plugged in"),
    "power-unplug": (lambda: seq(["A5", "F#5", "D5"], 0.06, 0.22, 0.8, pans=[0.3, 0.0, -0.3], peak=-6.0), "charger removed"),
    "battery-low": (lambda: seq(["F#5", "D5"], 0.14, 0.30, 1.0, peak=-4.0), "battery low"),
    "battery-caution": (lambda: seq(["F#5", "D5", "F#5", "D5"], 0.14, 0.28, 1.3, peak=-3.0), "battery almost empty"),
    "audio-volume-change": (lambda: seq(["A5"], 0.0, 0.05, 0.22, wet=0.12, peak=-8.0), "volume keys / slider"),
    "bell": (lambda: seq(["E5"], 0.0, 0.18, 0.6, wet=0.2, peak=-6.0), "terminal bell"),
    "bell-window-system": (lambda: seq(["E5"], 0.0, 0.18, 0.6, wet=0.2, peak=-6.0), "system bell"),
    "completion-success": (lambda: seq(["A5", "E6"], 0.06, 0.15, 0.5, wet=0.15, peak=-7.0), "text completion"),
    "completion-fail": (lambda: seq(["B4"], 0.0, 0.12, 0.4, wet=0.15, peak=-7.0), "no completion"),
    "outcome-success": (lambda: seq(["D5", "F#5", "A5", "D6"], 0.07, 0.35, 1.3, pans=[-0.3, -0.1, 0.1, 0.3], peak=-4.0), "task finished"),
    "outcome-failure": (lambda: seq(["A4", "F#4"], 0.12, 0.35, 1.1, peak=-4.0), "task failed"),
    "complete": (lambda: seq(["D5", "F#5", "A5", "D6"], 0.07, 0.35, 1.3, pans=[-0.3, -0.1, 0.1, 0.3], peak=-4.0), "download finished"),
    "trash-empty": (bin_empty, "Recycle Bin emptied"),
    "alarm-clock-elapsed": (alarm, "timer finished"),
}

INDEX = """[Sound Theme]
Name=ROK
Comment=ROK OS sounds: soft glass tones (original, made by artwork/sounds.py)
Inherits=ocean,freedesktop
Directories=stereo
Example=desktop-login

[stereo]
OutputProfile=stereo
"""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--wav", help="also keep the .wav files in this folder")
    args = ap.parse_args()
    oggenc = shutil.which("oggenc")
    if not oggenc:
        sys.exit("sounds.py: oggenc (vorbis-tools) is needed for the .oga files")
    stereo = os.path.join(OUT, "stereo")
    os.makedirs(stereo, exist_ok=True)
    for f in os.listdir(stereo):
        if f.endswith(".oga"):
            os.remove(os.path.join(stereo, f))
    with open(os.path.join(OUT, "index.theme"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write(INDEX)
    tmp = tempfile.mkdtemp()
    for name, (make, why) in SOUNDS.items():
        frames = make()
        wav = os.path.join(args.wav or tmp, name + ".wav")
        os.makedirs(os.path.dirname(wav), exist_ok=True)
        with wave.open(wav, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(frames)
        subprocess.run([oggenc, "-Q", "-q", "5", "-o", os.path.join(stereo, name + ".oga"), wav], check=True)
        print(f"{name:24s} {len(frames) / 4 / RATE:4.2f} s  {why}")
    shutil.rmtree(tmp)


if __name__ == "__main__":
    main()
