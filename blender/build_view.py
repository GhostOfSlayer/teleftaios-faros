"""Builds the last picture of the game: the whole island seen from the sea, with everyone's place on it.

Run:  python blender/build_view.py OUT_DIR
Each place is there twice: past_NAME stands whole, with its lamps, and now_NAME is what the years left of it.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faros_lib import *
from faros_lib import R, C, TAU
from faros_props import *

C.update(dome=(.03, .17, .48), sand=(.40, .34, .23))
always = Group("always")
S = .46                                                       # everything is built life size, then made small
PLACES = dict(home=(2.6, 3.25, -3.9), orchard=(-3.9, 2.05, -3.0), cafe=(-.9, .75, -.9), school=(3.5, 1.65, -1.9), chapel=(6.5, .5, .6), boat=(-6.2, .3, .7))
LIGHT = (-1.7, 4.55, -6.2)

# ---------------------------------------------------------------- the ground, flat wherever something stands
def h_at(x, z):
    d = math.hypot((x - .3) / 7.4, (z + 4.2) / 6.0); h = 5.0 * (1 - smooth(.12, 1.0, d)) - .5 if d < 1 else -1.4
    h += .35 * noise.noise(Vector((x * .5, z * .5, 2)))
    for (px, py, pz), rx, rz in ((PLACES["home"], 1.5, 1.0), (PLACES["orchard"], 1.7, 1.0), (PLACES["cafe"], 1.7, .95), (PLACES["school"], 1.6, .9), (LIGHT, 1.2, 1.1)):
        k = 1 - smooth(.8, 1.35, max(abs(x - px) / rx, abs(z - pz) / rz)); h = h * (1 - k) + py * k
    for n, r in (("chapel", 1.35), ("boat", 1.25)):
        px, py, pz = PLACES[n]; k = 1 - smooth(.75, 1.15, math.hypot((x - px) / r, (z - pz) / (r * .8))); h = max(h, -1.4 + (py + 1.4) * k)
    return h
Q = .36; nx, nz = 48, 34; V = [[(-8.4 + i * Q + R.uniform(-.09, .09), 0, -10.2 + j * Q + R.uniform(-.09, .09)) for i in range(nx + 1)] for j in range(nz + 1)]
V = [[(x, h_at(x, z) + R.uniform(-.02, .02), z) for x, _, z in row] for row in V]
def tri(a, b, c):
    n = (Vector(b) - Vector(a)).cross(Vector(c) - Vector(a)).normalized()
    if n.y < 0: b, c, n = c, b, -n
    y = (a[1] + b[1] + c[1]) / 3
    if y < -1.1: return
    always.tri(a, b, c, tint(pick("rock", "rock2") if n.y < .72 or y < 0 else pick("dry", "dry2", "grass") if n.y < .9 else pick("dry", "moss", "grass"), .15))
for j in range(nz):
    for i in range(nx):
        a, b, c, d = V[j][i], V[j][i + 1], V[j + 1][i], V[j + 1][i + 1]
        if (i + j) % 2: tri(a, b, c); tri(b, c, d)
        else: tri(a, b, d); tri(a, c, d)
for _ in range(150):
    a = R.uniform(0, TAU); x, z = .3 + 7.1 * math.cos(a), -4.2 + 5.7 * math.sin(a); blob(always, (x, R.uniform(-.75, -.2), z), R.uniform(.25, .6), pick("rock", "rock2"), .75, .25)
for n, r in (("chapel", 1.3), ("boat", 1.2)):
    for _ in range(34): a = R.uniform(0, TAU); px, py, pz = PLACES[n]; blob(always, (px + r * math.cos(a), R.uniform(-.7, .05), pz + r * .8 * math.sin(a)), R.uniform(.2, .42), pick("rock", "rock2"), .75, .25)

def mini(g, n, at, s=S): g.v[n:] = [(x * s + at[0], y * s + at[1], z * s + at[2]) for x, y, z in g.v[n:]]
n = len(always.v); LAMP = lighthouse(always, 0, 0, 0); mini(always, n, LIGHT, .52); lg = groups["lamp"]; mini(lg, 0, (0, 0, 0), .52); LAMP = tuple(p * .52 + q for p, q in zip(LAMP, LIGHT)); lg.o = LAMP
for a, b in (("home", "school"), ("cafe", "school"), ("orchard", "cafe")):                # paths between the houses
    p, q = PLACES[a], PLACES[b]
    for k in range(9): t = (k + .5) / 9; x, z = p[0] + (q[0] - p[0]) * t, p[2] + .7 + (q[2] - p[2]) * t; blob(always, (x, h_at(x, z), z), .16, C["dirtnow"], .2, .2, sx=1.5)

# ---------------------------------------------------------------- everyone's place, whole and fallen
def house(g, w, h, d, col, door, wins, roof="tiles", dc="blue"):
    holes = [(door, door + .75, 0, 1.55)] + [(x, x + .75, .8, 1.5) for x in wins]
    wall(g, -w / 2, w / 2, 0, 0, h, C[col], holes); bx(g, -w / 2, w / 2, 0, h, -d, -d + .2, C[col])
    for x in (-w / 2, w / 2 - .2): bx(g, x, x + .2, 0, h, -d, -.2, C[col])
    bx(g, door, door + .75, 0, 1.55, -.14, -.07, C[dc])
    for x in wins: window(g, x, x + .75, .8, 1.5, 0, True, dc)
    if roof == "tiles":
        for f, z0 in ((False, .25), (True, -d - .25)): tiles(g, -w / 2 - .2, w / 2 + .2, h - .08, h + .85, z0, -d / 2, f, 6, .42)
        for x in (-w / 2, w / 2 - .12): P = [(x, h, 0), (x, h, -d), (x, h + .8, -d / 2)]; g.poly(P, C[col]); g.poly(P[::-1], C[col]); P = [(a + .12, b, c) for a, b, c in P]; g.poly(P, C[col]); g.poly(P[::-1], C[col])
    else: bx(g, -w / 2 - .08, w / 2 + .08, h, h + .25, -d - .08, .08, C["lime"])
def ruin(g, w, h, d, seed):
    stone_face(g, True, -w / 2, w / 2, 0, 0, h, STONES, .4, .04, jag(seed, .3, h * .8)); stone_face(g, True, -w / 2, w / 2, -d, 0, h, STONES, .4, .03, jag(seed + 3, .6, h))
    for x in (-w / 2 + .1, w / 2 - .1): stone_face(g, False, -d, 0, x, 0, h, STONES, .4, .03, jag(seed + x, .4, h * .9))
    rubble(g, -w / 2, w / 2, 0, -d + .3, .6, 26, .32)
def lantern(g, x, z, y=0, h=1.5): rod(g, (x, y, z), (x, y + h, z), .04, C["iron"], 5); box(g, (x, y + h + .16, z), (.22, .32, .22), C["glass"], emit=1.0); cone(g, (x, y + h + .32, z), .19, .01, .16, C["iron"], 4)
def place(name):
    p, q = Group("past_" + name), Group("now_" + name); return p, q
def done(p, q, name):
    for g in (p, q): mini(g, 0, (0, 0, 0)); g.o = PLACES[name]

p, q = place("home"); house(p, 4.6, 2.1, 2.8, "white", -.5, (-1.8, 1.05)); bx(p, .9, 1.35, 2.2, 3.4, -1.9, -1.5, C["white"]); pot(p, -2.0, 0, .5, 1.3); pot(p, .6, 0, .5, 1.2); lantern(p, 2.8, .5)
table(p, -2.9, 0, .7); chair(p, -3.5, 0, .7, 1.5, C["blue2"]); ruin(q, 4.6, 2.2, 2.8, 2); done(p, q, "home")
p, q = place("orchard")
for g, cols, hole in ((p, ("warmstone", "warmstone2"), 0), (q, STONES, .12)): stone_face(g, True, -3.4, 3.4, 1.1, -.1, .75, cols, hole=hole, top=None if g is p else jag(4, .1, .8))
for x, z in ((-2.4, -.6), (-.7, -.9), (2.7, -.4)): tree(p, x, 0, z, .95, fruit="lemon"); tree(q, x, 0, z, .9, False)
house_at = len(p.v); house(p, 2.0, 1.7, 1.5, "white", -.8, (.1,), "flat", "leaf2"); p.v[house_at:] = [(x + 1.1, y, z - .9) for x, y, z in p.v[house_at:]]
m = len(q.v); ruin(q, 2.0, 1.6, 1.5, 7); q.v[m:] = [(x + 1.1, y, z - .9) for x, y, z in q.v[m:]]; lantern(p, -.1, .4); done(p, q, "orchard")
p, q = place("cafe"); house(p, 5.4, 2.4, 3.0, "ochre", -.4, (-2.2, -1.3, .9, 1.7), "flat")
for k in range(9): x = -2.7 + k * .6; g0 = [(x, 2.0, .0), (x + .6, 2.0, .0), (x + .6, 1.65, 1.1), (x, 1.65, 1.1)][::-1]; p.poly(g0, C["clothr" if k % 2 else "cloth"]); p.poly(g0[::-1], C["clothr" if k % 2 else "cloth"])
for x in (-2.0, 1.6): table(p, x, 0, 1.0); chair(p, x - .6, 0, 1.0, 1.4, C["blue2"]); chair(p, x + .6, 0, 1.0, -1.4, C["blue2"])
lantern(p, 3.2, .6); lantern(p, -3.1, .6); ruin(q, 5.4, 2.4, 3.0, 11); done(p, q, "cafe")
p, q = place("school"); house(p, 5.2, 2.2, 2.8, "white", -2.1, (-.9, .3, 1.5), dc="clothr")
for x in (-2.5, -1.65): bx(p, x, x + .16, 2.2, 3.5, -.3, -.05, C["white"])
bx(p, -2.55, -1.44, 3.5, 3.68, -.36, 0, C["white"]); cone(p, (-1.99, 2.85, -.17), .24, .1, .4, C["brass"], 9); lantern(p, 2.9, .5); bx(p, -.4, 1.4, 0, .4, .7, 1.05, C["wood2"]); ruin(q, 5.2, 2.2, 2.8, 17); done(p, q, "school")
p, q = place("chapel"); house(p, 3.0, 2.0, 2.6, "white", -.95, (.35,), "flat"); cone(p, (.2, 2.25, -1.3), .95, .92, .4, C["white"], 12)
for k in range(4): a0, a1 = k * math.pi / 8, (k + 1) * math.pi / 8; cone(p, (.2, 2.65 + 1.0 * math.sin(a0), -1.3), 1.0 * math.cos(a0), max(1.0 * math.cos(a1), .0001), math.sin(a1) - math.sin(a0), C["dome"], 12, caps=False)
bx(p, .16, .24, 3.6, 4.2, -1.34, -1.26, C["white"]); bx(p, .0, .4, 3.9, 3.98, -1.34, -1.26, C["white"]); lantern(p, -1.5, .7); lantern(p, 1.7, .5); ruin(q, 3.0, 2.0, 2.6, 23)
for k in range(3): cone(q, (.4 + k * .5, .1, .4 + .2 * k), .4, .25, .35, C["dome"], 5, 0, (.5, k, .4))
done(p, q, "chapel")
p, q = place("boat")
def hull(g, cols, gaps, lean):
    N, L = 9, 2.3
    def P(t, h, s): w = .82 * (1 - abs(t) ** 2.6) * (.45 + .55 * h) + .02; a, b, c = rot((t * L, h * (.8 + .32 * t * t), s * w), lean, .12, 0); return (a, b + .1, c)
    hs = (0, .35, .75, 1.0)
    for s in (-1, 1):
        for i in range(N):
            t0, t1 = -1 + 2 * i / N, -1 + 2 * (i + 1) / N
            for k in range(3):
                if R.random() < gaps: continue
                f = [P(t0, hs[k], s), P(t1, hs[k], s), P(t1, hs[k + 1], s), P(t0, hs[k + 1], s)]; f = f if s > 0 else f[::-1]; g.poly(f, tint(C[cols[k]], .07)); g.poly(f[::-1], C[cols[0]])
hull(p, ("wood2", "white", "blue2"), 0, 0); rod(p, (.5, .3, 0), (.5, 3.4, 0), .06, C["wood"], 6); rod(p, (.45, 2.9, .05), (-1.2, 1.7, .1), .06, C["cloth"], 6); lantern(p, 1.95, -.2, .9, .6); lantern(p, -2.4, .8)
hull(q, ("rot", "rot", "rot"), .28, .5); rod(q, (.4, .3, .2), (1.7, 1.0, 1.4), .06, C["rot"], 5); done(p, q, "boat")
for x, z, s in ((-5.0, -4.4, .5), (5.4, -4.2, .55), (.6, -3.0, .4), (-2.6, -5.0, .45), (4.6, -5.6, .5)): tree(always, x, h_at(x, z) - .05, z, s, True, ("plane", "plane2"), trunk="bark")

names = list(PLACES); L = lambda n, x, y, z: tuple(o + q * S for o, q in zip(PLACES[n], (x, y, z)))
bake(sys.argv[1], "view", ["always"] + ["now_" + n for n in names], ["always"] + ["past_" + n for n in names], ["always"],
     [(L("home", -1.4, 1.1, .5), .55), (L("home", 1.4, 1.1, .5), .55), (L("home", 2.8, 1.6, .7), .5), (L("orchard", -.1, 1.6, .6), .7), (L("orchard", 1.5, 1.1, -.5), .5), (L("cafe", -1.5, 1.1, .5), .6), (L("cafe", 1.7, 1.1, .5), .6), (L("cafe", 3.2, 1.6, .8), .5), (L("cafe", -3.1, 1.6, .8), .5),
      (L("school", -.2, 1.1, .5), .6), (L("school", 1.6, 1.1, .5), .6), (L("school", 2.9, 1.6, .7), .5), (L("chapel", .7, 1.1, .5), .6), (L("chapel", -1.5, 1.6, .9), .6), (L("chapel", 1.7, 1.6, .7), .5), (L("boat", 1.95, 1.7, .1), .6), (L("boat", -2.4, 1.6, 1.0), .6)], dict(lamp=LAMP, stations={}))
