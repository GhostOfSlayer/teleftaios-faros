"""The first night as the film draws it: the same island, the same places for everything one can walk on or touch
(see game/scripts/land1.gd), new shapes. Run through bake.py."""
from kit import *
from kit import _state

TERR = Y = 1.5
IC, IR = (2.6, -1.6), (13.2, 7.4)
T0, T1, TZ0, TZ1 = 2.6, 12.8, -4.9, 1.2
HX0, HX1, HF, HB, HH = 4.6, 10.0, -1.2, -4.3, 2.35
D0, D1, DH = 5.0, 5.9, 1.9
WIN = [(6.75, 7.6), (8.7, 9.55)]; WY0, WY1 = .85, 1.75
RY = HH + 1.15; ZM = (HF + HB) / 2
TX, TZ = 8.2, -2.6
LX, LZ, LY = -7.6, -2.3, .42
LAMP = (LX, LY + 6 * 1.05 + .72, LZ)
TREES = [(-2.6, 0, -3.3, 1.02, 41), (1.1, 0, -3.0, .84, 58), (11.55, Y, -2.3, .95, 73)]

always, now, past = Group("always"), Group("now"), Group("past")
now_ground, past_ground, cut = Group("now_ground"), Group("past_ground"), Group("past_cut")

# ---------------------------------------------------------------- the island
def coast(a): return 1 + .06 * math.sin(3 * a + 1) + .045 * math.sin(7 * a + .5) + .02 * math.sin(13 * a)
def shore_t(x, z):
    a = math.atan2(-(z - IC[1]) / IR[1], (x - IC[0]) / IR[0]); return math.hypot((x - IC[0]) / IR[0], (z - IC[1]) / IR[1]) / coast(a)
PATH = [(-6.2, -.5), (-4.2, .55), (-2.2, .35), (0.0, 0.0)]
def path_d(x, z):
    best = 9
    for (ax, az), (bx, bz) in zip(PATH, PATH[1:]):
        dx, dz = bx - ax, bz - az; t = max(0, min(1, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz))); best = min(best, math.hypot(x - ax - dx * t, z - az - dz * t))
    return best
def terrace_d(x, z): return max(T0 - x, x - T1, TZ0 - z, z - TZ1)
def land_h(x, z):
    t = shore_t(x, z); flat = 1 - smooth(.72, .98, t)
    hill = smooth(-4.4, -6.4, z) * smooth(-2.4, 2.0, x) * (1 - .55 * smooth(11, 15, x)); h = hill * (1.15 + .35 * math.sin(x * .7))
    knoll = smooth(-4.0, -7.0, x) * smooth(-.6, -2.0, z) * .45
    h = (h + knoll) * flat - smooth(.82, 1.0, t) ** 1.25 * 1.95 - smooth(.97, 1.12, t) * 1.2
    calm = smooth(.35, .9, path_d(x, z)) * smooth(-.05, .5, terrace_d(x, z))
    h += calm * (.045 * n3(x * .9, z * .9) + .022 * n3(x * 2.7, z * 2.7, 4)) + .006 * n3(x * 7, z * 7, 2)
    steep = smooth(.76, .88, t)                              # limestone that breaks in ledges towards the water
    if steep > 0:
        h += steep * (.34 * n3(x * .8, z * .8, 7) + .20 * (1 - abs(n3(x * 1.5, z * 1.5, 9)) * 2) - .10)
        q = h * 2.3 + .9 * n3(x * .5, z * .5, 3); f = math.floor(q); led = (f + smooth(.55, .95, q - f) - .9 * n3(x * .5, z * .5, 3)) / 2.3; h = mix(h, led + .07 * n3(x * 2.1, z * 2.1, 2), steep * .75)
    return h
def ground_mask(p):                                          # red: trodden earth, green: bare rock, blue: free
    x, y, z = p; t = shore_t(x, z); d = path_d(x, z) + .22 * n3(x * 1.6, z * 1.6, 5); w = math.hypot(x + 7.2, z + .2)
    foot = max(1 - smooth(.35, .85, d), 1 - smooth(.5, 1.3, w + .5 * n3(x, z, 8)), (1 - smooth(.0, .6, math.hypot(x + .4, z) - .5)) * .8)
    return (foot, max(smooth(.76, .86, t + .05 * n3(x * 1.3, z * 1.3, 6)), smooth(-5.3, -6.0, z + .5 * n3(x, z, 2)) * .5), 0)

def build_ground(g, mat):
    dx = .145; nx, nz = int(28.6 / dx), int(17.0 / dx); X0, Z0 = -11.6, -10.0; idx, V, Q = {}, [], []
    def at(i, j):
        if (i, j) not in idx: x, z = X0 + i * dx, Z0 + j * dx; idx[i, j] = len(V); V.append((x, land_h(x, z), z))
        return idx[i, j]
    for j in range(nz):
        for i in range(nx):
            x, z = X0 + (i + .5) * dx, Z0 + (j + .5) * dx
            if shore_t(x, z) > 1.10 or terrace_d(x, z) < -.45: continue
            a = math.atan2(z - 20, x - 2); Q.append((at(i, j + 1), at(i + 1, j + 1), at(i + 1, j), at(i, j)))
    g.add(V, Q, (mat, (1, 1, 1)))
build_ground(now_ground, "ground_now"); build_ground(past_ground, "ground_past")

st = R.getstate()
for era, g in ((0, now), (1, past)):                         # flat stones of the path
    R.setstate(st)
    for c in voronoi_slabs(-6.9, .1, -1.5, 1.5, .46, 5):
        m = c.mean(0); d = path_d(*m)
        if d > .58 + .12 * R.uniform(-1, 1) or math.hypot(m[0] + 7.0, m[1] + .4) < .3: continue
        lost = R.random(); k = R.uniform(.8, 1.15)
        if not era and lost < .22: continue
        slab(g, c, land_h(*m) + (.018 if era else .008), ("slab" if era else "slab_now", (k, k, k * .97)), .035, .06, .02 if era else .07)

for k in range(150):                                         # shore rocks
    a = R.uniform(0, TAU); t = coast(a) * R.uniform(.87, 1.03); x, z = IC[0] + math.cos(a) * IR[0] * t, IC[1] - math.sin(a) * IR[1] * t
    if -5.2 < x < -2.2 and z > 3.3: continue
    s = R.uniform(.5, 1.55) * (1.25 if k % 9 == 0 else 1); boulder(always, (x, R.uniform(-1.0, -.45), z), (s * R.uniform(1, 1.5), s * R.uniform(.6, .85), s * R.uniform(.9, 1.3)), "rock", 3, rotm(0, R.uniform(0, TAU), 0) @ rotm(R.uniform(-.25, .25), 0, R.uniform(-.25, .25)))
for k in range(34):                                          # what the lighthouse stands on
    a = R.uniform(0, TAU); d = R.uniform(1.25, 2.3); x, z = LX + d * math.cos(a), LZ + d * math.sin(a) * .9
    if z > LZ + .7 and x > LX - .9: continue
    s = R.uniform(.55, 1.25); boulder(always, (x, .12 + R.uniform(-.12, .22) - .25 * (d - 1.3), z), (s * 1.3, s * .75, s), "rock", 3, rotm(R.uniform(-.2, .2), R.uniform(0, TAU), R.uniform(-.2, .2)))
for x, z, s in ((-9.9, -3.6, 1.7), (-9.3, -5.2, 1.5), (-6.0, -4.5, 1.25), (-10.2, -1.6, 1.3)): boulder(always, (x, -.15, z), (s * 1.3, s * .85, s), "rock", 4, rotm(.1, s * 9, -.1))
for k in range(60):                                          # pebbles in the grass
    x, z = R.uniform(-9.5, 14), R.uniform(-4.2, 4.2)
    if shore_t(x, z) > .84 or terrace_d(x, z) < .1 or path_d(x, z) < .3 or (-.4 < x < 2.8 and abs(z) < 1.0): continue
    s = .05 + .22 * R.random() ** 2; boulder(always, (x, land_h(x, z) + s * .12, z), (s * 1.3, s * .8, s), "rock", 2 if s > .12 else 1)

