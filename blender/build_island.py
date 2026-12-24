"""Builds every model of the first night in Blender.

Run:  python blender/build_island.py OUT_DIR
Writes OUT_DIR/island.blend (to open in Blender) and OUT_DIR/meshes.bin + meshes.json
(read by tools/import_meshes.gd in Godot).

Coordinates here are the game's: x right, y up, z towards the camera.
Vertex colour rgb = colour x ambient occlusion, alpha = baked warm light (1 on lamps and glass).
"""
import bpy, bmesh, json, math, random, struct, sys, os
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

OUT = sys.argv[1]
R = random.Random(11)
TAU = math.tau
TERR = 1.5                      # height of the house terrace

C = dict(
    white=(.80, .76, .68), lime=(.70, .70, .68), red=(.45, .05, .03), tile=(.55, .13, .045), tile2=(.43, .095, .035),
    blue=(.02, .15, .46), blue2=(.03, .20, .55), wood=(.20, .115, .06), wood2=(.27, .16, .085), rot=(.085, .07, .06),
    stone=(.20, .20, .215), stone2=(.135, .14, .16), warmstone=(.42, .37, .30), warmstone2=(.34, .30, .25),
    rock=(.095, .10, .125), rock2=(.065, .072, .095), grass=(.12, .27, .04), grass2=(.19, .34, .05), dry=(.115, .11, .10),
    dry2=(.085, .085, .088), dirt=(.36, .27, .16), dirtnow=(.14, .13, .125), pave=(.50, .42, .31), pave2=(.44, .36, .26),
    pink=(.80, .04, .27), pink2=(.62, .03, .30), leaf=(.05, .20, .035), leaf2=(.08, .27, .05), dark=(.012, .012, .016),
    iron=(.05, .05, .06), cloth=(.78, .72, .60), clothr=(.55, .07, .06), clothb=(.09, .20, .42), skin=(.50, .27, .17),
    coat=(.035, .075, .13), coat2=(.025, .055, .10), scarf=(.62, .07, .045), brass=(.60, .38, .10), oil=(.95, .60, .10),
    paper=(.85, .80, .66), bread=(.50, .27, .10), rope=(.46, .37, .23), catw=(.75, .70, .62), cato=(.62, .30, .09),
    ember=(1., .35, .06), glass=(1., .72, .32), moss=(.09, .13, .06),
)

groups = {}


class Group:
    def __init__(self, name, origin=(0, 0, 0)):
        self.name, self.o, self.v, self.c, self.e = name, origin, [], [], []
        groups[name] = self

    def tri(self, a, b, c, col, emit=0.0):
        self.v += [tuple(a), tuple(b), tuple(c)]
        self.c.append(col); self.e.append(emit)

    def poly(self, pts, col, emit=0.0):
        for i in range(1, len(pts) - 1): self.tri(pts[0], pts[i], pts[i + 1], col, emit)


def pick(*names): return C[R.choice(names)]
def tint(col, a=.12):
    k = 1 + R.uniform(-a, a); return tuple(min(1, x * k) for x in col)


def rot(p, rx=0, ry=0, rz=0):
    x, y, z = p
    if rx: x, y, z = x, y * math.cos(rx) - z * math.sin(rx), y * math.sin(rx) + z * math.cos(rx)
    if rz: x, y, z = x * math.cos(rz) - y * math.sin(rz), x * math.sin(rz) + y * math.cos(rz), z
    if ry: x, y, z = x * math.cos(ry) + z * math.sin(ry), y, -x * math.sin(ry) + z * math.cos(ry)
    return (x, y, z)


def box(g, c, s, col, ang=(0, 0, 0), emit=0.0, taper=1.0):
    """c centre, s full size."""
    a, b, d = s[0] / 2, s[1] / 2, s[2] / 2
    p = [(-a, -b, d), (a, -b, d), (a, -b, -d), (-a, -b, -d)]
    p += [(x * taper, b, z * taper) for x, _, z in p]
    p = [tuple(q + w for q, w in zip(rot(v, *ang), c)) for v in p]
    for f in ((0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)):
        g.poly([p[i] for i in f], col, emit)


def bx(g, x0, x1, y0, y1, z0, z1, col, emit=0.0):
    box(g, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), col, emit=emit)


def cone(g, c, r0, r1, h, col, seg=8, emit=0.0, ang=(0, 0, 0), caps=True, ph=0.0):
    ring = lambda r, y: [tuple(q + w for q, w in zip(rot((r * math.cos(i * TAU / seg + ph), y, -r * math.sin(i * TAU / seg + ph)), *ang), c)) for i in range(seg)]
    a, b = ring(r0, 0), ring(r1, h)
    for i in range(seg):
        j = (i + 1) % seg
        if r1 < 1e-4: g.tri(a[i], a[j], b[i], col, emit)
        else: g.poly([a[i], a[j], b[j], b[i]], col, emit)
    if caps:
        if r1 > 1e-4: g.poly(b, col, emit)
        g.poly(a[::-1], col, emit)


_ico = {}
def ico(sub):
    if sub not in _ico:
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        _ico[sub] = ([tuple(v.co) for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces]); bm.free()
    return _ico[sub]


def blob(g, c, r, col, sq=1.0, jit=.18, sub=1, emit=0.0, vary=.08, sx=1.0, sz=1.0):
    vs, fs = ico(sub); th = R.uniform(0, 6); ct, st = math.cos(th), math.sin(th)
    p = []
    for x, y, z in vs:
        k = r * (1 + R.uniform(-jit, jit)); x, z = x * ct - z * st, x * st + z * ct
        p.append((c[0] + x * k * sx, c[1] + y * k * sq, c[2] + z * k * sz))
    for f in fs: g.tri(p[f[0]], p[f[1]], p[f[2]], tint(col, vary), emit)


def rod(g, a, b, r, col, seg=5, emit=0.0, r1=None):
    a, b = Vector(a), Vector(b); d = b - a; u = d.orthogonal().normalized(); w = d.normalized().cross(u)
    r1 = r if r1 is None else r1
    A = [a + (u * math.cos(i * TAU / seg) + w * math.sin(i * TAU / seg)) * r for i in range(seg)]
    B = [b + (u * math.cos(i * TAU / seg) + w * math.sin(i * TAU / seg)) * r1 for i in range(seg)]
    for i in range(seg):
        j = (i + 1) % seg; g.poly([A[i], A[j], B[j], B[i]], col, emit)
    g.poly(A[::-1], col, emit); g.poly(B, col, emit)


