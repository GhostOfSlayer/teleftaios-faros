"""Builds the harbour of the last night. It stands left of the first night's island, and uses the same lamp.

Run:  python blender/build_harbour.py OUT_DIR
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faros_lib import *
from faros_lib import R, C, TAU
from faros_props import *

always = Group("always"); now = Group("now"); past = Group("past"); now_ground = Group("now_ground"); past_ground = Group("past_ground")
QX0, QX1, QZ, QB, T = -24.0, -14.6, -3.4, -8.6, .4            # the quay: its front edge looks at the camera

# ---------------------------------------------------------------- land behind the quay
def h_at(x, z): return T + smooth(-5.6, -8.4, z) * (1.3 + .7 * math.sin(x * .8)) + R.uniform(-.03, .03)
S = .6; nx, nz = int((QX1 - QX0 + 1.6) / S), 11; V = []
for j in range(nz + 1):
    V.append([(QX0 - .8 + i * S + R.uniform(-.13, .13), h_at(QX0 + i * S, -4.3 - j * S) - (2.6 if j == nz or i in (0, nx) else 0), -4.3 - j * S + (R.uniform(-.13, .13) if j else 0)) for i in range(nx + 1)])
def tri(a, b, c):
    n = (Vector(b) - Vector(a)).cross(Vector(c) - Vector(a)).normalized()
    if n.y < 0: b, c, n = c, b, -n
    if n.y < .6: col = tint(pick("rock", "rock2"), .15); now_ground.tri(a, b, c, col); past_ground.tri(a, b, c, tuple(q * 1.5 for q in col)); return
    now_ground.tri(a, b, c, tint(pick("dry", "dry2"), .1)); past_ground.tri(a, b, c, tint(pick("grass", "grass2"), .12))
for j in range(nz):
    for i in range(nx):
        a, b, c, d = V[j][i], V[j][i + 1], V[j + 1][i], V[j + 1][i + 1]
        if (i + j) % 2: tri(a, b, c); tri(b, c, d)
        else: tri(a, b, d); tri(a, c, d)
for _ in range(80):
    a = R.uniform(0, math.pi); x, z = -19.3 + 5.5 * math.cos(a), -5.0 - 5.6 * math.sin(a); blob(always, (x, R.uniform(-1.0, -.1), z), R.uniform(.5, 1.1), pick("rock", "rock2"), .7, .25)

# ---------------------------------------------------------------- the quay, whole and broken
x = QX0
while x < QX1 - .01:
    for k in range(2):
        z1 = QZ - k * .75
        bx(past, x + .012, x + .888, T - .2, T + R.uniform(-.01, .01), z1 - .74, z1, tint(pick("pave", "pave2"), .08))
        if not (-20.6 < x < -18.4 and k == 0) and R.random() > .12: box(now, (x + .45, T - .1 + R.uniform(-.05, .02), z1 - .37), (.87, .2, .73), tint(pick("stone", "stone2"), .1), (R.uniform(-.04, .04), R.uniform(-.05, .05), R.uniform(-.04, .04)))
    x += .9
for g, cols, hole in ((past, ("warmstone", "warmstone2"), 0), (now, ("stone", "stone2"), .06)):
    stone_face(g, True, QX0, QX1, QZ, -1.3, T - .2, cols, hole=hole); stone_face(g, False, QB + 1.4, QZ, QX0, -1.3, T - .2, cols, hole=hole)
    bx(g, QX0 + .1, QX1 - .1, -1.4, T - .21, QB + 1.0, QZ - .15, C["warmstone2" if g is past else "dark"])
rubble(now, -20.6, -18.4, -.75, -3.4, -2.4, 26, .4, .5)
for x in (-23.4, -21.2, -19.0, -16.8):
    cone(past, (x, T, QZ - .35), .14, .11, .32, C["iron"], 8); cone(past, (x, T + .3, QZ - .35), .17, .17, .07, C["iron"], 8); cone(now, (x + .1, T - .02, QZ - .4), .14, .11, .32, C["rust"], 7, 0, (.2, 0, .25))
for x in (-22.3, -17.9):
    rod(past, (x, T, QZ - .9), (x, T + 2.1, QZ - .9), .035, C["iron"], 5); box(past, (x, T + 2.25, QZ - .9), (.18, .28, .18), C["glass"], emit=1.0); cone(past, (x, T + 2.39, QZ - .9), .15, .01, .13, C["iron"], 4); rod(now, (x, T, QZ - .9), (x + .3, T + 1.4, QZ - .9), .035, C["rust"], 4)
for x, w, h, col, dc, up in ((-22.9, 2.5, 2.0, "white", "blue", .1), (-20.0, 2.7, 2.5, "ochre", "tile", .1), (-17.0, 2.4, 1.9, "white", "leaf2", .1)):      # three houses on the waterfront
    z, y = -5.5, T - .05
    bx(past, x - w / 2, x + w / 2, y, y + h, z - 1.7, z - .1, C[col]); wall(past, x - w / 2, x + w / 2, z, y, h, C[col], [(x - .8, x - .15, 0, 1.4), (x + .25, x + .8, .75, 1.35)], .1)
    bx(past, x - .8, x - .15, y, y + 1.4, z - .08, z - .03, C[dc]); window(past, x + .25, x + .8, y + .75, y + 1.35, z + .0, False, dc); tiles(past, x - w / 2 - .15, x + w / 2 + .15, y + h - .1, y + h + .55, z + .2, z - .95, False, 5); tiles(past, x - w / 2 - .15, x + w / 2 + .15, y + h - .1, y + h + .55, z - 1.95, z - .95, True, 5)
    stone_face(now, True, x - w / 2, x + w / 2, z, y, y + h, STONES, .3, .03, jag(x, .5, h * .9, y)); stone_face(now, False, z - 1.6, z, x - w / 2 + .1, y, y + h, STONES, .3, .03, jag(x + 5, .6, h * .9, y)); stone_face(now, False, z - 1.6, z, x + w / 2 - .1, y, y + h, STONES, .3, .03, jag(x + 9, .6, h * .9, y)); rubble(now, x - w / 2, x + w / 2, y, z - 1.3, z + .3, 14); pot(past, x + w / 2 - .25, y, z + .25, .9)
for x, z in ((-21.5, -4.6), (-18.4, -4.7)): box(past, (x, T + .14, z), (.42, .26, .34), C["wood2"], (0, .3, 0)); box(past, (x + .4, T + .1, z + .05), (.34, .2, .3), C["wood"], (0, -.2, 0))
rod(now, (-19.6, -1.3, -1.2), (-18.6, 1.3, -1.6), .05, C["rot"], 5); rod(now, (-22.4, -1.2, .2), (-22.9, .7, .1), .045, C["rot"], 5)      # masts of what sank here
for x, z in ((-19.2, -1.9), (-22.0, -.3)):
    for k in range(5): rod(now, (x + k * .3, -1.0, z), (x + k * .3 + .05, -.45 + .12 * math.sin(k), z + .3), .04, C["rot"], 4, r1=.02)
for p, r, n in (((-26.4, 2.0), .7, 9), ((-32.6, -.4), 1.2, 18), ((-24.8, -11.4), 1.6, 20)):     # the rocks one has to pass between
    for _ in range(n): blob(always, (p[0] + R.gauss(0, r * .55), R.uniform(-1.0, r * .35), p[1] + R.gauss(0, r * .5)), R.uniform(.4, .85) * r, pick("rock", "rock2"), .8, .25)

# ---------------------------------------------------------------- one boat with a family in it, sailing towards +x
def person(g, x, y, z, s, coat, head, hat):
    cone(g, (x, y, z), .16 * s, .09 * s, .46 * s, C[coat], 8); blob(g, (x, y + .56 * s, z), .1 * s, C["skin"], 1, .02, 2, vary=.03); blob(g, (x - .02 * s, y + .59 * s, z), .108 * s, C[head], .9, .04, 2)
    if hat: cone(g, (x, y + .62 * s, z), .16 * s, .15 * s, .02 * s, C[head], 9); cone(g, (x, y + .63 * s, z), .1 * s, .08 * s, .1 * s, C[head], 9)
def boat(name, col, trim, crew):
    g = Group(name); N = 8; L = .95
    def P(t, h, s): w = (.36 * (1 - abs(t) ** 2.6) * (.45 + .55 * h) + .012); return (t * L, -.12 + h * (.36 + .16 * t * t), s * w)
    for s in (-1, 1):
        for i in range(N):
            t0, t1 = -1 + 2 * i / N, -1 + 2 * (i + 1) / N
            for k, c in ((0, "wood2"), (1, col), (2, trim)):
                h0, h1 = (0, .3, .8, 1)[k], (0, .3, .8, 1)[k + 1]; q = [P(t0, h0, s), P(t1, h0, s), P(t1, h1, s), P(t0, h1, s)]; q = q if s > 0 else q[::-1]; g.poly(q, tint(C[c], .05)); g.poly([(a, b + .004, d - s * .022) for a, b, d in q[::-1]], C["wood"])
    for i in range(N): t0, t1 = -1 + 2 * i / N, -1 + 2 * (i + 1) / N; g.poly([P(t0, .3, 1), P(t1, .3, 1), P(t1, .3, -1), P(t0, .3, -1)], C["wood"])
    rod(g, (.16, .0, 0), (.16, 1.55, 0), .028, C["wood"], 5); t = [(.12, 1.48, 0), (.12, .5, .02), (-.78, .55, .16)]; g.poly(t, C["cloth"]); g.poly(t[::-1], C["cloth"]); rod(g, (.12, .5, .02), (-.78, .55, .16), .015, C["wood"], 4)
    for c in crew: person(g, *c)
    rod(g, (.8, .25, 0), (.8, .62, 0), .014, C["iron"], 4); box(g, (.8, .7, 0), (.1, .14, .1), C["glass"], emit=1.0); cone(g, (.8, .77, 0), .08, .01, .06, C["iron"], 4)
boat("past_boat_a", "blue2", "white", ((.42, .0, .0, .95, "coat", "coat2", True), (-.12, .0, .1, .9, "clothr", "scarf", False), (-.38, .0, -.06, .62, "clothb", "wood", False)))
boat("past_boat_b", "white", "clothr", ((.45, .0, .05, .95, "wood", "coat2", True), (-.3, .0, -.08, .95, "clothb", "cloth", False)))
boat("past_boat_c", "leaf2", "oil", ((.4, .0, .0, .9, "clothb", "white", False), (-.1, .0, .12, .6, "oil", "wood", False), (-.14, .0, -.12, .55, "clothr", "wood", False), (-.45, .0, .0, .92, "coat", "coat2", True)))

for _ in range(420):
    x, z = R.uniform(QX0, QX1), R.uniform(QB - .8, -4.8)
    if any(abs(x - c) < 1.6 and -7.4 < z < -5.1 for c in (-22.9, -20.0, -17.0)): continue
    h = T + smooth(-5.6, -8.4, z) * (1.3 + .7 * math.sin(x * .8))
    for _ in range(3): a = R.uniform(0, TAU); rod(past, (x, h - .04, z), (x + .07 * math.cos(a), h + R.uniform(.12, .27), z + .07 * math.sin(a)), .02, tint(pick("grass", "grass2", "leaf2")), 3, r1=.002)
tree(past, -15.4, T, -6.6, .95); tree(now, -15.4, T, -6.6, .95, False)
bake(sys.argv[1], "harbour", ["always", "now_ground", "now"], ["always", "past_ground", "past"], ["always", "now_ground"],
     [((x + .52, T + 1.0, -5.0), .8) for x in (-22.9, -20.0, -17.0)] + [((x, T + 2.25, QZ - .65), .8) for x in (-22.3, -17.9)], {})