# ---------------------------------------------------------------- terrace
def dry_wall(g, horizontal, a0, a1, face, y0, y1, color, depth=.30, hole=0.0, top=None, n=4, row=(.19, .30), length=(.28, .62), slack=0.0):
    """Cut stones in rows; horizontal: the wall runs along x and looks to +z at z = face, otherwise along z and looks to -x."""
    y = y0
    while y < y1 - .03:
        h = min(R.uniform(*row), y1 - y); h = y1 - y if y1 - y - h < .10 else h; a = a0 - R.uniform(0, .3)
        while a < a1 - .01:
            w = R.uniform(*length); lo, hi = max(a, a0), min(a + w, a1); a += w
            if hi - lo < .07: continue
            m = (lo + hi) / 2
            if top and y + h * .5 > top(m): continue
            if R.random() < hole: continue
            s = (( hi - lo) * 1.05, h * 1.10, depth * R.uniform(.92, 1.12)); d = R.uniform(-.03, .03) * (1 + 2 * slack); t = R.gauss(0, .05 * slack)
            if horizontal: stone(g, (m, y + h / 2, face - depth / 2 + d), s, col(color, .16), rotm(0, R.gauss(0, .03 + .05 * slack), t), n)
            else: stone(g, (face + depth / 2 - d, y + h / 2, m), s, col(color, .16), rotm(0, math.pi / 2 + R.gauss(0, .03 + .05 * slack), t), n)
        y += h
for g, c, hole, sl in ((now, "stone", .03, 1.0), (past, "warmstone2", 0, .0)):
    dry_wall(g, True, T0, T1, TZ1, -.12, TERR - .07, c, hole=hole, slack=sl); dry_wall(g, False, TZ0, TZ1 - .2, T0, -.12, TERR - .07, c, hole=hole, slack=sl)
    grid(g, 2, 2, lambda u, v: (mix(T0 + .2, T1, u), mix(-.3, TERR - .08, v), TZ1 - .22), ("earth", (1, 1, 1))); grid(g, 2, 2, lambda u, v: (T0 + .22, mix(-.3, TERR - .08, v), mix(TZ0, TZ1 - .2, u)), ("earth", (1, 1, 1)))
    dry_wall(g, True, T0, T1, TZ0 + .3, .2, TERR - .07, c, n=2, length=(.5, .9)) if g is now else None
    e = now is g
    grid(g, 74, 44, lambda u, v: (mix(T0 + .05, T1, u), TERR - .016 + (.012 * n3(u * 30, v * 20, 3) if e else 0), mix(TZ1 - .05, TZ0, v)), ("joint_now" if e else "joint", (1, 1, 1)))
GARDEN = 10.55
st = R.getstate()
for era, g in ((0, now), (1, past)):                         # the yard: flat stones, whitewash in the joints
    R.setstate(st)
    for c in voronoi_slabs(T0 + .02, T1 - .02, TZ0 + .05, TZ1 - .02, .60, 11):
        m = c.mean(0); edge = m[1] > TZ1 - .42 or m[0] < T0 + .4; k = R.uniform(.82, 1.14); w = R.uniform(-.05, .05); lost = R.random(); inroom = HX0 + .3 < m[0] < HX1 - .3 and HB + .2 < m[1] < HF - .3
        if era and (m[0] > GARDEN and not (m[1] > .55) or inroom): continue
        if not era and (lost < .12 or m[0] > GARDEN and lost < .5): continue
        slab(g, c, TERR + (.006 if era else R.uniform(-.014, .008)), ("slab" if era else "slab_now", (k * (1 + w), k, k * (1 - w))), .020 if era else .026, .05, .006 if era else .03)
grid(past, 20, 48, lambda u, v: (mix(GARDEN - .1, T1 - .04, u), TERR + .012 + .03 * n3(u * 5, v * 9, 1) * min(1, 6 * u), mix(.62, TZ0 + .05, v)), ("garden", (1, 1, 1)))

# ---------------------------------------------------------------- stairs
NS = 8; SW = 2.6 / NS
for i in range(NS):
    y1 = TERR * (i + 1) / NS; x0 = SW * i
    with piece():
        rbox(past, (x0 + .20, y1 - .05, 0), (.44, .11, 1.38), ("slab", (1.04, 1.0, .94)), None, .018, .012); rbox(past, (x0 + .05, y1 - .045, 0), (.10, .115, 1.40), ("plaster", (1, 1, 1)), None, .02, .008)
        rbox(past, (x0 + .22, y1 - .16, 0), (.38, .15, 1.34), ("plaster", (.92, .9, .86)), None, .01)
for s in (-1, 1):                                            # low white parapets that climb with the steps
    grid(past, 26, 5, lambda u, v: (mix(-.05, 2.62, u), mix(-.05, TERR * u + .30 + .018 * n3(u * 7, s * 3.0), v), s * .78 + .10 + .012 * n3(u * 9, v * 3, s)), ("plaster", (1, 1, 1)))
    grid(past, 26, 5, lambda u, v: (mix(-.05, 2.62, u), mix(-.05, TERR * u + .30 + .018 * n3(u * 7, s * 3.0), v), s * .78 - .10), ("plaster", (1, 1, 1)), flip=True)
    grid(past, 26, 4, lambda u, v: (mix(-.05, 2.62, u), TERR * u + .30 + .018 * n3(u * 7, s * 3.0) + .035 * math.sin(math.pi * v), s * .78 + mix(.10, -.10, v)), ("plaster", (1.02, 1.02, 1.02)))
    grid(past, 3, 3, lambda u, v: (-.05 , mix(-.05, .30, v), s * .78 + mix(-.10, .10, u)), ("plaster", (1, 1, 1)))
    grid(past, 3, 3, lambda u, v: (2.62, TERR + mix(-.05, .32, v), s * .78 + mix(-.10, .10, u)), ("plaster", (1, 1, 1)), flip=True)
for i, (w, h) in enumerate(((.40, .17), (.34, .30))): stone(now, (.17 + i * .33, h / 2 - .05, -.05 + i * .2), (w, h, 1.05 - i * .45), "stone", rotm(0, .06, .05 * i), 6)
for _ in range(64):
    t = R.random(); s = R.uniform(.14, .46); f = stone if R.random() < .6 else boulder; x, z = .25 + 2.15 * t, R.gauss(0, .44)
    if f is stone: stone(now, (x, .04 + .55 * t * R.random(), z), (s * 1.3, s * .7, s), col("stone", .15), randrot(), 4)
    else: boulder(now, (x, .04 + .4 * t * R.random(), z), (s, s * .7, s * .9), "stone2", 2)
for i in range(3): stone(now, (2.35, .30 + i * .33, R.uniform(-.4, .4)), (.46, .2, .58), "stone2", rotm(R.uniform(-.2, .2), .1, R.uniform(-.25, .1)), 5)

# ---------------------------------------------------------------- the house as it was
PL = ("plaster", (1, 1, 1))
def snapped(n, lo, hi, marks):
    t = [lo + (hi - lo) * i / n for i in range(n + 1)]
    for m in marks: k = min(range(len(t)), key=lambda i: abs(t[i] - m)); t[k] = m
    return t
def front_wall():
    hol = [(D0, D1, -.1, DH)] + [(a, b, WY0, WY1) for a, b in WIN]
    for z, flip in ((HF, False), (HF - .2, True)):
        us, vs = snapped(64, HX0, HX1, [x for h in hol for x in h[:2]]), snapped(28, 0, HH, [y for h in hol for y in h[2:] if y > 0])
        f = lambda x, y: (x, Y + y, z + (0 if flip else .012 * n3(x * 1.1, y * 1.1, 2) + .006 * n3(x * 3.5, y * 3.5, 5)))
        grid(cut, us, vs, f, PL, lambda x, y: any(a < x < b and c < y < d for a, b, c, d in hol), flip=flip)
    for a, b, c, d in hol:
        c = max(c, 0)
        for x, fl in ((a, False), (b, True)): grid(cut, 2, 8, lambda u, v: (x, Y + mix(c, d, v), mix(HF, HF - .2, u)), PL, flip=fl)
        grid(cut, 6, 2, lambda u, v: (mix(a, b, u), Y + d, mix(HF, HF - .2, v)), PL, flip=True)
        if c > 0: grid(cut, 6, 2, lambda u, v: (mix(a, b, u), Y + c, mix(HF, HF - .2, v)), PL)
    for a, b in ((HX0, D0), (D1, HX1)):                      # what one sees of it when it is cut open, and the blue foot of the wall
        grid(past, 20, 1, lambda u, v: (mix(a, b, u), 1.815, mix(HF - .005, HF - .195, v)), ("stone", (.9, .86, .8)))
        grid(cut, 40, 3, lambda u, v: (mix(a, b, u), Y + mix(0, .21 + .006 * n3(u * 30, 3), v), HF + .012 + .012 * n3(mix(a, b, u) * 1.1, v * .25, 2) + .004), ("paint", (.17, .31, .68)))
def gable(z): return HH + 1.15 * (1 - abs(z - ZM) / ((HF - HB) / 2))
def side_wall(x, s):                                         # s: which way is out
    for xx, out in ((x, True), (x - s * .2, False)):
        f = lambda u, v: (xx + (s * .01 * n3(u * 5, v * 4, x) if out else 0), Y + v * gable(mix(HB, HF - .0, u)), mix(HB, HF, u))
        grid(past, snapped(30, 0, 1, [.5]), 24, f, PL, flip=(s > 0) == out)
    grid(past, 2, 20, lambda u, v: (x - s * .2 * u, Y + v * HH * 1.02, HF - .004), "section", flip=s > 0)
