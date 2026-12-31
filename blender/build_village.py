"""Builds the village of the second night: orchard, coffee house, school, and the plane tree between them.

Run:  python blender/build_village.py OUT_DIR
Writes OUT_DIR/village.blend, OUT_DIR/meshes.bin and OUT_DIR/meshes.json.
The keeper, the cat, the rope wheel and the lamp come from build_island.py.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faros_lib import *
from faros_lib import R, C, TAU
from faros_props import *

always = Group("always"); now = Group("now"); past = Group("past")
now_ground = Group("now_ground"); past_ground = Group("past_ground"); cut = Group("past_cut"); ncut = Group("now_cut")

# ---------------------------------------------------------------- land
IC, IR = (2.5, -2.4), (24.5, 8.6)
def coast(a): return 1 + .06 * math.sin(3 * a + 1) + .045 * math.sin(7 * a + .5) + .02 * math.sin(13 * a)
def land_h(x, z):
    return smooth(-5.6, -8.2, z) * (1.7 + 1.1 * math.sin(x * .33 + 1) + .5 * math.sin(x * .9)) + smooth(-14, -19, x) * smooth(.5, -4, z) * 1.3

NR, NA = 28, 170
V = []
for i in range(NR + 1):
    row = []
    for j in range(NA):
        a = (j + .5 * (i % 2)) * TAU / NA; t = i / NR; k = coast(a)
        x = IC[0] + math.cos(a) * IR[0] * t * k + (R.uniform(-.16, .16) if i else 0); z = IC[1] - math.sin(a) * IR[1] * t * k + (R.uniform(-.1, .1) if i else 0)
        row.append((x, land_h(x, z) * (1 - smooth(.78, .98, t)) - smooth(.86, 1.0, t) ** 1.3 * 1.9 + R.uniform(-.03, .03), z))
    V.append(row)

def street(x, z): return abs(z - 1.7 - .25 * math.sin(x * .4)) < .85 + .15 * noise.noise(Vector((x, z, 0))) and -15.2 < x < 21 or math.hypot((x - 8.4) / 2.9, (z + .6) / 2.2) < 1
def ground_tri(a, b, c):
    n = (Vector(b) - Vector(a)).cross(Vector(c) - Vector(a)).normalized()
    if n.y < 0: b, c, n = c, b, -n
    x, y, z = (sum(p[k] for p in (a, b, c)) / 3 for k in range(3))
    if y < -.22 or n.y < .62:
        col = tint(pick("rock", "rock2"), .15); now_ground.tri(a, b, c, col); past_ground.tri(a, b, c, tuple(q * 1.5 for q in col)); return
    s = street(x, z)
    now_ground.tri(a, b, c, tint(C["dirtnow"] if s else pick("dry", "dry2"), .1)); past_ground.tri(a, b, c, tint(pick("dirt", "pave2") if s else pick("grass", "grass2"), .12))
for i in range(NR):
    for j in range(NA):
        a, b, c, d = V[i][j], V[i][(j + 1) % NA], V[i + 1][j], V[i + 1][(j + 1) % NA]
        if i == 0: ground_tri(a, c, d)
        elif i % 2: ground_tri(a, b, d); ground_tri(a, c, d)
        else: ground_tri(a, b, c); ground_tri(b, c, d)
for _ in range(170):
    a = R.uniform(0, TAU); k = coast(a) * R.uniform(.9, 1.02)
    blob(always, (IC[0] + math.cos(a) * IR[0] * k, R.uniform(-1.1, -.45), IC[1] - math.sin(a) * IR[1] * k), R.uniform(.35, .95), pick("rock", "rock2"), .7, .25)

LX, LY, LZ = -23.5, 2.2, -13.5                 # the lighthouse on its own rock, behind the village
for _ in range(60): blob(always, (LX + R.gauss(0, 2.0), R.uniform(-1.0, 1.7), LZ + R.gauss(0, 1.8)), R.uniform(.9, 1.9), pick("rock", "rock2"), .7, .25)
LAMP = lighthouse(always, LX, LY, LZ)

# ================================================================ the orchard of Markos
TH, OX0, OX1, OZ0, OZ1 = 2.0, -6.1, -1.5, -5.4, .2
for g, cols, hole in ((now, ("stone", "stone2"), .03), (past, ("warmstone", "warmstone2"), 0)):
    stone_face(g, True, OX0, OX1, OZ1, -.1, TH, cols, hole=hole); stone_face(g, False, OZ0, OZ1, OX0, -.1, TH, cols, hole=hole)
    x = OX1
    z = OZ0
    while z < OZ1 - .02:                                  # right side, seen from the coffee house
        for k in range(7): bx(g, x - .2, x + R.uniform(0, .05), TH * k / 7 + .012, TH * (k + 1) / 7 - .012, z + .012, min(z + .55, OZ1) - .012, tint(pick(*cols), .12))
        z += .55
    bx(g, OX0 + .12, OX1 - .1, -.3, TH - .03, OZ0, OZ1 - .12, C["dark"])
    x = OX0
    while x < OX1 - .01:
        z = OZ0
        while z < OZ1 - .01:
            col = tint(pick("dry", "dry2"), .1) if g is now else tint((.155, .305, .045), .08)
            bx(g, x + .004, min(x + .66, OX1) - .004, TH - .12, TH + R.uniform(-.012, .012), z + .004, min(z + .7, OZ1) - .004, col); z += .7
        x += .66
BEDS = ((-9.6, -1.5), (-7.05, -1.5))
for x, z in BEDS:                                         # two round beds of soil, there in both times
    blob(always, (x, .0, z), .5, C["soil"], .13, .06, 2, vary=.05)
    for k in range(11): a = k * TAU / 11; blob(always, (x + .56 * math.cos(a), .03, z + .56 * math.sin(a)), .11, pick("stone", "warmstone2"), .8, .2)
cu = Group("past_cuttings", (-11.8, 0, -.9)); cone(cu, (0, 0, 0), .24, .32, .42, C["tile"], 10); cone(cu, (0, .38, 0), .29, .29, .03, C["soil"], 10)
for k in range(5):
    a = k * TAU / 5; e = (.2 * math.cos(a), .95 + .08 * (k % 2), .2 * math.sin(a)); rod(cu, (.1 * math.cos(a), .4, .1 * math.sin(a)), e, .016, C["wood2"], 4)
    for _ in range(3): blob(cu, (e[0] + R.uniform(-.08, .08), e[1] + R.uniform(-.14, .06), e[2] + R.uniform(-.08, .08)), .085, C["leaf2"], .6, .2)
for k in range(5): a = k * 1.2; box(now, (-11.8 + .22 * math.cos(a), .08, -.9 + .2 * math.sin(a)), (.2, .17, .03), C["rust"], (.3, a, .2))
sp = Group("past_sapling"); rod(sp, (0, 0, 0), (.02, .5, 0), .017, C["wood2"], 4)                     # what one plants
for h, a in ((.3, 0), (.4, 2.2), (.5, 4.1), (.55, 1.0)): blob(sp, (.1 * math.cos(a), h, .1 * math.sin(a)), .1, C["leaf2"], .55, .2)
fig = Group("now_fig")                                                                               # what it becomes
P0, P1, P2 = (0, -.05, 0), (.35, 1.05, .02), (1.05, 2.0, -.02)
rod(fig, P0, P1, .27, C["bark"], 8, r1=.21); rod(fig, P1, P2, .2, C["bark"], 7, r1=.14); rod(fig, P2, (1.9, 2.55, -.35), .13, C["bark"], 6, r1=.05)
for k in range(5): t = k / 5; rod(fig, (.02 + .8 * t, .3 + 1.55 * t, .02), (-.12 + .8 * t, .38 + 1.55 * t, .52), .06, C["bark2"], 5, r1=.035)    # branches like steps
for a in range(6): rod(fig, (0, .15, 0), (.5 * math.cos(a), -.05, .5 * math.sin(a)), .09, C["bark2"], 5, r1=.03)
for b in ((-1.0, 2.75, -.5), (-.2, 3.35, -.75), (.75, 3.55, -.6), (1.6, 3.2, -.95), (-.75, 2.35, -1.05), (.4, 2.9, -1.35)):
    rod(fig, P1 if b[0] < .3 else P2, b, .1, C["bark"], 5, r1=.035)
    for _ in range(4): blob(fig, tuple(q + R.uniform(-.36, .36) for q in b), R.uniform(.38, .62), pick("leaf", "leaf2", "plane"), .75, .16, 2, vary=.16)
    for _ in range(3): blob(fig, (b[0] + R.uniform(-.5, .5), b[1] - R.uniform(.2, .5), b[2] + R.uniform(.2, .5)), .06, C["pink2"], 1.2, .1)
for x, z in ((-13.2, -3.4), (-10.9, -3.9), (-8.6, -3.6)): tree(past, x, 0, z, .95, fruit="lemon"); tree(now, x, 0, z, .95, False)
hx0, hx1, hz = -4.5, -2.1, -3.1                           # the tool hut on the terrace
for x in (hx0, hx1 - .12): bx(past, x, x + .12, TH, TH + 1.55, -4.7, hz, C["lime"])
bx(past, hx0, hx1, TH, TH + 1.55, -4.8, -4.66, C["lime"]); wall(past, hx0, hx1, hz, TH, 1.55, C["white"], [(-3.7, -3.0, 0, 1.4)], .12)
bx(past, -3.7, -3.0, TH, TH + 1.4, hz - .08, hz - .03, C["blue"]); tiles(past, hx0 - .15, hx1 + .15, TH + 1.42, TH + 2.0, hz + .2, -4.95, False, 6)
stone_face(now, True, hx0, hx1, hz, TH, TH + 1.2, STONES, .3, .05, jag(3, .3, 1.2, TH)); stone_face(now, True, hx0, hx1, -4.6, TH, TH + 1.5, STONES, .3, .05, jag(5, .5, 1.5, TH)); rubble(now, hx0, hx1, TH + .03, -4.5, -2.5, 26)
# the balance of Markos: iron, so it stands in both times; only what lies in its baskets belongs to one of them
SX, SZ, SA, SH = -3.55, -2.2, 1.2, 2.2                    # post, half its arm, height of the pivot; the same as in land2.gd
keep = R.getstate()                                       # so that nothing else in the village moves
cone(always, (SX, TH, SZ), .4, .3, .12, C["iron"], 10); rod(always, (SX, TH + .05, SZ), (SX, TH + SH + .16, SZ), .07, C["ochre2"], 7); blob(always, (SX, TH + SH + .23, SZ), .11, C["brass"], 1, .02, 2)
cone(always, (SX, TH + SH - .42, SZ + .07), .18, .18, .03, C["brass"], 12, 0, (math.pi / 2, 0, 0))           # the plate the pin goes into
bx(always, SX + SA - .33, SX + SA + .33, TH, TH + .32, SZ - .27, SZ + .27, C["stone"])                            # the stone the tin stands on
arm = Group("scale_arm", (SX, TH + SH, SZ + .07)); rod(arm, (-SA, 0, 0), (0, .1, 0), .05, C["ochre2"], 6, r1=.075); rod(arm, (SA, 0, 0), (0, .1, 0), .05, C["ochre2"], 6, r1=.075)
rod(arm, (0, .07, 0), (0, -.44, 0), .045, C["brass"], 5, r1=.016); blob(arm, (0, .07, .04), .11, C["brass"], 1, .02, 2); [blob(arm, (s * SA, 0, 0), .075, C["brass"], 1, .02, 1) for s in (-1, 1)]
pan = Group("scale_pan"); PR, PB, PK = .42, 1.62, 1.4     # hangs from the end of the arm; its bottom sits on the tin
ring = lambda r, y, n=10: [(r * math.cos(k * TAU / n), y, r * math.sin(k * TAU / n)) for k in range(n)]
for r, y, c, t in ((PR, -PB + .42, "ochre2", .03), (PR * .93, -PB + .21, "rust", .022), (PR * .78, -PB + .01, "ochre2", .022)): q = ring(r, y); [rod(pan, q[k], q[(k + 1) % 10], t, C[c], 4) for k in range(10)]
for a, b in zip(ring(PR, -PB + .42), ring(PR * .78, -PB + .01)): rod(pan, a, b, .017, C["rust"], 3)
for k in range(3): a = k * math.pi / 3; rod(pan, (PR * .78 * math.cos(a), -PB + .01, PR * .78 * math.sin(a)), (-PR * .78 * math.cos(a), -PB + .01, -PR * .78 * math.sin(a)), .017, C["rust"], 3)
for k in range(3): a = math.pi / 2 + k * TAU / 3; rod(pan, (0, -.02, 0), (PR * math.cos(a), -PB + .42, PR * math.sin(a)), .015, C["ochre2"], 3)
lem = Group("past_lemons")                                # a full basket
for n, r, y in ((7, .19, .08), (8, .22, .2), (7, .19, .32), (3, .08, .42)):
    for k in range(n): a = (k + .5 * (n % 2)) * TAU / n; blob(lem, (PK * r * math.cos(a), -PB + PK * (y + R.uniform(-.015, .015)), PK * r * math.sin(a)), .088 * PK, C["lemon"], .85, .08, 2, vary=.1)
for k in range(4): a = k * 1.7; blob(lem, (.28 * math.cos(a), -PB + .56, .28 * math.sin(a)), .1, C["leaf2"], .35, .2)
dry = Group("now_lemons"); [blob(dry, (.2 * math.cos(k * 2.3), -PB + .07, .2 * math.sin(k * 2.3)), .05, C["rot"], .8, .2) for k in range(4)]
pin = Group("scale_pin", (SX, TH + SH - .42, SZ + .1)); rod(pin, (0, 0, -.02), (0, 0, .3), .04, C["brass"], 6); cone(pin, (0, 0, .33), .085, .085, .04, C["brass"], 10, 0, (math.pi / 2, 0, 0)); rod(pin, (-.13, 0, .3), (.13, 0, .3), .028, C["brass"], 5)
R.setstate(keep)
tin = Group("past_tin", (SX + SA, TH + .32, SZ)); box(tin, (0, .1, 0), (.44, .2, .32), C["clothr"]); box(tin, (0, .22, 0), (.47, .04, .35), C["brass"]); box(tin, (0, .243, .04), (.27, .008, .2), C["paper"], (0, .2, 0), .25)
ntin = Group("now_tin", (SX + SA, TH + .32, SZ)); box(ntin, (0, .1, 0), (.44, .2, .32), C["rust"], (0, .3, 0)); box(ntin, (0, .215, 0), (.47, .03, .35), C["rust2"], (.05, .3, .04))
for r in range(3):                                        # vegetables; the third row would stand under a basket
    for k in range(5): g = past if r < 2 else Group("skip"); blob(g, (-5.4 + .34 * k, TH + .1, -1.0 - .5 * r), .13, pick("leaf2", "grass2"), .8, .2); blob(g, (-5.4 + .34 * k, TH + .2, -.93 - .5 * r), .05, C["clothr"], 1, .1)
groups.pop("skip")
for x, c in ((-2.4, "blue2"), (-1.95, "white")): box(past, (x, TH + .3, -.9), (.36, .42, .36), C[c]); box(past, (x, TH + .54, -.9), (.44, .06, .44), C["tile"]); [bx(past, x + s, x + s + .04, TH, TH + .1, -.92, -.88, C["wood"]) for s in (-.15, .12)]
pot(past, -5.75, TH, -.1); tree(past, -1.65, TH, -3.1, .62, fruit="lemon"); tree(now, -1.65, TH, -3.1, .62, False)
rod(past, (-14.6, 0, -.6), (-14.6, .8, -.6), .05, C["wood"], 5); cone(past, (-12.9, 0, 2.95), .3, .34, .55, C["warmstone"], 10); rod(past, (-14.2, 0, -2.2), (-13.8, 1.5, -2.35), .03, C["wood2"], 4)

# ================================================================ the coffee house of Stratis
KX0, KX1, KF, KB, KH, F = .2, 6.2, -1.4, -5.0, 2.75, .15
KD0, KD1, KDH = 2.6, 3.5, 2.0
for g, c in ((now, "stone2"), (past, "pave2")): bx(g, KX0 - .15, KX1 + .15, -.2, F, KB, KF + .32, C[c])
wall(cut, KX0, KX1, KF, F, KH, C["ochre"], [(.85, 1.75, .85, 1.8), (KD0, KD1, 0, KDH), (4.95, 5.75, .85, 1.8)])
for a, b in ((.85, 1.75), (4.95, 5.75)): window(cut, a, b, F + .85, F + 1.8, KF, False)
for x in (KX0, KX1 - .16): bx(cut, x, x + .16, F, F + KH, KF, KF + .05, C["white"])
bx(cut, KX0 - .08, KX1 + .08, F + KH - .05, F + KH + .12, KF - .25, KF + .14, C["white"]); bx(cut, KX0, KX1, F + KH + .12, F + KH + .42, KF - .22, KF - .04, C["ochre"])
bx(cut, 1.5, 4.7, F + KH + .16, F + KH + .78, KF - .06, KF + .06, C["blue"]); bx(cut, 1.42, 4.78, F + KH + .78, F + KH + .86, KF - .08, KF + .1, C["white"]); text(cut, "ΚΑΦΕΝΕΙΟΝ", 3.1, F + KH + .3, KF + .075, .44, C["cloth"], .3)
bx(cut, KD0 - .1, KD1 + .1, F + KDH, F + KDH + .1, KF - .1, KF + .07, C["warmstone"])
for x in (KX0, KX1 - .2): bx(past, x, x + .2, F, F + KH + .4, KB + .2, KF - .2, C["ochre2"])
bx(past, KX0, KX1, F, F + KH + .4, KB, KB + .2, C["ochre2"])
bx(cut, KX0 + .2, KX1 - .2, F + KH - .02, F + KH + .08, -3.1, KF - .2, C["wood"]); bx(past, KX0 + .2, KX1 - .2, F + KH - .02, F + KH + .08, KB + .2, -3.1, C["wood"])
for k in range(5): bx(past, KX0 + .7 + k * 1.1, KX0 + .84 + k * 1.1, F + KH - .16, F + KH - .02, KB + .2, -3.1, C["wood2"])
door = Group("past_cafe_door", (KD0, F, KF - .08)); w = KD1 - KD0
bx(door, .01, w - .01, .02, KDH, -.04, .04, C["blue"]); bx(door, .1, w - .1, 1.0, KDH - .12, .03, .055, C["glass"], .95); bx(door, w / 2 - .02, w / 2 + .02, 1.0, KDH - .12, .055, .07, C["blue"]); bx(door, .1, w - .1, .15, .85, .04, .06, C["blue2"]); bx(door, w - .14, w - .08, .9, 1.02, .06, .12, C["brass"])
slate = Group("past_slate", (4.25, F + 1.3, KF + .03)); box(slate, (0, 0, 0), (.62, .5, .04), C["wood2"]); box(slate, (0, 0, .015), (.54, .42, .03), C["board"])
for k, wd in enumerate((.4, .34, .22)): box(slate, (-.02 - (.4 - wd) / 2, .11 - .1 * k, .032), (wd, .018, .004), C["chalk"], emit=.2)
kp = Group("past_pot", (2.15, F, -1.12)); pot(kp, 0, 0, 0, 1.05, "scarf")
key = Group("past_key", (2.15, F + .012, -1.12)); rod(key, (-.07, 0, 0), (.08, 0, 0), .012, C["brass"], 4, .4); cone(key, (-.09, -.008, 0), .04, .04, .016, C["brass"], 8, .4); box(key, (.065, 0, .025), (.02, .012, .04), C["brass"], emit=.4)
pot(past, 6.0, F, -1.05, 1.0, "white"); table(past, .75, 0, -.2); cup(past, .62, .74, -.1); cup(past, .9, .74, -.3); chair(past, .1, 0, .05, 1.4, C["blue2"]); chair(past, 1.45, 0, .1, -1.2, C["blue2"])
table(past, 5.7, 0, -.15); box(past, (5.7, .755, -.15), (.4, .03, .3), C["wood2"], (0, .3, 0)); chair(past, 6.4, 0, 0, -1.4, C["blue2"]); chair(past, 5.05, 0, .15, 1.3, C["blue2"])
for x in (.0, 6.45):                                      # vine over the front
    rod(cut, (x, 0, .95), (x, 2.75, .95), .05, C["wood"], 5); rod(cut, (x, 2.75, .95), (x, 2.8, KF), .04, C["wood"], 5); rod(now, (x, 0, .95), (x + .1, R.uniform(1.4, 2.6), .9), .05, C["rot"], 5)
rod(cut, (0, 2.77, .95), (6.45, 2.77, .95), .04, C["wood"], 5); rod(past, (6.55, 0, .8), (6.45, 2.7, .9), .05, C["wood"], 5, r1=.03)
wind(2.6, .4, .3)
for _ in range(95): blob(cut, (R.uniform(-.1, 6.5), 2.86 + R.uniform(-.09, .09), .95 - 2.2 * R.random() ** 1.7), R.uniform(.11, .2), pick("leaf", "leaf2", "grass2"), .5, .25)
for _ in range(9):
    x = R.uniform(.2, 6.2)
    for k in range(8): blob(cut, (x + R.uniform(-.05, .05), 2.72 - .035 * k, .9 + R.uniform(-.05, .05)), .038, C["pink2"], 1, .05)
still()
# inside
for i in range(10):
    for j in range(6): bx(past, .4 + i * .56, .4 + (i + 1) * .56 - .01, F, F + .02, KB + .2 + j * .533, KB + .2 + (j + 1) * .533 - .01, C["cloth"] if (i + j) % 2 else C["clothr"])
bx(past, .4, 5.12, F, F + 1.0, -3.7, -3.3, C["blue"]); bx(past, .4, 5.14, F + 1.0, F + 1.06, -3.77, -3.22, C["wood2"])     # the counter, from wall to wall; the numbers are in land2.gd
for k in range(6): bx(past, .52 + k * .77, 1.17 + k * .77, F + .15, F + .85, -3.31, -3.28, C["blue2"])
bx(past, 5.18, 5.98, F + .12, F + .97, -3.55, -3.48, C["wood"]); bx(past, 5.28, 5.88, F + .25, F + .85, -3.49, -3.46, C["wood2"]); bx(past, 5.17, 5.99, F + 1.0, F + 1.06, -3.77, -3.22, C["ochre2"])      # its flap, where only Stratis went in
for x in (5.24, 5.92): bx(past, x - .03, x + .03, F + 1.055, F + 1.075, -3.4, -3.28, C["brass"])
for h in (1.35, 1.8): bx(past, 4.3, 5.85, F + h, F + h + .05, KB + .2, KB + .42, C["wood"]); [cone(past, (4.42 + .19 * k, F + h + .05, KB + .31), .05, .035, .2, C[("brass", "leaf2", "clothb", "white", "tile")[k % 5]], 7, .1) for k in range(8)]
for k in range(3): cup(past, 4.2 + .22 * k, F + 1.06, -3.45)
cone(past, (.95, F, -4.4), .26, .24, .75, C["iron"], 9); cone(past, (.95, F + .2, -4.19), .1, .1, .12, C["ember"], 8, 1.0, (0, 0, 0)); rod(past, (.95, F + .75, -4.4), (.95, F + KH, -4.4), .06, C["iron"], 6)
table(past, 1.5, F, -2.4, .46); chair(past, .85, F, -2.4, math.pi / 2, C["blue2"]); chair(past, 2.15, F, -2.45, -math.pi / 2, C["blue2"]); cone(past, (1.5, F + .74, -2.55), .06, .035, .09, C["brass"], 8); cone(past, (1.5, F + .83, -2.55), .045, .03, .16, C["glass"], 8, 1.0); cup(past, 1.7, F + .74, -2.3)
lst = Group("past_list", (2.75, F + 1.5, KB + .215)); box(lst, (0, 0, 0), (.62, .8, .02), C["paper"], emit=.22)
for k in range(9): box(lst, (0 if k == 0 else -.05, .3 - .07 * k, .012), (.36 if k == 0 else .44 - .06 * (k % 3), .016, .004), C["dark"])
rod(past, (3.2, F + KH - .1, -3.6), (3.2, F + 2.25, -3.6), .01, C["iron"], 3); cone(past, (3.2, F + 2.08, -3.6), .16, .05, .16, C["glass"], 9, 1.0)
keep = R.getstate()                                       # near the counter: his coffee pots, his radio, a hat someone left
for k, r in enumerate((.055, .045, .035)): cone(past, (1.0 + .17 * k, F + 1.06, -3.5), r, r * .75, .07 + .01 * (2 - k), C["brass"], 8); rod(past, (1.0 + .17 * k + r, F + 1.12, -3.5), (1.0 + .17 * k + r + .11, F + 1.16, -3.46), .008, C["wood"], 3)
box(past, (.72, F + 1.10, -3.52), (.26, .07, .2), C["sand"] if "sand" in C else C["brass"])                                      # the tray of hot sand
box(past, (1.75, F + 1.21, -3.55), (.42, .30, .2), C["wood2"]); cone(past, (1.66, F + 1.22, -3.45), .10, .10, .012, C["cloth"], 12, 0, (math.pi / 2, 0, 0)); box(past, (1.87, F + 1.27, -3.445), (.12, .06, .01), C["glass"], emit=.7)
for s in (0, .06): cone(past, (1.84 + s, F + 1.15, -3.45), .017, .017, .02, C["brass"], 7, 0, (math.pi / 2, 0, 0))
for x, c in ((3.9, "coat"), (3.62, "wood")): rod(past, (x, F + 2.05, KB + .2), (x, F + 2.05, KB + .32), .014, C["brass"], 4); cone(past, (x, F + 1.98, KB + .30), .15, .15, .015, C[c], 11, 0, (1.3, 0, 0)); cone(past, (x, F + 1.98, KB + .31), .09, .075, .1, C[c], 10, 0, (1.3, 0, 0))
rod(past, (3.76, F + 2.05, KB + .24), (3.80, F + 1.2, KB + .28), .016, C["wood2"], 5)                                             # and his stick
box(past, (1.36, F + .755, -2.30), (.36, .03, .28), C["wood2"], (0, .15, 0)); [box(past, (1.36 + s * .09, F + .772, -2.30), (.155, .006, .23), C["wood"], (0, .15, 0)) for s in (-1, 1)]; [cone(past, (1.36 + (k - 4) * .037, F + .776, -2.30 + (.08 if k % 2 else -.08)), .017, .017, .01, C["white" if k % 3 else "clothr"], 7) for k in range(9)]    # the backgammon, left open
for k in range(7): rod(past, (.62 + .1 * k, F + 2.2, KB + .24), (.62 + .1 * k, F + 1.95, KB + .24), .006, C["rope"], 3); blob(past, (.62 + .1 * k, F + 1.92 - .02 * (k % 2), KB + .26), .045, C["clothr"], 1.5, .1)     # peppers drying
for k in range(3): blob(past, (3.4 + .13 * k, F + 1.10, -3.5), .05, C["lemon"], .8, .05)
R.setstate(keep)
# as it is now
stone_face(now, True, KX0, KD0 - .1, KF, F, F + 2.4, STONES, .36, .02, jag(1, 1.2, 2.3, F)); stone_face(now, True, KD1 + .1, KX1, KF, F, F + 2.4, STONES, .36, .02, jag(11, .8, 2.2, F))
stone_face(now, True, KX0, KX1, KB + .2, F, F + 2.6, STONES, .36, .015, jag(4, 1.2, 2.6, F)); stone_face(now, False, KB, KF, KX0 + .1, F, F + 2.4, STONES, .36, .015, jag(7, 1.2, 2.4, F)); stone_face(now, False, KB, KF, KX1 - .1, F, F + 2.2, STONES, .36, .02, jag(9, .8, 2.1, F))
for _ in range(70): t = R.random(); blob(now, (3.05 + R.gauss(0, .42), F + .1 + 1.25 * R.random() * (1 - abs(t - .5)), KF - .1 + R.gauss(0, .26)), R.uniform(.13, .34), pick("stone", "stone2"), .75, .25)
for a, b in (((2.4, F + .3, -.9), (3.6, F + 1.9, -1.6)), ((3.7, F + .2, -.8), (2.6, F + 1.6, -1.7)), ((1.2, F + 2.2, -1.6), (2.9, F + .3, -4.0))): rod(now, a, b, .085, C["rot"], 5)
rubble(now, .5, 6.0, F, -4.8, -1.7, 60); chair(now, .3, 0, .1, 1.0, C["rust"], True); chair(now, 5.6, 0, .0, 2.4, C["rust"], True); box(now, (4.1, .06, -.75), (.5, .03, .4), C["board"], (.05, .5, .06)); weeds(now, 5.2, 0, -.7); weeds(now, 1.9, 0, -.6)

keep = R.getstate()                                       # the roof came down along the counter, but not at the end where the flap was
rod(now, (.55, F + .2, -3.45), (5.0, F + .42, -3.55), .11, C["rot"], 6); rod(now, (1.5, F + .75, -3.9), (4.6, F + .1, -3.2), .075, C["rot"], 5)
for k in range(30): blob(now, (.7 + k * .145, F + R.uniform(.05, .3), -3.5 + R.uniform(-.2, .2)), R.uniform(.12, .26), pick("stone", "stone2", "tile2"), .7, .25)
R.setstate(keep)

# ================================================================ the school of Anthi
SX0, SX1, SF, SB, SH = 13.0, 19.4, -1.5, -5.0, 2.9
SD0, SD1, SDH, SW0, SW1, WY0, WY1 = 13.85, 14.75, 2.0, 16.1, 17.3, 1.1, 2.2
for g, c in ((now, "stone2"), (past, "pave")): bx(g, SX0 - .15, SX1 + .15, -.2, F, SB, SF + .3, C[c])
wall(cut, SX0, SX1, SF, F, SH, C["white"], [(SD0, SD1, 0, SDH), (SW0, SW1, WY0, WY1), (18.1, 18.9, WY0, WY1)]); window(cut, 18.1, 18.9, F + WY0, F + WY1, SF, False, "tile")
sash = Group("past_sash", (SW0, F + WY0, SF)); window(sash, 0, SW1 - SW0, 0, WY1 - WY0, 0, False, "tile")
bx(cut, SX0, SD0, F, F + .3, SF, SF + .03, C["ochre"]); bx(cut, SD1, SX1, F, F + .3, SF, SF + .03, C["ochre"])
for x in (13.45, 15.15): cone(cut, (x, F, SF + .14), .12, .1, SH - .15, C["lime"], 10); box(cut, (x, F + .06, SF + .14), (.32, .12, .32), C["white"]); box(cut, (x, F + SH - .1, SF + .14), (.32, .1, .3), C["white"])
bx(cut, 13.2, 15.4, F + SH - .05, F + SH + .12, SF - .1, SF + .34, C["white"])
for zz, flip in ((SF + .33, False), (SF + .1, True)): t = [(13.2, F + SH + .12, zz), (15.4, F + SH + .12, zz), (14.3, F + SH + .75, zz)]; cut.poly(t[::-1] if flip else t, C["ochre"])
text(cut, "ΣΧΟΛΕΙΟΝ", 14.3, F + SH + .2, SF + .345, .27, C["dark"])
sd = Group("past_school_door", (SD0, F, SF - .08)); w = SD1 - SD0; bx(sd, .01, w - .01, .02, SDH, -.04, .04, C["tile"]); [bx(sd, .08, w - .08, a, b, .04, .06, C["tile2"]) for a, b in ((.15, .8), (.95, 1.85))]; bx(sd, w - .14, w - .08, .9, 1.02, .06, .12, C["brass"])
bx(past, SX0, SX1, F, F + SH, SB, SB + .2, C["lime"]); SRY, SZM = SH + 1.05, (SF + SB) / 2
for x in (SX0, SX1 - .2):
    bx(past, x, x + .2, F, F + SH, SB + .2, SF - .2, C["white"])
    for s in (x, x + .2): t = [(s, F + SH, SF), (s, F + SH, SB), (s, F + SRY, SZM)]; past.poly(t if s > x else t[::-1], C["white"])
for g, za, zb in ((cut, SF - .02, SZM), (past, SB + .02, SZM)):      # boards under the tiles
    for k in range(6): t0, t1 = k / 6, (k + 1) / 6 - .012; q = lambda x, t: (x, F + SH - .04 + (SRY - SH + .0) * t, za + (zb - za) * t); g.poly([q(SX0 + .1, t0), q(SX1 - .1, t0), q(SX1 - .1, t1), q(SX0 + .1, t1)], C["wood2"] if k % 2 else C["wood"])
tiles(cut, SX0 - .25, SX1 + .25, F + SH - .12, F + SRY + .05, SF + .25, SZM, False); tiles(past, SX0 - .25, SX1 + .25, F + SH - .12, F + SRY + .05, SB - .25, SZM, True)
bx(past, SX0 - .25, SX1 + .25, F + SRY + .03, F + SRY + .14, SZM - .09, SZM + .09, C["tile2"])
for x in (17.7, 18.5): bx(past, x, x + .14, F + SRY, F + SRY + .85, SZM - .12, SZM + .12, C["white"])
bx(past, 17.66, 18.68, F + SRY + .85, F + SRY + .98, SZM - .16, SZM + .16, C["white"]); bell = Group("past_bell", (18.17, F + SRY + .84, SZM)); cone(bell, (0, -.38, 0), .19, .09, .3, C["brass"], 10); rod(bell, (0, -.1, 0), (0, 0, 0), .02, C["iron"], 4); blob(bell, (0, -.4, 0), .045, C["iron"], 1, .05)
for k in range(11): bx(past, 13.2 + k * .545, 13.2 + (k + 1) * .545 - .012, F, F + .02, SB + .2, SF - .2, tint(pick("wood", "wood2"), .1))
bb = Group("past_board", (17.2, F + 1.62, SB + .23)); box(bb, (0, 0, 0), (2.1, 1.1, .05), C["wood2"]); box(bb, (0, 0, .02), (1.98, .98, .03), C["board"])
box(bb, (-.2, .37, .038), (1.2, .035, .004), C["chalk"], emit=.25)
for k, wd in enumerate((1.7, 1.55, 1.75, 1.3, 1.6, .8)): box(bb, (-.88 + wd / 2, .24 - .1 * k, .038), (wd, .018, .004), C["chalk"], emit=.2)
box(bb, (.62, -.36, .038), (.05, .2, .004), C["chalk"], emit=.25); blob(bb, (.62, -.22, .04), .05, C["oil"], 1, .05, sz=.1, emit=.5)       # a small drawing: the lighthouse
for x in (16.0, 17.2, 18.4):                              # desks
    box(past, (x, F + .62, -3.15), (.95, .04, .42), C["wood2"], (.12, 0, 0)); box(past, (x, F + .36, -2.72), (.95, .04, .24), C["wood2"])
    for s in (-.4, .4): rod(past, (x + s, F, -3.15), (x + s, F + .6, -3.15), .025, C["iron"], 4); rod(past, (x + s, F, -2.72), (x + s, F + .36, -2.72), .025, C["iron"], 4)
    box(past, (x - .15, F + .655, -3.12), (.24, .012, .17), C[R.choice(("clothr", "clothb", "cloth"))], (.12, .15, 0)); rod(past, (x + .12, F + .66, -3.15), (x + .27, F + .65, -3.05), .008, C["oil"], 3)
box(past, (13.75, F + 1.75, SB + .22), (.7, .95, .03), C["cloth"]); [blob(past, (13.75 + R.uniform(-.25, .25), F + 1.75 + R.uniform(-.35, .35), SB + .235), R.uniform(.05, .13), C["leaf2"], 1, .3, sz=.1) for _ in range(8)]
cone(past, (15.45, F + .02, -4.5), .2, .2, .55, C["iron"], 8); blob(past, (15.45, F + .3, -4.3), .07, C["ember"], 1, .1, emit=1.0)
rod(past, (16.0, F + SH - .05, -3.6), (16.0, F + 2.35, -3.6), .01, C["iron"], 3); cone(past, (16.0, F + 2.18, -3.6), .16, .05, .16, C["glass"], 9, 1.0)
for k, (dx, dz) in enumerate(((0, 0), (.42, 0), (.84, -.21), (.84, .21), (1.26, 0), (1.68, -.21), (1.68, .21))): box(past, (17.6 + dx, .035, .35 + dz), (.38, .02, .38), C["chalk"]); box(past, (17.6 + dx, .038, .35 + dz), (.32, .022, .32), C["dirt"])
blob(past, (19.3, .15, -.4), .15, C["clothr"], 1, .02, 2); pot(past, 15.7, F, -1.32, .8); pot(past, 19.75, 0, -1.2, 1.1, "oil")
keep = R.getstate()                                       # near: letters over the board, a globe, bags on their hooks, what they drew
text(past, "Α Β Γ Δ Ε Ζ Η Θ", 17.2, F + 2.40, SB + .215, .20, C["blue2"], .15); bx(past, 16.1, 18.3, F + 2.33, F + 2.345, SB + .2, SB + .22, C["wood2"])
rod(past, (18.68, F + .64, -3.2), (18.68, F + .72, -3.2), .012, C["brass"], 4); blob(past, (18.68, F + .82, -3.2), .11, C["blue2"], 1, .01, 2, vary=.02); [blob(past, (18.68 + .085 * math.cos(a), F + .82 + b, -3.2 + .085 * math.sin(a)), .045, C["leaf2"], 1, .2) for a, b in ((.7, .03), (1.6, -.02), (2.6, .05))]
for k, c in enumerate(("clothr", "clothb", "leaf2")): box(past, (16.88, F + .665 + .03 * k, -3.2), (.24, .028, .17), C[c], (0, .15 * k, 0))
blob(past, (16.28, F + .68, -3.1), .04, C["clothr"], 1, .03, 2)                                                          # an apple for the teacher
rod(past, (SX1 - .22, F + 1.35, -4.5), (SX1 - .22, F + 1.35, -2.3), .02, C["wood"], 4)
for k, c in enumerate(("clothr", "wood2", "clothb", "leaf2", "ochre")): z = -4.35 + .46 * k; rod(past, (SX1 - .24, F + 1.36, z), (SX1 - .26, F + 1.12, z), .010, C["rope"], 3); box(past, (SX1 - .30, F + 1.0, z), (.10, .26, .24), C[c], (0, 0, .05)); box(past, (SX1 - .355, F + 1.05, z), (.02, .13, .22), C["cloth"], (0, 0, .05))
for k, (y, z, c) in enumerate(((1.75, -4.2, "oil"), (1.80, -3.6, "clothb"), (1.74, -3.0, "clothr"))): box(past, (SX0 + .215, F + y, z), (.012, .30, .38), C["paper"], (.05 * (k - 1), 0, 0)); blob(past, (SX0 + .225, F + y + .03, z), .07, C[c], 1, .3, sx=.1); box(past, (SX0 + .224, F + y - .09, z), (.006, .02, .26), C["leaf2"])
for x in (16.0, 17.2): cone(past, (x + .38, F + .655, -3.24), .025, .03, .035, C["blue2"], 7)
R.setstate(keep)
# as it is now
stone_face(ncut, True, SX0, SD0, SF, F, F + 2.7, STONES, .36, .01, jag(21, 1.8, 2.7, F)); stone_face(ncut, True, SD1, SW0, SF, F, F + 2.7, STONES, .36, .01, jag(22, 1.7, 2.6, F))
stone_face(ncut, True, SW0, SW1, SF, F, F + WY0, STONES, .36, 0); stone_face(ncut, True, SW1, SX1, SF, F, F + 2.7, STONES, .36, .01, jag(23, 1.5, 2.5, F)); box(ncut, ((SW0 + SW1) / 2, F + WY1 + .07, SF - .1), (1.7, .16, .3), C["rot"], (0, 0, .04))
for k in range(2): bx(ncut, (SD0, SD1 - .26)[k], (SD0 + .26, SD1)[k], F, F + 1.9, SF - .3, SF - .02, C["stone2"])
for _ in range(75): blob(now, (14.3 + R.gauss(0, .3), F + 1.6 * R.random() ** 1.3, SF - .05 + R.gauss(0, .2)), R.uniform(.14, .33), pick("stone", "stone2"), .75, .25)
for a, b in (((13.7, F + .1, -.9), (14.9, F + 1.9, -1.7)), ((15.0, F + .1, -1.0), (13.9, F + 1.7, -1.7))): rod(now, a, b, .085, C["rot"], 5)
stone_face(now, True, SX0, SX1, SB + .2, F, F + 2.8, STONES, .36, .012, jag(24, 1.9, 2.8, F)); stone_face(now, False, SB, SF, SX0 + .1, F, F + 2.6, STONES, .36, .012, jag(27, 1.6, 2.6, F)); stone_face(now, False, SB, SF, SX1 - .1, F, F + 2.4, STONES, .36, .015, jag(29, 1.2, 2.3, F))
nb = Group("now_board", (17.2, F + 1.3, SB + .42)); box(nb, (0, 0, 0), (2.0, 1.0, .05), (.055, .065, .065), (-.1, 0, .13))
for x in (16.1, 18.3): box(now, (x, F + .3, -3.1), (.95, .04, .42), C["rot"], (.4, .3, .25)); rod(now, (x, F, -3.2), (x, F + .3, -3.2), .02, C["rust"], 4)
rubble(now, 13.4, 19.0, F, -4.7, -4.2, 20, .2); rubble(now, 17.8, 19.0, F, -4.0, -1.9, 26); rod(now, (19.1, F + 2.1, -2.0), (17.9, F + .1, -4.1), .08, C["rot"], 5); weeds(now, 12.6, 0, -.8); weeds(now, 18.6, 0, -.8); weeds(now, 15.6, 0, -.7)

def cart(g, c1, c2, wheelc):                              # the school's iron handcart
    box(g, (0, .5, 0), (1.05, .42, .62), c1, taper=1.06); box(g, (0, .72, 0), (1.0, .03, .58), c2)
    for sx in (-.33, .33):
        for sz in (-.34, .34): cone(g, (sx, .2, sz - .03), .2, .2, .06, wheelc, 10, 0, (math.pi / 2, 0, 0)); cone(g, (sx, .2, sz + (.0 if sz > 0 else -.05)), .06, .06, .1, c2, 6, 0, (math.pi / 2, 0, 0))
    for s in (-.22, .22): rod(g, (-.5, .6, s), (-.86, .86, s), .022, c2, 4)
    rod(g, (-.86, .86, -.24), (-.86, .86, .24), .026, c2, 5)
cart(Group("past_cart"), C["clothr"], C["blue2"], C["iron"]); cart(Group("now_cart"), C["rust"], C["rust2"], C["rust2"])

# ================================================================ the plane tree, the same in both times
PX, PZ = 8.7, -3.0
rod(always, (PX, -.1, PZ), (PX + .15, 1.7, PZ), .52, C["bark"], 9, r1=.38)
for k in range(7): a = k * TAU / 7; rod(always, (PX, .25, PZ), (PX + .95 * math.cos(a), -.06, PZ + .95 * math.sin(a)), .17, C["bark2"], 5, r1=.05)
for b in ((-1.9, 3.5, .1), (1.9, 3.3, -.2), (.4, 4.3, .5), (-.9, 4.1, -.9), (1.1, 4.0, -1.2), (-2.3, 2.9, -.9), (2.3, 2.8, .6)):
    e = (PX + b[0], b[1], PZ + b[2]); rod(always, (PX + .15, 1.6, PZ), e, .2, C["bark"], 6, r1=.06)
    wind(1.7, 3.0, .5)
    for _ in range(5): blob(always, tuple(q + R.uniform(-.55, .55) for q in e), R.uniform(.55, .95), pick("plane", "plane2", "leaf"), .72, .16, 2, vary=.14)
    still()
BZ = -1.35
for k in range(3): bx(always, 7.55 + k * .78, 7.55 + (k + 1) * .78 - .02, .32, .44, BZ - .22, BZ + .22, tint(C["warmstone2"], .06))
for x in (7.75, 9.5): bx(always, x, x + .2, -.05, .32, BZ - .17, BZ + .17, C["stone"])
rod(past, (12.0, 0, 2.9), (12.0, 2.1, 2.9), .035, C["iron"], 5); box(past, (12.0, 2.25, 2.9), (.18, .28, .18), C["glass"], emit=1.0); cone(past, (12.0, 2.39, 2.9), .15, .01, .13, C["iron"], 4)
rod(past, (-1.0, 0, -.9), (-1.0, 2.1, -.9), .035, C["iron"], 5); box(past, (-1.0, 2.25, -.9), (.18, .28, .18), C["glass"], emit=1.0); cone(past, (-1.0, 2.39, -.9), .15, .01, .13, C["iron"], 4)
for x, z in ((12.0, 2.9), (-1.0, -.9)): rod(now, (x, 0, z), (x + .25, 1.5, z), .035, C["rust"], 4)

STATIONS = dict(orchard=(-13.6, 0, 1.0), terrace=(-5.35, TH, -4.5), cafe=(-.95, 0, 2.6), school=(10.6, 0, 2.6), classroom=(14.6, F, -4.35))
for p in STATIONS.values(): winch(always, p)
for k in ("orchard", "cafe", "school"): p = STATIONS[k]; rope(always, (LAMP[0] + .6, LAMP[1] - .7, LAMP[2] + .4), (p[0], 1.15, p[2]), 1.6, C["rope"], .014, 26)

for _ in range(2300):                                     # grass, flowers, dead stalks
    a, t = R.uniform(0, TAU), math.sqrt(R.random()) * .86; k = coast(a); x, z = IC[0] + math.cos(a) * IR[0] * t * k, IC[1] - math.sin(a) * IR[1] * t * k
    if street(x, z) or OX0 - .2 < x < OX1 + .2 and OZ0 < z < OZ1 + .2 or KX0 - .3 < x < KX1 + .4 and -5.2 < z < 1.0 or SX0 - .3 < x < SX1 + .3 and -5.2 < z < -.9 or any(math.hypot(x - p, z - q) < .75 for p, q in BEDS) or math.hypot(x + 11.8, z + .9) < .5: continue
    h = land_h(x, z)
    wind(h - .03, .27, 1, True); tuft(past, x, h, z)
    if R.random() < .3: blob(past, (x + .05, h + .24, z), .045, pick("pink", "white", "white", "scarf", "oil"), 1, .15)
    if R.random() < .3: rod(now, (x, h - .02, z), (x + R.uniform(-.1, .1), h + R.uniform(.12, .32), z), .012, C["rot"], 3, r1=.002)
    still()

bake(sys.argv[1], "village", ["always", "now_ground", "now", "now_cut", "now_board", "now_tin"],
     ["always", "past_ground", "past", "past_cut", "past_cafe_door", "past_school_door", "past_sash", "past_board", "past_list"], ["always", "now_ground"],
     [((1.5, F + 1.25, -2.55), 1.1), ((3.2, F + 1.95, -3.6), 1.3), ((.95, F + .4, -3.9), .6), ((1.3, F + 1.3, KF + .45), .7), ((5.35, F + 1.3, KF + .45), .7), ((3.05, F + 1.5, KF + .5), .6),
      ((16.0, F + 2.05, -3.6), 1.6), ((15.45, F + .4, -4.0), .4), ((16.7, F + 1.6, SF + .45), .8), ((18.5, F + 1.6, SF + .45), .7), ((12.0, 2.2, 2.6), .7), ((-1.0, 2.2, -.6), .7)],
     dict(lamp=LAMP, stations=STATIONS))