def rope(g, a, b, sag, col, r=.018, n=10):
    P = []
    for i in range(n + 1):
        t = i / n; P.append([a[k] + (b[k] - a[k]) * t for k in range(3)]); P[-1][1] -= sag * 4 * t * (1 - t)
    for p, q in zip(P, P[1:]): rod(g, p, q, r, col, 3)


# ---------------------------------------------------------------- terrain
always = Group("always"); now = Group("now"); past = Group("past")
now_ground = Group("now_ground"); past_ground = Group("past_ground"); cut = Group("past_cut")

def smooth(a, b, x):
    t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t)

IC, IR = (2.6, -1.6), (13.2, 7.4)
def coast(a): return 1 + .06 * math.sin(3 * a + 1) + .045 * math.sin(7 * a + .5) + .02 * math.sin(13 * a)

def land_h(x, z):
    h = 0
    hill = smooth(-4.4, -6.6, z) * smooth(-2.0, 3.0, x) * (1 - .55 * smooth(11, 15, x))
    h += hill * (2.6 + .7 * math.sin(x * .7))
    h += smooth(-4.0, -7.0, x) * smooth(-.6, -2.0, z) * .45      # lighthouse knoll
    return h

NR, NA = 30, 110
V = []
for i in range(NR + 1):
    row = []
    for j in range(NA):
        a = (j + .5 * (i % 2)) * TAU / NA; t = i / NR; k = coast(a)
        x = IC[0] + math.cos(a) * IR[0] * t * k + (R.uniform(-.14, .14) if i else 0)
        z = IC[1] - math.sin(a) * IR[1] * t * k + (R.uniform(-.1, .1) if i else 0)
        y = land_h(x, z) * (1 - smooth(.72, .98, t)) - smooth(.84, 1.0, t) ** 1.3 * 1.9 + R.uniform(-.035, .035)
        row.append((x, y, z))
    V.append(row)

def path_d(x, z):                       # distance to the worn path: lighthouse -> stairs
    pts = [(-6.2, -.5), (-4.2, .55), (-2.2, .35), (0.0, 0.0)]
    best = 9
    for (ax, az), (bx_, bz) in zip(pts, pts[1:]):
        dx, dz = bx_ - ax, bz - az; t = max(0, min(1, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)))
        best = min(best, math.hypot(x - ax - dx * t, z - az - dz * t))
    return best

def ground_tri(a, b, c):
    n = (Vector(b) - Vector(a)).cross(Vector(c) - Vector(a)).normalized()
    if n.y < 0: b, c, n = c, b, -n
    x = (a[0] + b[0] + c[0]) / 3; y = (a[1] + b[1] + c[1]) / 3; z = (a[2] + b[2] + c[2]) / 3
    if y < -.22 or n.y < .62:
        col = tint(pick("rock", "rock2"), .15); now_ground.tri(a, b, c, col); past_ground.tri(a, b, c, tuple(q * 1.5 for q in col)); return
    p = path_d(x, z) < .5 + .15 * noise.noise(Vector((x, z, 0)))
    now_ground.tri(a, b, c, tint(C["dirtnow"] if p else pick("dry", "dry2"), .1))
    past_ground.tri(a, b, c, tint(C["dirt"] if p else pick("grass", "grass2"), .13))

for i in range(NR):
    for j in range(NA):
        a, b, c, d = V[i][j], V[i][(j + 1) % NA], V[i + 1][j], V[i + 1][(j + 1) % NA]
        if i == 0: ground_tri(a, c, d); continue
        if i % 2: ground_tri(a, b, d); ground_tri(a, c, d)
        else: ground_tri(a, b, c); ground_tri(b, c, d)

for _ in range(120):                    # shore rocks
    a = R.uniform(0, TAU); k = coast(a) * R.uniform(.88, 1.02)
    x, z = IC[0] + math.cos(a) * IR[0] * k, IC[1] - math.sin(a) * IR[1] * k
    if -5.2 < x < -2.2 and z > 3.4: continue
    blob(always, (x, R.uniform(-1.1, -.45), z), R.uniform(.35, .95), pick("rock", "rock2"), .7, .25)

# ---------------------------------------------------------------- terrace and stairs
T0, T1, TZ0, TZ1 = 2.6, 12.8, -4.9, 1.2
def stone_face(g, horizontal, a0, a1, fixed, y0, y1, cols, depth=.16, hole=0.0, top=None):
    y = y0
    while y < y1 - .02:
        h = min(R.uniform(.22, .32), y1 - y)
        if y1 - y - h < .12: h = y1 - y
        a = a0
        while a < a1 - .02:
            w = min(R.uniform(.35, .75), a1 - a)
            if a1 - a - w < .2: w = a1 - a
            lim = top(a + w / 2) if top else 1e9
            if y < lim and R.random() >= hole:
                d = depth * R.uniform(.8, 1.15); m = .015
                if horizontal: bx(g, a + m, a + w - m, y + m, y + h - m, fixed - .2, fixed + d - .16, tint(pick(*cols), .12))
                else: bx(g, fixed - d + .16, fixed + .2, y + m, y + h - m, a + m, a + w - m, tint(pick(*cols), .12))
            a += w
        y += h

for g, cols, hole in ((now, ("stone", "stone2"), .035), (past, ("warmstone", "warmstone2"), 0)):
    stone_face(g, True, T0, T1, TZ1, -.1, TERR, cols, hole=hole)
    stone_face(g, False, TZ0, TZ1, T0, -.1, TERR, cols, hole=hole)
    bx(g, T0 + .12, T1, -.3, TERR - .03, TZ0, TZ1 - .12, C["dark"])
    x = T0
    while x < T1 - .01:                 # paving
        z = TZ0
        while z < TZ1 - .01:
            s = .61; yard = z > -1.3 and x < 10.4
            if g is now: col = tint((.165, .165, .18), .16) if R.random() < .86 else tint((.125, .14, .10), .1)
            else: col = tint(pick("pave", "pave2") if yard or (4.6 < x < 10) else (.155, .305, .045), .07)
            t = TERR + (R.uniform(-.02, .012) if g is now else R.uniform(-.008, .008))
            bx(g, x + .012, min(x + s, T1) - .012, TERR - .12, t, z + .012, min(z + s, TZ1) - .012, col)
            z += s
        x += .6

