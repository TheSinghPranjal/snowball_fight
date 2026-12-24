"""Synthesises every sound effect and music loop. All original, no samples.

Run from the project root: python3 tool/generate_audio.py
Needs numpy, and ffmpeg for the MP3 music.
"""
import os, subprocess, sys, tempfile, wave
from concurrent.futures import ProcessPoolExecutor
import numpy as np

SR = 44100
rng = np.random.default_rng(7)

def t(sec): return np.arange(int(SR * sec)) / SR
def env(n, a=0.005, d=6.0):
    x = np.arange(n) / SR
    return np.minimum(1, x / a) * np.exp(-d * x)
def sweep(f0, f1, sec, shape=1.0):
    x = np.linspace(0, 1, int(SR * sec)) ** shape
    return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * x) / SR)
def noise(sec): return rng.standard_normal(int(SR * sec))
def lowpass(x, fc):
    spec = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(spec / (1 + (f / fc) ** 4), len(x))
def bandpass(x, lo, hi):
    return lowpass(x, hi) - lowpass(x, lo)
def bell(freq, sec, d=5.0):
    x = t(sec)
    y = sum(a * np.sin(2 * np.pi * freq * m * x) * np.exp(-d * m ** .7 * x)
            for m, a in [(1, 1), (2, .35), (3, .18), (4.2, .08)])
    return y * np.minimum(1, x / .004)
def mix(*parts):
    n = max(int(SR * at) + len(y) for at, y in parts); out = np.zeros(n)
    for at, y in parts:
        i = int(SR * at); out[i:i + len(y)] += y
    return out
def hz(m): return 440 * 2 ** ((m - 69) / 12)

def write(path, y, peak):
    fade = min(len(y), int(SR * .01)); y = y.copy(); y[-fade:] *= np.linspace(1, 0, fade)
    y = np.clip(y / (np.abs(y).max() + 1e-9) * peak, -1, 1)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((y * 32767).astype("<i2").tobytes())

def sfx():
    def crunch(sec, lo, hi, d): return bandpass(noise(sec), lo, hi) * env(int(SR * sec), .004, d)
    s = {
        "prepare": (mix((0, crunch(.09, 900, 4500, 30)), (.09, crunch(.12, 700, 3800, 26))), .3),
        "throw": (bandpass(noise(.26), 500, 2600) * np.sin(np.linspace(0, np.pi, int(SR * .26))) ** 2 + .25 * sweep(420, 820, .26) * np.sin(np.linspace(0, np.pi, int(SR * .26))) ** 2, .4),
        "impact": (mix((0, crunch(.22, 250, 3000, 20)), (0, .8 * sweep(210, 80, .16) * env(int(SR * .16), .003, 18))), .5),
        "step": (crunch(.09, 1200, 5200, 38), .18),
        "dodge": (sweep(320, 900, .2, .7) * np.sin(np.linspace(0, np.pi, int(SR * .2))) + .4 * bandpass(noise(.2), 900, 4000) * np.sin(np.linspace(0, np.pi, int(SR * .2))), .32),
        "hurt": (mix((0, sweep(520, 300, .13) * env(int(SR * .13), .005, 9)), (.12, sweep(380, 240, .17) * env(int(SR * .17), .005, 9))), .3),
        "aurora": (mix(*[(i * .11, bell(hz(n), 1.3, 3)) for i, n in enumerate([72, 76, 79, 83, 86, 91])]), .45),
        "dragon": (mix((0, bandpass(noise(1.4), 300, 1500) * np.sin(np.linspace(0, np.pi, int(SR * 1.4))) ** 2 * .7), *[(.2 + i * .16, bell(hz(n), .9, 4) * .7) for i, n in enumerate([67, 71, 74, 79, 83])]), .45),
        "icicle": (mix((0, lowpass(noise(1.5), 500) * np.sin(np.linspace(0, np.pi, int(SR * 1.5)))), *[(.35 + i * .07, bell(hz(n), .5, 9) * .8) for i, n in enumerate([96, 91, 98, 88, 93, 86, 95, 84, 91])]), .45),
        "coin": (mix((0, bell(hz(83), .15, 9)), (.08, bell(hz(88), .5, 7))), .38),
        "click": (sweep(620, 880, .06) * env(int(SR * .06), .003, 38), .25),
        "victory": (mix(*[(at, bell(hz(n), 1.1, 3.4)) for at, n in [(0, 72), (.14, 76), (.28, 79), (.42, 84), (.62, 79), (.76, 84), (.76, 88), (.76, 91)]]), .5),
        "defeat": (mix(*[(at, bell(hz(n), .9, 4)) for at, n in [(0, 72), (.22, 69), (.44, 67), (.7, 72)]]), .36),
        "purchase": (mix((0, bell(hz(79), .3, 8)), (.09, bell(hz(84), .3, 8)), (.18, bell(hz(91), .7, 5))), .4),
        "achievement": (mix(*[(i * .09, bell(hz(n), 1, 4)) for i, n in enumerate([76, 79, 84, 88, 91])]), .45),
        "shield": (mix((0, sweep(500, 1000, .22) * env(int(SR * .22), .02, 7)), (.1, bell(hz(86), .6, 6))), .34),
    }
    for k, (y, p) in s.items(): write(f"assets/audio/sfx/{k}.wav", y, p)
    return f"{len(s)} effects"