def back_wall():
    grid(past, 50, 22, lambda u, v: (mix(HX0, HX1, u), Y + v * (HH + .16), HB + .2 + .008 * n3(u * 6, v * 3, 7)), PL)
    grid(past, 8, 4, lambda u, v: (mix(HX0, HX1, u), Y + v * HH, HB), PL, flip=True)
front_wall(); side_wall(HX0, -1); side_wall(HX1, 1); back_wall()

ang = math.atan2(1.36, 1.83); zs, ys, ye = HF + .30, Y + HH - .17, Y + RY + .05; SL = math.hypot(zs - ZM, ye - ys)
def roof_p(x, d, up, side=1): cs, sn = (zs - ZM) / SL, (ye - ys) / SL; return (x, ye - d * sn + up * cs, ZM + side * (d * cs + up * sn))
AX = np.array([(1, 0, 0), (0, (zs - ZM) / SL, (ye - ys) / SL), (0, -(ye - ys) / SL, (zs - ZM) / SL)]).T
COL, ROW = 30, 8; pit = (HX1 - HX0 + .56) / COL
for i in range(COL):
    for j in range(ROW):
        x = HX0 - .28 + (i + .5) * pit; d = j * (SL - .30) / (ROW - 1)
        a = AX @ rotm(R.gauss(0, .012), R.gauss(0, .025), R.gauss(0, .012)); barrel(cut, roof_p(x - pit / 2, d, .050 + R.uniform(-.004, .006)), a, .083, .098, .37, col("tile", .38), True)
        barrel(cut, roof_p(x, d, .020), AX, .095, .082, .37, col("tile", .38), False, 5)
for i in range(18): barrel(cut, (HX0 - .30 + i * (HX1 - HX0 + .5) / 18, Y + RY + .085, ZM), np.array([(0, 0, -1), (0, 1, 0), (1, 0, 0)]).T, .105, .12, .36, col("tile", .2), True)
grid(past, 8, 6, lambda u, v: roof_p(mix(HX0 - .28, HX1 + .28, u), v * SL, .03, -1), ("terracotta", (1, 1, 1)), flip=True)      # the far side: only its shadow is ever seen
grid(cut, 2, 2, lambda u, v: roof_p(mix(HX0 - .28, HX1 + .28, u), v * (SL - .02), -.012), ("wood", (.3, .2, .13)), flip=True)
for g, s in ((cut, 1), (past, -1)):                          # boards and rafters under the tiles
    for k in range(13):
        d0, d1 = k * SL / 13, (k + 1) * SL / 13; A = [roof_p(x, d, -.03, s) for x in (HX0 + .02, HX1 - .02) for d in (d0 + .0008, d1 - .0008)]; c = ("wood", tuple(q * R.uniform(.75, 1.15) for q in (.34, .225, .14)))
        g.add([A[0], A[2], A[3], A[1]], [(0, 1, 2, 3), (3, 2, 1, 0)], c)
    for k in range(8): x = mix(HX0 + .35, HX1 - .35, k / 7); beam(g, roof_p(x, .05, -.085, s), roof_p(x, SL - .06, -.085, s), .085, ("wood", (.26, .17, .10)), .095, .006)
beam(past, (HX0 + .1, Y + RY - .13, ZM), (HX1 - .1, Y + RY - .13, ZM), .13, ("wood", (.24, .155, .095)), .15, .008)
for s, xx in ((-1, HX0 - .27), (1, HX1 + .27)):              # edge boards of the gables
    beam(cut, roof_p(xx, .0, -.02), roof_p(xx, SL, -.02), .03, ("wood", (.33, .24, .16)), .11); beam(past, roof_p(xx, .0, -.02, -1), roof_p(xx, SL, -.02, -1), .03, ("wood", (.33, .24, .16)), .11)
rbox(past, (9.2, Y + 3.78, -3.45), (.52, .95, .50), PL, None, .03, .02); rbox(past, (9.2, Y + 4.28, -3.45), (.64, .07, .62), ("slab", (1, .98, .94)), None, .015)
for s in (-1, 1): barrel(past, (9.2 + .09 * s, Y + 4.315, -3.20), np.array([(0, -s * .8, 0), (0, 0, 0), (0, 0, 0)]).T * 0 + rotm(0, math.pi, s * .35), .12, .13, .5, col("tile", .1), True)

def plank(g, x0, x1, y0, y1, z0, z1, c, e=.006, warp=.0): rbox(g, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), c, None, e, warp)
BL, BL2 = ("paint", (.17, .31, .70)), ("paint", (.19, .34, .74))
with detail(1.5):
    for a, b in WIN:
        grid(cut, 6, 6, lambda u, v: (mix(a, b, u), Y + mix(WY0, WY1, v), HF - .14), ("window", (a, b, 0)))
        m = (a + b) / 2; h = Y + (WY0 + WY1) / 2
        for x in (a + .025, m, b - .025): plank(cut, x - .025, x + .025, Y + WY0, Y + WY1, HF - .12, HF - .07, BL)
        for y in (Y + WY0 + .025, h, Y + WY1 - .025): plank(cut, a, b, y - .022, y + .022, HF - .115, HF - .072, BL)
        plank(cut, a - .09, b + .09, Y + WY0 - .075, Y + WY0 - .005, HF - .06, HF + .13, ("plaster", (1, 1, 1)), .018)
        for s0, s1 in ((a - .44, a - .02), (b + .02, b + .44)):
            with piece():
                for k in range(3): w = (s1 - s0) / 3; plank(cut, s0 + k * w + .002, s0 + (k + 1) * w - .002, Y + WY0 - .04, Y + WY1 + .04, HF + .025, HF + .055, (BL[0], tuple(q * R.uniform(.88, 1.1) for q in BL[1])), .006)
                for y in (.16, .74): plank(cut, s0 + .03, s1 - .03, Y + WY0 + y, Y + WY0 + y + .065, HF + .05, HF + .08, BL2)
    plank(cut, D0 - .09, D1 + .09, Y + DH - .01, Y + DH + .13, HF - .12, HF + .05, ("wood", (.36, .26, .18)), .012, .008)
    for x in (D0 + .02, D1 - .02): plank(cut, x - .03, x + .03, Y, Y + DH, HF - .17, HF - .11, BL)
    door = Group("past_door", (D0, Y, HF - .08)); w = D1 - D0
    for k in range(5): plank(door, .035 + k * .166, .035 + (k + 1) * .166 - .004, .02, DH - .01, -.03, .015, (BL[0], tuple(q * R.uniform(.88, 1.1) for q in BL[1])), .007)
    for y in (.28, 1.0, 1.55): plank(door, .05, w - .05, y, y + .12, .01, .04, BL2, .008)
    rod(door, (w - .13, .93, .03), (w - .13, .93, .10), .011, "brass"); ball(door, (w - .13, .93, .11), .032, "brass")

st = R.getstate()                                            # bougainvillea beside and over the door
with wind(Y + .2, 2.2, .3):
    for k in range(330):
        t = R.random()
        if t < .46: p = (4.72 + R.gauss(0, .15), Y + .25 + 2.1 * (t / .46), HF + .08 + R.random() * .17)
        else: u = (t - .46) / .54; p = (4.75 + u * 2.0, Y + 2.25 + .12 * math.sin(u * 6) + R.gauss(0, .12), HF + .16 + R.random() * .24)
        if p[1] < Y + 1.95 and p[0] > D0 - .05: continue
        if k % 4 == 0: leaves(cut, p, .12, "leaf2", 7, .085)
        else: leaves(cut, p, .13, ("leaf", (.66, .075 + .06 * R.random(), .26 + .08 * R.random())), 9, .062, "petal", .22)
tube(cut, [(4.72, Y, HF + .09), (4.69, Y + .8, HF + .10), (4.74, Y + 1.6, HF + .09), (4.72, Y + 2.2, HF + .13), (5.4, Y + 2.28, HF + .2), (6.3, Y + 2.3, HF + .2)], [.045, .04, .034, .03, .02, .01], ("bark", (1, 1, 1)), 8)

