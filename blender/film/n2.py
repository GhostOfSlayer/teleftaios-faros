"""The second night, the village, drawn as the film draws it. Everything stands where blender/build_village.py puts it (see game/scripts/land2.gd).
Its own: a cobbled street with whitewashed joints, and small lamps strung from the vine of the coffee house to the plane tree and the school."""
import mats, kit, old
mats.FLOORS[:] = [.15, 2.0]; old.CUT = .42
from old import *
from kit import detail, _state

TH, F = 2.0, .15
IC, IR = (2.5, -2.4), (24.5, 8.6)
OX0, OX1, OZ0, OZ1 = -6.1, -1.5, -5.4, .2
KX0, KX1, KF, KB = .2, 6.2, -1.4, -5.0
SX0, SX1, SF, SB = 13.0, 19.4, -1.5, -5.0
def coast(a): return 1 + .06 * math.sin(3 * a + 1) + .045 * math.sin(7 * a + .5) + .02 * math.sin(13 * a)
def shore_t(x, z): a = math.atan2(-(z - IC[1]) / IR[1], (x - IC[0]) / IR[0]); return math.hypot((x - IC[0]) / IR[0], (z - IC[1]) / IR[1]) / coast(a)
def street_d(x, z):                                          # below 0: on the street or in the square
    s = max(abs(z - 1.7 - .25 * math.sin(x * .4)) - .85, -15.0 - x, x - 20.6); q = (math.hypot((x - 8.4) / 2.9, (z + .6) / 2.2) - 1) * 2.2; return min(s, q, max(-.5 - x, x - 6.9, -1.0 - z, z - 1.3))
def built_d(x, z): return min(max(a - x, x - b, c - z, z - d) for a, b, c, d in ((OX0, OX1, OZ0, OZ1), (KX0 - .15, KX1 + .15, KB, KF + .32), (SX0 - .15, SX1 + .15, SB, SF + .3)))
def land_h(x, z):
    t = shore_t(x, z); hill = smooth(-5.6, -8.2, z) * (1.7 + 1.1 * math.sin(x * .33 + 1) + .5 * math.sin(x * .9)) + smooth(-14, -19, x) * smooth(.5, -4, z) * 1.3
    h = hill * (1 - smooth(.78, .98, t)) - smooth(.86, 1.0, t) ** 1.3 * 1.95 - smooth(.97, 1.12, t) * 1.2; calm = smooth(-.1, .5, street_d(x, z)) * smooth(-.05, .5, built_d(x, z))
    h += calm * (.045 * n3(x * .9, z * .9) + .022 * n3(x * 2.7, z * 2.7, 4)) + .005 * n3(x * 7, z * 7, 2); return old.ledges(h, x, z, smooth(.80, .90, t))
def ground_mask(p):
    x, y, z = p; t = shore_t(x, z); d = street_d(x, z) + .25 * n3(x * 1.6, z * 1.6, 5); foot = 1 - smooth(-.1, .45, d)
    for a, b, r in ((-9.6, -1.5, 1.3), (-7.05, -1.5, 1.2), (-11.8, -.9, .8), (-13.6, 1.2, .8)): foot = max(foot, (1 - smooth(.45, 1., math.hypot(x - a, z - b) / r)) * .75)
    return (foot, max(smooth(.79, .89, t + .05 * n3(x * 1.3, z * 1.3, 6)), smooth(-6.3, -7.4, z + .5 * n3(x, z, 2)) * .45), 0)

def earth(now, past, **k):
    """In place of the old ground: fine, with the street on it."""
    old.sheet(old.GROUND, -25.5, 30.5, -12.8, 8.4, .19, land_h, lambda x, z, n: shore_t(x, z) < 1.09 and built_d(x, z) > -.5, lambda n: "ground_" + n.split("_")[0])
    st = R.getstate()
    for era, g in ((0, now), (1, past)):
        R.setstate(st)
        for x0, x1, z0, z1, sd in ((-15, 21, .5, 3.1, 5), (-.7, 11.4, -2.9, .5, 8)):
            for c in voronoi_slabs(x0, x1, z0, z1, .43, sd):
                m = c.mean(0); d = street_d(*m); lost, k, w = R.random(), R.uniform(.78, 1.14), R.uniform(-.05, .05)
                if d > -.10 + .10 * R.uniform(-1, 1) or built_d(*m) < .12 or math.hypot(m[0] - 8.7, m[1] + 3.0) < 1.0 or not era and lost < .26: continue
                slab(g, c, land_h(*m) + (.022 if era else .008), ("slab" if era else "slab_now", (k * (1 + w), k, k * (1 - w))), .028, .07, .02 if era else .08)
    for g, mt_ in ((now, "ground_now"), (past, "ground_past")):  # the top of the terrace
        grid(g, 24, 28, lambda u, v: (mix(OX0 + .06, OX1 - .03, u), TH - .004 + .012 * n3(u * 9, v * 11, 3), mix(OZ1 - .05, OZ0, v)), (mt_, (1, 1, 1)))
