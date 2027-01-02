"""The last picture: the whole island seen from the sea, with everyone's place on it. Layout: blender/build_view.py.
No beam here. Every place is there whole and fallen, both under the moon; the lamps of the whole ones are baked apart, so that each can be lit alone."""
import mats, kit, old
mats.FLOORS[:] = [0.]; old.CUT = None
from old import *
VIEW = True
def mini(g, n, at, s=.46):
    for i in range(n, len(g.parts)):
        v, f, m, t, *rest = g.parts[i]
        if m == "pane": t = (t[0] * s + SHIFT[0], t[1] * s + SHIFT[1], t[2] * s)
        if m == "tower": t = (at[1] + .22 * s - .22, 1 / s, 1)
        g.parts[i] = (np.asarray(v) * s + np.array(at), f, m, t, *rest)
SHIFT = [0, 0, 0]
old.tree.__defaults__ = (*old.tree.__defaults__[:6], 210, .115, 9, None)       # seen from far: fewer leaves, larger
def done(PLACES):
    def f(p, q, name):
        SHIFT[:] = PLACES[name]
        for g in (p, q): mini(g, 0, (0, 0, 0)); g.o = PLACES[name]
    return f
def move(g, n, d): g.parts[n:] = [(np.asarray(p[0]) + np.array(d), *p[1:]) for p in g.parts[n:]]
LAND = Group("always_ground"); H = {}
def sand(x, z):
    k = 0.
    for a, b in PATHS:
        p, q = PL[a], PL[b]; u = np.array((q[0] - p[0], q[2] - p[2])); w = np.array((x - p[0], z - p[2] - .45)); t = min(1, max(0, w @ u / (u @ u))); k = max(k, smooth(.24, .10, math.hypot(*(w - u * t)) + .07 * n3(x * 2, z * 2)))
    for n in ("home", "cafe", "school"): k = max(k, smooth(1.5, 1.1, math.hypot(x - PL[n][0], (z - PL[n][2] - .25) * 2.6)))
    return k
PL = {}; PATHS = (("home", "school"), ("cafe", "school"), ("orchard", "cafe"), ("cafe", "chapel"), ("cafe", "boat"), ("orchard", "light"), ("light", "home"))
def ground_mask(p): return (min(1, sand(p[0], p[2])), smooth(.9, .3, p[1]) * .8, 0)
def land(h_at, PLACES):
    PL.update(PLACES); PL["light"] = (-1.7, 4.55, -6.2)
    def h(x, z):
        y = h_at(x, z); g = .12; st = math.hypot(h_at(x + g, z) - y, h_at(x, z + g) - y) / g; s = smooth(.75, 1.5, st) * smooth(-1.3, -.9, y); near = min(math.hypot(x - p[0], (z - p[2] + .3)) for p in PLACES.values()); s *= smooth(.9, 1.4, near); y = old.ledges(y, x * 1.7, z * 1.7, s, .95)
        return y + .03 * n3(x * 3, z * 3, 4) + .012 * n3(x * 9, z * 9, 2)
    H["h"] = h; old.sheet(("always_ground",), -8.8, 9.2, -10.6, 2.3, .105, h, lambda x, z, n: max(h_at(x + a, z + b) for a in (-.06, .06) for b in (-.06, .06)) > -1.25, lambda n: "ground_past")
def steps(always, PLACES):
    """Whitewashed steps from door to door."""
    for a, b in PATHS:
        p, q = PL[a], PL[b]; L = math.hypot(q[0] - p[0], q[2] - p[2]); n = int(L / .105); w = Vector((-(q[2] - p[2]) / L, 0, (q[0] - p[0]) / L))
        for k in range(n):
            t = (k + .5) / n; o = .10 * math.sin(t * 7 + p[0]); x, z = mix(p[0], q[0], t) + w.x * o, mix(p[2], q[2], t) + .45 + w.z * o; y = H["h"](x, z)
            if y < .05: continue
            rbox(always, (x, y + .012, z), (.30 + .05 * R.random(), .07, .135), ("slab", tuple(R.uniform(.95, 1.35) * c for c in (1.1, 1.06, .98))), rotm(0, math.atan2(w.x, w.z) + math.pi / 2 + R.gauss(0, .07)), .012)