POT = crisp([(.001, 0), (.115, 0), (.165, .235), (.185, .24), (.19, .285), (.165, .29), (.15, .24), (.001, .235)], .008)
def pot(g, x, z, s, flower, y=Y):
    lathe(g, (x, y, z), [(r * s, h * s) for r, h in POT], ("terracotta", (.95, .88, .84)), 26, wob=.02)
    with wind(y + .25 * s, .5 * s, .25):
        for k in range(16): a = R.uniform(0, TAU); d = .15 * s * math.sqrt(R.random()); leaves(g, (x + d * math.cos(a), y + (.34 + .24 * R.random()) * s, z + d * math.sin(a)), .09 * s, "leaf" if k % 3 else "leaf2", 26, .050 * s)
        for k in range(9): a = R.uniform(0, TAU); d = .19 * s * math.sqrt(R.random()); leaves(g, (x + d * math.cos(a), y + (.48 + .20 * R.random()) * s, z + d * math.sin(a) + .02), .050 * s, flower, 17, .034 * s, "petal")
for x, z, s, f in ((4.75, -.62, 1, "pink"), (6.18, -.8, 1.15, "scarf"), (3.0, .85, .95, "pink"), (10.3, -.75, 1.25, ("leaf", (.80, .74, .66)))): pot(past, x, z, s, f)
with piece():                                                # bench
    for k in range(3): plank(past, 7.5, 8.8, Y + .375, Y + .415, -.99 + k * .125, -.875 + k * .125, BL2, .008)
    for x in (7.66, 8.64):
        for z in (-.93, -.67): plank(past, x - .03, x + .03, Y, Y + .38, z - .03, z + .03, BL)
        plank(past, x - .025, x + .025, Y + .30, Y + .37, -.95, -.65, BL)
    plank(past, 7.66, 8.64, Y + .12, Y + .16, -.82, -.78, BL)
def lantern(g, p, s=1.0, hang=True):
    x, y, z = p
    lathe(g, (x, y - .11 * s, z), crisp([(.001, 0), (.075 * s, 0), (.07 * s, .025 * s), (.001, .03 * s)], .004), "iron", 14, thin=True); lathe(g, (x, y - .085 * s, z), [(.042 * s, 0), (.055 * s, .08 * s), (.04 * s, .16 * s)], "glass", 12, thin=True)
    lathe(g, (x, y + .07 * s, z), crisp([(.075 * s, 0), (.06 * s, .03 * s), (.018 * s, .07 * s), (.001, .075 * s)], .004), "iron", 14, thin=True)
    for k in range(4): a = k * TAU / 4 + .78; rod(g, (x + .066 * s * math.cos(a), y - .09 * s, z + .066 * s * math.sin(a)), (x + .066 * s * math.cos(a), y + .075 * s, z + .066 * s * math.sin(a)), .006 * s, "iron", seg=5, thin=True)
tube(cut, [(6.22, Y + 1.78, HF), (6.22, Y + 1.80, HF + .14), (6.22, Y + 1.75, HF + .25)], .010, "iron", 6, True); lantern(cut, (6.22, Y + 1.62, HF + .25), 1.15)

# ---------------------------------------------------------------- inside
with detail(1.7):
    z = HB + .21; k = 0
    while z < HF - .22:                                      # floor boards
        x = HX0 + .2 - R.uniform(0, 1.2)
        while x < HX1 - .2:
            L = R.uniform(1.3, 2.3); a, b = max(x, HX0 + .2), min(x + L, HX1 - .2); x += L
            if b - a > .05: k = R.uniform(.75, 1.15); plank(past, a + .002, b - .002, Y - .02, Y + .03, z + .002, min(z + .165, HF - .19) - .002, ("wood", (.37 * k, .25 * k, .155 * k)), .005)
        z += .165
    for i, (r, c) in enumerate(((1.15, (.46, .12, .09)), (1.0, (.74, .64, .48)), (.90, (.46, .12, .09)), (.42, (.15, .26, .38)), (.34, (.46, .12, .09)))): lathe(past, (TX, Y + .030, TZ), crisp([(r, 0), (r - .02, .008 + .0025 * i), (.001, .008 + .0025 * i)], .004), ("cloth", c), 48)
    plank(past, TX - .75, TX + .75, Y + .70, Y + .745, TZ - .425, TZ + .425, ("wood", (.45, .31, .19)), .010, .004)
    for sx in (-1, 1):
        for sz in (-1, 1): lathe(past, (TX + .65 * sx, Y + .03, TZ + .33 * sz), crisp([(.025, 0), (.035, .05), (.022, .12), (.038, .30), (.028, .5), (.042, .56), (.042, .68)], .01), ("wood", (.40, .27, .16)), 14)
    for s in (-1, 1): plank(past, TX - .64, TX + .64, Y + .61, Y + .70, TZ + .34 * s - .014, TZ + .34 * s + .014, ("wood", (.42, .29, .18)))
    hw, hd, dr = .68, .40, .24                               # the cloth on the table, hanging in folds
    def cloth(u, v):
        a, b = mix(-hw - dr, hw + dr, u), mix(hd + dr, -hd - dr, v); ox, oz = max(abs(a) - hw, 0), max(abs(b) - hd, 0); h = max(ox, oz); cn = min(ox, oz); fl = min(h / dr, 1); f = .022 * fl * math.sin((b if ox > oz else a) * 24 + (2 if ox > oz else 0)) + .014 * fl; sg = lambda q: 1 if q > 0 else -1
        x = sg(a) * min(abs(a), hw) + (sg(a) * (.010 + (f if ox >= oz else 0) + cn * .35) if ox > 0 else 0); z = sg(b) * min(abs(b), hd) + (sg(b) * (.010 + (f if oz > ox else 0) + cn * .35) if oz > 0 else 0)
        return (TX + x, Y + .752 + .003 * n3(a * 5, b * 5) - h * .98, TZ + z)
    grid(past, 70, 48, cloth, ("tablecloth", (TX, TZ, 0)))
    PLATE = crisp([(.001, .002), (.075, .002), (.10, .010), (.145, .024), (.142, .029), (.095, .016), (.001, .012)], .004); TY = Y + .753
    for s in (-1, 1):
        lathe(past, (TX + .38 * s, TY, TZ - .02), PLATE, ("ceramic", (.84, .83, .78)), 34)
        for dx in (-.19, .19): rbox(past, (TX + .38 * s + dx, TY + .006, TZ - .02), (.014, .005, .19), "metal" and ("metal", (.55, .55, .56)), None, .002)
    lathe(past, (TX + .38, TY + .022, TZ - .02), crisp([(.118, 0), (.105, .055), (.05, .095), (.014, .105), (.018, .125), (.001, .132)], .01), ("ceramic", (.20, .36, .46)), 32)      # a covered plate, for the keeper
    ball(past, (TX - .06, TY + .055, TZ - .22), .13, ("crust", (.62, .38, .17)), .52, jit=.10, sub=4); plank(past, TX - .25, TX + .13, TY, TY + .018, TZ - .33, TZ - .11, ("wood", (.55, .40, .25)))
    lathe(past, (TX - .14, TY, TZ + .2), crisp([(.001, 0), (.026, 0), (.036, .085), (.033, .085), (.024, .01), (.001, .01)], .003), ("ceramic", (.30, .46, .50)), 22)
    lathe(past, (TX + .05, TY, TZ - .02), crisp([(.001, 0), (.055, 0), (.05, .012), (.02, .03), (.022, .05), (.05, .07), (.046, .095), (.028, .105), (.001, .105)], .004), "brass", 24)
    lathe(past, (TX + .05, TY + .105, TZ - .02), [(.030, 0), (.046, .045), (.034, .10), (.024, .17), (.022, .17), (.001, .165)], "glass", 20)
    lathe(past, (TX - .52, TY, TZ - .22), crisp([(.001, 0), (.045, 0), (.075, .045), (.071, .046), (.04, .01), (.001, .008)], .004), ("ceramic", (.66, .45, .22)), 24); [ball(past, (TX - .52 + R.uniform(-.035, .035), TY + .036, TZ - .22 + R.uniform(-.035, .035)), .019, ("plain", (.17, .19, .07)), 1, sub=2) for _ in range(9)]
    lathe(past, (TX + .36, TY, TZ - .29), crisp([(.001, 0), (.04, 0), (.055, .09), (.035, .15), (.038, .17), (.032, .17), (.001, .15)], .004), ("ceramic", (.66, .33, .20)), 22)
    with wind(TY + .15, .3, .1): [leaves(past, (TX + .36 + R.uniform(-.05, .05), TY + .22 + R.uniform(-.03, .07), TZ - .29 + R.uniform(-.05, .05)), .05, "leaf2", 9, .045) for _ in range(8)]

