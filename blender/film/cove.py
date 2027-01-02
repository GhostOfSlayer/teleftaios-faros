"""What the third night and the rock share: islets that stand in a sea the light can lower, and the bed between them."""
import old
from old import *
from kit import detail

SEA_Y = -.1                                                  # the water of now
def ground(space, x0, x1, z0, z1, land_h, edge, dx, sand):
    """In place of the old ground. What is under -0.35 belongs to both times."""
    def h(x, z):
        y = land_h(x, z); s = smooth(-1.55, -.9, y) * (1 - smooth(.10, .33, y)) if y < 2 else 0.
        for hx, hz in ((.35, 0), (-.35, 0), (0, .35), (0, -.35)): s = max(s, .8 * smooth(.5, 1.1, abs(land_h(x + hx, z + hz) - y)))
        if s > 0:                                            # broken rock where the land falls
            k = .46 * n3(x * .9, z * .9, 7) + .26 * (1 - 2 * abs(n3(x * 1.7, z * 1.7, 9))) - .10 + .10 * n3(x * 3.1, z * 3.1, 2); q = (y + k) * 2.1; f = math.floor(q); y += s * mix(k, (f + smooth(.45, .95, q - f)) / 2.1 - y, .55)
        if y < -1.2: y += .07 * n3(x * .5, z * .5, 1) + .05 * n3(x * 1.7, z * 1.7, 5)
        else: y += .016 * n3(x * 2.7, z * 2.7, 4) + .005 * n3(x * 7, z * 7, 2)
        return y - 3.0 * min(1, edge(x + .8 * n3(x * .6, z * .6, 8), z + .7 * n3(x * .6, z * .6, 3)))
    under = lambda x, z: h(x, z) < -.35
    old.sheet(("always",), x0, x1, z0, z1, dx, h, lambda x, z, n: under(x, z) and edge(x, z) < .9, lambda n: "seabed"); old.sheet(old.GROUND, x0, x1, z0, z1, dx, h, lambda x, z, n: not under(x, z), lambda n: "ground_" + n.split("_")[0]); return h
def path_mask(sand): return lambda p: (min(1, sand(p[0], p[2]) + .15 * n3(p[0] * 1.6, p[2] * 1.6, 5)) if p[1] < 1.2 else 0., smooth(.20, .02, p[1]) * .95, 0)

def weed(g, x, y, z):
    """Sea grass and brown weed that lies down when the water has gone."""
    lie = (R.gauss(.5, .5), R.gauss(.2, .5)); tall = R.random() < .6; c = ("leaf", tuple(q * R.uniform(.8, 1.3) for q in ((.055, .115, .045) if tall else (.15, .13, .045)))); V, Q = [], []
    for _ in range(18 if tall else 12):
        a = R.uniform(0, TAU); r = .13 * math.sqrt(R.random()); L = R.uniform(.25, .55) if tall else R.uniform(.15, .3); w = .012 if tall else .024; d = Vector((lie[0] + .5 * math.cos(a), 0, lie[1] + .5 * math.sin(a))); d.normalize(); s = Vector((-d.z, 0, d.x)); p = Vector((x + r * math.cos(a), y - .02, z + r * math.sin(a))); o = len(V); n = 4
        for i in range(n + 1): t = i / n; q = p + d * L * (t ** 1.2) * .85 + Vector((0, L * .55 * math.sin(min(1, t * 1.25) * math.pi * .72), 0)); k = w * (1 - t ** 3) + .002; V += [tuple(q - s * k), tuple(q + s * k)]
        for i in range(n): Q.append((o + 2 * i, o + 2 * i + 1, o + 2 * i + 3, o + 2 * i + 2)); Q.append(Q[-1][::-1])
    g.add(V, Q, c, True)
def star(g, x, y, z):
    t = R.uniform(0, 1); k = R.uniform(.8, 1.3)
    with piece():
        for i in range(5): a = t + i * TAU / 5; tube(g, [(x, y + .035 * k, z), (x + .09 * k * math.cos(a), y + .038 * k, z + .09 * k * math.sin(a)), (x + .17 * k * math.cos(a + .1), y + .008, z + .17 * k * math.sin(a + .1))], [.045 * k, .032 * k, .010 * k], ("plain", tuple(q * R.uniform(.8, 1.2) for q in (.55, .15, .055))), 7)
def urchin(g, x, y, z):
    V, Q = [], []
    for _ in range(46): d = Vector((R.gauss(0, 1), abs(R.gauss(0, 1)) + .1, R.gauss(0, 1))).normalized(); s = d.orthogonal().normalized() * .004; o = len(V); p = Vector((x, y + .03, z)); V += [tuple(p + d * .04 + s), tuple(p + d * .04 - s), tuple(p + d * .125)]; Q += [(o, o + 1, o + 2), (o + 2, o + 1, o)]
    g.add(V, Q, ("plain", (.03, .022, .04)), True); kit.ball(g, (x, y + .03, z), .055, ("plain", (.035, .025, .045)), .8, sub=2)
