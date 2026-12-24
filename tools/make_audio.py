"""Synthesises every sound of the game. Run: python tools/make_audio.py game/audio  (needs numpy and ffmpeg)"""
import numpy as np, subprocess, sys, os
OUT, SR = sys.argv[1], 44100
rng = np.random.default_rng(5)
N = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
hz = lambda s: 440 * 2 ** ((N[s[:-1]] + 12 * (int(s[-1]) - 4) - 9) / 12)
BEAT = 60 / 80; BARS = 16; LEN = int(BARS * 3 * BEAT * SR)

def save(name, x, peak, br="96k"):
    x = np.atleast_2d(x); x = x / (np.abs(x).max() + 1e-9) * peak
    raw = (x.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(x.shape[0]), "-i", "-", "-c:a", "libvorbis", "-b:a", br, f"{OUT}/{name}.ogg"], input=raw, check=True)

def shape(x, f):                              # filter in the frequency domain; the result loops seamlessly
    X = np.fft.rfft(x); return np.fft.irfft(X * f(np.fft.rfftfreq(len(x), 1 / SR)), len(x))
def add(buf, t, x):                           # tails wrap round, so the loop has no seam
    i = int(t * SR) % len(buf); idx = (i + np.arange(len(x))) % len(buf); np.add.at(buf, idx, x)
def verb(x, secs=2.2, mix=.35):
    out = []
    for _ in range(2):
        n = int(secs * SR); ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.9 / secs); ir = shape(ir, lambda f: 1 / (1 + (f / 2600) ** 2) * (f > 120))
        pad = np.zeros(len(x)); pad[:min(n, len(x))] = ir[:len(x)] / np.sqrt((ir ** 2).sum())
        out.append(x + mix * np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(pad), len(x)))
    return np.array(out)

def pluck(f, d, bright=.5, amp=1.0):          # lute-like string
    n = int(d * SR); t = np.arange(n) / SR; x = np.zeros(n)
    for k in range(1, 14):
        if f * k > 9000: break
        x += np.sin(TAU * f * k * np.sqrt(1 + 1e-4 * k * k) * t) * abs(np.sin(k * np.pi * .21)) / k ** (1.9 - bright) * np.exp(-t * (1.1 + .55 * k))
    x[:90] *= np.linspace(0, 1, 90); x[-400:] *= np.linspace(1, 0, 400); return amp * x
TAU = 2 * np.pi

CH = ["A2 E3 A3 C4", "A2 E3 A3 C4", "F2 C3 F3 A3", "C3 G3 C4 E4", "D3 A3 D4 F4", "A2 E3 A3 C4", "E2 B2 E3 G#3", "E2 B2 E3 G#3",
      "A2 E3 A3 C4", "C3 G3 C4 E4", "G2 D3 G3 B3", "F2 C3 F3 A3", "D3 A3 D4 F4", "E2 B2 E3 G#3", "A2 E3 A3 C4", "A2 E3 A3 C4"]
MEL = [("E4", 2), ("A4", 1), ("B4", 1.5), ("C5", .5), ("B4", 1), ("A4", 2), ("G4", 1), ("E4", 3), ("F4", 2), ("A4", 1), ("E4", 2), ("C4", 1), ("D4", 1), ("E4", 1), ("F4", 1), ("E4", 3),
       ("E4", 1), ("A4", 1), ("C5", 1), ("E5", 2), ("D5", 1), ("D5", 1), ("C5", 1), ("B4", 1), ("C5", 1.5), ("B4", .5), ("A4", 1), ("A4", 1), ("F4", 1), ("D4", 1), ("E4", 2), ("G#4", 1), ("A4", 3), (None, 3)]
assert sum(d for _, d in MEL) == BARS * 3

# the lullaby, heard only where the light falls
x = np.zeros(LEN)
for b, c in enumerate(CH):
    c = c.split(); t0 = b * 3 * BEAT
    for k, i in enumerate((0, 1, 2, 3, 2, 1)): add(x, t0 + k * BEAT / 2 + rng.uniform(0, .012), pluck(hz(c[i]), 3.2, .25, .34 if k else .55))
t = 0
for n, d in MEL:
    if n: add(x, t * BEAT + rng.uniform(0, .015), pluck(hz(n), 3.6, .62, .95)); add(x, t * BEAT + .012, pluck(hz(n) * 1.003, 3.6, .5, .35))
    t += d
save("lullaby", verb(x, 2.4, .5), .62, "112k")

