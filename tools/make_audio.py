"""Synthesises every sound of the game. Run: python tools/make_audio.py game/audio [NAME...]  (needs numpy and ffmpeg; with names it writes only those)"""
import numpy as np, subprocess, sys, os
OUT, SR, ONLY = sys.argv[1], 44100, sys.argv[2:]
rng = np.random.default_rng(5)
N = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
hz = lambda s: 440 * 2 ** ((N[s[:-1]] + 12 * (int(s[-1]) - 4) - 9) / 12)
BEAT = 60 / 80; BARS = 16; LEN = int(BARS * 3 * BEAT * SR)

def save(name, x, peak, br="96k"):
    if ONLY and name not in ONLY: return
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
# walls stand up out of the ground: a low breath of stone, and one string after another, higher and higher
n = int(4.2 * SR); t = np.arange(n) / SR; x = noise(4.2, lambda f: (f > 35) / (1 + (f / 190) ** 1.6)) * np.sin(np.pi * np.minimum(1, t / 3.4)) ** 1.4 * .55 * (.8 + .2 * np.sin(TAU * 7 * t + 2 * np.sin(TAU * 1.1 * t)))
for k, nn in enumerate(("A2", "E3", "A3", "C4", "E4", "A4", "B4", "C5", "E5", "A5", "C6", "E6")): p = pluck(hz(nn), 2.4, .30 + .02 * k, .52 - .022 * k); i = int((.25 + 2.5 * (k / 11) ** .85) * SR); x[i:i + len(p)] += p[:n - i]
save("rise", verb(np.concatenate([x, np.zeros(SR)]), 2.8, .7), .6, "88k")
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

# ---------------------------------------------------------------- one more instrument for every place that is given light
def melody():                                 # start and length in seconds of every note of the lullaby
    t = 0
    for n, d in MEL:
        if n: yield t * BEAT, d * BEAT, hz(n)
        t += d

# the coffee house: a bouzouki that trembles on the long notes and answers with low strings
x = np.zeros(LEN)
for t, d, f in melody():
    k = max(1, int(d / .094)) if d > 1 else 1
    for i in range(k): add(x, t + i * d / k + rng.uniform(0, .006), pluck(f, .9, .95, (.62 if i == 0 else .26 + .12 * np.sin(np.pi * i / k)))); add(x, t + i * d / k + .004, pluck(f * 2.004, .7, .8, .20 if i == 0 else .09))
for b, c in enumerate(CH):
    c = c.split(); add(x, b * 3 * BEAT, pluck(hz(c[0]), 1.6, .5, .7))
    for q in (1, 2):
        for i, n in enumerate(c[1:]): add(x, (b * 3 + q) * BEAT + .012 * i, pluck(hz(n), .7, .7, .3))
save("cafe", verb(x, 1.3, .3), .5, "104k")

# the school: a music box, a little late, like someone learning the tune
def bell_tone(f, d, k=5.0): n = int(d * SR); t = np.arange(n) / SR; return (np.sin(TAU * f * t) * np.exp(-t * k * .5) + .45 * np.sin(TAU * f * 3.01 * t) * np.exp(-t * k * 1.6) + .18 * np.sin(TAU * f * 6.3 * t) * np.exp(-t * k * 4)) * np.minimum(1, t / .002)
x = np.zeros(LEN)
for t, d, f in melody(): add(x, t + rng.uniform(.01, .05), bell_tone(f * 2, 2.2, 3.2) * .6)
for b, c in enumerate(CH):
    c = c.split()
    for q, i in ((0, 1), (1, 2), (2, 3)): add(x, (b * 3 + q) * BEAT + .02, bell_tone(hz(c[i]) * 2, 1.4, 5) * .2)
save("school", verb(x, 1.8, .45), .42, "96k")