NS = 8
for i in range(NS):                     # stairs, whole
    x0 = 2.6 * i / NS; y1 = TERR * (i + 1) / NS
    bx(past, x0, 2.62, y1 - TERR / NS - .02, y1, -.68, .68, tint(pick("pave", "pave2"), .07))
    bx(past, x0 - .03, x0 + .1, y1 - .035, y1 + .012, -.70, .70, C["white"])
for z in (-.78, .78):                   # low white parapets
    for i in range(NS):
        x0 = 2.6 * i / NS; bx(past, x0, x0 + 2.6 / NS, 0, TERR * (i + 1) / NS + .16, z - .09, z + .09, C["white"])
for i, (w, h) in enumerate(((.33, .16), (.30, .30))):   # stairs, what is left
    box(now, (.17 + i * .33, h / 2 - .03, -.05 + i * .2), (w, h, 1.0 - i * .45), tint(C["stone"]), (0, .06, .05 * i))
for _ in range(46):
    t = R.random(); blob(now, (.3 + 2.1 * t, .06 + .25 * t * R.random(), R.gauss(0, .42)), R.uniform(.09, .27), pick("stone", "stone2"), .7, .25)
for i in range(3): box(now, (2.35, .35 + i * .33, R.uniform(-.4, .4)), (.4, .16, .5), tint(C["stone2"]), (R.uniform(-.2, .2), .1, R.uniform(-.25, .1)))

# ---------------------------------------------------------------- the house as it was
HX0, HX1, HF, HB, HH = 4.6, 10.0, -1.2, -4.3, 2.35
D0, D1, DH = 5.0, 5.9, 1.9
WIN = [(6.75, 7.6), (8.7, 9.55)]; WY0, WY1 = .85, 1.75
Y = TERR
def front(g, col, x0, x1, y0, y1, th=.2): bx(g, x0, x1, Y + y0, Y + y1, HF - th, HF, col)
xs = [HX0, D0, D1, WIN[0][0], WIN[0][1], WIN[1][0], WIN[1][1], HX1]
front(cut, C["white"], HX0, D0, 0, HH); front(cut, C["white"], D0, D1, DH, HH)
front(cut, C["white"], D1, WIN[0][0], 0, HH); front(cut, C["white"], WIN[0][1], WIN[1][0], 0, HH); front(cut, C["white"], WIN[1][1], HX1, 0, HH)
for a, b in WIN: front(cut, C["white"], a, b, 0, WY0); front(cut, C["white"], a, b, WY1, HH)
for a, b in ((HX0, D0), (D1, HX1)): bx(cut, a, b, Y, Y + .22, HF - .02, HF + .025, C["blue2"])
bx(past, HX0, HX1, Y, Y + HH, HB, HB + .2, C["lime"])
RY = HH + 1.15; ZM = (HF + HB) / 2
for x in (HX0, HX1 - .2):
    bx(past, x, x + .2, Y, Y + HH, HB + .2, HF - .2, C["white"])
    for s in (x, x + .2):
        t = [(s, Y + HH, HF), (s, Y + HH, HB), (s, Y + RY, ZM)]
        past.poly(t if s > x else t[::-1], C["white"])
for g, zs, ze in ((cut, HF + .28, ZM), (past, HB - .28, ZM)):       # tiled roof
    n, m = 8, 17; ys, ye = Y + HH - .16, Y + RY + .05
    for r in range(n):
        t0, t1 = r / n, (r + 1.18) / n
        for c in range(m):
            xa = HX0 - .25 + c * (HX1 - HX0 + .5) / m; xb = xa + (HX1 - HX0 + .5) / m - .018
            P = lambda x, t, u: (x, ys + (ye - ys) * t + u, zs + (ze - zs) * t)
            col = tint(pick("tile", "tile", "tile2"), .12); xm = (xa + xb) / 2
            q1 = [P(xa, t0, .02), P(xm, t0, .085), P(xm, t1, .05), P(xa, t1, -.01)]
            q2 = [P(xm, t0, .085), P(xb, t0, .02), P(xb, t1, -.01), P(xm, t1, .05)]
            for q in (q1, q2): g.poly(q if g is cut else q[::-1], col)
bx(past, HX0 - .25, HX1 + .25, Y + RY + .03, Y + RY + .14, ZM - .09, ZM + .09, C["tile2"])
bx(past, 8.95, 9.45, Y + 3.32, Y + 4.25, -3.75, -3.25, C["white"]); bx(past, 8.88, 9.52, Y + 4.25, Y + 4.37, -3.82, -3.18, C["tile"])
for a, b in WIN:
    bx(cut, a, b, Y + WY0, Y + WY1, HF - .12, HF - .08, C["glass"], 1.0)
    m = (a + b) / 2; bx(cut, m - .025, m + .025, Y + WY0, Y + WY1, HF - .08, HF - .03, C["blue"])
    h = Y + (WY0 + WY1) / 2; bx(cut, a, b, h - .025, h + .025, HF - .08, HF - .03, C["blue"])
    bx(cut, a - .08, b + .08, Y + WY0 - .09, Y + WY0, HF - .05, HF + .12, C["warmstone"])
    for s0, s1 in ((a - .42, a - .03), (b + .03, b + .42)):
        bx(cut, s0, s1, Y + WY0 - .04, Y + WY1 + .04, HF, HF + .05, C["blue"])
        for k in range(5): bx(cut, s0 + .05, s1 - .05, Y + WY0 + .06 + k * .17, Y + WY0 + .13 + k * .17, HF + .05, HF + .07, C["blue2"])
bx(cut, D0 - .1, D1 + .1, Y + DH, Y + DH + .13, HF - .1, HF + .07, C["warmstone"])
door = Group("past_door", (D0, Y, HF - .08))                         # hinged on its left side
w = D1 - D0
bx(door, .01, w - .01, .02, DH, -.04, .04, C["blue"])
for k in range(4): bx(door, .05 + k * .205, .05 + k * .205 + .185, .1, DH - .08, .04, .06, tint(C["blue2"], .06))
bx(door, w - .16, w - .10, .9, 1.02, .06, .12, C["brass"])

