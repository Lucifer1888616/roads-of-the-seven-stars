#!/usr/bin/env python3
"""Original music and sound effects, synthesised in the style of a 4-operator-era
FM sound chip (two-operator voices with feedback-like brightness envelopes, noise
drums). Everything is composed here; nothing is sampled.

    python3 tools/build_audio.py
"""
import pathlib
import random
import subprocess
import tempfile
import wave
import numpy as np

SR = 32000
ROOT = pathlib.Path(__file__).resolve().parent.parent
MUSIC, SFX = ROOT / "assets/music", ROOT / "assets/sfx"


def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def env(n, a=0.004, d=0.08, s=0.6, r=0.03):
    e = np.full(n, s, float)
    na, nd, nr = int(a * SR), int(d * SR), min(int(r * SR), n)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na)
    nd = max(0, min(nd, n - na))
    e[na:na + nd] = np.linspace(1, s, nd)
    if nr:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


# name: (mod ratio, index start, index end, index decay s, amp envelope, detune, drive)
VOICES = {
    "bass": (1.0, 4.5, 1.2, 0.10, (0.002, 0.12, 0.55, 0.03), 0.0, 2.2),
    "lead": (2.0, 2.6, 1.4, 0.25, (0.01, 0.10, 0.75, 0.08), 0.004, 1.3),
    "guitar": (1.0, 6.0, 3.0, 0.40, (0.004, 0.10, 0.80, 0.05), 0.006, 3.5),
    "reed": (3.0, 1.8, 0.9, 0.30, (0.04, 0.10, 0.80, 0.10), 0.003, 1.0),
    "bell": (3.5, 3.0, 0.2, 0.60, (0.002, 0.60, 0.15, 0.20), 0.0, 1.0),
    "pad": (1.0, 1.2, 0.8, 0.80, (0.25, 0.30, 0.70, 0.30), 0.007, 1.0),
    "harp": (2.0, 2.0, 0.0, 0.15, (0.002, 0.30, 0.0, 0.05), 0.0, 1.0),
    "brass": (1.0, 0.5, 3.2, 0.08, (0.03, 0.10, 0.80, 0.08), 0.004, 1.2),
}


def note(voice, midi, dur, vib=0.0):
    ratio, i0, i1, idec, (a, d, s, r), detune, drive = VOICES[voice]
    t = t_axis(dur)
    f = 440.0 * 2 ** ((midi - 69) / 12)
    idx = i1 + (i0 - i1) * np.exp(-t / idec)
    lfo = 1 + vib * 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.18) * 6, 0, 1)
    phase = 2 * np.pi * f * np.cumsum(lfo) / SR
    y = np.sin(phase + idx * np.sin(phase * ratio))
    if detune:
        y = 0.6 * y + 0.5 * np.sin(phase * (1 + detune) + idx * np.sin(phase * ratio * (1 - detune)))
    if drive > 1.0:
        y = np.tanh(y * drive) / np.tanh(drive)
    return y * env(len(t), a, d, s, r)


RNG = np.random.default_rng(7)


