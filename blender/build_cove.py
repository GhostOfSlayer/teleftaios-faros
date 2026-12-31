"""Builds the cove of the third night: the shore, the sea bed, the chapel on its rock and the twelfth boat.

Run:  python blender/build_cove.py OUT_DIR
The light lowers the sea, so the sea bed is modelled whole. land_h() is repeated in game/scripts/land3.gd.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faros_lib import *
from faros_lib import R, C, TAU
from faros_props import *

C.update(sand=(.40, .34, .23), sand2=(.32, .28, .20), weed=(.05, .16, .09), weed2=(.10, .20, .07), star=(.70, .16, .05), shell=(.72, .60, .50), dome=(.03, .17, .48))
always = Group("always"); now = Group("now"); past = Group("past"); now_ground = Group("now_ground"); past_ground = Group("past_ground"); cut = Group("past_cut"); ncut = Group("now_cut")

TOP, BED = .35, -1.7
ISLES = ((0, -2.5, 5.4, 4.2, 1.7), (10.5, -2.0, .8, 1.0, .4), (20.6, -2.2, 4.0, 3.0, .6), (-16.3, -2.2, 3.8, 2.8, .4))   # centre, half size, width of the slope
def isle(x, z, i): cx, cz, hx, hz, w = i; return math.hypot(max(abs(x - cx) - hx, 0), max(abs(z - cz) - hz, 0)) / w
def land_h(x, z):
    bed = BED - 1.9 * smooth(11.9, 12.5, x) * (1 - smooth(15.6, 16.3, x))
    h = max(bed + (TOP - BED) * (1 - smooth(0, 1, isle(x, z, i))) if isle(x, z, i) < 1 else bed for i in ISLES)
    return min(h, TOP)

# ---------------------------------------------------------------- the ground, above and below the water
SX, SZ = .42, .42; X0, X1, Z0, Z1 = -27.0, 28.0, -10.0, 5.4
nx, nz = int((X1 - X0) / SX), int((Z1 - Z0) / SZ); V = []
def edge(x, z): return smooth(4.0, 5.2, z) + smooth(-7.6, -9.4, z) + smooth(-23, -26, x) + smooth(25.5, 27.5, x)
for j in range(nz + 1):
    row = []
    for i in range(nx + 1):
        x, z = X0 + i * SX + R.uniform(-.13, .13), Z0 + j * SZ + R.uniform(-.13, .13); h = land_h(x, z)
        h += .10 * noise.noise(Vector((x * .5, z * .5, 1))) * (1 if h < -1 else .25) + R.uniform(-.02, .02) - 3.0 * min(1, edge(x, z)); row.append((x, h, z))
    V.append(row)
def tri(a, b, c):
    n = (Vector(b) - Vector(a)).cross(Vector(c) - Vector(a)).normalized()
    if n.y < 0: b, c, n = c, b, -n
    x, y, z = (sum(p[k] for p in (a, b, c)) / 3 for k in range(3))
    if y < -.35:
        always.tri(a, b, c, tint(pick("rock", "rock2") if n.y < .75 else pick("sand", "sand", "sand2"), .10)); return
    if n.y < .7: col = tint(pick("rock", "rock2"), .15); now_ground.tri(a, b, c, col); past_ground.tri(a, b, c, tuple(q * 1.6 for q in col)); return
    beach = abs(x) > 4.3 and abs(x) < 8 or z > .6 or y < .2 or abs(z + .4 - .3 * math.sin(x)) < .7
    now_ground.tri(a, b, c, tint(C["dirtnow"] if beach else pick("dry", "dry2"), .1)); past_ground.tri(a, b, c, tint(pick("sand", "dirt") if beach else pick("grass", "grass2"), .12))
for j in range(nz):
    for i in range(nx):
        a, b, c, d = V[j][i], V[j][i + 1], V[j + 1][i], V[j + 1][i + 1]
        if (i + j) % 2: tri(a, b, c); tri(b, c, d)
        else: tri(a, b, d); tri(a, c, d)
def rocks(n, cx, cz, hx, hz, lo, hi, y0=-1.2, y1=-.1):       # round the edge of an islet
    for _ in range(n):
        a = R.uniform(0, TAU); k = 1 / max(abs(math.cos(a)), abs(math.sin(a)))
        x, z = cx + math.cos(a) * k * hx, cz - math.sin(a) * k * hz
        if x > 15.8 and x < 17.4 and abs(z + 2) < .8 or x > 9.9 and x < 11.5 and z > -1.3 or 11 < x < 11.8 and abs(z + 2) < .7 or -13 < x < -11.8 and -2.4 < z < 0: continue
        g = Group("skip") if 15.2 < x < 17.6 and abs(z - LOGZ) < .85 else always           # where the log comes up
        blob(g, (x, R.uniform(y0, y1), z), R.uniform(lo, hi), pick("rock", "rock2"), .8, .22)
LOGX, LOGZ = 11.75, .3                                        # the end of the log that is chained to the sea bed; the same as in land3.gd
rocks(60, 20.6, -2.2, 4.25, 3.3, .4, .85); rocks(52, -16.3, -2.2, 4.05, 3.05, .4, .8); rocks(16, 10.5, -2.0, .95, 1.2, .3, .5)
for _ in range(90): a = R.uniform(.12, math.pi - .12); blob(always, (6.6 * math.cos(a) * 1.05, R.uniform(-1.3, -.1), -3.0 - 4.9 * math.sin(a)), R.uniform(.5, 1.1), pick("rock", "rock2"), .7, .25)

LX, LY, LZ = -1.2, 1.5, -10.2
for _ in range(46): a, b, d = R.gauss(0, 1.9), R.uniform(-1.2, 1.1), R.gauss(.6, 1.6); blob(always, (LX + a, min(b, 1.1 - .9 * max(0, math.hypot(a, d - .6) - 2.2)), LZ + d), R.uniform(.9, 1.8), pick("rock", "rock2"), .7, .25)
LAMP = lighthouse(always, LX, LY, LZ)

# ---------------------------------------------------------------- what the sea hides
def free(x, z): return land_h(x, z) < -1.55 and not (12.0 < x < 16.4)
def sea_bed(n, f):
    k = 0
    while k < n:
        x, z = R.uniform(-22, 25), R.uniform(-6.5, 3.4)
        if free(x, z): f(x, land_h(x, z), z); k += 1
def weed(x, y, z):
    if abs(z) < 1.4 and abs(x) < 13 and R.random() < .6: return
    for _ in range(4):
        a = R.uniform(0, TAU); p = (x, y - .05, z); c = pick("weed", "weed2")
        for s in range(3): q = (p[0] + .09 * math.cos(a + s), p[1] + R.uniform(.12, .24), p[2] + .09 * math.sin(a + s)); rod(always, p, q, .03 - .008 * s, tint(c), 3, r1=.022 - .008 * s); p = q
sea_bed(210, weed); sea_bed(70, lambda x, y, z: blob(always, (x, y, z), R.uniform(.08, .26), pick("rock", "rock2", "shell"), .6, .2))
def star(x, y, z):
    t = R.uniform(0, 1)
    for k in range(5): a = t + k * TAU / 5; rod(always, (x, y + .06, z), (x + .15 * math.cos(a), y + .04, z + .15 * math.sin(a)), .035, C["star"], 4, r1=.01)
sea_bed(26, star); sea_bed(34, lambda x, y, z: cone(always, (x, y + .04, z), .06, .0, .1, C["shell"], 6, 0, (1.2, R.uniform(0, 6), 0)))
def amphora(x, y, z, ry):
    P = lambda p: tuple(a + b for a, b in zip(rot(p, 1.35, ry, 0), (x, y + .16, z)))
    pr = None
    for h, r in ((0, .03), (.12, .13), (.34, .19), (.52, .15), (.62, .06), (.76, .07)):
        ring = [P((r * math.cos(i * TAU / 9), h, r * math.sin(i * TAU / 9))) for i in range(9)]
        if pr: [always.poly([pr[i], ring[i], ring[(i + 1) % 9], pr[(i + 1) % 9]], tint(C["tile"], .08)) for i in range(9)]
        pr = ring
for p in ((8.2, -2.8, .6), (8.8, -3.3, 2.0), (-8.6, 1.7, 1.1), (-9.4, -3.4, 4.0)): amphora(p[0], land_h(p[0], p[1]), p[1], p[2])
for k in range(6):                                          # the ribs of an old wreck
    x = -8.4 + k * .42
    for s in (-1, 1): rod(always, (x, BED - .05, -4.2), (x, BED + .5, -4.2 + s * .55), .05, C["rot"], 4); rod(always, (x, BED + .5, -4.2 + s * .55), (x + .04, BED + 1.0 - .1 * k, -4.2 + s * .62), .045, C["rot"], 4, r1=.02)
rod(always, (-8.9, BED, -4.2), (-5.9, BED + .02, -4.2), .08, C["rot"], 5)
rod(always, (9.0, BED - .1, -4.3), (9.0, BED + 1.0, -4.3), .28, C["warmstone"], 9); rod(always, (7.6, BED + .22, -4.0), (8.7, BED + .22, -4.9), .26, C["warmstone2"], 9)   # a column much older than all this
for k in range(7): t = k / 6; bx(always, 10.62, 11.4, BED - .3, BED + (TOP - BED) * (k + 1) / 7, 1.0 - k * .3 - .3, 1.0 - k * .3, tint(C["warmstone2"], .08))                   # steps cut in the middle rock

# ---------------------------------------------------------------- the shore
wx, wz = -1.7, -4.6                                           # the net shed
for x in (wx - 1.3, wx + 1.18): bx(past, x, x + .12, TOP, TOP + 1.7, wz - 1.6, wz, C["lime"])
bx(past, wx - 1.3, wx + 1.3, TOP, TOP + 1.7, wz - 1.72, wz - 1.6, C["lime"]); wall(past, wx - 1.3, wx + 1.3, wz, TOP, 1.7, C["white"], [(wx - .95, wx - .15, 0, 1.45)], .12)
bx(past, wx - .95, wx - .15, TOP, TOP + 1.45, wz - .09, wz - .03, C["blue"]); window(past, wx + .3, wx + .85, TOP + .7, TOP + 1.25, wz, False); tiles(past, wx - 1.45, wx + 1.45, TOP + 1.58, TOP + 2.2, wz + .2, wz - 1.9, False, 6)
stone_face(now, True, wx - 1.3, wx + 1.3, wz, TOP, TOP + 1.4, STONES, .3, .05, jag(3, .4, 1.4, TOP)); stone_face(now, True, wx - 1.3, wx + 1.3, wz - 1.6, TOP, TOP + 1.7, STONES, .3, .04, jag(8, .7, 1.7, TOP)); rubble(now, wx - 1.2, wx + 1.2, TOP, wz - 1.4, wz + .2, 24)
for x in (1.4, 2.5, 3.6): rod(past, (x, TOP, -4.7), (x, TOP + 1.5, -4.7), .035, C["wood2"], 5); rod(now, (x, TOP, -4.7), (x + .1, TOP + R.uniform(.4, 1.1), -4.7), .035, C["rot"], 5)
for k in range(15):                                          # nets hung out to dry
    x = 1.4 + k * 2.2 / 14; s = .12 * math.sin((x - 1.4) * TAU / 1.1); rod(past, (x, TOP + 1.42 - .1 * abs(math.sin((x - 1.4) * math.pi / 1.1)), -4.68), (x + .08, TOP + .35, -4.6 + s), .008, C["oil"], 3)
for k in range(6): y = TOP + .42 + k * .16; [rod(past, (1.4 + i * .275, y + .03 * math.sin(i), -4.63), (1.4 + (i + 1) * .275, y + .03 * math.sin(i + 1), -4.63), .008, C["oil"], 3) for i in range(8)]
for k in range(8): blob(past, (1.45 + k * .3, TOP + .3, -4.55), .07, C["clothr"], .8, .05)
for x, z in ((2.2, -3.4), (2.7, -3.25), (2.45, -3.3)): box(past, (x, TOP + (.14 if x != 2.45 else .42), z), (.42, .26, .34), C["wood2"], (0, R.uniform(-.2, .2), 0))
for x, z in ((-4.4, -2.9), (4.6, -2.4), (-.4, .9)): rod(past, (x, TOP, z), (x, TOP + 1.7, z), .035, C["iron"], 5); box(past, (x, TOP + 1.85, z), (.18, .28, .18), C["glass"], emit=1.0); cone(past, (x, TOP + 1.99, z), .15, .01, .13, C["iron"], 4); rod(now, (x, TOP, z), (x + .2, TOP + 1.1, z), .035, C["rust"], 4)
pot(past, wx + 1.55, TOP, wz + .25, 1.1); tree(past, 4.3, TOP, -4.9, .8); tree(now, 4.3, TOP, -4.9, .8, False); weeds(now, 1.0, TOP, -3.6); weeds(now, -3.6, TOP, -3.9)
for k in range(3): bx(always, -.75 + k * .5, -.27 + k * .5, TOP + .3, TOP + .42, -2.0, -1.55, tint(C["warmstone2"], .06))
for x in (-.6, .5): bx(always, x, x + .16, TOP - .05, TOP + .3, -1.95, -1.6, C["stone"])

# ---------------------------------------------------------------- the chapel
CX0, CX1, CF, CB, FL, CH = 18.7, 22.7, -1.9, -5.0, TOP + .15, 2.2
for g, c in ((now, "stone2"), (past, "pave")): bx(g, CX0 - .15, CX1 + .15, TOP - .3, FL, CB - .1, CF + .35, C[c])
CD0, CD1 = 19.2, 20.05
wall(cut, CX0, CX1, CF, FL, CH, C["white"], [(CD0, CD1, 0, 1.6), (21.1, 21.7, .8, 1.5)]); window(cut, 21.1, 21.7, FL + .8, FL + 1.5, CF, False)
bx(cut, CD0 - .1, CD0, FL, FL + 1.7, CF - .02, CF + .05, C["blue"]); bx(cut, CD1, CD1 + .1, FL, FL + 1.7, CF - .02, CF + .05, C["blue"]); bx(cut, CD0 - .1, CD1 + .1, FL + 1.6, FL + 1.72, CF - .02, CF + .05, C["blue"])
for x in (CX0, CX1 - .2): bx(past, x, x + .2, FL, FL + CH, CB, CF - .2, C["white"])
bx(past, CX0, CX1, FL, FL + CH, CB, CB + .2, C["white"]); bx(cut, CX0 - .08, CX1 + .08, FL + CH, FL + CH + .16, CB - .08, CF + .08, C["lime"])
dx, dz = 21.1, -3.45; cone(cut, (dx, FL + CH + .16, dz), .98, .95, .45, C["white"], 14)
for k in range(5): a0, a1 = k * math.pi / 10, (k + 1) * math.pi / 10; cone(cut, (dx, FL + CH + .61 + 1.0 * math.sin(a0), dz), 1.02 * math.cos(a0), max(1.02 * math.cos(a1), .0001), 1.0 * (math.sin(a1) - math.sin(a0)), C["dome"], 14, caps=False)
ct = FL + CH + 1.6; bx(cut, dx - .035, dx + .035, ct, ct + .5, dz - .03, dz + .03, C["white"]); bx(cut, dx - .16, dx + .16, ct + .26, ct + .33, dz - .03, dz + .03, C["white"])
for x in (CD0 - .12, CD1 - .02): bx(cut, x, x + .14, FL + CH + .16, FL + CH + .95, CF - .3, CF - .05, C["white"])
bx(cut, CD0 - .16, CD1 + .16, FL + CH + .95, FL + CH + 1.1, CF - .34, CF - .02, C["white"]); bell = Group("past_bell", ((CD0 + CD1) / 2, FL + CH + .93, CF - .17)); cone(bell, (0, -.42, 0), .2, .1, .32, C["brass"], 10); rod(bell, (0, -.1, 0), (0, 0, 0), .02, C["iron"], 4); blob(bell, (0, -.43, 0), .045, C["iron"], 1, .05)
rod(cut, (CD0 - .3, FL + .8, CF + .1), ((CD0 + CD1) / 2, FL + CH + .5, CF - .1), .012, C["rope"], 3)
for i in range(7):
    for j in range(5): bx(past, CX0 + .2 + i * .514, CX0 + .2 + (i + 1) * .514 - .01, FL, FL + .02, CB + .2 + j * .54, CB + .2 + (j + 1) * .54 - .01, C["cloth"] if (i + j) % 2 else C["stone"])
bx(past, 21.0, 22.45, FL, FL + 1.55, CB + .2, CB + .28, C["wood"])                                                           # icon screen: gold panels, no faces
for k in range(3): bx(past, 21.08 + k * .47, 21.46 + k * .47, FL + .55, FL + 1.35, CB + .28, CB + .31, C["brass"]); blob(past, (21.27 + k * .47, FL + 1.02, CB + .31), .1, C["oil"], 1.1, .03, 2, sz=.2)
stand = (20.15, FL, -4.35); cone(past, (stand[0], FL, stand[2]), .3, .22, .08, C["brass"], 10); rod(past, (stand[0], FL, stand[2]), (stand[0], FL + .8, stand[2]), .04, C["brass"], 6); cone(past, (stand[0], FL + .8, stand[2]), .36, .42, .1, C["brass"], 14); cone(past, (stand[0], FL + .885, stand[2]), .38, .38, .02, C["sand"], 14)
for k in range(11):                                          # eleven candles, none of them lit
    a = k * TAU / 11 if k else 0; r = .27 if k else 0; rod(past, (stand[0] + r * math.cos(a), FL + .9, stand[2] + r * math.sin(a)), (stand[0] + r * math.cos(a), FL + 1.22, stand[2] + r * math.sin(a)), .018, C["cloth"], 4)
sheet = Group("past_note", (stand[0] - .02, FL + .62, stand[2] + .33)); box(sheet, (0, 0, 0), (.34, .44, .015), C["paper"], (-.12, 0, 0), .2)
for k in range(6): box(sheet, (-.01, .14 - .055 * k, .012 + .006 * (2 - k)), (.24 - .05 * (k % 2), .012, .004), C["dark"], (-.12, 0, 0))
def ship(g, x, y, z, s, col, ry=0):                           # a little votive ship
    P = lambda p: tuple(a + b * s for a, b in zip((x, y, z), rot(p, 0, ry, 0)))
    top = [(-.5, .2, 0), (-.2, .14, .16), (.25, .14, .16), (.5, .22, 0), (.25, .14, -.16), (-.2, .14, -.16)]; bot = [(-.34, 0, 0), (-.15, -.02, .06), (.2, -.02, .06), (.36, 0, 0), (.2, -.02, -.06), (-.15, -.02, -.06)]
    for i in range(6): j = (i + 1) % 6; q = [P(bot[i]), P(bot[j]), P(top[j]), P(top[i])]; g.poly(q, col); g.poly(q[::-1], col)
    b = [P(v) for v in bot]; g.poly(b, col); g.poly(b[::-1], col); rod(g, P((0, 0, 0)), P((0, .85, 0)), .02 * s, C["wood"], 4); t = [P((.02, .8, 0)), P((.02, .22, 0)), P((.42, .24, 0))]; g.poly(t, C["cloth"]); g.poly(t[::-1], C["cloth"])
votive = Group("past_votive", (20.7, FL + CH, -3.4))
for k in range(11): x, z = -1.7 + (k % 6) * .66 + (.33 if k > 5 else 0), .5 - 1.0 * (k // 6); h = -.62 - .13 * math.sin(k * 2.1); ship(votive, x, h, z, .46, C[("blue2", "clothr", "white", "leaf2", "wood2", "oil")[k % 6]], .2 * math.sin(k)); rod(votive, (x, h + .38, z), (x, 0, z), .005, C["rope"], 3)
keep = R.getstate()                                       # near: what the women looked after
bx(past, 20.35, 20.95, FL + .02, FL + .032, -4.6, -2.3, C["clothr"]); [bx(past, x, x + .03, FL + .032, FL + .036, -4.6, -2.3, C["brass"]) for x in (20.38, 20.89)]
for k in range(3): cone(past, (21.27 + k * .47, FL + 1.36, CB + .285), .19, .19, .03, C["brass"], 14, 0, (math.pi / 2, 0, 0))
bx(past, 20.98, 22.47, FL + 1.55, FL + 1.62, CB + .18, CB + .33, C["ochre"]); [blob(past, (21.05 + .17 * k, FL + 1.66, CB + .25), .035, C["brass"], 1, .05) for k in range(9)]
for x in (21.27, 21.74, 22.21): rod(past, (x, FL + 1.55, CB + .42), (x, FL + 1.25, CB + .42), .004, C["brass"], 3); cone(past, (x, FL + 1.19, CB + .42), .02, .045, .06, C["clothr"], 8); blob(past, (x, FL + 1.27, CB + .42), .018, C["ember"], 1.5, .1, emit=1.0)
bx(past, 21.0, 22.45, FL + .42, FL + .5, CB + .28, CB + .42, C["wood2"]); [box(past, (21.1 + .16 * k, FL + .40, CB + .43), (.09, .09, .006), C["white"], (0, 0, math.pi / 4)) for k in range(9)]
for x, c in ((21.12, "pink"), (22.32, "white")):
    cone(past, (x, FL + .5, CB + .36), .035, .05, .12, C["clothb"], 8)
    for _ in range(8): blob(past, (x + R.uniform(-.06, .06), FL + .70 + R.uniform(-.05, .06), CB + .37 + R.uniform(-.04, .05)), .032, C[c if R.random() < .6 else "leaf2"], 1, .2)
for z in (-3.9, -3.2, -2.5): box(past, (CX1 - .23, FL + .70, z), (.05, 1.4, .52), C["wood"]); box(past, (CX1 - .28, FL + .42, z), (.12, .05, .46), C["wood2"]); [box(past, (CX1 - .28, FL + .70, z + s), (.14, 1.2, .04), C["wood2"]) for s in (-.24, .24)]; blob(past, (CX1 - .24, FL + 1.42, z), .06, C["brass"], 1, .05)
for k in range(4): box(past, (20.72, FL + .75 + .012 * k, CB + .32), (.22, .010, .12), C["oil"], (0, .1 * k, 0)); 
box(past, (20.72, FL + .72, CB + .30), (.28, .04, .2), C["wood2"]); box(past, (20.72, FL + .85, CB + .21), (.28, .26, .02), C["wood"])      # the box with the candles
R.setstate(keep)
for x in (18.95, ): bx(past, x, x + .3, FL, FL + .42, -4.4, -2.7, C["wood2"])
for g, c in ((always, "warmstone2"),): bx(g, 21.0, 22.4, TOP + .28, TOP + .4, -1.45, -1.05, C[c]); bx(g, 21.1, 21.26, TOP, TOP + .28, -1.4, -1.1, C["stone"]); bx(g, 22.1, 22.26, TOP, TOP + .28, -1.4, -1.1, C["stone"])
pot(past, 18.4, TOP, -1.55, 1.1, "scarf"); pot(past, 20.6, TOP, -1.35, .9, "white"); rod(past, (17.9, TOP, .3), (17.9, TOP + 1.2, .3), .035, C["iron"], 5); box(past, (17.9, TOP + 1.35, .3), (.18, .28, .18), C["glass"], emit=1.0)
stone_face(ncut, True, CX0, CD0, CF, FL, FL + 2.0, STONES, .36, .01, jag(1, 1.2, 2.0, FL)); stone_face(ncut, True, CD1, CX1, CF, FL, FL + 2.0, STONES, .36, .02, jag(2, .8, 2.0, FL))
stone_face(now, True, CX0, CX1, CB + .2, FL, FL + 2.2, STONES, .36, .012, jag(4, 1.2, 2.2, FL)); stone_face(now, False, CB, CF, CX0 + .1, FL, FL + 2.0, STONES, .36, .012, jag(7, .9, 2.0, FL)); stone_face(now, False, CB, CF, CX1 - .1, FL, FL + 1.9, STONES, .36, .02, jag(9, .7, 1.8, FL))
for k in range(4): a = -.5 + k * .42; cone(now, (21.5 + .5 * math.cos(a), FL - .05, -3.6 + .5 * math.sin(a)), .3, .2, .3, C["dome"] if k % 2 else C["stone"], 5, 0, (.5, a, .4))   # pieces of the dome
rubble(now, 20.9, 22.4, FL, -4.6, -2.3, 40); rubble(now, 18.9, 19.4, FL, -4.7, -4.0, 12); cone(now, (stand[0], FL, stand[2]), .3, .22, .08, C["rust"], 8); rod(now, (stand[0], FL + .05, stand[2]), (stand[0] + .5, FL + .3, stand[2] + .3), .04, C["rust"], 5)
bellnow = (19.3, TOP + .1, -1.3); cone(now, bellnow, .2, .1, .32, C["rust"], 9, 0, (1.4, .6, 0)); weeds(now, 18.3, TOP, -1.2); weeds(now, 23.4, TOP, -2.0)
tree(past, 23.6, TOP, -3.8, .8); tree(now, 23.6, TOP, -3.8, .8, False)

# ---------------------------------------------------------------- the twelfth boat
def caique(g, broken):
    N = 11; L = 2.3
    def sec(t, h):                                         # half width and height of the hull at t in -1..1
        w = .82 * (1 - abs(t) ** 2.6) * (.45 + .55 * h) + .02; return w, .1 + h * (.72 + .32 * t * t)
    lean = .5 if broken else 0
    P = lambda t, h, s: tuple(a + b for a, b in zip(rot((t * L, sec(t, h)[1], s * sec(t, h)[0]), lean, 0, .03), (-16.4, TOP - .02 + (.12 if broken else .12), -1.6)))
    hs = (0, .3, .62, .85, 1.0); cols = ("wood2", "white", "white", "blue2") if not broken else ("rot",) * 4
    for s in (-1, 1):
        for i in range(N):
            t0, t1 = -1 + 2 * i / N, -1 + 2 * (i + 1) / N
            for k in range(4):
                if broken and (s > 0 and k > 0 and 3 <= i <= 6 or R.random() < .16): continue
                q = [P(t0, hs[k], s), P(t1, hs[k], s), P(t1, hs[k + 1], s), P(t0, hs[k + 1], s)]; q = q if s > 0 else q[::-1]
                g.poly(q, tint(C[cols[k]], .06)); g.poly([(a, b + .01, d - s * .045) for a, b, d in q[::-1]], tint(C["wood" if not broken else "rot"], .1))
            if not broken: rod(g, P(t0, 1, s), P(t1, 1, s), .035, C["clothr"], 5)
        for i in range(1, N, 2): t = -1 + 2 * i / N; [rod(g, P(t, hs[k], s * .97), P(t, hs[k + 1], s * .97), .025, C["wood"] if not broken else C["rot"], 4) for k in range(4)]
    if not broken:
        for i in range(N): t0, t1 = -1 + 2 * i / N, -1 + 2 * (i + 1) / N; g.poly([P(t0, .25, 1), P(t1, .25, 1), P(t1, .25, -1), P(t0, .25, -1)], tint(C["wood2"], .1))
        for t in (-.45, .1, .55): w = sec(t, .72)[0]; a = P(t, .72, 0); box(g, a, (.24, .05, 2 * w - .04), C["wood2"])
        for s in (-1, 1): rod(g, (-17.6, TOP + .98, -1.6 + s * .3), (-15.4, TOP + 1.02, -1.6 + s * .42), .025, C["wood"], 5); box(g, (-17.75, TOP + .98, -1.6 + s * .3), (.42, .02, .14), C["wood2"])
        rod(g, (-15.9, TOP + .3, -1.6), (-15.9, TOP + 3.0, -1.6), .05, C["wood"], 6); rod(g, (-15.85, TOP + 2.85, -1.6), (-14.4, TOP + 1.15, -1.6), .012, C["rope"], 3); rod(g, (-15.95, TOP + 2.85, -1.6), (-18.5, TOP + 1.15, -1.6), .012, C["rope"], 3)
        rod(g, (-15.95, TOP + 2.55, -1.55), (-17.3, TOP + 1.5, -1.45), .05, C["cloth"], 6)
        rod(g, (-14.35, TOP + 1.1, -1.6), (-14.35, TOP + 1.65, -1.6), .025, C["iron"], 4); box(g, (-14.35, TOP + 1.8, -1.6), (.16, .24, .16), C["glass"], emit=1.0); cone(g, (-14.35, TOP + 1.92, -1.6), .13, .01, .1, C["iron"], 4)
        blob(g, (-17.0, TOP + .75, -1.75), .22, C["cloth"], .9, .08, 2); cone(g, (-16.75, TOP + .55, -1.35), .14, .14, .3, C["tile"], 8)      # bread and water for one
        for x in (-17.4, -16.4, -15.4): bx(g, x - .08, x + .08, TOP - .05, TOP + .12, -2.5, -.7, C["wood"])
    else:
        rod(g, (-15.9, TOP + .2, -1.4), (-14.2, TOP + .75, .1), .05, C["rot"], 5); [rod(g, (R.uniform(-18, -14.6), TOP + .03, R.uniform(-.9, .2)), (R.uniform(-18, -14.6), TOP + .05, R.uniform(-.6, .4)), .035, C["rot"], 4) for _ in range(6)]
caique(past, False); caique(now, True)
n2 = Group("past_letter", (-15.35, TOP + .98, -1.45)); box(n2, (0, 0, 0), (.3, .012, .24), C["paper"], (.1, .25, 0), .22); blob(n2, (.05, .04, -.04), .05, C["shell"], .7, .1)
rubble(now, -18.6, -14.5, TOP, -2.6, -.8, 16, .2); weeds(now, -19.0, TOP, -.6); weeds(now, -13.6, TOP, -.4); tree(past, -19.1, TOP, -3.6, .75); tree(now, -19.1, TOP, -3.6, .75, False); pot(past, -13.2, TOP, -4.2, 1.1, "white")
rod(always, (-13.3, TOP - .2, .15), (-13.3, TOP + .45, .15), .08, C["wood"], 6); rod(always, (-18.8, TOP - .2, .1), (-18.8, TOP + .45, .1), .08, C["wood"], 6)

groups.pop("skip", None)
# ---------------------------------------------------------------- things that float
raft = Group("raft", (-11.25, 0, -1.2))
for k in range(6): rod(raft, (-.93, .1, -.7 + k * .28), (.93, .1, -.7 + k * .28), .13, tint(C["wood2"], .15), 7)
for x in (-.6, .6): bx(raft, x - .07, x + .07, .2, .27, -.82, .82, C["wood"])
for s in (-.17, .17): rod(raft, (-.55 + s, .2, -.62), (-.55 + s, 1.4, -.62), .045, C["wood2"], 5)
rod(raft, (-.77, 1.4, -.62), (-.33, 1.4, -.62), .035, C["wood"], 5)
for x in (-.8, .8): cone(raft, (x, .05, .55), .16, .16, .34, C["clothr"], 8); cone(raft, (x, .05, -.55), .16, .16, .34, C["clothr"], 8)
log = Group("log", (LOGX, 0, LOGZ))                           # lies along +x from its chained end; the barrel at the other end lifts it
rod(log, (-.1, 0, 0), (4.85, 0, .02), .25, C["wood2"], 9, r1=.21)
for x, a in ((1.1, 2.2), (2.4, .8), (3.3, 2.4)): rod(log, (x, 0, 0), (x + .12, .2 + .2 * math.sin(a), .5 * math.cos(a)), .06, C["wood"], 5, r1=.02)
for x in (.25, 1.9, 3.5): cone(log, (x - .04, 0, 0), .27, .27, .09, C["iron"], 9, 0, (0, 0, -math.pi / 2))
for s in (-.44, .44):                                         # two red barrels, one on each side of its end
    for z0, z1, r0, r1 in ((-.3, -.1, .2, .26), (-.1, .1, .26, .26), (.1, .3, .26, .2)): rod(log, (4.42 + z0, -.02, s), (4.42 + z1, -.02, s), r0, C["clothr"], 10, r1=r1)
    for x in (-.17, .17): rod(log, (4.42 + x - .025, -.02, s), (4.42 + x + .025, -.02, s), .265, C["iron"], 10)
    rod(log, (4.42, .2, s), (4.42, .24, 0), .02, C["rope"], 4)
keep = R.getstate()
for _ in range(16): blob(log, (R.uniform(.2, 3.6), .19, R.uniform(-.12, .12)), .06, C["weed"], .5, .2)
box(always, (LOGX - .28, BED + .06, LOGZ), (.42, .26, .5), C["warmstone2"], (0, .2, 0))                                    # a stone with an iron ring, and the chain
for k in range(8): a = k * TAU / 8; b = a + TAU / 8; rod(always, (LOGX - .28 + .12 * math.cos(a), BED + .3 + .12 * math.sin(a), LOGZ), (LOGX - .28 + .12 * math.cos(b), BED + .3 + .12 * math.sin(b), LOGZ), .025, C["rust"], 4)
for k in range(5): rod(always, (LOGX - .24 + k * .07, BED + .36 - .02 * k, LOGZ + .03 * (-1) ** k), (LOGX - .16 + k * .07, BED + .34 - .02 * k, LOGZ - .03 * (-1) ** k), .028, C["rust"], 4)
R.setstate(keep)

STATIONS = dict(chapel=(4.4, TOP, .5), boat=(-4.4, TOP, .5), middle=(10.1, TOP, -2.75), chapel_top=(17.5, TOP, -1.0), ledge=(-13.7, TOP, -2.9))
for p in STATIONS.values(): winch(always, p); rope(always, (LAMP[0], LAMP[1] - .7, LAMP[2] + .5), (p[0], p[1] + 1.15, p[2]), 1.0, C["rope"], .014, 22)
for _ in range(900):
    x, z = R.uniform(-20, 24.5), R.uniform(-6.6, 1.6)
    if land_h(x, z) < TOP - .02 or CX0 - .3 < x < CX1 + .3 and z < -.9 or -18.9 < x < -13.9 and -2.7 < z < .4 or abs(z + .4 - .3 * math.sin(x)) < .75 or abs(x - wx) < 1.5 and z < wz + .3 or 9 < x < 12: continue
    wind(TOP - .03, .27, 1, True); tuft(past, x, TOP, z)
    if R.random() < .3: blob(past, (x + .05, TOP + .24, z), .045, pick("pink", "white", "white", "scarf", "oil"), 1, .15)
    if R.random() < .3: rod(now, (x, TOP - .03, z), (x + R.uniform(-.1, .1), TOP + R.uniform(.12, .32), z), .012, C["rot"], 3, r1=.002)
    still()

bake(sys.argv[1], "cove", ["always", "now_ground", "now", "now_cut"], ["always", "past_ground", "past", "past_cut", "past_votive", "past_note"], ["always", "now_ground"],
     [((21.4, FL + 1.1, CF + .45), .7), ((21.7, FL + 1.3, -4.2), 1.1), ((19.6, FL + 1.5, -3.2), .9), ((-14.35, TOP + 1.8, -1.4), 1.0), ((17.9, TOP + 1.35, .5), .7), ((-4.4, TOP + 1.8, -2.7), .7), ((4.6, TOP + 1.8, -2.2), .7), ((-.4, TOP + 1.8, 1.1), .7), ((wx + .57, TOP + 1.0, wz + .4), .6)],
     dict(lamp=LAMP, stations=STATIONS))