def bushes(always, h_at):
    steps(always, PL)
    """Maquis, cypresses by the chapel road, terraces of dry stone."""
    import random
    r = random.Random(5); k = 0
    while k < 240:
        x, z = r.uniform(-6.6, 7.2), r.uniform(-9.5, .6); y = h_at(x, z)
        if y < .35 or sand(x, z) > .1 or min(max(abs(x - p[0]) / 1.9, abs(z - p[2] + .5) / 1.15) for n, p in PL.items() if n != "light") < 1: continue
        s = r.uniform(.10, .26); wind(y, .6, .25); leaves(always, (x, y + s * .5, z), s, ("leaf", (.13, .165, .065)) if k % 3 else ("leaf", (.20, .22, .09)), int(24 + 330 * s), .075, "leaf", .2); still(); k += 1
    for x, z, t in ((5.15, -.85, 1.25), (5.55, -.55, 1.05), (1.35, -2.9, 1.35), (-5.4, -3.3, 1.2)):
        y = h_at(x, z); wind(y, 1.5, .25)
        for q in range(9): leaves(always, (x, y + .12 + t * q / 9, z), .17 * (1 - q / 9) ** .7 + .03, ("leaf", (.055, .085, .035)), 40, .055, "leaf", .2)
        still(); rod_(always, (x, y - .05, z), (x, y + .3, z), .03, ("bark", (1, 1, 1)))
    k = 0
    while k < 520:                                           # the rock comes through wherever the land is steep
        x, z = r.uniform(-7.4, 8.0), r.uniform(-9.6, 1.4); y = H["h"](x, z); e = .15; gx, gz = H["h"](x + e, z) - y, H["h"](x, z + e) - y
        if y < (.1 if k % 4 == 0 else .7) or math.hypot(gx, gz) / e < .8 or gz > 0 and k % 3 or sand(x, z) > .05 or min(max(abs(x - p[0]) / 1.25, abs(z - p[2] + .6) / .72) for p in PL.values()) < 1: continue
        s = r.uniform(.14, .44) * (1 if k % 5 else 1.5)
        if k % 4 == 3: wind(y, .6, .25); leaves(always, (x, y + .04, z + .05), s * .62, ("leaf", (.13, .165, .065)) if k % 8 == 3 else ("leaf", (.20, .22, .09)), int(20 + 150 * s), .070, "leaf", .2); still(); k += 1; continue
        kit.boulder(always, (x, y - s * .10, z), (s * 1.35, s * r.uniform(.6, 1.0), s), ("rock", (1.15, 1.1, 1.02)), 2 if s < .25 else 3, rotm(r.uniform(-.3, .3), r.uniform(0, 6), r.uniform(-.3, .3))); k += 1
    k = 0
    while k < 210:                                           # a wall of rock seen from above is thin: it needs its own share
        x, z = r.uniform(-6.6, 7.4), r.uniform(-8.0, 1.2); y = H["h"](x, z); e = .08; gz = (H["h"](x, z + e) - y) / e
        if y < .5 or gz > -1.7 or sand(x, z) > .05 or min(max(abs(x - p[0]) / 1.1, abs(z - p[2]) / .55) for p in PL.values()) < 1: continue
        k += 1; s = r.uniform(.12, .36) * (1 if k % 6 else 1.5)
        if k % 3 == 0: wind(y, .6, .25); leaves(always, (x, y + .03, z + .07), s * .7, ("leaf", (.13, .165, .065)) if k % 2 else ("leaf", (.20, .22, .09)), int(20 + 170 * s), .070, "leaf", .2); still(); continue
        kit.boulder(always, (x, y, z + s * .1), (s * 1.3, s * r.uniform(.7, 1.1), s * .9), ("rock", (1.15, 1.1, 1.02)), 2 if s < .25 else 3, rotm(r.uniform(-.3, .3), r.uniform(0, 6), r.uniform(-.3, .3)))
    for x0, x1, z, t in ((-2.6, 1.4, -2.35, .24), (-2.0, 1.9, -3.3, .26), (-3.0, 1.6, -6.2, .28), (-1.9, 1.0, -7.1, .26), (1.2, 4.6, -5.55, .24)):
        x = x0
        while x < x1: w = r.uniform(.12, .26); zz = z + .15 * math.sin(x * 1.3); y = h_at(x, zz); [kit.stone(always, (x, y + .03 + .1 * q, zz), (w, .11, .14), ("stone", (.95, .92, .86)), rotm(0, r.gauss(0, .1)), 2) for q in range(int(t / .1))]; x += w
space = run("build_view", [
    ("Q = .36; nx, nz", "for _ in range(150):", "land(h_at, PLACES)\n"),
    ("def mini(g, n, at, s=S)", "\n", ""),
    ("n = len(always.v)", ";", "n = len(always.parts)"),
    ("for a, b in ((\"home\", \"school\")", "# ----", "bushes(always, h_at)\n"),
    ("def done(p, q, name):", "p, q = place(\"home\")", "done = done_(PLACES)\n"),
    ("house_at = len(p.v)", ";", "house_at = len(p.parts)"), ("p.v[house_at:] =", "\n", "move(p, house_at, (1.1, 0, -.9))"),
    ("m = len(q.v)", ";", "m = len(q.parts)"), ("q.v[m:] =", ";", "move(q, m, (1.1, 0, -.9))"),
], {}, dict(land=land, mini=mini, done_=done, move=move, bushes=bushes))
def grass(n, seed=9):
    import random
    r = random.Random(seed); out = []; h_at = space["h_at"]
    while len(out) < n:
        x, z = r.uniform(-7, 7.6), r.uniform(-9.8, 1.5); y = h_at(x, z)
        if y < .25 or sand(x, z) > .25 or y < .9 and r.random() < .6 or min(max(abs(x - p[0]) / 1.5, abs(z - p[2] + .6) / .75) for n_, p in PL.items() if n_ != "light") < 1: continue
        if r.random() > .5 + .6 * n3(x * .8, z * .8, 12): continue
        out.append((x, H["h"](x, z) - .01, z, .5 * r.uniform(.7, 1.3), 1 if r.random() < .12 else 0))
    return out
GRASS = 5200
LIGHTS = [(p, 2.4, .06) for p, _ in old.BAKED["lights"]]
INFO = dict(lamp=space["LAMP"], stations={}, homes={n: list(p) for n, p in PL.items() if n != "light"})
def zone(c): return "out"
EYES = [(x, y, z) for x in (-10, -5, 0, 5, 9) for y, z in ((6.5, 20), (9.5, 31), (5, 16))]
SIZES = dict(out=3072, always=4096)
SEA = dict(x0=-14., z0=-15., w=29., h=21.)
ROOMS = []; MOVING = (); STRIP = 1000.; FLOOR_Y = 0.; GLOW = []
def floor_at(c): return 0.
def held(c): return True
def wall_stones(g): pass