# bougainvillea climbing beside and over the door
for _ in range(230):
    t = R.random()
    if t < .55: p = (4.72 + R.gauss(0, .13), Y + .15 + 2.2 * (t / .55), HF + .1 + R.random() * .14)
    else: u = (t - .55) / .45; p = (4.75 + u * 1.9, Y + 2.24 + .12 * math.sin(u * 6) + R.gauss(0, .10), HF + .2 + R.random() * .2)
    blob(cut, p, R.uniform(.065, .135), pick("pink", "pink", "pink2", "leaf", "leaf2"), 1, .25)
rod(cut, (4.72, Y, HF + .1), (4.7, Y + 2.2, HF + .1), .045, C["wood"], 5, r1=.02)

def pot(x, z, s=1.0, g=past, flower="pink"):
    y = Y if x > T0 else 0
    cone(g, (x, y, z), .12 * s, .18 * s, .27 * s, C["tile"], 8); blob(g, (x, y + .42 * s, z), .2 * s, C["leaf2"], .9)
    for _ in range(7): blob(g, (x + R.uniform(-.17, .17) * s, y + (.45 + R.uniform(-.08, .16)) * s, z + R.uniform(-.05, .19) * s), .05 * s, C[flower], 1, .2)
pot(4.75, -.62); pot(6.18, -.8, 1.15, flower="scarf"); pot(3.0, .85, .9); pot(10.3, -.75, 1.2, flower="white")
bx(past, 7.55, 8.75, Y + .36, Y + .43, -.98, -.62, C["blue2"])       # bench
for x in (7.65, 8.6): bx(past, x, x + .07, Y, Y + .36, -.95, -.65, C["blue"])
rod(cut, (6.22, Y + 1.75, HF), (6.22, Y + 1.75, HF + .25), .02, C["iron"], 4)
box(cut, (6.22, Y + 1.58, HF + .25), (.14, .22, .14), C["glass"], emit=1.0); cone(cut, (6.22, Y + 1.69, HF + .25), .12, .01, .1, C["iron"], 4)

# inside
for k in range(9): bx(past, 4.8 + k * .555, 4.8 + (k + 1) * .555 - .015, Y, Y + .03, HB + .2, HF - .2, tint(pick("wood", "wood2"), .1))
TX, TZ = 8.2, -2.6
blob(past, (TX, Y + .035, TZ), 1.15, C["clothr"], .012, .02, 2, vary=.02)
box(past, (TX, Y + .74, TZ), (1.5, .07, .85), C["wood2"])
for sx in (-1, 1):
    for sz in (-1, 1): box(past, (TX + .65 * sx, Y + .36, TZ + .33 * sz), (.08, .7, .08), C["wood"])
box(past, (TX, Y + .785, TZ), (1.25, .02, .72), C["cloth"]); box(past, (TX, Y + .70, TZ + .365), (1.25, .17, .012), C["cloth"])
for k in range(7): box(past, (TX - .54 + .18 * k, Y + .645, TZ + .374), (.08, .03, .006), C["clothb"])
for s in (-1, 1): cone(past, (TX + .38 * s, Y + .795, TZ - .02), .13, .16, .025, C["white"], 10)
blob(past, (TX + .38, Y + .82, TZ - .02), .12, C["clothb"], .7, .04, 2, vary=.03)      # covered plate, for the keeper
blob(past, (TX - .06, Y + .83, TZ - .22), .13, C["bread"], .6, .06, 2)
cone(past, (TX - .14, Y + .795, TZ + .2), .045, .055, .1, C["clothb"], 8)
cone(past, (TX + .05, Y + .795, TZ - .02), .06, .035, .09, C["brass"], 8); cone(past, (TX + .05, Y + .885, TZ - .02), .045, .03, .16, C["glass"], 8, 1.0)
def chair(g, x, z, ry, col):
    P = lambda p: tuple(a + b for a, b in zip(rot(p, 0, ry, 0), (x, Y, z)))
    for sx in (-.17, .17):
        for sz in (-.17, .17): rod(g, P((sx, 0, sz)), P((sx, .42 if sz > 0 else .95, sz)), .025, col, 4)
    box(g, P((0, .43, 0)), (.42, .05, .42), C["rope"], (0, ry, 0))
    for h in (.62, .82): rod(g, P((-.17, h, -.17)), P((.17, h, -.17)), .022, col, 4)
chair(past, TX - 1.05, TZ, math.pi / 2, C["blue2"]); chair(past, TX + 1.05, TZ + .05, -math.pi / 2, C["blue2"])
bx(past, 8.5, 9.8, Y, Y + 1.25, HB + .2, HB + .55, C["lime"]); bx(past, 8.75, 9.5, Y + .08, Y + .8, HB + .5, HB + .57, C["dark"])   # hearth
for _ in range(16): blob(past, (9.12 + R.uniform(-.22, .22), Y + .14 + R.uniform(0, .3), HB + .62), R.uniform(.05, .11), C["ember"], 1.4, .3, emit=1.0)
for s in (-.2, .1): rod(past, (9.1 + s, Y + .1, HB + .75), (9.25 + s, Y + .12, HB + .55), .045, C["wood"], 5)
bx(past, 8.4, 9.85, Y + 1.25, Y + 1.33, HB + .18, HB + .62, C["wood"])
for x, c in ((8.6, "brass"), (8.85, "clothb"), (9.6, "tile")): cone(past, (x, Y + 1.33, HB + .4), .06, .045, .17, C[c], 7)
bx(past, 6.95, 8.05, Y + 1.25, Y + 1.31, HB + .2, HB + .5, C["wood"])                    # shelf that holds the oil jar
box(past, (5.55, Y + 1.55, HB + .22), (.42, .55, .04), C["brass"]); box(past, (5.55, Y + 1.55, HB + .245), (.33, .46, .02), C["clothb"])
blob(past, (5.55, Y + 1.16, HB + .32), .05, C["ember"], 1.2, .1, emit=1.0)
bx(past, 4.85, 5.75, Y, Y + .38, HB + .22, HB + 1.35, C["wood"]); bx(past, 4.87, 5.73, Y + .38, Y + .5, HB + .24, HB + 1.33, C["cloth"])
bx(past, 4.86, 5.74, Y + .40, Y + .53, HB + .62, HB + 1.36, C["clothr"]); blob(past, (5.3, Y + .56, HB + .42), .2, C["white"], .4, .06, 2, sx=1.4)