def chair(g, x, z, ry, c=BL2, seat=("rope", (.72, .56, .33)), lay=None):
    M = lay if lay is not None else rotm(0, ry, 0); P = lambda p: tuple(M @ np.array(p) + np.array((x, Y + .03, z)))
    with piece():
        for sx in (-.17, .17):
            tube(g, [P((sx, 0, .17)), P((sx * .97, .25, .17)), P((sx, .45, .16))], [.019, .023, .020], c, 9); tube(g, [P((sx, 0, -.18)), P((sx, .45, -.17)), P((sx * .96, .93, -.215))], [.019, .023, .016], c, 9)
            for y in (.14, .28): rod(g, P((sx, y, -.17)), P((sx, y, .17)), .010, c, seg=7)
        rbox(g, P((0, .435, 0)), (.40, .035, .38), seat, M, .016, .01)
        for y in (.20, .34): rod(g, P((-.17, y, .17)), P((.17, y, .17)), .010, c, seg=7)
        for y in (.60, .73, .86): rbox(g, P((0, y, -.185 - .03 * (y - .6) / .26)), (.335, .055, .016), c, M, .006)
with detail(1.4):
    chair(past, TX - 1.05, TZ, math.pi / 2); chair(past, TX + 1.05, TZ + .05, -math.pi / 2)
    hz = HB + .2                                             # hearth
    for a, b, y0, y1 in ((8.5, 8.76, 0, 1.25), (9.49, 9.8, 0, 1.25), (8.76, 9.49, .80, 1.25)): grid(past, 5, 9, lambda u, v: (mix(a, b, u), Y + mix(y0, y1, v), hz + .36 + .008 * n3(u * 3, v * 5, a)), PL)
    for x, s in ((8.5, True), (9.8, False)): grid(past, 2, 8, lambda u, v: (x, Y + 1.25 * v, mix(hz, hz + .36, u)), PL, flip=not s)
    for x, s in ((8.76, False), (9.49, True)): grid(past, 2, 6, lambda u, v: (x, Y + mix(0, .8, v), mix(hz + .02, hz + .36, u)), ("soot", (1, 1, 1)), flip=not s)
    grid(past, 4, 5, lambda u, v: (mix(8.76, 9.49, u), Y + mix(0, .8, v), hz + .02), ("soot", (.7, .7, .7))); grid(past, 4, 2, lambda u, v: (mix(8.76, 9.49, u), Y + .8, mix(hz + .36, hz + .02, v)), ("soot", (.7, .7, .7)), flip=True)
    plank(past, 8.45, 9.85, Y, Y + .07, hz, hz + .62, ("slab", (.95, .9, .85)), .015, .008)
    plank(past, 8.38, 9.90, Y + 1.25, Y + 1.32, HB + .18, HB + .66, ("wood", (.36, .245, .15)), .012, .006)
    for s in (-.16, .05, .2): rod(past, (9.1 + s, Y + .10, hz + .28), (9.16 + s * .4, Y + .17, hz + .10), .038, ("bark", (.5, .45, .4)), .03)
    for _ in range(22): x = R.gauss(0, .11); ball(past, (9.12 + x, Y + .12 + abs(R.gauss(0, .16)) * max(0, 1 - abs(x) * 3), hz + .19 + R.uniform(-.05, .06)), R.uniform(.022, .05), "ember", 1.7, sub=1, thin=True)
    plank(past, 6.95, 8.05, Y + 1.25, Y + 1.295, HB + .2, HB + .5, ("wood", (.38, .26, .16)), .010, .004)
    for x in (7.1, 7.9): plank(past, x - .02, x + .02, Y + 1.06, Y + 1.25, HB + .2, HB + .24, ("wood", (.33, .22, .13))); rod(past, (x, Y + 1.08, HB + .23), (x, Y + 1.24, HB + .45), .014, ("wood", (.33, .22, .13)))
VASE = crisp([(.001, 0), (.045, 0), (.062, .05), (.055, .12), (.034, .15), (.042, .175), (.036, .175), (.001, .15)], .004)
with detail(1.6):
    for x, c, k in ((8.6, ("metal", (.62, .40, .13)), 1), (8.85, ("ceramic", (.20, .33, .46)), 1.05), (9.6, ("ceramic", (.62, .30, .18)), .95)): lathe(past, (x, Y + 1.32, HB + .4), [(r * k, h * k) for r, h in VASE], c, 22)
    plank(past, 5.34, 5.76, Y + 1.27, Y + 1.83, HB + .2, HB + .235, ("wood", (.42, .29, .15)), .010); grid(past, 6, 8, lambda u, v: (mix(5.385, 5.715, u), Y + mix(1.315, 1.785, v), HB + .238), ("picture", (5.385, 5.715, 0)))
    rod(past, (5.55, Y + 1.10, HB + .2), (5.55, Y + 1.10, HB + .34), .008, "iron", seg=6); lathe(past, (5.55, Y + 1.09, HB + .32), crisp([(.001, 0), (.03, .004), (.045, .04), (.04, .04), (.001, .015)], .003), ("ceramic", (.55, .12, .08)), 18); ball(past, (5.55, Y + 1.155, HB + .32), .013, "ember", 2.0, sub=2, thin=True)
    plank(past, 4.84, 5.76, Y, Y + .34, HB + .22, HB + 1.36, ("wood", (.37, .25, .155)), .012); rbox(past, (5.3, Y + .41, HB + .79), (.88, .18, 1.12), ("cloth", (.82, .78, .70)), None, .05, .012)      # bed
    def blanket(u, v):
        a = mix(-.5, .5, u); z = mix(HB + 1.40, HB + .62, v); dx = max(abs(a) - .40, 0); return (5.3 + math.copysign(min(abs(a), .40 + dx * .35) + (.05 if dx else .0), a), Y + .525 + .010 * n3(a * 5, z * 4) - dx * 2.0 - .30 * max(z - (HB + 1.34), 0) * 9 * .5, min(z, HB + 1.385))
    grid(past, 30, 26, blanket, ("blanket", (HB + .62, 1, 0)))
    ball(past, (5.3, Y + .565, HB + .42), .15, ("cloth", (.84, .81, .74)), .48, 1.9, 1.05, .10, 4)
rock_ch = Group("past_rocker", (6.95, Y, -3.45))
with detail(1.5):
    for s in (-.2, .2):
        tube(rock_ch, [(math.sin(a) * .62, .62 - math.cos(a) * .62 + .045, s) for a in (-.75 + 1.5 * k / 12 for k in range(13))], .017, ("wood", (.40, .27, .16)), 8)
        rod(rock_ch, (.2, .06, s), (.2, .62, s), .016, ("wood", (.40, .27, .16))); tube(rock_ch, [(-.2, .06, s), (-.22, .45, s), (-.33, 1.12, s)], [.018, .019, .013], ("wood", (.40, .27, .16)), 9); tube(rock_ch, [(-.26, .66, s), (.0, .645, s), (.22, .62, s)], .016, ("wood", (.42, .29, .17)), 8)
    rbox(rock_ch, (0, .43, 0), (.45, .035, .42), ("rope", (.72, .56, .33)), None, .015, .008)
    for k in range(5): z = -.15 + .075 * k; rod(rock_ch, (-.225, .47, z), (-.325, 1.08, z), .008, ("wood", (.42, .29, .17)), seg=6)
    rbox(rock_ch, (-.33, 1.08, 0), (.03, .09, .44), ("wood", (.42, .29, .17)), rotm(0, 0, .16), .01); rbox(rock_ch, (-.02, .475, 0), (.38, .07, .37), ("cloth", (.50, .13, .10)), None, .03, .01)
with detail(2.4):
    letter = Group("past_letter", (TX + .03, Y + .80, TZ + .22)); M = rotm(0, .2, 0)
    grid(letter, 8, 10, lambda u, v: tuple(M @ np.array((mix(-.10, .10, u), -.040 + .006 + .010 * (2 * u - 1) ** 2 + .004 * n3(u * 3, v * 3), mix(.13, -.13, v)))), ("letter", (0, 0, 0)))
jar = Group("past_jar", (7.45, Y + 1.31, HB + .36))
with detail(1.6):
    lathe(jar, (0, -.015, 0), crisp([(.001, 0), (.10, 0), (.125, .05), (.128, .17), (.095, .235), (.058, .26), (.058, .30), (.066, .31)], .008), ("oil", (1, 1, 1)), 28); lathe(jar, (0, .285, 0), crisp([(.05, 0), (.052, .05), (.045, .06), (.001, .06)], .004), ("plain", (.52, .36, .2)), 18)
    grid(jar, 6, 3, lambda u, v: (.1295 * math.sin(mix(-.5, .5, u)), mix(.07, .15, v), .1295 * math.cos(mix(-.5, .5, u))), ("paper", (.86, .80, .66)))