def strings(past, **k):
    """Small paper lamps over the square. High enough to hide nothing."""
    cut = groups["past_cut"]; old.wind(2.6, .4, .35)           # the vine, thick enough to throw a shadow
    for x0 in (.02, 6.43):
        for k in range(26): t = k / 25; leaves(cut, (x0 + .09 * math.sin(t * 19), .5 + 2.3 * t, .95 + .09 * math.cos(t * 19)), .09 + .08 * t, "leaf" if k % 3 else "leaf2", 9 + int(9 * t), .085)
    for k in range(190): u = R.random() ** 1.25; leaves(cut, (R.uniform(-.1, 6.55), 2.84 + R.gauss(0, .05), 1.02 - 2.2 * u), .17, "leaf" if k % 3 else "leaf2", 13, .10)
    for z in (-.55, .2): rod_(cut, (-.05, 2.80, z), (6.5, 2.80, z), .022, ("wood_out", (.42, .33, .24)))
    old.still()
    for x in (SX0, SX1 - .2):
        for z0, g in ((SF, cut), (SB, past)): grid(g, 1, 8, lambda u, v: (mix(x, x + .2, u), mix(F + 2.9, F + 3.95, v), mix(z0, (SF + SB) / 2, v)), ("plaster", (1, 1, 1)), flip=z0 == SB)
    for a, b, sag, n in (((6.45, 2.95, .95), (9.15, 4.0, -1.9), .38, 6), ((9.15, 4.0, -1.9), (13.25, 3.2, -1.15), .48, 8)):
        kit.rope(past, a, b, sag, "rope", .008, 24)
        for i in range(n):
            t = (i + .7) / (n + .4); p = [mix(a[q], b[q], t) for q in range(3)]; p[1] -= sag * 4 * t * (1 - t); c = ((1, .60, .24), (1, .42, .16), (1, .72, .38))[i % 3]
            with piece(): lathe(past, (p[0], p[1] - .19, p[2]), [(.018, 0), (.058, .035), (.068, .075), (.055, .12), (.020, .15)], ("glow", tuple(x * .62 for x in c)), 12, thin=True); lathe(past, (p[0], p[1] - .045, p[2]), [(.022, 0), (.022, .014), (.001, .02)], "iron", 8, thin=True); rod_(past, (p[0], p[1] - .03, p[2]), (p[0], p[1], p[2]), .004, "iron", seg=4, thin=True)

space = run("build_village", [
    ("NR, NA = 28, 170", "for _ in range(170):", "earth(**globals())\n"),
    ("    x = OX0\n    while x < OX1 - .01:\n        z = OZ0", "BEDS = (", ""),
    ("for _ in range(2300):", "bake(", "strings(**globals())\n"),
], dict(now_fig=(-9.6, .05, -1.5), past_sapling=(-9.6, .05, -1.5), past_cart=(11.0, 0, -.7), now_cart=(11.0, 0, -.7), scale_arm=(-3.55, TH + 2.2, -2.13), scale_pan=(-4.75, TH + 2.2, -2.13), past_lemons=(-4.75, TH + 2.2, -2.13), now_lemons=(-4.75, TH + 2.2, -2.13), scale_pin=(-3.55, TH + 1.78, -2.1)),
    dict(earth=earth, strings=strings))

def grass(n, seed=9):
    import random
    r = random.Random(seed); out = []
    while len(out) < n:
        x, z = r.uniform(-21, 26.5), r.uniform(-9.2, 5.4); t = shore_t(x, z); b = built_d(x, z); d = street_d(x, z) + .22 * n3(x * 1.6, z * 1.6, 5)
        if OX0 + .15 < x < OX1 - .12 and OZ0 + .1 < z < OZ1 - .1:
            if -4.6 < x < -2.0 and z < -3.0 or x < -3.9 and -2.2 < z < -.8 or math.hypot(x + 3.55, z + 2.2) < .5 or r.random() < .35: continue
            out.append((x, TH - .01, z, r.uniform(.6, 1.0), 0 if r.random() < .9 else 1)); continue
        if b < .12 or t > .88 + .05 * n3(x * 1.3, z * 1.3, 6) or d < .12 or z < -5.5 and r.random() < .5: continue
        if any(math.hypot(x - p, z - q) < .78 for p, q in ((-9.6, -1.5), (-7.05, -1.5))) or math.hypot(x + 11.8, z + .9) < .45 or math.hypot(x - 8.7, z + 3.0) < .75 or 7.4 < x < 10.1 and -1.7 < z < -1.0: continue
        dens = .55 + .6 * n3(x * .55, z * .55, 12) + .35 * n3(x * 1.7, z * 1.7, 14)
        if r.random() > .4 + dens: continue
        out.append((x, land_h(x, z) - .015, z, (.65 + .5 * max(0, dens)) * r.uniform(.75, 1.25) * (1 - .4 * smooth(.6, .12, d)), 1 if r.random() < .13 else 0))
    return out