rock_ch = Group("past_rocker", (6.95, Y, -3.45))
for s in (-.2, .2):
    pr = None
    for k in range(9):
        a = -.75 + 1.5 * k / 8; q = (math.sin(a) * .62, .62 - math.cos(a) * .62 + .02, s)
        if pr: rod(rock_ch, pr, q, .022, C["wood2"], 4)
        pr = q
    rod(rock_ch, (.2, .05, s), (.2, .45, s), .022, C["wood2"], 4); rod(rock_ch, (-.2, .05, s), (-.32, 1.1, s), .022, C["wood2"], 4)
box(rock_ch, (0, .42, 0), (.46, .04, .44), C["rope"]); box(rock_ch, (-.27, .78, 0), (.04, .55, .38), C["wood2"], (0, 0, .11)); box(rock_ch, (-.02, .455, 0), (.38, .05, .38), C["clothr"])

letter = Group("past_letter", (TX + .03, Y + .80, TZ + .22)); box(letter, (0, .006, 0), (.2, .008, .26), C["paper"], (0, .2, 0), .25)
for k in range(5): box(letter, (-.004 + .01 * k * .3, .0115, -.08 + .035 * k), (.13, .002, .008), C["dark"], (0, .2, 0))
jar = Group("past_jar", (7.45, Y + 1.31, HB + .36))
cone(jar, (0, 0, 0), .10, .125, .10, C["oil"], 9, .8); cone(jar, (0, .10, 0), .125, .115, .13, C["oil"], 9, .8); cone(jar, (0, .23, 0), .115, .06, .06, C["lime"], 9)
cone(jar, (0, .29, 0), .055, .055, .05, C["bread"], 8); box(jar, (0, .13, .122), (.13, .08, .008), C["paper"], emit=.3)

# garden: fig tree with a swing, washing line
def tree(g, x, y, z, alive, s=1.0):
    rod(g, (x, y, z), (x + .1 * s, y + 1.3 * s, z), .17 * s, C["wood"] if alive else C["rot"], 7, r1=.11 * s)
    top = (x + .1 * s, y + 1.25 * s, z)
    br = [(-.95, .85, .1), (.9, .75, -.15), (.25, 1.25, .2), (-.35, 1.15, -.25)]
    for b in br:
        e = tuple(t + q * s for t, q in zip(top, b)); rod(g, top, e, .075 * s, C["wood"] if alive else C["rot"], 5, r1=.03 * s)
        if alive:
            for _ in range(3):
                r = R.uniform(.38, .6) * s; q = [q + R.uniform(-.3, .3) * s for q in e]
                if x > HX1: q[0] = max(q[0], HX1 + .4 + r)      # keep the leaves out of the house
                blob(g, q, r, pick("leaf", "leaf2"), .8, .14, 2, vary=.16)
        else:
            for _ in range(3): rod(g, e, tuple(q + R.uniform(-.4, .5) * s for q in e), .022 * s, C["rot"], 3, r1=.006)
FX, FZ = 11.55, -2.3
tree(past, FX, Y, FZ, True, 1.2); tree(now, FX, Y, FZ, False, 1.2)
swing = Group("past_swing", (10.95, Y + 2.2, FZ + .25))
for s in (-.2, .2): rod(swing, (s, 0, 0), (s, -1.7, 0), .012, C["rope"], 3)
box(swing, (0, -1.7, 0), (.52, .04, .2), C["wood2"])
rod(past, (10.35, Y + 2.24, FZ + .25), (11.65, Y + 2.2, FZ + .1), .05, C["wood"], 5)
rod(past, (12.45, Y, .5), (12.45, Y + 1.55, .5), .03, C["wood"], 5); rod(past, (10.6, Y, .5), (10.6, Y + 1.55, .5), .03, C["wood"], 5); rope(past, (10.6, Y + 1.5, .5), (12.45, Y + 1.5, .5), .06, C["rope"], .008)
for x, wd, h, c in ((10.95, .42, .55, "white"), (11.45, .3, .42, "clothr"), (11.98, .5, .62, "cloth")): box(past, (x, Y + 1.46 - h / 2, .5), (wd, h, .015), C[c], (.07, 0, .02))
tree(past, -2.6, 0, -3.3, True, 1.0); tree(now, -2.6, 0, -3.3, False, 1.0)
tree(past, 1.1, .0, -3.0, True, .8); tree(now, 1.1, .0, -3.0, False, .8)

# ---------------------------------------------------------------- the house as it is
def jag(seed, lo, hi): return lambda a: Y + lo + (hi - lo) * (.5 + .5 * noise.noise(Vector((a * 1.3, seed, 0))) * 1.6) + .12 * noise.noise(Vector((a * 5, seed, 3)))
cols = ("stone", "stone", "stone2")
stone_face(now, True, HX0, D0, HF, Y, Y + 2.1, cols, .36, .02, jag(1, 1.3, 2.1))
stone_face(now, True, D1, 6.7, HF, Y, Y + 2.0, cols, .36, .02, lambda a: Y + 1.9 - (a - D1) * 1.6)
stone_face(now, True, 6.7, 9.3, HF, Y, Y + .5, cols, .36, .12, lambda a: Y + .32)
stone_face(now, True, 9.3, HX1, HF, Y, Y + 1.4, cols, .36, .02, lambda a: Y + (a - 9.2) * 1.6)
stone_face(now, True, HX0, HX1, HB + .2, Y, Y + 2.35, cols, .36, .015, jag(4, .9, 2.4))
stone_face(now, False, HB, HF, HX0 + .1, Y, Y + 2.3, cols, .36, .015, jag(7, 1.2, 2.3)); stone_face(now, False, HB, HF, HX1 - .1, Y, Y + 2.0, cols, .36, .02, jag(9, .7, 1.9))
rod(now, (D0 - .02, Y, HF - .08), (D0 + .04, Y + 1.7, HF - .08), .05, C["rot"], 4)      # what is left of the door
box(now, (D0 + .16, Y + .55, HF - .16), (.2, 1.1, .05), C["rot"], (0, .9, .06)); box(now, (D0 + .5, Y + .04, HF + .5), (.22, .05, .95), C["rot"], (0, .5, 0))
rod(now, (4.7, Y + 2.0, HF - .1), (6.9, Y + .1, -2.5), .075, C["rot"], 5); rod(now, (9.8, Y + 1.7, -1.6), (8.6, Y + .1, -3.6), .075, C["rot"], 5); rod(now, (9.8, Y + 1.8, HB + .3), (7.3, Y + 2.15, HB + .15), .07, C["rot"], 5)
for _ in range(95):
    x, z = R.uniform(4.9, 9.8), R.uniform(HB + .3, HF - .3)
    if 5.0 < x < 9.4 and -2.5 < z < -1.3 and R.random() < .85 or abs(x - 6.5) < .6 and z < -2.6: continue
    blob(now, (x, Y + .05, z), R.uniform(.07, .22), pick("stone", "stone2", "stone2"), .65, .25)