with detail(1.5):                                            # what one sees only from near
    bask = (7.24, Y + .03, -3.74); lathe(past, bask, crisp([(.001, 0), (.12, 0), (.165, .15), (.17, .165), (.155, .16), (.11, .01), (.001, .01)], .008), ("rope", (.62, .46, .27)), 26, wob=.03)
    for dx, dz, c in ((-.05, .02, (.50, .13, .10)), (.06, .03, (.16, .29, .44)), (0, -.05, (.80, .74, .62))): ball(past, (bask[0] + dx, bask[1] + .16, bask[2] + dz), .066, ("yarn", c), sub=3)
    for s in (-1, 1): rod(past, (bask[0] - .1 * s, bask[1] + .1, bask[2]), (bask[0] + .03 * s, bask[1] + .38, bask[2] + .05), .004, ("wood", (.6, .45, .28)), seg=5)
    for i, (r, c) in enumerate(((.62, (.16, .29, .44)), (.45, (.80, .74, .62)), (.28, (.50, .13, .10)))): lathe(past, (6.95, Y + .030, -3.45), crisp([(r, 0), (r - .015, .006 + .002 * i), (.001, .006 + .002 * i)], .003), ("cloth", c), 40)
    rod(past, (8.45, Y + 1.98, HB + .24), (9.8, Y + 1.98, HB + .24), .009, "iron", seg=6)
    for x, r in ((8.65, .10), (8.95, .13)): lathe(past, (x, Y + 1.70, HB + .235), crisp([(r, 0), (r, .035), (r - .008, .035), (r - .012, .006), (.001, .006)], .004), ("metal", (.66, .36, .20)), 28, rotm(math.pi / 2)); rod(past, (x, Y + 1.70 + r, HB + .25), (x, Y + 1.97, HB + .25), .008, "iron", seg=6)
    for k in range(9): ball(past, (9.5 + .032 * (-1) ** k, Y + 1.92 - .045 * k, HB + .27), .036, ("plain", (.78, .72, .62)), .9, jit=.1, sub=2)
    lathe(past, (9.12, Y + .30, HB + .50), crisp([(.001, 0), (.09, .01), (.14, .08), (.13, .16), (.145, .17), (.12, .17), (.001, .15)], .006), "iron", 24); rod(past, (9.12, Y + .46, HB + .50), (9.12, Y + .8, HB + .45), .007, "iron", seg=6)
    for x in (8.5, 9.72): lathe(past, (x, Y + 1.43, HB + .225), PLATE, ("ceramic", (.80, .78, .72)), 28, rotm(1.35))
    grid(past, 80, 3, lambda u, v: (mix(8.38, 9.90, u), Y + 1.255 - v * (.055 + .03 * abs(math.sin(u * 42))), HB + .664), ("lace", (.84, .81, .74)), flip=True)
    sh = (7.15, Y + .03, HF - .29)
    for x, z, k, c in ((7.07, sh[2], 1.0, (.30, .19, .11)), (7.23, sh[2], 1.0, (.30, .19, .11)), (6.30, HF - .28, .68, (.46, .12, .09)), (6.41, HF - .28, .68, (.46, .12, .09))): ball(past, (x, Y + .03 + .035 * k, z), .11 * k, ("plain", c), .42, .44, 1.0, .05, 3)

# ---------------------------------------------------------------- trees
def tree(x, y, z, s, seed, bloom):
    r = random.Random(seed); twigs = []; rn = lambda: (r.random() + r.random() + r.random() - 1.5) / 1.5
    def grow(p, d, rad, ln, lv):
        n = 6 if lv == 0 else 5 if lv < 3 else 4; path, rr = [tuple(p)], [rad * (1.5 if lv == 0 else 1)]; q = Vector(p); dr = Vector(d); r1 = rad * (.68 if lv == 0 else .55)
        for k in range(1, n + 1):
            dr = (dr + Vector((rn() * .26, rn() * .18 + (.05 if lv else .03), rn() * .26))).normalized(); q = q + dr * (ln / n); path.append(tuple(q)); rr.append(mix(rad, r1, k / n) * (1.12 if lv == 0 and k == 1 else 1))
            if lv >= 3: twigs.append(tuple(q))
        for g in ((past, now) if lv < 4 else (past, now) if r.random() < .8 else (now,)):
            with wind(y + 1.0 * s, 3 * s, .35): tube(g, path, rr, ("bark", (1, 1, 1)) if g is past else ("bark_now", (1, 1, 1)), 12 if lv < 2 else 6 if lv < 4 else 4, lv > 0, caps=False)
        if lv >= 5: return
        kids = 4 if lv == 0 else 3 if lv < 3 else 2 + (r.random() < .5); ph = r.uniform(0, TAU); a = dr.orthogonal().normalized(); b = dr.cross(a)
        for c in range(kids):
            t = ph + c / kids * TAU + rn() * .5; sp = (.75 if lv == 0 else .6) * r.uniform(.7, 1.25); nd = (dr * math.cos(sp) + (a * math.cos(t) + b * math.sin(t)) * math.sin(sp)).normalized(); at = n if c == 0 else max(2, n - int(r.random() * 3))
            if x > HX1 and nd.x < -.2: nd.x *= .25; nd.normalize()
            if nd.z < -.5: nd.z *= .7; nd.normalize()
            grow(path[at], nd, rr[at] * (.74 if lv < 3 else .62), ln * (.72 if lv == 0 else .76) * r.uniform(.8, 1.12), lv + 1)
    grow((x, y - .05, z), (.10, 1, .03), .155 * s, 1.15 * s, 0)
    r.shuffle(twigs); many = 560 if bloom else 430
    with wind(y + .7 * s, 2.4 * s, .5):
        for k, t in enumerate(twigs[:many]):
            p = [t[i] + r.gauss(0, .07) * s for i in range(3)]
            if x > HX1 and p[0] < HX1 + .45: continue
            if bloom and k % 6: pk = r.random() ** 2; leaves(past, p, .15 * s, ("leaf", (.90, mix(.76, .55, pk), mix(.74, .60, pk))), 13, .062, "petal", .12)
            elif bloom: leaves(past, p, .13 * s, "leaf2", 7, .075)
            else: leaves(past, p, .18 * s, ("leaf", (.17, .22, .065)) if k % 3 else "leaf2", 20, .074, "leaf", .2)
for x, y, z, s, seed in TREES: tree(x, y, z, s, seed, x < HX1)
FX, FZ = TREES[2][0], TREES[2][2]
swing = Group("past_swing", (10.95, Y + 2.2, FZ + .25))
for s in (-.2, .2): rod(swing, (s, 0, 0), (s, -1.7, 0), .010, "rope", seg=6, thin=True)
rbox(swing, (0, -1.7, 0), (.54, .035, .21), ("wood", (.45, .32, .2)), None, .01, .004)
tube(past, [(10.45, Y + 2.24, FZ + .25), (11.0, Y + 2.22, FZ + .24), (11.68, Y + 2.05, FZ + .08)], [.03, .042, .06], ("bark", (1, 1, 1)), 9)
for x in (12.45, 10.6): rod(past, (x, Y, .5), (x + .02, Y + 1.58, .5), .032, ("wood", (.42, .31, .21)), .026)
rope(past, (10.6, Y + 1.5, .5), (12.45, Y + 1.5, .5), .06, "rope", .007, 14)
for x, wd, h, c in ((10.95, .42, .55, (.84, .80, .72)), (11.45, .3, .42, (.50, .13, .10)), (11.98, .5, .62, (.78, .70, .56))):
    with wind(Y + 1.46, -.6, 2.6): grid(past, 12, 14, lambda u, v: (x + (u - .5) * wd, Y + 1.46 - h * v, .5 + .018 * math.sin(u * 15 + x) * v), ("sheet", c), flip=True); _state["pid"] += 1

# ---------------------------------------------------------------- the house as it is
def jag(seed, lo, hi, f=1.3): return lambda a: Y + mix(lo, hi, .5 + .8 * n3(a * f, seed)) + .14 * n3(a * 4.1, seed, 3)
W = dict(row=(.20, .29), length=(.30, .60), depth=.40, slack=.5)
dry_wall(now, True, HX0, D0, HF + .02, Y, Y + 2.2, "stone", top=jag(1, 1.0, 1.9), **W); dry_wall(now, True, D1, 6.8, HF + .02, Y, Y + 1.9, "stone", top=lambda a: Y + 1.75 - (a - D1) * 1.55 + .15 * n3(a * 3, 2), **W)
dry_wall(now, True, 6.8, 9.2, HF + .02, Y, Y + .5, "stone", top=lambda a: Y + .30 + .12 * n3(a * 2, 7), **W); dry_wall(now, True, 9.2, HX1, HF + .02, Y, Y + 2.9, "stone", top=lambda a: Y + .55 + (a - 9.2) * 2.6, **W)
def back_top(x): return Y + 1.0 + .30 * n3(x * .9, 4) + 1.9 * smooth(7.4, 9.9, x) + .55 * smooth(5.6, 4.7, x)
dry_wall(now, True, HX0, HX1, HB + .40, Y, Y + 3.4, "stone", top=back_top, **W)
def side_ruin(x0, top, holes=()):                            # seen from inside and from the end
    y = Y
    while y < Y + RY:
        h = R.uniform(.20, .29); z = HB + .1 - R.uniform(0, .3)
        while z < HF - .1:
            w = R.uniform(.30, .58); lo, hi = max(z, HB + .1), min(z + w, HF - .05); z += w; m = (lo + hi) / 2
            if hi - lo < .08 or y + h * .6 > top(m) or any(a < m < b and c < y + h / 2 - Y < d for a, b, c, d in holes): continue
            stone(now, (x0, y + h / 2, m), ((hi - lo) * 1.06, h * 1.1, .42 * R.uniform(.95, 1.1)), col("stone", .16), rotm(0, math.pi / 2 + R.gauss(0, .05), R.gauss(0, .03)), 4)
        y += h