GRASS = 8500
LIGHTS = [((1.5, F + 1.05, -2.5), 24, .05), ((3.2, F + 1.98, -3.5), 30, .06), ((.95, F + .42, -3.95), 10, .1), ((1.3, F + 1.3, KF + .32), 9, .3), ((5.35, F + 1.3, KF + .32), 9, .3),
          ((16.0, F + 2.0, -3.5), 42, .06), ((15.45, F + .42, -4.05), 8, .1), ((16.7, F + 1.6, SF + .35), 9, .35), ((18.5, F + 1.6, SF + .35), 7, .3), ((7.6, 3.05, -.3), 9, .5), ((11.2, 3.0, -1.4), 9, .5)] + [((x, y, z + .22), 5, .05) for x, y, z, _ in old.LAMPS if y > 1.6]
INFO = dict(lamp=space["LAMP"], stations=space["STATIONS"])
CUT_OUT = True                                               # roof and front wall: seen from outside
def zone(c):
    x, y, z = c; return "room" if F - .1 < y < 3.3 and (KX0 + .1 < x < KX1 - .1 and KB + .1 < z < KF - .1 or SX0 + .1 < x < SX1 - .1 and SB + .1 < z < SF - .1) else "out"
EYES = [(x, y, z) for x in (-14, -9, -4, 1, 6, 11, 16, 21) for y, z in ((6.0, 11), (7.5, 14), (9, 18), (10, 22))] + [(x, y, z) for x in (1.5, 3.1, 5, 14.5, 16, 17.5) for y, z in ((4.2, 2.6), (5.0, 3.8), (5.5, 7))] + [(-3.8, 6.2, 5.4), (-5.2, 7.8, 8.5), (-2.2, 7.8, 8.5), (3, 4.5, 20), (9, 5, 22)]
SIZES = dict(out=4096, room=3072, now=4096, always=2048)
SEA = dict(x0=-26., z0=-14., w=57., h=27.5)
ROOMS = [(KX0, KX1, KB, KF), (SX0, SX1, SB, SF)]
def wall_stones(g):
    st = R.getstate(); R.seed(5); D = dict(row=(.25, .32), length=(.38, .68), depth=.16, n=3); h = lambda a, b, face, hgt, holes: [q for q in _st(True, a, b, face, hgt, D) if not any(x0 - .05 < q[0].mean(0)[0] < x1 + .05 and y0 < q[0].mean(0)[1] - F < y1 for x0, x1, y0, y1 in holes)]
    g.parts += h(KX0, KX1, KF - .02, 2.75, [(.85, 1.75, .85, 1.8), (2.6, 3.5, 0, 2.0), (4.95, 5.75, .85, 1.8)]) + h(KX0, KX1, KB + .18, 2.75, []) + h(SX0, SX1, SF - .02, 2.9, [(13.85, 14.75, 0, 2.0), (16.1, 17.3, 1.1, 2.2), (18.1, 18.9, 1.1, 2.2)]) + h(SX0, SX1, SB + .18, 2.9, [])
    for x, a, b in ((KX0 + .1, KB, KF), (KX1 - .1, KB, KF), (SX0 + .1, SB, SF), (SX1 - .1, SB, SF)): g.parts += _st(False, a, b, x - .08, 2.75, D)
    R.setstate(st)
def _st(hor, a, b, face, h, D): g = kit_group(); old.dry_wall(g, hor, a, b, face, F, F + h, "warmstone", **D); return g.parts
def kit_group(): g = kit.Group.__new__(kit.Group); g.name, g.o, g.parts = "", (0, 0, 0), []; return g
MOVING = ("past_cafe_door", "past_bell", "past_pot", "past_key", "past_slate", "past_list", "past_tin", "now_tin", "past_board", "past_cuttings")
def floor_at(c): return TH if OX0 - .1 < c[0] < OX1 + .1 and OZ0 - .1 < c[2] < OZ1 + .1 and c[1] > TH - .05 else F if built_d(c[0], c[2]) < 0 else 0.0
def held(c): return OX0 - .4 < c[0] < OX1 + .4 and OZ0 - .2 < c[2] < OZ1 + .4 and c[1] < TH + .02
STRIP = 3.4
FLOOR_Y = -.5
GLOW = [(1.5, F + 1.05, -2.5), (3.2, F + 1.98, -3.5), (16.0, F + 2.0, -3.5), (15.45, F + .6, -4.0)]                      # what lights the keeper in there