for _ in range(26): blob(now, (R.uniform(7, 10.8), Y + .05, R.uniform(-.95, -.3)), R.uniform(.07, .2), pick("stone", "stone2"), .65, .25)
for _ in range(22): box(now, (R.uniform(5.2, 9.7), Y + .05, R.uniform(HB + .4, 0)), (.2, .03, .26), tint((.20, .075, .045)), (R.uniform(-.2, .2), R.uniform(0, 3), R.uniform(-.2, .2)))
box(now, (TX + .02, Y + .52, TZ), (1.5, .07, .85), C["rot"], (0, 0, .3)); rod(now, (TX - .62, Y, TZ), (TX - .6, Y + .32, TZ), .05, C["rot"], 4)
for s in (-.3, .3): rod(now, (TX + .62, Y, TZ + s), (TX + .62, Y + .7, TZ + s), .045, C["rot"], 4)
box(now, (TX + 1.05, Y + .2, TZ + .05), (.46, .4, .46), C["stone"], (.04, .3, .05))      # where the keeper ends up sitting
blank = Group("now_letter", (TX + .25, Y + .635, TZ + .18)); box(blank, (0, 0, 0), (.2, .008, .26), (.55, .56, .55), (0, .25, .3), .06)
for x, z in ((5.3, -3.6), (9.3, -2.0), (7.4, -3.9), (4.1, -.4), (11.0, -.3), (3.2, .7)):       # weeds
    for _ in range(9): a = R.uniform(0, TAU); rod(now, (x, Y, z), (x + .16 * math.cos(a), Y + R.uniform(.2, .45), z + .16 * math.sin(a)), .012, C["moss"], 3, r1=.003)

# ---------------------------------------------------------------- lighthouse, ropes, small things
LX, LZ, LY = -7.6, -2.3, .42
for _ in range(20): blob(always, (LX + R.uniform(-1.9, 1.9), .15 + R.uniform(-.1, .2), LZ + R.uniform(-1.6, 1.2)), R.uniform(.4, .8), pick("rock", "rock2"), .55, .22)
y, r = LY, 1.35
for k in range(6):
    cone(always, (LX, y, LZ), r, r - .115, 1.05, C["white"] if k % 2 == 0 else C["red"], 16, caps=False); y += 1.05; r -= .115
cone(always, (LX, y - .12, LZ), .72, 1.08, .16, C["lime"], 16); cone(always, (LX, y + .04, LZ), 1.1, 1.1, .08, C["iron"], 16); y += .12
for i in range(14):
    a = i * TAU / 14; b = (i + 1) * TAU / 14; q = lambda t, h: (LX + 1.02 * math.cos(t), y + h, LZ + 1.02 * math.sin(t))
    rod(always, q(a, 0), q(a, .42), .018, C["iron"], 3)
    for h in (.22, .42): rod(always, q(a, h), q(b, h), .014, C["iron"], 3)
cone(always, (LX, y, LZ), .55, .55, .22, C["white"], 12)
for i in range(8): a = i * TAU / 8; rod(always, (LX + .53 * math.cos(a), y + .2, LZ + .53 * math.sin(a)), (LX + .53 * math.cos(a), y + 1.0, LZ + .53 * math.sin(a)), .025, C["iron"], 4)
lampg = Group("lamp", (LX, y + .6, LZ)); cone(lampg, (0, -.34, 0), .26, .36, .3, C["glass"], 10, 1.0); cone(lampg, (0, -.04, 0), .36, .22, .34, C["glass"], 10, 1.0)
cone(always, (LX, y + 1.0, LZ), .74, .1, .55, C["red"], 12); blob(always, (LX, y + 1.62, LZ), .1, C["brass"], 1, .02, 2); rod(always, (LX, y + 1.6, LZ), (LX, y + 2.1, LZ), .014, C["iron"], 3)
LAMP = (LX, y + .6, LZ)
dz = LZ + 1.28
box(always, (LX + .35, LY + .72, dz + .02), (.72, 1.5, .24), C["warmstone"]); box(always, (LX + .35, LY + .68, dz + .1), (.52, 1.3, .14), C["blue"]); box(always, (LX + .52, LY + .68, dz + .19), (.05, .07, .05), C["brass"])
for i in range(3): bx(always, LX - .1 - .06 * i, LX + .8 + .06 * i, LY - .16 - .14 * i, LY - .02 - .14 * i, dz + .1, dz + .42 + .26 * i, C["warmstone2"])
for h in (2.4, 4.4): box(always, (LX + .2, LY + h, LZ + 1.33 - h * .11), (.24, .4, .16), C["dark"]); box(always, (LX + .2, LY + h - .24, LZ + 1.36 - h * .11), (.36, .06, .2), C["warmstone"])

STA, STB = (-1.0, 0, 1.15), (6.5, Y, -3.75)
def winch(p, h=1.15):
    x, y_, z = p
    for s in (-.17, .17): rod(always, (x + s, y_, z), (x + s, y_ + h, z), .045, C["wood2"], 5)
    rod(always, (x - .22, y_ + h, z), (x + .22, y_ + h, z), .035, C["wood"], 5)