# someone humming the same tune inside the house
f = np.zeros(LEN); a = np.zeros(LEN); t = 0; last = hz("E4") / 2
for n, d in MEL:
    i, j = int(t * BEAT * SR), int((t + d) * BEAT * SR)
    if n:
        g = hz(n) / 2 * 2; m = min(j - i, int(.09 * SR)); f[i:j] = g; f[i:i + m] = np.linspace(last, g, m); last = g
        e = np.ones(j - i); r = int(.10 * SR); e[:r] = np.linspace(.25, 1, r); q = min(int(.28 * SR), (j - i) // 2); e[-q:] = np.linspace(1, .2, q); a[i:j] = e
    else: f[i:j] = last
    t += d
a[int((BARS - 1) * 3 * BEAT * SR):] = 0; a = shape(a, lambda q: np.exp(-(q / 9) ** 2)); tt = np.arange(LEN) / SR
ph = np.cumsum(f * (1 + .0065 * np.sin(TAU * 5.1 * tt) + .002 * np.sin(TAU * .37 * tt))) / SR * TAU
v = sum(np.sin(k * ph) * w for k, w in ((1, 1), (2, .38), (3, .14), (4, .05))) + .05 * shape(rng.standard_normal(LEN), lambda q: np.exp(-((q - 700) / 500) ** 2)) * 6
save("hum", verb(v * a, 1.1, .45), .5, "80k")

# the empty island: a low breath under everything
x = np.zeros(LEN)
for b in range(0, BARS, 4):
    for n, w in (("A2", 1), ("E3", .6), (("A3", "C4", "B3", "G3")[b // 4], .35), ("A1", .8)):
        n_ = int(4 * 3 * BEAT * 1.5 * SR); tt = np.arange(n_) / SR; e = np.sin(np.pi * np.arange(n_) / n_) ** 1.5
        add(x, b * 3 * BEAT, w * e * sum(np.sin(TAU * hz(n) * (1 + d) * tt + p) for d, p in ((0, 0), (.0022, 1), (-.0019, 2))))
save("drone", verb(x, 3.5, .8), .42, "80k")

L = 26 * SR; tt = np.arange(L) / SR
sea = []
for c in range(2):
    s = shape(rng.standard_normal(L), lambda f: (f > 40) / (1 + (f / 380) ** 1.5)); h = shape(rng.standard_normal(L), lambda f: (f > 900) / (1 + (f / 3200) ** 2))
    w = .5 + .5 * np.sin(TAU * tt * 4 / 26 + c * .5); w2 = .5 + .5 * np.sin(TAU * tt * 3 / 26 + 2 + c * .7)
    sea.append(s / s.std() * (.35 + .5 * w ** 2 + .3 * w2 ** 3) + h / h.std() * (.05 + .32 * w ** 5 + .22 * w2 ** 7))
save("sea", np.array(sea), .5, "96k")

def noise(d, f): x = shape(rng.standard_normal(int(d * SR)), f); return x / np.abs(x).max()
def env(n, a, k): t = np.arange(n) / SR; return np.minimum(1, t / a) * np.exp(-t * k)
def bp(c, w): return lambda f: np.exp(-((f - c) / w) ** 2)
for i in range(3):
    x = noise(.16, bp(900 + 160 * i, 700)); save(f"step_stone{i}", x * env(len(x), .002, 42) + .5 * np.sin(TAU * 95 * np.arange(len(x)) / SR) * env(len(x), .002, 50), .32, "64k")
    x = noise(.2, bp(2600 + 300 * i, 1700)); save(f"step_grass{i}", x * env(len(x), .02, 26), .2, "64k")
x = noise(.07, bp(2100, 900)); n = len(x); save("click", x * env(n, .001, 90) + .6 * np.sin(TAU * 620 * np.arange(n) / SR) * env(n, .001, 80), .35, "64k")
n = int(3.4 * SR); t = np.arange(n) / SR; x = noise(3.4, lambda f: (f > 60) / (1 + (f / 900) ** 1.2)) * np.minimum(1, t / .5) * np.exp(-np.maximum(0, t - .5) * 1.7)
ch = np.zeros(n)
for k, nn in enumerate(("A3", "E4", "A4", "C5", "E5", "A5")): p = pluck(hz(nn), 2.6, .4, .5); i = int((.35 + .11 * k) * SR); ch[i:i + len(p)] += p[:n - i]
save("ignite", verb(np.concatenate([.8 * x + ch, np.zeros(SR)]), 2.4, .6), .7)
n = int(.6 * SR); x = np.zeros(n)
for t0 in (0, .13, .3): q = noise(.12, bp(420, 330)) * env(int(.12 * SR), .001, 45); i = int(t0 * SR); x[i:i + len(q)] += q
save("locked", x, .55, "64k")
n = int(1.1 * SR); t = np.arange(n) / SR; fr = 210 + 90 * np.sin(TAU * 1.1 * t) + 25 * np.sin(TAU * 17 * t); x = np.sign(np.sin(np.cumsum(fr) / SR * TAU)) * (.5 + .5 * np.sin(TAU * 23 * t)); x = shape(x, bp(900, 700)) * np.sin(np.pi * t / 1.1) ** .7
save("door", x + .0, .22, "64k")
x = noise(.5, bp(4200, 2600)); t = np.arange(len(x)) / SR; save("paper", x * (np.exp(-((t - .08) / .05) ** 2) + .7 * np.exp(-((t - .28) / .07) ** 2)), .25, "64k")
n = int(2.4 * SR); t = np.arange(n) / SR; x = noise(2.4, bp(160, 130)) * (.5 + .5 * np.sin(TAU * 24 * t)) ** 2 * (.55 + .45 * np.sin(TAU * .85 * t - 1.3)); save("purr", x * np.minimum(1, (2.4 - t) / .4) * np.minimum(1, t / .3), .5, "64k")
x = np.zeros(int(4.5 * SR))
for k, nn in enumerate(("E5", "A5", "B5")): p = pluck(hz(nn), 3, .3, .5); i = int(k * .28 * SR); x[i:i + len(p)] += p
save("answer", verb(x, 3, .9), .4)