# the orchard: a shepherd's flute with breath in it, slow turns between the notes
f = np.zeros(LEN); a = np.zeros(LEN); last = hz("E5")
for t, d, g in melody():
    i, j = int(t * SR), int((t + d) * SR); g *= 2 if g < 500 else 1; m = int(.05 * SR); f[i:] = g; f[i:i + m] = np.linspace(last, g, m); last = g
    if d > 1.4: q = int(.09 * SR); w = i + int(.02 * SR); f[w:w + q] = g * 1.122
    e = np.ones(j - i); r = int(.07 * SR); e[:r] = np.linspace(.3, 1, r); q = min(int(.3 * SR), (j - i) // 2); e[-q:] *= np.linspace(1, .15, q); a[i:j] = e
a = shape(a, lambda q: np.exp(-(q / 11) ** 2)); vib = np.sin(TAU * 4.7 * np.arange(LEN) / SR)
ph = np.cumsum(f * (1 + .005 * vib)) / SR * TAU
v = np.sin(ph) + .22 * np.sin(2 * ph) + .09 * np.sin(3 * ph) + .45 * shape(rng.standard_normal(LEN), lambda q: np.exp(-((q - 1500) / 1100) ** 2))
save("orchard", verb(v * a * (1 + .12 * vib), 2.2, .5), .4, "96k")

# the chapel: a few low voices holding the harmony, and a far bell
x = np.zeros(LEN)
for b, c in enumerate(CH):
    n_ = int(3 * BEAT * 1.35 * SR); t = np.arange(n_) / SR; e = np.sin(np.pi * np.arange(n_) / n_) ** .8
    for i, n in enumerate(c.split()):
        for k in range(3):
            g = hz(n) * (1 + .003 * (k - 1)); p = np.cumsum(g * (1 + .004 * np.sin(TAU * (4.6 + .3 * k) * t + k * 2 + i))) / SR * TAU
            add(x, b * 3 * BEAT, e * (.5 if i else .8) * (np.sin(p) + .5 * np.sin(2 * p) + .30 * np.sin(3 * p) + .16 * np.sin(4 * p) + .05 * np.sin(5 * p)) / 3)
for b in (0, 8): add(x, b * 3 * BEAT, 1.1 * bell_tone(hz("A3"), 6, 1.2))
save("chapel", verb(x, 3.6, .9), .42, "96k")

# the boat: a small accordion, two reeds a hair apart
x = np.zeros(LEN)
def reed(f, d, amp):
    n = int((d + .12) * SR); t = np.arange(n) / SR; e = np.minimum(1, t / .07) * np.minimum(1, (d + .12 - t) / .14)
    return amp * e * sum(sum(np.sin(TAU * f * q * k * t + k) / k ** 1.35 for k in range(1, 9) if f * k < 7000) for q in (1, 1.0045)) * (1 + .06 * np.sin(TAU * 3.1 * t))
for t, d, f in melody(): add(x, t, reed(f, d, .5))
for b, c in enumerate(CH):
    c = c.split(); add(x, b * 3 * BEAT, reed(hz(c[0]), BEAT * .8, .42))
    for q in (1, 2):
        for n in c[1:]: add(x, (b * 3 + q) * BEAT, reed(hz(n), BEAT * .42, .13))
save("boat", verb(shape(x, lambda q: 1 / (1 + (q / 2600) ** 2)), 1.6, .35), .42, "96k")

x = np.zeros(int(1.5 * SR))
for t0, d, c in ((0, .16, 3100), (.22, .10, 3500), (.37, .20, 2900), (.66, .12, 3400), (.86, .22, 3000)): q = noise(d, bp(c, 900)); q *= np.sin(np.pi * np.arange(len(q)) / len(q)) ** .6; i = int(t0 * SR); x[i:i + len(q)] += q
save("chalk", x, .2, "64k")
n = int(1.9 * SR); t = np.arange(n) / SR; x = noise(1.9, bp(240, 200)) * (.6 + .4 * np.sin(TAU * 9 * t)) + .25 * np.sin(TAU * (900 + 120 * np.sin(TAU * 2.2 * t)) * t) * np.maximum(0, np.sin(TAU * 2.2 * t)) ** 6; save("roll", x * np.sin(np.pi * t / 1.9) ** .5, .35, "64k")
n = int(2.6 * SR); t = np.arange(n) / SR; x = noise(2.6, bp(1100, 700)) * (.5 + .5 * np.sin(TAU * 13 * t + 3 * np.sin(TAU * 1.7 * t))) + .5 * np.sin(np.cumsum(420 + 160 * t + 90 * np.sin(TAU * 11 * t)) / SR * TAU) * (np.sin(TAU * 11 * t) > .5); save("pour", x * np.minimum(1, t / .3) * np.minimum(1, (2.6 - t) / .5), .22, "64k")
save("bell", verb(np.concatenate([bell_tone(hz("E5"), 3.5, 1.6), np.zeros(SR)]), 2.6, .6), .4, "80k")

# the scales of Markos: an old iron beam groans as it tips, its chains rattle, and it comes to rest with a knock
n = int(1.7 * SR); t = np.arange(n) / SR; fr = 150 + 70 * np.sin(np.pi * t / 1.7) ** 2 + 9 * np.sin(TAU * 13 * t)
x = shape(np.sign(np.sin(np.cumsum(fr) / SR * TAU)) * (.35 + .65 * np.maximum(0, np.sin(TAU * 19 * t + 2 * np.sin(TAU * 1.3 * t)))), bp(760, 420)) * np.sin(np.pi * np.minimum(1, t / 1.25)) ** .8 * .8
for t0 in np.sort(rng.uniform(.1, 1.35, 13)): p = bell_tone(rng.uniform(2300, 4200), .16, 42) * rng.uniform(.05, .16); i = int(t0 * SR); x[i:i + len(p)] += p[:n - i]
p = bell_tone(196, .42, 9) * .5; q = noise(.1, bp(500, 350)) * env(int(.1 * SR), .001, 50) * .6; i = int(1.22 * SR); x[i:i + len(p)] += p[:n - i]; x[i:i + len(q)] += q
save("scales", x, .34, "64k")
n = int(.7 * SR); x = np.zeros(n)                          # the pin goes home
for t0, f0, a0 in ((0, 1150, .5), (.13, 780, 1.0)): p = bell_tone(f0, .5, 13) * a0; i = int(t0 * SR); x[i:i + len(p)] += p[:n - i]; q = noise(.06, bp(1800, 900)) * env(int(.06 * SR), .001, 80) * .5; x[i:i + len(q)] += q
save("pin", x, .34, "64k")

# the log to the chapel: the water takes the barrels, the wood groans on its chain, and the barrels knock against each other
n = int(2.1 * SR); t = np.arange(n) / SR
x = noise(2.1, bp(620, 520)) * np.sin(np.pi * np.minimum(1, t / 1.9)) ** 1.6 * (.75 + .25 * np.sin(TAU * 5 * t + 2 * np.sin(TAU * .9 * t))) * .55
fr = 82 + 46 * np.sin(np.pi * np.minimum(1, t / 1.6)) ** 2 + 6 * np.sin(TAU * 9 * t)
x += shape(np.sign(np.sin(np.cumsum(fr) / SR * TAU)) * np.maximum(0, np.sin(TAU * 14 * t + 2.5 * np.sin(TAU * 1.1 * t))) ** 2, bp(380, 210)) * np.sin(np.pi * np.minimum(1, t / 1.6)) * .85
for t0, f0, a0 in ((.95, 128, .55), (1.32, 146, .9), (1.52, 119, .5)): m = int(.3 * SR); q = np.sin(TAU * f0 * np.arange(m) / SR * (1 + .12 * np.exp(-np.arange(m) / 900))) * env(m, .002, 15) * a0; k = noise(.05, bp(700, 500)) * env(int(.05 * SR), .001, 70) * a0 * .5; i = int(t0 * SR); x[i:i + m] += q; x[i:i + len(k)] += k
save("log", x * np.minimum(1, (2.1 - t) / .25), .34, "64k")

# people one cannot make out: talk behind a wall, without words. Syllables of a throat through three resonances.
def murmur(secs, voices, seed):
    dice = np.random.default_rng(seed); n = int(secs * SR); out = np.zeros(n)
    vowels = ((700, 1150, 2500), (480, 1700, 2450), (320, 2100, 2800), (520, 900, 2400), (350, 780, 2300))
    for base, amp, big, start in voices:
        t0 = start
        while t0 < secs - 1.5:
            for _ in range(dice.integers(3, 9)):                  # one breath
                d = dice.uniform(.11, .24); m = int((d + .06) * SR); t = np.arange(m) / SR
                f = base * (1 + .10 * np.sin(TAU * dice.uniform(.3, .9) * (t0 + t)) + dice.uniform(-.07, .07)); ph = np.cumsum(f * (1 - .10 * t / d)) / SR * TAU
                v = sum(np.sin(k * ph) / k ** 1.1 for k in range(1, 26)); w = vowels[dice.integers(5)]
                v = shape(v, lambda q: sum(a * np.exp(-((q - c * big) / (90 + .07 * c)) ** 2) for c, a in zip(w, (1, .42, .16))))
                add(out, t0, amp * v * np.sin(np.pi * np.arange(m) / m) ** .7); t0 += d
            t0 += dice.uniform(.5, 2.4)
    return out
wall = lambda q: 1 / (1 + (q / 850) ** 2)                      # heard through a wall
save("talk", verb(shape(murmur(24, ((112, 1, 1, .2), (94, .9, .95, 2.1), (135, .6, 1.05, 5.0)), 3), wall), 1.2, .5), .42, "64k")
save("kids", verb(shape(murmur(22, ((330, .8, 1.32, .3), (375, .7, 1.4, 1.6), (300, .6, 1.3, 4.2), (410, .5, 1.42, 7.0)), 8), lambda q: 1 / (1 + (q / 1500) ** 2)), 1.6, .6), .34, "64k")
save("prayer", verb(shape(murmur(24, ((208, .8, 1.15, .4), (186, .7, 1.12, 3.0)), 14), lambda q: 1 / (1 + (q / 1100) ** 2)), 3.4, .9), .34, "64k")
# an old man whistles the tune while he waters
x = np.zeros(LEN)
for t, d, f in melody():
    f = f * 2; n = int((d + .05) * SR); t_ = np.arange(n) / SR
    g = f * (1 - .03 * np.exp(-t_ / .05) + .010 * np.sin(TAU * 5.6 * t_) * np.minimum(1, t_ / .3)); p = np.cumsum(g) / SR * TAU
    add(x, t, (np.sin(p) + .06 * np.sin(2 * p) + .05 * noise(n / SR + .001, bp(f, 500))[:n]) * np.minimum(1, t_ / .06) * np.minimum(1, (n / SR - t_) / .12))
save("whistle", verb(x, 2.4, .6), .26, "72k")