def drum(kind):
    if kind == "kick":
        t = t_axis(0.16)
        f = 45 + 120 * np.exp(-t * 34)
        return np.tanh(2.5 * np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.exp(-t * 17)
    if kind == "snare":
        t = t_axis(0.16)
        return (0.8 * RNG.uniform(-1, 1, len(t)) + 0.6 * np.sin(2 * np.pi * 190 * t)) * np.exp(-t * 24)
    if kind == "hat":
        t = t_axis(0.05)
        n = RNG.uniform(-1, 1, len(t))
        return np.diff(n, prepend=0) * np.exp(-t * 90) * 0.6
    if kind == "tom":
        t = t_axis(0.2)
        return np.sin(2 * np.pi * np.cumsum(90 + 90 * np.exp(-t * 14)) / SR) * np.exp(-t * 14)
    if kind == "frame":  # ceremonial frame drum
        t = t_axis(0.25)
        return (np.sin(2 * np.pi * 110 * t + 2 * np.sin(2 * np.pi * 173 * t)) + 0.2 * RNG.uniform(-1, 1, len(t))) * np.exp(-t * 16)
    if kind == "sistrum":
        t = t_axis(0.12)
        n = np.diff(RNG.uniform(-1, 1, len(t) + 1))
        return n * np.sin(2 * np.pi * 34 * t) ** 2 * np.exp(-t * 26) * 0.6
    raise ValueError(kind)


SCALES = {
    "hijaz": [0, 1, 4, 5, 7, 8, 10],      # phrygian dominant: the Kemetic colour
    "double": [0, 1, 4, 5, 7, 8, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "phrygian": [0, 1, 3, 5, 7, 8, 10],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
    "locrian": [0, 1, 3, 5, 6, 8, 10],
}

# The Min-Hapi theme: seven-bar-shaped phrase as (scale degree, beats).
MINHAPI = [(0, 1.5), (1, .5), (2, 1), (4, 1), (3, 1), (2, .5), (1, .5), (2, 2),
           (4, 1.5), (5, .5), (4, 1), (2, 1), (3, 1), (1, 1), (0, 2),
           (7, 1.5), (6, .5), (4, 1), (5, 1), (4, .5), (3, .5), (2, 1), (1, 1), (0, 3)]

BASS_RIFFS = ["x.x.x.x.x.x.x.x.", "x..xx.x.x..xx.o.", "xxxxxxxxxxxxxxxx", "x.ox.ox.x.ox.of.",
              "x...x...x...x.o.", "x.xox.xfx.xox.ff", "o.xx.xo.xx.xo.f."]
DRUMS = {
    "rock": ("k...s...k.k.s...", "h.h.h.h.h.h.h.h."),
    "drive": ("k..ks...k..ks.k.", "hhhhhhhhhhhhhhhh"),
    "industrial": ("k.k.s..kk.k.s.tt", "h.hhh.hhh.hhh.hh"),
    "ceremony": ("f..f..f.f...f.f.", "..s...s...s..ss."),
    "trance": ("k...k.s.k...k.s.", "..h...h...h...h."),
    "slow": ("f.......f...f...", "........s......."),
}


class Song:
    def __init__(self, bpm, bars):
        self.step = 60.0 / bpm / 4
        self.total = bars * 16
        self.buf = np.zeros(int(self.total * self.step * SR) + SR)

    def add(self, at_step, sig, gain):
        i = int(at_step * self.step * SR)
        n = min(len(sig), len(self.buf) - i)
        if n > 0:
            self.buf[i:i + n] += sig[:n] * gain

    def finish(self):
        n = int(self.total * self.step * SR)
        out = self.buf[:n].copy()
        tail = self.buf[n:]
        out[:len(tail)] += tail           # tails wrap, so the loop is seamless
        d = int(self.step * 3 * SR)       # one soft echo
        out[d:] += out[:-d] * 0.18
        out[:d] += out[-d:] * 0.18
        out = np.tanh(out * 1.1)
        return out / (np.abs(out).max() + 1e-9) * 0.82


def compose(seed, bpm, root, scale, style, lead="lead", riff=None, theme=False, bars=32,
            prog=None, gtr=True):
    r = random.Random(seed)
    s = Song(bpm, bars)
    sc = SCALES[scale]

    def deg(d, octave=0):
        return root + 12 * (octave + d // len(sc)) + sc[d % len(sc)]

    prog = prog or r.choice([[0, 0, 5, 6], [0, 3, 0, 1], [0, 5, 3, 4], [0, 1, 0, 6], [0, 6, 5, 1]])
    riffs = [riff or r.choice(BASS_RIFFS), r.choice(BASS_RIFFS)]
    kicks, hats = DRUMS[style]
    cache = {}

    def cn(v, m, steps, vib=0.0):
        k = (v, m, steps, vib)
        if k not in cache:
            cache[k] = note(v, m, steps * s.step, vib)
        return cache[k]

    kit = {k: drum(v) for k, v in {"k": "kick", "s": "snare", "h": "hat", "t": "tom", "f": "frame"}.items()}
    shaker = drum("sistrum")
    motif = [[(r.choice([0, 1, 2, 4, 4, 2, 6, 7]), r.choice([2, 2, 4, 3, 1])) for _ in range(12)] for _ in range(3)]
    for bar in range(bars):
        at = bar * 16
        chord = prog[(bar // 2) % len(prog)]
        section = (bar // 8) % 4     # intro-ish, verse, chorus, bridge
        fill = bar % 8 == 7
        for i in range(16):
            for ch in (kicks[i], hats[i]):
                if ch in kit:
                    s.add(at + i, kit[ch], {"k": 0.85, "s": 0.45, "h": 0.22, "t": 0.5, "f": 0.6}[ch])
            if fill and i >= 12:
                s.add(at + i, kit["t"], 0.3 + 0.1 * (i - 12))
            if style in ("ceremony", "slow") and i % 4 == 2:
                s.add(at + i, shaker, 0.5)
            x = riffs[section == 3][i]
            if x != ".":
                pitch = deg(chord, -2) + {"x": 0, "o": 12, "f": 7}[x]
                s.add(at + i, cn("bass", pitch, 1), 0.34)
        for d in (0, 2, 4):
            s.add(at, cn("pad", deg(chord + d, 0), 16), 0.055)
        if gtr and section in (2, 3):
            for i in ((0, 3, 6, 10, 12) if section == 2 else (0, 8)):
                for d in (0, 4):
                    s.add(at + i, cn("guitar", deg(chord + d, -1), 2), 0.07)
        if section == 3 or (section == 0 and theme):
            for i in range(0, 16, 2):
                s.add(at + i, cn("harp", deg(chord + [0, 2, 4, 7, 9, 7, 4, 2][i // 2], 1), 2), 0.09)
    # Melody.
    if theme:
        for start in range(8 * 16, bars * 16 - 15, 8 * 16):
            pos = start
            for d, beats in MINHAPI:
                st = int(beats * 4)
                if pos + st > min(start + 8 * 16, bars * 16):
                    break
                s.add(pos, cn(lead, deg(d, 1), st, 1.0), 0.22)
                pos += st
    else:
        for bar in range(4, bars, 2):
            section = (bar // 8) % 4
            if section == 3 and bar % 4:
                continue
            pos = bar * 16
            end = pos + 30
            chord = prog[(bar // 2) % len(prog)]
            for d, st in motif[0 if section == 1 else 1 if section == 2 else 2]:
                if pos >= end:
                    break
                st = min(st, end - pos)
                if r.random() > 0.12:
                    s.add(pos, cn(lead, deg(chord + d, 1 if section != 2 else 2), st, 1.0), 0.16 if section != 2 else 0.13)
                pos += st
    return s.finish()


def write_wav(path, data, sr=SR):
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes((np.clip(data, -1, 1) * 32000).astype(np.int16).tobytes())


def write_ogg(path, data):
    with tempfile.TemporaryDirectory() as d:
        wav = pathlib.Path(d) / "a.wav"
        write_wav(wav, data)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis",
                        "-q:a", "3", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)], check=True)


SONGS = {
    # name: seed, bpm, root, scale, drum style, extras
    "title": (1, 108, 52, "hijaz", "ceremony", dict(lead="brass", theme=True)),
    "temple": (2, 80, 50, "hijaz", "slow", dict(lead="reed", theme=True, gtr=False)),
    "menu": (3, 104, 45, "dorian", "trance", dict(lead="bell", gtr=False, bars=16)),
    "results": (4, 100, 48, "lydian", "rock", dict(lead="brass", bars=8, gtr=False)),
    "gameover": (5, 66, 45, "phrygian", "slow", dict(lead="reed", bars=8, gtr=False)),
    "nile": (11, 148, 52, "hijaz", "rock", dict(lead="reed")),
    "hyperborea": (12, 156, 50, "dorian", "drive", dict(lead="lead")),
    "agartha": (13, 132, 47, "double", "trance", dict(lead="bell")),
    "mars": (14, 150, 40, "phrygian", "industrial", dict(lead="guitar")),
    "sanctuary": (15, 126, 50, "hijaz", "rock", dict(lead="brass", theme=True)),
    "orion": (16, 160, 45, "minor", "drive", dict(lead="lead")),
    "saturn": (17, 144, 38, "locrian", "industrial", dict(lead="guitar")),
    "coast": (18, 158, 48, "lydian", "rock", dict(lead="lead")),
    "mantid": (19, 138, 43, "double", "industrial", dict(lead="bell")),
    "terran": (20, 146, 45, "minor", "rock", dict(lead="guitar")),
    "veil": (21, 136, 44, "double", "trance", dict(lead="reed")),
    "liberation": (22, 164, 52, "hijaz", "drive", dict(lead="brass", theme=True)),
}


def sfx():
    def noise(d):
        return RNG.uniform(-1, 1, int(d * SR))

    def lp(x, k):
        return np.convolve(x, np.ones(k) / k, "same")

    def tone(f, d, dec=8.0, mod=0.0, ratio=1.0):
        t = t_axis(d)
        f = np.broadcast_to(f, t.shape) if np.isscalar(f) else f
        ph = 2 * np.pi * np.cumsum(f) / SR
        return np.sin(ph + mod * np.sin(ph * ratio)) * np.exp(-t * dec)

    def mix(*parts):
        n = max(len(p) for p in parts)
        out = np.zeros(n)
        for p in parts:
            out[:len(p)] += p
        return out / (np.abs(out).max() + 1e-9) * 0.9

    def sweep(a, b, d):
        return np.linspace(a, b, int(d * SR))

    def seq(notes, step, v="bell"):
        out = np.zeros(int((len(notes) * step + 0.3) * SR))
        for i, m in enumerate(notes):
            y = note(v, m, step + 0.25)
            j = int(i * step * SR)
            out[j:j + len(y)] += y[:len(out) - j]
        return mix(out)

    # A seamless engine loop: a whole number of cycles of a lumpy four-stroke pulse.
    t = t_axis(1.0)
    f = 55.0
    eng = (np.tanh(3 * np.sin(2 * np.pi * f * t + 2.2 * np.sin(2 * np.pi * f / 2 * t))) * 0.6
           + 0.3 * np.sin(2 * np.pi * f * 2 * t + np.sin(2 * np.pi * f * 3 * t))
           + 0.12 * lp(noise(1.0), 6) * (np.sin(2 * np.pi * f * t) > 0.3))
    fx = {
        "engine": eng * 0.7,
        "hit": mix(lp(noise(0.12), 5) * np.exp(-t_axis(0.12) * 30) * 2, tone(sweep(220, 60, 0.12), 0.12, 20)),
        "kick": mix(tone(sweep(150, 40, 0.2), 0.2, 14, 2.0), lp(noise(0.1), 9) * np.exp(-t_axis(0.1) * 40)),
        "swing": mix(np.diff(noise(0.14), prepend=0) * np.sin(np.pi * t_axis(0.14) / 0.14)),
        "block": mix(tone(900, 0.14, 24, 4.0, 2.71), noise(0.03) * 0.4),
        "zap": mix(tone(sweep(1400, 200, 0.22), 0.22, 9, 6.0, 1.41)),
        "crash": mix(lp(noise(0.9), 4) * np.exp(-t_axis(0.9) * 5) * 2, tone(sweep(130, 30, 0.6), 0.6, 6, 3.0),
                     tone(520, 0.3, 14, 7.0, 1.73) * 0.4),
        "bump": mix(tone(sweep(120, 45, 0.15), 0.15, 18, 1.0), noise(0.04) * 0.3),
        "skid": mix(lp(noise(0.35), 2) * 0.5 * np.exp(-t_axis(0.35) * 6), tone(sweep(1100, 800, 0.35), 0.35, 6, 1.5, 1.01) * 0.3),
        "pickup": seq([76, 81, 88], 0.06),
        "coin": seq([83, 90], 0.07),
        "special": seq([57, 64, 69, 76, 81], 0.07, "brass"),
        "move": mix(tone(660, 0.05, 40)),
        "select": seq([69, 76], 0.05, "harp"),
        "deny": mix(np.tanh(3 * tone(110, 0.2, 6))),
        "count": mix(tone(440, 0.25, 8, 1.0, 2.0)),
        "go": mix(tone(880, 0.5, 4, 1.0, 2.0)),
        "finish": seq([64, 68, 71, 76, 71, 76], 0.12, "brass"),
        "land": mix(tone(sweep(100, 40, 0.14), 0.14, 16), lp(noise(0.14), 12) * np.exp(-t_axis(0.14) * 22)),
        "siren": mix(tone(600 + 220 * np.sin(2 * np.pi * 2 * t_axis(1.0)), 1.0, 0.0, 1.0, 2.0)),
    }
    return fx


def main():
    MUSIC.mkdir(parents=True, exist_ok=True)
    SFX.mkdir(parents=True, exist_ok=True)
    for name, (seed, bpm, root, scale, style, extra) in SONGS.items():
        write_ogg(MUSIC / f"{name}.ogg", compose(seed, bpm, root, scale, style, **extra))
    for name, data in sfx().items():
        write_wav(SFX / f"{name}.wav", data)
    print("audio built")


if __name__ == "__main__":
    main()
