"""Builds the first half of the last night: the shore, the rails on the sea bed, the boat with the geraniums and the high rock.

Run:  python blender/build_rock.py OUT_DIR
land_h() is repeated in game/scripts/land4.gd.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faros_lib import *
from faros_lib import R, C, TAU
from faros_props import *

C.update(sand=(.40, .34, .23), sand2=(.32, .28, .20), weed=(.05, .16, .09), weed2=(.10, .20, .07), star=(.70, .16, .05), shell=(.72, .60, .50), tar=(.022, .019, .02))
always = Group("always"); now = Group("now"); past = Group("past"); now_ground = Group("now_ground"); past_ground = Group("past_ground")

TOP, BED, CLIFF = .35, -1.7, 2.5
ISLES = ((0, -2.5, 5.4, 4.2, 1.7, TOP), (13.2, -1.7, 1.2, 1.3, .35, TOP), (17.3, -1.6, 2.4, 3.2, .4, CLIFF))   # centre, half size, width of the slope, height
RAIL_Z, BOAT_X = .75, 8.2
def isle(x, z, i): cx, cz, hx, hz, w, _ = i; return math.hypot(max(abs(x - cx) - hx, 0), max(abs(z - cz) - hz, 0)) / w
def land_h(x, z): return max(BED + (i[5] - BED) * (1 - smooth(0, 1, isle(x, z, i))) if isle(x, z, i) < 1 else BED for i in ISLES)

# ---------------------------------------------------------------- the ground, above and below the water
S = .40; X0, X1, Z0, Z1 = -9.0, 25.0, -10.0, 5.4
nx, nz = int((X1 - X0) / S), int((Z1 - Z0) / S); V = []
def edge(x, z): return smooth(4.0, 5.2, z) + smooth(-7.6, -9.4, z) + smooth(-7.2, -8.8, x) + smooth(22.5, 24.5, x)
for j in range(nz + 1):
    row = []
    for i in range(nx + 1):
        x, z = X0 + i * S + R.uniform(-.12, .12), Z0 + j * S + R.uniform(-.12, .12); h = land_h(x, z)
        h += .10 * noise.noise(Vector((x * .5, z * .5, 5))) * (1 if h < -1 and abs(z - RAIL_Z) > 1 else .25) + R.uniform(-.02, .02) - 3.0 * min(1, edge(x, z)); row.append((x, h, z))
    V.append(row)
def tri(a, b, c):
    n = (Vector(b) - Vector(a)).cross(Vector(c) - Vector(a)).normalized()
    if n.y < 0: b, c, n = c, b, -n
    x, y, z = (sum(p[k] for p in (a, b, c)) / 3 for k in range(3))
    if y < -.35:
        always.tri(a, b, c, tint(pick("rock", "rock2") if n.y < .75 else pick("sand", "sand", "sand2"), .10)); return
    if n.y < .7: col = tint(pick("rock", "rock2"), .15); now_ground.tri(a, b, c, col); past_ground.tri(a, b, c, tuple(q * 1.6 for q in col)); return
    beach = 4.3 < abs(x) < 8 or .6 < z and x < 8 or y < .2 or x < 8 and abs(z + .4 - .3 * math.sin(x)) < .7
    now_ground.tri(a, b, c, tint(C["dirtnow"] if beach else pick("dry", "dry2"), .1)); past_ground.tri(a, b, c, tint(pick("sand", "dirt") if beach else pick("grass", "grass2"), .12))
for j in range(nz):
    for i in range(nx):
        a, b, c, d = V[j][i], V[j][i + 1], V[j + 1][i], V[j + 1][i + 1]
        if (i + j) % 2: tri(a, b, c); tri(b, c, d)
        else: tri(a, b, d); tri(a, c, d)
def rocks(n, cx, cz, hx, hz, lo, hi, y0, y1, skip):
    for _ in range(n):
        a = R.uniform(0, TAU); k = 1 / max(abs(math.cos(a)), abs(math.sin(a))); x, z = cx + math.cos(a) * k * hx, cz - math.sin(a) * k * hz
        if not skip(x, z): blob(always, (x, R.uniform(y0, y1), z), R.uniform(lo, hi), pick("rock", "rock2"), .8, .22)
rocks(120, 17.3, -1.6, 2.6, 3.4, .45, .95, -1.4, 1.75, lambda x, z: x < 15.4 and -3.2 < z < 1.7)
rocks(26, 17.3, -1.6, 2.5, 3.3, .3, .5, 1.3, 2.05, lambda x, z: x < 15.4 and -.2 < z < 1.7)
rocks(14, 13.2, -1.7, 1.3, 1.45, .25, .42, -1.3, -.3, lambda x, z: x < 12.4 and -2.8 < z < -1.2 or z > -.8 or x > 14)
for _ in range(90): a = R.uniform(.12, math.pi - .12); blob(always, (6.9 * math.cos(a), R.uniform(-1.3, -.1), -3.0 - 4.9 * math.sin(a)), R.uniform(.5, 1.1), pick("rock", "rock2"), .7, .25)

LX, LY, LZ = -1.2, 1.5, -10.2
for _ in range(46): blob(always, (LX + R.gauss(0, 1.9), R.uniform(-1.2, 1.1), LZ + R.gauss(.6, 1.6)), R.uniform(.9, 1.8), pick("rock", "rock2"), .7, .25)
LAMP = lighthouse(always, LX, LY, LZ)

# ---------------------------------------------------------------- what the sea hides
def sea_bed(n, f):
    k = 0
    while k < n:
        x, z = R.uniform(-6, 22), R.uniform(-6.5, 3.4)
        if land_h(x, z) < -1.55 and not (6.4 < x < 14.6 and -.2 < z < 1.7): f(x, land_h(x, z), z); k += 1
def weed(x, y, z):
    if -2.8 < z < -.6 and x < 12 and R.random() < .8: return
    for _ in range(4):
        a = R.uniform(0, TAU); p = (x, y - .05, z); c = pick("weed", "weed2")
        for s in range(3): q = (p[0] + .09 * math.cos(a + s), p[1] + R.uniform(.12, .24), p[2] + .09 * math.sin(a + s)); rod(always, p, q, .03 - .008 * s, tint(c), 3, r1=.022 - .008 * s); p = q
def star(x, y, z):
    t = R.uniform(0, 1)
    for k in range(5): a = t + k * TAU / 5; rod(always, (x, y + .06, z), (x + .15 * math.cos(a), y + .04, z + .15 * math.sin(a)), .035, C["star"], 4, r1=.01)
sea_bed(130, weed); sea_bed(46, lambda x, y, z: blob(always, (x, y, z), R.uniform(.08, .26), pick("rock", "rock2", "shell"), .6, .2)); sea_bed(16, star)
for s in (-.3, .3):                                          # the rails, from the shore to the foot of the rock
    rod(past, (6.7, BED + .10, RAIL_Z + s), (14.1, BED + .10, RAIL_Z + s), .045, C["iron"], 5); rod(now, (6.7, BED + .08, RAIL_Z + s), (14.1, BED + .10, RAIL_Z + s), .04, C["rust"], 4)
for k in range(13): x = 6.9 + k * .58; bx(always, x - .08, x + .08, BED - .08, BED + .07, RAIL_Z - .55, RAIL_Z + .55, tint(C["wood2" if k % 3 else "rot"], .1))
bx(always, 14.05, 14.2, BED - .1, BED + .4, RAIL_Z - .5, RAIL_Z + .5, C["wood2"])
for k in range(7): t = k / 6; bx(always, 11.05 + k * .16, 11.25 + k * .16 + .5 * t, BED - .3, BED + (TOP - BED) * (k + 1) / 7 - .02, -2.5, -1.5, tint(C["stone"], .1))          # steps up to the ledge

# ---------------------------------------------------------------- the shore: a small boatyard
wx, wz = -1.7, -4.6
for x in (wx - 1.5, wx + 1.38): bx(past, x, x + .12, TOP, TOP + 1.8, wz - 1.6, wz, C["lime"])
bx(past, wx - 1.5, wx + 1.5, TOP, TOP + 1.8, wz - 1.72, wz - 1.6, C["lime"]); wall(past, wx - 1.5, wx + 1.5, wz, TOP, 1.8, C["white"], [(wx - 1.1, wx + .3, 0, 1.5)], .12)
for a, b in ((wx - 1.72, wx - 1.1), (wx + .3, wx + .92)): bx(past, a, b, TOP + .02, TOP + 1.48, wz + .02, wz + .08, C["blue"])            # two doors, both open
window(past, wx + 1.02, wx + 1.36, TOP + .8, TOP + 1.25, wz, False); tiles(past, wx - 1.65, wx + 1.65, TOP + 1.68, TOP + 2.35, wz + .2, wz - 1.9, False, 6)
for k in range(5): rod(past, (wx - 1.0 + k * .28, TOP, wz - 1.4), (wx - .95 + k * .28, TOP + 1.5, wz - 1.5), .035, C["wood"], 4)                      # oars and planks inside
stone_face(now, True, wx - 1.5, wx + 1.5, wz, TOP, TOP + 1.5, STONES, .3, .05, jag(3, .4, 1.4, TOP)); stone_face(now, True, wx - 1.5, wx + 1.5, wz - 1.6, TOP, TOP + 1.8, STONES, .3, .04, jag(8, .7, 1.7, TOP)); rubble(now, wx - 1.3, wx + 1.3, TOP, wz - 1.4, wz + .2, 24)
for x in (1.0, 2.6):                                         # trestles with a plank half planed
    for g, c in ((past, "wood2"), (now, "rot")):
        if g is now and x > 2: continue
        for s in (-.2, .2): rod(g, (x, TOP, -3.9 + s * 1.3), (x, TOP + .62, -3.9 + s * .3), .035, C[c], 4)
bx(past, .7, 2.95, TOP + .62, TOP + .69, -4.05, -3.75, C["wood2"]); blob(past, (1.9, TOP + .05, -3.6), .28, C["cloth"], .22, .3, 2); rod(now, (.9, TOP + .05, -3.7), (2.8, TOP + .1, -4.0), .05, C["rot"], 4)
tx, tz = 1.35, -.2                                             # the tar pot
for a in (0, 2.1, 4.2): rod(always, (tx + .3 * math.cos(a), TOP - .02, tz - .3 * math.sin(a)), (tx + .2 * math.cos(a), TOP + .3, tz - .2 * math.sin(a)), .03, C["iron"], 4)
cone(past, (tx, TOP + .2, tz), .2, .3, .32, C["iron"], 10); cone(past, (tx, TOP + .5, tz), .27, .27, .02, C["tar"], 10); [blob(past, (tx + R.uniform(-.14, .14), TOP + .08, tz + R.uniform(-.12, .12)), .07, C["ember"], .7, .2, emit=.9) for _ in range(6)]
cone(now, (tx + .1, TOP + .06, tz), .2, .3, .3, C["rust"], 9, 0, (.9, 0, .4)); rod(past, (tx + .1, TOP + .45, tz), (tx + .45, TOP + .95, tz + .1), .02, C["wood"], 4)
sx, sz = 1.5, -2.5                                           # the slate on its post
for g, c in ((past, "wood2"), (now, "rot")): rod(g, (sx, TOP, sz), (sx + (0 if g is past else .16), TOP + (1.05 if g is past else .8), sz), .05, C[c], 5)
box(past, (sx, TOP + 1.25, sz + .05), (.86, .62, .05), C["wood2"], (-.15, 0, 0)); box(past, (sx, TOP + 1.25, sz + .08), (.74, .50, .03), C["board"], (-.15, 0, 0))
slate = Group("past_slate", (sx, TOP + 1.25, sz + .105))
for k, w in enumerate((.5, .42, .3)): box(slate, (-.02 * k, .13 - .12 * k, .018 * (1 - k)), (w, .022, .004), C["chalk"], (-.15, 0, 0), .15)
box(now, (sx + .3, TOP + .04, sz + .3), (.8, .05, .55), C["rot"], (0, .4, .05))
def leaf_twig(g, x, y, z, s=1.0):
    rod(g, (x, y, z), (x + .04 * s, y + .42 * s, z), .022 * s, C["bark"], 4)
    for k in range(4): a = k * 1.9; e = (x + .16 * s * math.cos(a), y + (.24 + .07 * k) * s, z + .16 * s * math.sin(a)); rod(g, (x + .03 * s, y + (.16 + .07 * k) * s, z), e, .012 * s, C["leaf"], 3); blob(g, e, .085 * s, pick("leaf", "leaf2"), .5, .1)
fx, fz = 5.3, -2.5                                             # Markos's cuttings, in a jug of water
cone(past, (fx, TOP, fz), .2, .26, .2, C["tile"], 10); cone(past, (fx, TOP + .2, fz), .26, .15, .24, C["tile"], 10); [leaf_twig(past, fx + a, TOP + .36, fz + b, .95) for a, b in ((-.07, .02), (.07, -.03), (0, .07))]
cone(now, (fx, TOP - .03, fz), .2, .25, .16, C["tile2"], 9); rubble(now, fx - .3, fx + .4, TOP, fz - .1, fz + .4, 7, .1)
twig = Group("past_twig", (0, 0, 0)); leaf_twig(twig, 0, 0, 0, 1.0)
for k in range(3): bx(always, -.75 + k * .5, -.27 + k * .5, TOP + .3, TOP + .42, -2.0, -1.55, tint(C["warmstone2"], .06))
for x in (-.6, .5): bx(always, x, x + .16, TOP - .05, TOP + .3, -1.95, -1.6, C["stone"])
for x, z in ((-4.4, -2.9), (3.5, -3.2), (-.4, 1.0)): rod(past, (x, TOP, z), (x, TOP + 1.7, z), .035, C["iron"], 5); box(past, (x, TOP + 1.85, z), (.18, .28, .18), C["glass"], emit=1.0); cone(past, (x, TOP + 1.99, z), .15, .01, .13, C["iron"], 4); rod(now, (x, TOP, z), (x + .2, TOP + 1.1, z), .035, C["rust"], 4)
tree(past, 4.3, TOP, -5.1, .8); tree(now, 4.3, TOP, -5.1, .8, False); pot(past, wx + 1.8, TOP, wz + .25, 1.1); pot(past, wx - 1.75, TOP, wz + .35, 1.0); weeds(now, 1.0, TOP, -3.2); weeds(now, -3.6, TOP, -3.9)

# ---------------------------------------------------------------- the boat that became a flower bed; its origin is the keel
N, L = 9, 1.1
def sec(t, h): return .46 * (1 - abs(t) ** 2.6) * (.5 + .5 * h) + .015, h * (.5 + .2 * t * t)
def hull(g, cols, gaps=0.0, lean=0.0, y=0.0):
    P = lambda t, h, s: tuple(a + b for a, b in zip(rot((t * L, sec(t, h)[1], s * sec(t, h)[0]), lean, 0, 0), (0, y, 0))); hs = (0, .34, .7, 1.0)
    for s in (-1, 1):
        for i in range(N):
            t0, t1 = -1 + 2 * i / N, -1 + 2 * (i + 1) / N
            for k in range(3):
                if R.random() < gaps: continue
                q = [P(t0, hs[k], s), P(t1, hs[k], s), P(t1, hs[k + 1], s), P(t0, hs[k + 1], s)]; q = q if s > 0 else q[::-1]
                g.poly(q, tint(C[cols[k]], .07)); g.poly([(a, b + .008, d - s * .035) for a, b, d in q[::-1]], tint(C[cols[3]], .1))
    return P
def soil(g, col, y=0.0):
    P = lambda t, s: (t * L, y + .36 + R.uniform(-.02, .03), s * (sec(t, .75)[0] - .03))
    for i in range(N): t0, t1 = -1 + 2 * i / N, -1 + 2 * (i + 1) / N; g.poly([P(t0, 1), P(t1, 1), P(t1, -1), P(t0, -1)], tint(C[col], .15))
pb = Group("past_boat", (BOAT_X, 0, RAIL_Z)); hull(pb, ("wood2", "white", "blue2", "wood")); soil(pb, "soil")
for t in (-.8, -.62, -.42, .42, .62, .8):                    # Lenio's geraniums, with room left in the middle
    for s in (-.12, .12):
        x, z = t * L + R.uniform(-.04, .04), s * (1 if abs(t) < .7 else .4); blob(pb, (x, .5, z), .13, C["leaf2"], .8); [blob(pb, (x + R.uniform(-.11, .11), .58 + R.uniform(-.03, .07), z + R.uniform(-.08, .12)), .042, C["pink" if t < 0 else "scarf"], 1, .2) for _ in range(5)]
for x in (-.55, .55):                                        # the iron cradle it rolls on
    bx(pb, x - .06, x + .06, -.12, -.02, -.4, .4, C["iron"])
    for s in (-.3, .3): cone(pb, (x, -.14, s - .04), .12, .12, .08, C["iron"], 10, 0, (math.pi / 2, 0, 0))
hole = Group("past_hole", (BOAT_X, 0, RAIL_Z)); [box(hole, (.12 + .16 * k, .2 + .05 * (k % 2), .41), (.13, .09, .05), C["dark"], (.35, 0, .3 * k)) for k in range(3)]
tar = Group("past_tar", (BOAT_X, 0, RAIL_Z))
for s in (-1, 1):
    for i in range(1, N - 1): t0, t1 = -1 + 2 * i / N, -1 + 2 * (i + 1) / N; e = .012; q = [(t * L, sec(t, h)[1], s * (sec(t, h)[0] + e)) for t, h in ((t0, .02), (t1, .02), (t1, .42 + .04 * (i % 2)), (t0, .42 + .04 * ((i + 1) % 2)))]; tar.poly(q if s > 0 else q[::-1], tint(C["tar"], .3))
cradle = lambda g: [bx(g, x - .06, x + .06, -.12, -.02, -.4, .4, C["rust"]) for x in (-.55, .55)]
nb = Group("now_boat", (BOAT_X, 0, RAIL_Z)); hull(nb, ("tar", "stone", "stone2", "rot")); soil(nb, "dirtnow"); cradle(nb); [rod(nb, (R.uniform(-.8, .8), .36, R.uniform(-.15, .15)), (R.uniform(-.8, .8), .55, R.uniform(-.2, .2)), .012, C["rot"], 3) for _ in range(9)]
nw = Group("now_wreck", (BOAT_X, 0, RAIL_Z)); hull(nw, ("rot", "rot", "rot", "rot"), .3, .35); rod(nw, (.95, .3, 0), (1.25, 2.05, .1), .05, C["rot"], 5, r1=.035); rod(nw, (-.5, .2, .1), (-.75, 1.85, .2), .04, C["rot"], 4, r1=.02)       # what sticks out of the water
pick_leaf = lambda: R.choice(("leaf2", "plane2", "plane2"))
tr = Group("now_tree", (BOAT_X, 0, RAIL_Z)); s0 = (.0, .34, 0)
for a, b, r0, r1 in ((s0, (.18, 1.1, .02), .16, .13), ((.18, 1.1, .02), (.75, 1.75, -.02), .13, .10), ((.75, 1.75, -.02), (1.55, 2.45, -.1), .10, .075), ((1.55, 2.45, -.1), (2.35, 2.85, -.15), .075, .04), ((.18, 1.1, .02), (-.35, 2.0, .05), .10, .06), ((-.35, 2.0, .05), (-.55, 2.9, -.1), .06, .03), ((.75, 1.75, -.02), (.7, 2.7, -.1), .07, .03)): rod(tr, a, b, r0, C["warmstone2"], 7, r1=r1)
for k in range(5): t = .15 + k * .17; p = (.18 + 1.2 * t, 1.1 + 1.25 * t, -.02); rod(tr, p, (p[0] - .05, p[1] + .03, .3), .035, C["bark2"], 4, r1=.02)     # stubs to climb by
for c, n, r in (((-.5, 2.85, -.1), 6, .34), ((.7, 3.0, -.2), 6, .34), ((2.2, 3.25, -.45), 5, .30), ((-.75, 2.3, .0), 4, .26), ((1.5, 3.1, -.5), 4, .3)):
    for _ in range(n): blob(tr, tuple(q + R.uniform(-.32, .32) for q in c), R.uniform(.6, 1.0) * r, tint(C[pick_leaf()], .2), .75, .16, 2, vary=.2)
    for _ in range(3): blob(tr, (c[0] + R.uniform(-.35, .35), c[1] - .2, c[2] + .3), .05, C["pink2"], 1.2, .05)
for a in range(6): rod(tr, (.0, .42, 0), (.5 * math.cos(a), .36, .26 * math.sin(a)), .05, C["bark2"], 4, r1=.02)
st = Group("now_stump", (BOAT_X, 0, RAIL_Z)); rod(st, (.0, .3, 0), (.15, 1.75, 0), .07, C["rot"], 5, r1=.04); rod(st, (.15, 1.6, 0), (.5, 2.15, .1), .04, C["rot"], 4, r1=.012); rod(st, (.12, 1.4, 0), (-.25, 2.0, 0), .035, C["rot"], 4, r1=.01)

# ---------------------------------------------------------------- the top of the rock
kx, kz = 17.4, -1.2
for _ in range(16): blob(always, (kx + R.uniform(-.4, .4), CLIFF + R.uniform(0, .28), kz + R.uniform(-.3, .3)), R.uniform(.12, .24), pick("stone", "stone2", "warmstone2"), .7, .2)
crank = Group("crank", (kx, CLIFF + .5, kz)); rod(crank, (-.42, 0, 0), (.22, .02, 0), .045, C["iron"], 7); rod(crank, (.22, .02, 0), (.22, .42, .02), .04, C["iron"], 7); rod(crank, (.22, .42, .02), (.55, .44, .02), .055, C["brass"], 8); cone(crank, (-.52, -.085, 0), .1, .1, .17, C["brass"], 6)
for x, z in ((18.6, -3.4), (16.0, -4.0)): blob(always, (x, CLIFF, z), .5, C["rock"], .8, .25)
rod(always, (19.1, CLIFF - .1, -.4), (19.1, CLIFF + 1.7, -.4), .06, C["wood"], 6); cone(always, (19.1, CLIFF + 1.7, -.4), .09, .09, .06, C["iron"], 7); weeds(now, 18.3, CLIFF, .3); weeds(now, 16.4, CLIFF, -3.2); weeds(now, 13.9, TOP, -2.4)
tree(past, 18.7, CLIFF, -2.9, .55); tree(now, 18.7, CLIFF, -2.9, .55, False)

STATIONS = dict(shore=(3.6, TOP, .8), ledge=(13.5, TOP, -2.55))
for p in STATIONS.values(): winch(always, p); rope(always, (LAMP[0], LAMP[1] - .7, LAMP[2] + .5), (p[0], p[1] + 1.15, p[2]), 1.0, C["rope"], .014, 22)
for _ in range(620):
    x, z = R.uniform(-5.6, 19.4), R.uniform(-6.6, 1.4); h = land_h(x, z)
    if h < TOP - .02 or TOP + .02 < h < CLIFF - .02 or h < 1 and x < 8 and abs(z + .4 - .3 * math.sin(x)) < .75 or abs(x - wx) < 1.6 and z < wz + .3 and x < 3 or abs(x - tx) < .5 and abs(z - tz) < .5: continue
    if x > 8 and h < 1 and R.random() < .5: continue
    for _ in range(3): a = R.uniform(0, TAU); rod(past, (x, h - .03, z), (x + .07 * math.cos(a), h + R.uniform(.12, .27), z + .07 * math.sin(a)), .02, tint(pick("grass", "grass2", "leaf2")), 3, r1=.002)
    if R.random() < .3: blob(past, (x + .05, h + .24, z), .045, pick("pink", "white", "white", "scarf", "oil"), 1, .15)
    if R.random() < .3: rod(now, (x, h - .03, z), (x + R.uniform(-.1, .1), h + R.uniform(.12, .32), z), .012, C["rot"], 3, r1=.002)

bake(sys.argv[1], "rock", ["always", "now_ground", "now"], ["always", "past_ground", "past"], ["always", "now_ground"],
     [((-4.4, TOP + 1.8, -2.7), .7), ((3.5, TOP + 1.8, -3.0), .7), ((-.4, TOP + 1.8, 1.2), .7), ((wx - .4, TOP + 1.2, wz - .6), 1.0), ((tx, TOP + .1, tz + .1), .6)], dict(lamp=LAMP, stations=STATIONS))