winch(STA); winch(STB)
rope(always, (LX + .5, LAMP[1] - .6, LZ + .5), (STA[0], 1.15, STA[2]), .5, C["rope"], .014, 16)
rope(always, (LX + .5, LAMP[1] - .55, LZ + .3), (STB[0], Y + 1.15, STB[2]), .7, C["rope"], .014, 20)
wheel = Group("wheel")
for i in range(12):
    a, b = i * TAU / 12, (i + 1) * TAU / 12; rod(wheel, (.27 * math.cos(a), .27 * math.sin(a), 0), (.27 * math.cos(b), .27 * math.sin(b), 0), .03, C["brass"], 5, .10)
for i in range(6): a = i * TAU / 6; rod(wheel, (0, 0, 0), (.35 * math.cos(a), .35 * math.sin(a), 0), .018, C["wood2"], 4)
blob(wheel, (0, 0, .02), .06, C["brass"], 1, .02, 2)

def hull(g, c, ry, col, broken):
    top = [(-1.05, .42, 0), (-.5, .36, .42), (.45, .36, .42), (1.05, .46, 0), (.45, .36, -.42), (-.5, .36, -.42)]
    bot = [(-.7, 0, 0), (-.4, 0, .2), (.4, 0, .2), (.72, 0, 0), (.4, 0, -.2), (-.4, 0, -.2)]
    P = lambda p: tuple(a + b for a, b in zip(rot(p, .28 if broken else .05, ry, 0), c))
    for i in range(6):
        if broken and i in (1, 4): continue
        j = (i + 1) % 6; q = [P(bot[i]), P(bot[j]), P(top[j]), P(top[i])]; g.poly(q, col); g.poly(q[::-1], tuple(k * .6 for k in col))
    b = [P(v) for v in bot]; g.poly(b, C["wood2"] if not broken else C["rot"]); g.poly(b[::-1], C["wood"])
    if not broken:
        for i in range(6): rod(g, P(top[i]), P(top[(i + 1) % 6]), .03, C["white"], 4)
        for x in (-.35, .35): box(g, P((x, .27, 0)), (.16, .04, .74), C["wood2"], (.05, ry, 0))
hull(past, (-3.8, -.28, 4.0), .35, C["blue2"], False); hull(now, (-3.8, -.32, 4.0), .35, C["rot"], True)
rod(past, (-3.3, -.1, 3.5), (-4.5, .3, 4.5), .02, C["wood2"], 4)
rod(always, (-2.6, -.4, 3.4), (-2.6, .3, 3.4), .06, C["wood"], 6)

cat = Group("cat", (-3.35, .32, 1.95)); blob(always, (-3.35, .1, 1.95), .36, C["rock"], .62, .1)
blob(cat, (0, .12, 0), .17, C["catw"], .85, .04, 2, sx=1.35); blob(cat, (.06, .17, .01), .13, C["cato"], .8, .05, 2, sx=1.2)
blob(cat, (-.23, .22, .05), .105, C["catw"], .95, .03, 2); blob(cat, (-.22, .27, .03), .075, C["cato"], .8, .03, 2)
for s in (-.045, .055): cone(cat, (-.235 + s, .295, .045), .035, .001, .075, C["cato"], 4)
for s in (-.262, -.205): box(cat, (s, .225, .149), (.028, .007, .01), C["dark"])
tail = Group("cat_tail", (-3.13, .4, 2.0)); pr = (0, 0, 0)
for k in range(1, 8):
    q = (.17 * math.sin(k * .42), -.02 * k + .004 * k * k, .035 * k); rod(tail, pr, q, .032 - .002 * k, C["cato"] if k % 2 else C["catw"], 5); pr = q

# grass, flowers / dead stalks
for _ in range(1500):
    a, t = R.uniform(0, TAU), math.sqrt(R.random()) * .83; k = coast(a); x, z = IC[0] + math.cos(a) * IR[0] * t * k, IC[1] - math.sin(a) * IR[1] * t * k
    if T0 - .2 < x < T1 + .2 and TZ0 < z < TZ1 + .15 or -.3 < x < 2.7 and abs(z) < .95 or path_d(x, z) < .62 or math.hypot(x - LX, z - LZ) < 1.6: continue
    h = land_h(x, z)
    for _ in range(3):
        a2 = R.uniform(0, TAU); rod(past, (x, h - .02, z), (x + .07 * math.cos(a2), h + R.uniform(.12, .27), z + .07 * math.sin(a2)), .02, tint(pick("grass", "grass2", "leaf2")), 3, r1=.002)
    if R.random() < .3: blob(past, (x + .05, h + .24, z), .045, pick("pink", "white", "white", "scarf", "oil"), 1, .15)
    if R.random() < .3: rod(now, (x, h - .02, z), (x + R.uniform(-.1, .1), h + R.uniform(.12, .32), z), .012, C["rot"], 3, r1=.002)
for x, z in ((-4.7, 1.25), (-3.0, -.35), (-1.7, -.6)):      # little lanterns along the path
    rod(past, (x, 0, z), (x, .5, z), .025, C["iron"], 4); box(past, (x, .6, z), (.12, .18, .12), C["glass"], emit=1.0); cone(past, (x, .69, z), .1, .01, .08, C["iron"], 4)
    rod(now, (x, 0, z), (x + .12, .35, z), .025, C["rot"], 4)