# name: (bpm, chords as root/quality, melody scale degrees per beat-half, octave, swing)
SONGS = {
    "home":    (104, ["C", "Am", "F", "G"], [0, 2, 4, 2, 5, 4, 2, -9, 1, 2, 4, 7, 4, 2, 1, -9]),
    "village": (118, ["C", "F", "C", "G"], [4, 2, 4, 5, 4, -9, 2, 0, 2, 4, 5, 4, 2, 1, 0, -9]),
    "forest":  (110, ["Dm", "G", "C", "Am"], [1, 3, 5, -9, 4, 3, 1, 3, 2, 4, 6, 4, 5, -9, 3, -9]),
    "bay":     (124, ["F", "C", "G", "C"], [5, 5, 4, 2, 3, -9, 4, 5, 7, 5, 4, 2, 4, -9, 2, 0]),
    "castle":  (112, ["Am", "F", "C", "G"], [5, 7, 9, 7, 5, 4, 5, -9, 4, 5, 7, 5, 4, 2, 1, 2]),
    "boss":    (138, ["Am", "G", "F", "G"], [5, 5, 7, 5, 9, 7, 5, 4, 5, 5, 4, 2, 4, 5, 4, -9]),
}
CH = {"C": (48, 0, 4, 7), "F": (53, 0, 4, 7), "G": (55, 0, 4, 7), "Am": (57, 0, 3, 7), "Dm": (50, 0, 3, 7)}
SCALE = [0, 2, 4, 5, 7, 9, 11]
def degree(d): return 72 + 12 * (d // 7) + SCALE[d % 7]

def song(name):
    bpm, chords, tune = SONGS[name]
    beat = 60 / bpm; bars = 16
    total = int(SR * beat * 4 * bars); out = np.zeros(total)
    def put(at, y, g):
        # Tails wrap to the start, so the loop point is seamless.
        i = int(SR * at) % total; idx = (i + np.arange(len(y))) % total
        np.add.at(out, idx, y * g)
    r = np.random.default_rng(len(name) * 13)
    for bar in range(bars):
        c = CH[chords[bar % 4]]; b0 = bar * 4 * beat; part = bar // 4
        for k in (0, 2):
            x = t(beat * 1.6); f = hz(c[0] - 12 + (7 if k == 2 else 0))
            put(b0 + k * beat, (np.sin(2 * np.pi * f * x) + .3 * np.sin(4 * np.pi * f * x)) * env(len(x), .01, 3.2), .32)
        for k in range(8):
            put(b0 + k * beat / 2, bell(hz(c[0] + 12 + c[1 + [0, 2, 1, 2][k % 4]]), .5, 8), .11)
        for k in range(8):
            d = tune[(bar * 8 + k) % 16]
            if d == -9 or (part == 2 and k % 2): continue
            if part == 3 and k == 7: d += 1
            put(b0 + k * beat / 2, bell(hz(degree(d)), 1.0, 4.2), .24)
            if part in (1, 3) and k % 4 == 0: put(b0 + k * beat / 2, bell(hz(degree(d + 2)), 1.0, 4.6), .11)
        for k in range(4):
            j = bandpass(r.standard_normal(int(SR * .07)), 5000, 11000) * env(int(SR * .07), .002, 45)
            put(b0 + (k + .5) * beat, j, .10)
            if name == "boss" or part % 2:
                put(b0 + k * beat, sweep(130, 60, .12) * env(int(SR * .12), .003, 20), .22 if name == "boss" else .13)
    out = lowpass(out, 9000)
    tmp = os.path.join(tempfile.mkdtemp(), name + ".wav"); write(tmp, out, .55)
    dst = f"assets/audio/music/{name}.mp3"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-b:a", "80k", dst], check=True)
    os.remove(tmp)
    return f"{name}: {total/SR:.0f}s {os.path.getsize(dst)//1024}KB"

if __name__ == "__main__":
    with ProcessPoolExecutor(5) as ex:
        jobs = [ex.submit(sfx)] + [ex.submit(song, n) for n in SONGS]
        for j in jobs: print(j.result())