side_ruin(HX0 + .2, lambda z: Y + 1.1 + .5 * n3(z * 1.3, 7) + .7 * smooth(-3, -4.3, z)); side_ruin(HX1 - .2, lambda z: Y + gable(z) * (1 - .30 * smooth(-3.0, -1.3, z)) - .1 + .2 * n3(z * 2, 9), [(-3.15, -2.35, .95, 1.95)])
plank(now, 9.55, 10.02, Y + 1.95, Y + 2.07, -3.35, -2.15, ("oldwood", (.34, .31, .28)), .012, .01)
beam(now, (D0 + .02, Y, HF - .08), (D0 + .06, Y + 1.7, HF - .1), .09, "rot", .09, .01); rbox(now, (D0 + .16, Y + .55, HF - .16), (.2, 1.1, .045), ("paint_old", (.16, .24, .32)), rotm(0, .9, .06), .008, .006); rbox(now, (D0 + .5, Y + .04, HF + .5), (.22, .045, .95), ("paint_old", (.16, .24, .32)), rotm(0, .5, 0), .008, .006)
for a, b in (((4.7, Y + 1.9, HF - .15), (6.9, Y + .12, -2.5)), ((9.7, Y + 2.1, -1.7), (8.6, Y + .12, -3.6)), ((9.8, Y + 2.3, HB + .35), (7.2, Y + 2.0, HB + .25)), ((5.2, Y + .15, -3.9), (6.2, Y + .25, -3.0))): beam(now, a, b, .13, "rot", .12, .014)
def heap(x, z): return .22 * math.exp(-max(0, min(x - HX0 - .5, HX1 - .5 - x, z - HB - .5)) * 1.4)
for k in range(210):
    x, z = R.uniform(4.9, 9.8), R.uniform(HB + .3, HF - .3)
    if 5.0 < x < 9.4 and -2.5 < z < -1.3 and R.random() < .88 or abs(x - 6.5) < .6 and z < -2.6 or abs(x - TX) < 1.0 and abs(z - TZ) < .7 and R.random() < .6: continue
    s = .07 + .34 * R.random() ** 1.6; p = (x, Y + .02 + s * .25 + heap(x, z) * R.random(), z)
    stone(now, p, (s * 1.25, s * .75, s), col("stone2", .18), randrot(), 3) if s > .2 else boulder(now, p, (s * 1.2, s * .8, s), ("stone", (.8, .8, .84)), 2 if s > .13 else 1)
for _ in range(60):
    x = R.uniform(6.4, 11.0) if R.random() < .7 else R.uniform(3.6, 4.5); z = R.uniform(-1.0, -.25) if x > 5 else R.uniform(-3, -.8); s = .06 + .3 * R.random() ** 1.7
    if 5.0 < x < 6.1: continue
    p = (x, Y + .02 + s * .22, z); stone(now, p, (s * 1.25, s * .75, s), col("stone", .18), randrot(), 4) if s > .17 else boulder(now, p, (s * 1.2, s * .8, s), "stone2", 2 if s > .11 else 1)
for _ in range(46):                                          # tiles that came down with the roof
    x, z = R.uniform(4.9, 10.4), R.uniform(HB + .4, .1)
    if D0 - .1 < x < D1 + .2 and z > -2: continue
    barrel(now, (x, Y + .05 + heap(x, z) * .5, z), rotm(R.gauss(0, .25), R.uniform(0, TAU), R.gauss(0, .3)), .083, .098, R.choice((.37, .2, .16)), ("terracotta_old", tuple(R.uniform(.7, 1.1) for _ in range(1)) * 3), R.random() < .75, both=True)
with piece(): rbox(now, (TX + .02, Y + .52, TZ), (1.5, .05, .85), "rot", rotm(0, 0, .3), .012, .012)
beam(now, (TX - .62, Y, TZ), (TX - .6, Y + .32, TZ), .07, "rot"); [beam(now, (TX + .62, Y, TZ + s), (TX + .62, Y + .7, TZ + s), .07, "rot") for s in (-.3, .3)]
stone(now, (TX + 1.05, Y + .2, TZ + .05), (.52, .42, .50), "stone", rotm(.04, .3, .05), 6)
chair(now, 7.15, -1.95, 0, ("oldwood", (.34, .31, .28)), ("rope", (.30, .26, .20)), rotm(0, 2.1, 0) @ rotm(0, 0, 1.45) @ rotm(0, 0, 0)) if False else None
with detail(2.2):
    blank = Group("now_letter", (TX + .25, Y + .635, TZ + .18)); M = rotm(0, .25, .3)
    grid(blank, 6, 8, lambda u, v: tuple(M @ np.array((mix(-.10, .10, u), .010 + .010 * (2 * u - 1) ** 2, mix(.13, -.13, v)))), ("paper", (.50, .51, .50)))

# ---------------------------------------------------------------- lighthouse
def lighthouse():
    y = LY; top = LY + 6.42; c = (LX, LY, LZ)
    with detail(1.25): lathe(always, c, crisp([(1.50, -.9), (1.42, -.05), (1.36, .0), (1.34, .22), (.68, 6.24), (.76, 6.32), (1.05, 6.38), (1.07, 6.46), (.60, 6.47)], .02), ("tower", (1, 1, 1)), 56, wob=.006)
    lathe(always, c, crisp([(1.04, 6.455), (1.12, 6.46), (1.12, 6.52), (.55, 6.525)], .01), "iron", 48); lathe(always, c, crisp([(.56, 6.5), (.56, 6.72), (.60, 6.73), (.60, 6.76), (.52, 6.77), (.001, 6.77)], .01), ("plaster", (1, 1, 1)), 40)
    N = 18
    with thin():
        for h in (.16, .30, .45): tube(always, [(LX + 1.06 * math.cos(a), top + .08 + h, LZ + 1.06 * math.sin(a)) for a in (k * TAU / 48 for k in range(49))], .012 if h < .4 else .016, "iron", 5, caps=False)
        for i in range(N): a = i * TAU / N; rod(always, (LX + 1.06 * math.cos(a), top + .08, LZ + 1.06 * math.sin(a)), (LX + 1.06 * math.cos(a), top + .54, LZ + 1.06 * math.sin(a)), .014, "iron", seg=6)
        for i in range(8): a = i * TAU / 8 + .2; rod(always, (LX + .54 * math.cos(a), top + .32, LZ + .54 * math.sin(a)), (LX + .54 * math.cos(a), top + 1.12, LZ + .54 * math.sin(a)), .020, "iron", seg=6)
    lathe(always, c, crisp([(.56, 7.54), (.72, 7.55), (.69, 7.64), (.40, 7.92), (.13, 8.10), (.10, 8.18), (.13, 8.25), (.08, 8.33), (.014, 8.36), (.012, 8.85), (.001, 8.86)], .012), ("dome", (.34, .07, .05)), 40); lathe(always, c, [(.001, 7.52), (.56, 7.545)], "iron", 40)
    lamp = Group("lamp", LAMP); lathe(lamp, (0, 0, 0), [(.001, -.36), (.16, -.34), (.26, -.16), (.285, 0), (.26, .16), (.16, .34), (.001, .36)], "glass", 28, thin=True)
    dz = LZ + 1.30; rbox(always, (LX + .35, LY + .74, dz - .02), (.80, 1.58, .30), ("slab", (1, .96, .9)), None, .03, .012)
    with piece(), detail(1.4):
        for k in range(4): rbox(always, (LX + .155 + k * .13, LY + .68, dz + .13), (.126, 1.32, .05), (BL[0], tuple(q * R.uniform(.88, 1.1) for q in (.11, .19, .31))), None, .007)
        for h in (.35, 1.05): rbox(always, (LX + .35, LY + h, dz + .16), (.50, .10, .03), BL2, None, .007)
        ball(always, (LX + .53, LY + .68, dz + .18), .028, "brass", sub=2)
    for i in range(3): rbox(always, (LX + .35, LY - .09 - .14 * i, dz + .27 + .13 * i), (.9 + .12 * i, .15, .42 + .26 * i), ("slab", (.9, .87, .82)), None, .02, .014)
    for h in (2.4, 4.4):
        r = mix(1.34, .68, (h - .22) / 6.02); rbox(always, (LX + .2, LY + h, LZ + r - .03), (.25, .42, .16), ("plain", (.02, .022, .03)), None, .01)
        rbox(always, (LX + .2, LY + h - .24, LZ + r + .01), (.38, .06, .20), ("slab", (1, .96, .9)), None, .012); rbox(always, (LX + .2, LY + h + .24, LZ + r - .02), (.36, .07, .18), ("plaster", (1, 1, 1)), None, .012)