# ---------------------------------------------------------------- the keeper
body = Group("keeper_body")
cone(body, (0, .12, 0), .30, .255, .22, C["coat2"], 9, caps=True); cone(body, (0, .34, 0), .255, .15, .50, C["coat"], 9)
for k in range(3): blob(body, (.0, .42 + .14 * k, .245 - .032 * k), .02, C["brass"], 1, .02)
cone(body, (0, .79, 0), .175, .15, .11, C["scarf"], 9); box(body, (.09, .68, .19), (.09, .26, .035), C["scarf"], (-.18, 0, .08))
rod(body, (.17, .74, 0), (.31, .54, .13), .058, C["coat"], 6); blob(body, (.33, .51, .15), .05, C["skin"], 1, .04)
rod(body, (-.17, .74, 0), (-.27, .47, .03), .058, C["coat"], 6); blob(body, (-.275, .44, .035), .05, C["skin"], 1, .04)
blob(body, (0, 1.0, .015), .155, C["skin"], 1.0, .02, 2, vary=.03); blob(body, (0, 1.0, -.045), .155, (.55, .53, .50), 1.0, .05, 2)
cone(body, (0, 1.07, 0), .175, .185, .09, C["coat2"], 10); cone(body, (0, 1.16, 0), .20, .16, .05, C["coat"], 10); box(body, (0, 1.075, .17), (.24, .025, .13), C["dark"], (.2, 0, 0)); box(body, (0, 1.125, .182), (.055, .055, .02), C["brass"])
for s in (-.055, .055): blob(body, (s, 1.01, .155), .016, C["dark"], 1.2, 0)
boot = Group("keeper_boot"); box(boot, (0, .06, .03), (.13, .13, .23), C["dark"])
lan = Group("keeper_lantern"); box(lan, (0, -.17, 0), (.11, .17, .11), C["glass"], emit=1.0); cone(lan, (0, -.085, 0), .09, .02, .07, C["iron"], 6); cone(lan, (0, -.28, 0), .085, .085, .03, C["iron"], 6); rod(lan, (0, -.02, 0), (0, .02, 0), .012, C["iron"], 3)

# ================================================================ bake
def world(g): return np.array(g.v, dtype=np.float64).reshape(-1, 3) + np.array(g.o)
W = {n: world(g) for n, g in groups.items()}
def bvh(names):
    a = np.concatenate([W[n] for n in names]); return BVHTree.FromPolygons([Vector(p) for p in a], [(i, i + 1, i + 2) for i in range(0, len(a), 3)], all_triangles=True)
NOWS = ["always", "now_ground", "now", "now_letter"]; PASTS = ["always", "past_ground", "past", "past_cut", "past_rocker", "past_letter", "past_jar", "past_swing"]
trees = {"now": bvh(NOWS), "past": bvh(PASTS), "always": bvh(["always", "now_ground"])}
LIGHTS = [((TX + .05, Y + 1.15, TZ), 1.5), ((9.12, Y + .5, HB + 1.0), .8), ((7.17, Y + 1.3, HF + .45), .75), ((9.12, Y + 1.3, HF + .45), .75), ((6.22, Y + 1.55, HF + .5), .8), ((-4.7, .75, 1.25), .35), ((-3., .75, -.35), .35), ((-1.7, .75, -.6), .35), ((5.55, Y + 1.2, HB + .5), .25)]
rays = []
for i in range(28):
    u, v = (i + .5) / 28, (i * .618034) % 1; rr = math.sqrt(u); rays.append((rr * math.cos(TAU * v), rr * math.sin(TAU * v), math.sqrt(1 - u)))
meta, blobout = [], bytearray(); total = 0
for name, g in groups.items():
    P = W[name]; n = len(P); T = P.reshape(-1, 3, 3)
    N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); L = np.linalg.norm(N, axis=1, keepdims=True); N = N / np.maximum(L, 1e-12)
    era = "past" if name.startswith("past") else "now" if name.startswith("now") else "always"
    free = name.startswith(("keeper", "wheel", "lamp"))
    tr = trees[era]; col = np.zeros((n, 4), np.float32); cache = {}
    for f in range(n // 3):
        nn = Vector(N[f]); cen = T[f].mean(0); u = nn.orthogonal().normalized(); w_ = nn.cross(u); base = g.c[f]; em = g.e[f]
        for k in range(3):
            p = T[f, k] + (cen - T[f, k]) * .06; key = (*(round(q, 2) for q in T[f, k]), *(round(q, 1) for q in N[f]))
            if key not in cache:
                ao, warm = 1.0, 0.0
                if not free:
                    o = Vector(p) + nn * .012; s = 0.0
                    for a, b, c in rays:
                        hit = tr.ray_cast(o, u * a + w_ * b + nn * c, 1.3)
                        s += 1 if hit[0] is None else .55 * hit[3] / 1.3
                    ao = (s / len(rays)) ** 1.15
                    if era == "past":
                        for lp, li in LIGHTS:
                            d = Vector(lp) - o; dl = d.length
                            if dl > 4.5: continue
                            d /= dl; nl = nn.dot(d)
                            if nl <= 0 or tr.ray_cast(o, d, dl - .14)[0] is not None and dl > .3: continue
                            warm += li * nl / (1 + 1.1 * dl * dl) * (1 - dl / 4.5)
                cache[key] = (ao, min(.72, warm))
            ao, warm = cache[key]; q = max(em, warm)
            col[f * 3 + k] = [(c * (1 if em > .5 else .22 + .78 * ao)) for c in base] + [q]
    rgb8 = np.clip(np.power(np.clip(col[:, :3], 0, 1), 1 / 2.2) * 255 + .5, 0, 255).astype(np.uint8); a8 = np.clip(col[:, 3:] * 255 + .5, 0, 255).astype(np.uint8)
    pos = (P - np.array(g.o)).astype("<f4"); nor = np.repeat(N, 3, 0).astype("<f4")
    meta.append(dict(name=name, count=n, origin=list(g.o), offset=len(blobout))); blobout += pos.tobytes() + nor.tobytes() + np.concatenate([rgb8, a8], 1).tobytes(); total += n // 3
    # the same mesh in Blender, z up
    me = bpy.data.meshes.new(name); pb = P * [1, 1, 1]; me.from_pydata([(x, -z, y) for x, y, z in pb], [], [(i, i + 1, i + 2) for i in range(0, n, 3)])
    at = me.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER'); at.data.foreach_set("color", np.concatenate([np.clip(col[:, :3], 0, 1), np.ones((n, 1), np.float32)], 1).ravel())
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    print(name, n // 3, flush=True)
os.makedirs(OUT, exist_ok=True)
json.dump(dict(meshes=meta, lamp=LAMP, station_a=STA, station_b=STB), open(f"{OUT}/meshes.json", "w")); open(f"{OUT}/meshes.bin", "wb").write(blobout)
for o in list(bpy.data.objects):
    if o.name in ("Cube", "Light", "Camera"): bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=f"{os.path.abspath(OUT)}/island.blend", compress=True)
print("triangles", total, "bytes", len(blobout))