def shell(g, x, y, z): lathe(g, (x, y + .02, z), crisp([(.001, 0), (.045, 0), (.055, .02), (.03, .06), (.018, .10), (.001, .14)], .006), ("plain", tuple(q * R.uniform(.8, 1.1) for q in (.72, .60, .50))), 12, rotm(1.2, R.uniform(0, 6), 0))
def pool(g, x, y, z, r):
    """Water the sea has left behind: a dark mirror, level."""
    o = R.uniform(0, 99); P = [(x + r * (1 + .35 * n3(math.cos(a) * 1.2 + o, math.sin(a) * 1.2)) * math.cos(a), y, z - .62 * r * (1 + .35 * n3(math.cos(a) * 1.2 + o, math.sin(a) * 1.2)) * math.sin(a)) for a in (k * TAU / 26 for k in range(26))]; g.add([(x, y, z)] + P, [(0, i + 1, (i + 1) % 26 + 1) for i in range(26)], ("pool", (1, 1, 1)))

def caique(g, c, L, W, H, broken, cols, N=22, band=("paint", (.50, .13, .09)), pid=True):
    """A double ended wooden boat of overlapping planks. c: the middle of its keel; L: half its length."""
    M = rotm(.5 if broken else 0, 0, .03) ; rows = len(cols)
    sec = lambda t, h: (W * (1 - abs(t) ** 2.6) * (.45 + .55 * h ** .8) + .02, h * (H + .32 * H / .72 * t * t))
    def P(t, h, s, off=0.): w, y = sec(t, h); x = t * L * (.90 + .10 * h); return tuple(M @ np.array((x, y, s * (w + off))) + np.array(c))
    for s in (-1, 1):
        for k in range(rows):
            h0, h1 = k / rows, (k + 1.10) / rows; cuts = [(0., 1.)]
            if broken:
                cuts = [(a, a + .33) for a in (0., .335, .67) if R.random() > .17 and not (s > 0 and k > rows * .3 and a == .335)]
            for a, b in cuts:
                n = max(3, int(N * (b - a))); c_ = (cols[k][0], tuple(q * R.uniform(.9, 1.08) for q in cols[k][1])); f = lambda u, v: P(-1 + 2 * mix(a, b, u), mix(h0, min(h1, 1.02), v), s, .012 * (k % 2)); fi = lambda u, v: P(-1 + 2 * mix(a, b, u), mix(h0, min(h1, 1.02), v), s, .012 * (k % 2) - .03)
                with piece(): grid(g, n, 1, f, c_, flip=s < 0); grid(g, n, 1, fi, ("wood", (.38, .27, .17)) if not broken else ("oldwood", (.30, .27, .25)), flip=s > 0); grid(g, n, 1, lambda u, v: P(-1 + 2 * mix(a, b, u), min(h1, 1.02), s, .012 * (k % 2) - .03 * v), c_, flip=s < 0)
        if not broken: tube(g, [P(-1 + 2 * u / 24, 1.0, s, .03) for u in range(25)], .034, band, 7)
        for i in range(1, 12): t = -1 + 2 * i / 12; tube(g, [P(t, h, s * .96, -.03) for h in (.04, .3, .6, .97)], .022, ("wood", (.30, .21, .13)) if not broken else ("oldwood", (.28, .25, .23)), 6)
    for t in (-1, 1): tube(g, [P(t, h, 1, -.02) for h in (.0, .4, .8, 1.12)], [.05, .045, .045, .04], ("wood", (.34, .23, .14)) if not broken else ("oldwood", (.3, .27, .25)), 9)
    return P, sec, M

def fallen(g, land_h, n, x0, x1, z0, z1, lo, hi, top, side=False):
    """Fallen rocks along a shore, so that it does not end in a straight wall. Never higher than top. side: x0, x1 run along z."""
    for i in range(n):
        x = mix(x0, x1, (i + R.random()) / n)
        if n3(x * .9, z0 * 2, 31) < -.28: continue
        z = R.uniform(z0, z1); s = lo * .6 + (hi * 1.45 - lo * .6) * R.random() ** 1.8; X, Z = (z, x) if side else (x, z); y = min(land_h(X, Z) + s * R.uniform(-.1, .15), top - s * .42)
        kit.boulder(g, (X, y, Z), (s * R.uniform(1., 1.35), s * R.uniform(.7, .95), s), "rock")