lighthouse()

STA, STB = (-1.0, 0, 1.15), (6.5, Y, -3.75)
for x, y_, z in (STA, STB):
    for s in (-.17, .17): rod(always, (x + s * 1.15, y_ - .05, z), (x + s, y_ + 1.18, z), .050, ("wood_out", (.42, .33, .24)), .042, 12)
    rod(always, (x - .24, y_ + 1.15, z), (x + .24, y_ + 1.15, z), .036, ("wood_out", (.36, .28, .2)), seg=12); rbox(always, (x, y_ + .30, z), (.34, .07, .05), ("wood_out", (.38, .30, .22)), None, .01); 
rope(always, (LX + .5, LAMP[1] - .6, LZ + .5), (STA[0], 1.15, STA[2]), .5, "rope", .012, 30); rope(always, (LX + .5, LAMP[1] - .55, LZ + .3), (STB[0], Y + 1.15, STB[2]), .7, "rope", .012, 40)

def hull(g, c, ry, color, broken):
    """A small wooden boat of overlapping planks."""
    M = rotm(0, ry, 0) @ rotm(.28 if broken else .05); ends = lambda t: 1.08 * (2 * t - 1)
    def side(s, r0, r1, off):
        def f(u, v):
            r = mix(r0, r1, v); w = (.44 * math.sin(math.pi * min(max(u, .0), 1)) ** .62) * (.45 + .55 * r ** .6); x = ends(u) * (.72 + .28 * r); y = .44 * r + .10 * (2 * u - 1) ** 2 * r; return tuple(M @ np.array((x, y, s * (w + off))) + np.array(c))
        return f
    for s in (-1, 1):
        for k in range(5):
            if broken and (s, k) in ((1, 2), (1, 3), (-1, 4)): continue
            grid(g, 18, 2, side(s, k / 5, (k + 1.12) / 5, .012 * (k % 2) + .006 * k), (color[0], tuple(q * R.uniform(.9, 1.08) for q in color[1])), flip=s < 0)
            [grid(g, 18, 2, side(s, k / 5, (k + 1.12) / 5, .012 * (k % 2) + .006 * k - .02 + e), ("wood", (.38, .28, .19)) if not broken else ("oldwood", (.3, .27, .25)), flip=(s > 0) != (e > 0)) for e in (0, .004)]
        if not broken: tube(g, [side(s, .99, 1.0, .03)(u / 18, 1) for u in range(19)], .022, ("paint", (.72, .68, .60)), 6)
    for x in (-.38, .36): rbox(g, tuple(M @ np.array((x, .31, 0)) + np.array(c)), (.17, .03, .66), ("wood", (.45, .33, .22)) if not broken else "rot", M, .008)
hull(past, (-3.8, -.30, 4.0), .35, ("paint", (.18, .34, .72)), False); hull(now, (-3.8, -.36, 4.0), .35, ("oldwood", (.36, .33, .30)), True)
rod(past, (-3.3, -.1, 3.5), (-4.5, .3, 4.5), .018, ("wood", (.45, .33, .22)), seg=8); rod(always, (-2.6, -.6, 3.4), (-2.58, .32, 3.4), .06, ("wood_out", (.32, .26, .2)), .052, 12)
rope(past, (-2.6, .2, 3.4), (-3.0, .12, 3.72), .1, "rope", .010, 8)
boulder(always, (-3.35, .05, 1.95), (.85, .46, .75), "rock", 4, rotm(0, .4, 0))
for x, z in ((-4.7, 1.25), (-3.0, -.35), (-1.7, -.6)):
    rod(past, (x, -.1, z), (x, .48, z), .022, "iron", seg=8, thin=True); lantern(past, (x, .60, z), 1.1); rod(now, (x, -.1, z), (x + .12, .35, z), .020, "iron", seg=8, thin=True)

# ---------------------------------------------------------------- grass: where a tuft may stand (the game draws them, see film.gd)
def grass(n, seed=9):
    """x, y, z, size, kind: 0 meadow, 1 flower, 2 weed on the terrace (only now), 3 garden (only then)."""
    r = random.Random(seed); out = []
    while len(out) < n:
        x, z = r.uniform(-10.4, 15.6), r.uniform(-8.6, 5.6); t = shore_t(x, z)
        if terrace_d(x, z) < .06:
            if x > GARDEN + .1 and x < T1 - .1 and z < .55 and z > TZ0 + .2 and math.hypot(x - FX, z - FZ) > .22: out.append((x, Y + .01, z, r.uniform(.6, 1.0), 3))
            elif r.random() < .10 and T0 + .2 < x < T1 - .1 and TZ0 + .2 < z < TZ1 - .1 and not (HX0 - .1 < x < HX1 + .1 and HB < z < HF + .1): out.append((x, Y - .02, z, r.uniform(.5, 1.0), 2))
            continue
        d = path_d(x, z) + .22 * n3(x * 1.6, z * 1.6, 5)
        if t > .86 + .05 * n3(x * 1.3, z * 1.3, 6) or d < .46 or -.2 < x < 2.7 and abs(z) < .98 or math.hypot(x - LX, z - LZ) < 1.75 or math.hypot(x + 7.2, z + .1) < .55 or math.hypot(x + 1.0, z - 1.7) < .35: continue
        dens = .55 + .6 * n3(x * .55, z * .55, 12) + .35 * n3(x * 1.7, z * 1.7, 14)
        if r.random() > .35 + dens: continue
        out.append((x, land_h(x, z) - .015, z, (.65 + .5 * max(0, dens)) * r.uniform(.75, 1.25) * (1 - .45 * smooth(.9, .45, d)), 1 if r.random() < .13 else 0))
    return out
LIGHTS = [((TX + .05, Y + 1.02, TZ), 26, .05), ((9.12, Y + .42, HB + .62), 20, .12), ((7.17, Y + 1.25, HF + .32), 9, .3), ((9.12, Y + 1.25, HF + .32), 9, .3), ((6.22, Y + 1.60, HF + .34), 7, .05), ((-4.7, .66, 1.36), 3, .04), ((-3., .66, -.24), 3, .04), ((-1.7, .66, -.49), 3, .04), ((5.55, Y + 1.17, HB + .42), 1.2, .02)]      # watts
INFO = dict(lamp=LAMP, stations=dict(rope_a=STA, rope_b=STB))

def zone(c):
    """Which light map a piece goes to: the room has its own, fine where the lamp on the table falls."""
    x, y, z = c; return "room" if HX0 + .1 < x < HX1 - .1 and HB + .1 < z < HF - .1 and Y - .1 < y < Y + RY + .1 else "out"
# from where the game's camera can look
EYES = [(x, y, z) for x in (-9, -5, -1, 3, 7, 11) for y, z in ((4.3, 8), (5.6, 12), (7.2, 16), (10, 22))] + [(x, y, z) for x in (5.6, 7.4, 9) for y, z in ((4.0, 3.2), (4.9, 4.2), (4.6, 7))]

def wall_stones(g):
    """The stones of the house, whole: what one sees while it builds itself again, before the plaster covers them."""
    st = R.getstate(); R.seed(5); D = dict(row=(.25, .32), length=(.38, .68), depth=.16, n=3); op = [(D0, D1, 0, DH)] + [(a, b, WY0, WY1) for a, b in WIN]
    a = kit_group(); dry_wall(a, True, HX0, HX1, HF - .02, Y, Y + HH, "warmstone", **D); ok = lambda c: not any(x0 - .05 < c[0] < x1 + .05 and y0 < c[1] - Y < y1 for x0, x1, y0, y1 in op)
    g.parts += [p for p in a.parts if ok(p[0].mean(0))]
    for x in (HX0 + .1, HX1 - .1):
        b = kit_group(); dry_wall(b, False, HB, HF, x - .08, Y, Y + RY, "warmstone", top=lambda z: Y + gable(z) - .1, **D); g.parts += b.parts
    c = kit_group(); dry_wall(c, True, HX0, HX1, HB + .18, Y, Y + HH, "warmstone", **D); g.parts += c.parts; R.setstate(st)
def kit_group(): g = Group.__new__(Group); g.name, g.o, g.parts = "", (0, 0, 0), []; return g
