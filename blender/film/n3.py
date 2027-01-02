"""The third night, the cove. Everything stands where blender/build_cove.py puts it (see game/scripts/land3.gd).
Its own: the sea bed, wet and shining, with what the water left behind: pools, sea grass, stars, an old column, the ribs of a wreck."""
import mats, kit, old
mats.FLOORS[:] = [.35, .5]; old.CUT = .95
from old import *
from kit import detail
import cove
TOP, BED, FL = .35, -1.7, .5
CX0, CX1, CF, CB = 18.7, 22.7, -1.9, -5.0
H = {}
def edge(x, z): return smooth(4.0, 5.2, z) + smooth(-7.6, -9.4, z) + smooth(-23, -26, x) + smooth(25.5, 27.5, x)
def sand(x, z): return max(.45 * smooth(.3, 1.0, z) if abs(x) < 8 else 0, 1 - smooth(.20, .55, abs(z + .4 - .3 * math.sin(x))) if abs(x) < 7 else 0, .45 * smooth(4.2, 4.9, abs(x)) * (1 if abs(x) < 8 else 0), .9 * smooth(1.25, .6, math.hypot((x - 19.6) / 1.6, z + .9)), .8 * smooth(1.2, .5, math.hypot((x + 15.2) / 2.2, z + .2)))
ground_mask = cove.path_mask(sand)
def bed(land_h, always, **k):
    H["h"] = cove.ground(k, -27., 28., -10., 5.4, land_h, edge, .17, sand)
    cove.fallen(always, land_h, 34, -4.8, 4.8, 2.0, 2.6, .5, 1.05, .34); cove.fallen(always, land_h, 30, -5.0, 5.0, 2.7, 3.3, .6, 1.3, .0)
    cove.fallen(always, land_h, 30, 16.4, 24.8, .95, 1.45, .45, .95, .30); cove.fallen(always, land_h, 26, -20.2, -12.5, .75, 1.10, .45, .95, .30)
def sea(always, land_h, sea_bed, free, **k):
    def weed(x, y, z):
        if abs(z) < 1.4 and abs(x) < 13 and R.random() < .65: return
        cove.weed(always, x, y, z)
    sea_bed(230, weed); sea_bed(70, lambda x, y, z: blob(always, (x, y, z), R.uniform(.08, .26), pick("rock", "rock2"), .6, .2)); sea_bed(26, lambda *p: cove.star(always, *p)); sea_bed(34, lambda *p: cove.shell(always, *p)); sea_bed(20, lambda *p: cove.urchin(always, *p))
    for x, z, r in ((7.1, -1.6, .8), (9.4, -.2, .55), (-7.3, -1.9, .9), (-9.3, .5, .6), (8.0, 2.3, .7), (-8.1, 2.4, .8), (17.6, 2.3, .8), (22.3, 2.4, .9), (-14.5, 2.5, .8), (-10.6, 2.0, .5)): cove.pool(always, x, H["h"](x, z) + .035, z, r)
    def amphora(x, y, z, ry):
        M = rotm(1.35, ry, 0); lathe(always, (x, y + .16, z), crisp([(.001, 0), (.03, 0), (.13, .12), (.19, .34), (.15, .52), (.06, .62), (.055, .70), (.075, .72), (.07, .76), (.05, .76), (.045, .60), (.001, .55)], .012), ("terracotta", (.9, .85, .8)), 26, M, wob=.03)
        for s in (-1, 1): tube(always, [tuple(M @ np.array(p) + np.array((x, y + .16, z))) for p in ((s * .055, .70, 0), (s * .14, .68, 0), (s * .15, .56, 0), (s * .13, .50, 0))], .016, ("terracotta", (.9, .85, .8)), 7)
    for p in ((8.2, -2.8, .6), (8.8, -3.3, 2.0), (-8.6, 1.7, 1.1), (-9.4, -3.4, 4.0)): amphora(p[0], land_h(p[0], p[1]), p[1], p[2])
def boats(past, now, **k):
    C0 = (-16.4, TOP + .10, -1.6); w, b = ("paint", (.78, .74, .66)), ("paint", (.17, .33, .70)); P, sec, M = cove.caique(past, C0, 2.45, .86, .78, False, [("wood", (.42, .29, .18)), ("wood", (.42, .29, .18)), w, w, w, b, b])
    cove.caique(now, C0, 2.45, .86, .78, True, [("oldwood", (.33, .30, .27))] * 7)
    g = past
    for i in range(7):
        s = (i - 3) * .21; n = 12; ends = [-1 + 2 * q / n for q in range(n + 1)]; ok = [t for t in ends if sec(t, .28)[0] > abs(s) + .09]
        if len(ok) > 1: a, c = P(ok[0], .28, 0), P(ok[-1], .28, 0); beam(g, (a[0], a[1], a[2] + s), (c[0], a[1], c[2] + s), .2, ("wood", (.45, .33, .21)), .025, .004)
    for t in (-.45, .1, .55): a = P(t, .72, 0); rbox(g, a, (.24, .045, 2 * sec(t, .72)[0] - .05), ("wood", (.47, .34, .22)), None, .01, .004)
    for s in (-1, 1): tube(g, [(-17.6, TOP + .98, -1.6 + s * .3), (-15.4, TOP + 1.02, -1.6 + s * .42)], .024, ("wood", (.5, .37, .24)), 9); rbox(g, (-17.75, TOP + .98, -1.6 + s * .3), (.46, .018, .14), ("wood", (.5, .37, .24)), None, .006)
    tube(g, [(-15.9, TOP + .3, -1.6), (-15.9, TOP + 1.7, -1.6), (-15.92, TOP + 3.1, -1.6)], [.055, .05, .035], ("wood", (.42, .29, .18)), 12)
    for e in ((-14.3, TOP + 1.15, -1.6), (-18.6, TOP + 1.2, -1.6)): kit.rope(g, (-15.9, TOP + 2.95, -1.6), e, .05, "rope", .009, 16)
    for q in range(6): kit.ball(g, (-15.98 - q * .25, TOP + 2.50 - q * .195, -1.54 + .015 * math.sin(q * 2)), .16, ("cloth", (.84, .80, .72)), .5, 1.0, .5, .12, 3)
    tube(g, [(-15.88, TOP + 2.62, -1.55), (-17.45, TOP + 1.38, -1.52)], .03, ("wood", (.42, .29, .18)), 9)
    rod_(g, (-14.35, TOP + 1.05, -1.6), (-14.35, TOP + 1.66, -1.6), .018, "iron", thin=True); lantern(g, (-14.35, TOP + 1.8, -1.6), 1.0); lathe(g, (-14.35, TOP + 1.92, -1.6), [(.085, 0), (.03, .07), (.001, .08)], "iron", 12, thin=True)
    kit.ball(g, (-17.0, TOP + .62, -1.75), .16, ("plain", (.62, .38, .17)), .62, jit=.1, sub=3); lathe(g, (-16.72, TOP + .55, -1.35), crisp([(.001, 0), (.08, 0), (.12, .12), (.07, .24), (.05, .29), (.065, .32), (.001, .30)], .008), ("terracotta", (.95, .88, .84)), 20)      # bread and water for one
    for x in (-17.4, -16.4, -15.4): rbox(g, (x, TOP + .035, -1.6), (.16, .17, 1.8), ("wood_out", (.40, .31, .22)), None, .014, .01)
    beam(now, (-15.9, TOP + .2, -1.4), (-14.2, TOP + .75, .1), .09, "rot", .09, .012)
    for _ in range(7): x, z = R.uniform(-18, -14.6), R.uniform(-.9, .2); a = R.uniform(0, 3); beam(now, (x, TOP + .03, z), (x + .9 * math.cos(a), TOP + .05, z + .5 * math.sin(a)), .11, "rot", .025, .01)

space = run("build_cove", [
    ("SX, SZ = .42", "def rocks(", "bed(**globals())\n"),
    ("def weed(x, y, z):", "for k in range(6):                                          # the ribs", "sea(**globals())\n"),
    ("for k in range(5): a0, a1 = k * math.pi / 10", "ct = FL", 'lathe(cut, (dx, FL + CH + .55, dz), crisp([(1.0, 0), (1.06, .03), (1.06, .08), (1.0, .10)], .01) + [(1.0 * math.cos(a * math.pi / 32), .10 + .98 * math.sin(a * math.pi / 32)) for a in range(1, 17)], "dome", 44)\n'),
    ("def caique(g, broken):", "n2 = Group(", "boats(**globals())\n"),
    ("for _ in range(900):", "bake(", ""),
], dict(raft=(-11.25, 0, -1.2), log=(11.75, 0, .3)), dict(bed=bed, sea=sea, boats=boats))
land_h = space["land_h"]

def grass(n, seed=9):
    import random
    r = random.Random(seed); out = []
    while len(out) < n:
        x, z = r.uniform(-20.3, 24.8), r.uniform(-6.9, 1.9); y = land_h(x, z)
        if y < TOP - .03 or CX0 - .25 < x < CX1 + .25 and -5.3 < z < -1.4 or -18.9 < x < -13.9 and -2.6 < z < -.6 or abs(x + 1.7) < 1.5 and z < -4.4 or 9 < x < 12 and r.random() < .6: continue
        s = sand(x, z) + .3 * n3(x * 1.6, z * 1.6, 5); dens = .55 + .6 * n3(x * .55, z * .55, 12) + .35 * n3(x * 1.7, z * 1.7, 14)
        if s > .62 or r.random() > .55 + dens: continue
        out.append((x, H["h"](x, z) - .012, z, (.65 + .5 * max(0, dens)) * r.uniform(.75, 1.25) * (1 - .8 * max(0, s)), 1 if r.random() < .16 else 0))
    return out
GRASS = 7600
LIGHTS = [((21.74, FL + 1.25, -4.1), 20, .05), ((19.9, FL + 1.55, -3.0), 9, .1), ((21.4, FL + 1.15, CF + .33), 7, .25), ((-1.13, TOP + 1.0, -4.3), 7, .25)] + [((x, y, z + .2), 5, .05) for x, y, z, _ in old.LAMPS]
INFO = dict(lamp=space["LAMP"], stations=space["STATIONS"])
def zone(c): x, y, z = c; return "room" if CX0 + .1 < x < CX1 - .1 and CB + .1 < z < CF - .1 and FL - .1 < y < FL + 3.9 else "out"
EYES = [(x, y, z) for x in (-18, -13, -8, -3, 2, 7, 12, 17, 22) for y, z in ((6.5, 9), (8.5, 11), (11, 15), (9, 18))] + [(x, y, z) for x in (19.4, 20.7, 22) for y, z in ((4.8, 2.4), (5.6, 4.0), (6.9, 5.6))]
SIZES = dict(out=3072, room=2048, now=3072, always=4096)
SEA = dict(x0=-29., z0=-13.5, w=59., h=21., y=-.1, low=-2.0)
CUT_OUT = True                                               # dome and all: seen from outside
ROOMS = [(CX0, CX1, CB, CF)]
MOVING = ("past_votive", "past_bell", "past_note", "past_letter")
def floor_at(c): return FL if CX0 < c[0] < CX1 and CB < c[2] < CF else max(land_h(c[0], c[2]), BED)
def held(c): return False
STRIP = 3.4; FLOOR_Y = .3; GLOW = [(21.74, FL + 1.3, -4.3), (19.9, FL + 1.5, -3.2)]
def wall_stones(g):
    st = R.getstate(); R.seed(5); D = dict(row=(.25, .32), length=(.38, .68), depth=.16, n=3); q = kit_group()
    old.dry_wall(q, True, CX0, CX1, CF - .02, FL, FL + 2.2, "warmstone", **D); q.parts = [p for p in q.parts if not any(a < p[0].mean(0)[0] < b and c < p[0].mean(0)[1] - FL < d for a, b, c, d in ((19.15, 20.1, 0, 1.6), (21.05, 21.75, .8, 1.5)))]
    for x in (CX0 + .1, CX1 - .1): old.dry_wall(q, False, CB, CF, x - .08, FL, FL + 2.2, "warmstone", **D)
    old.dry_wall(q, True, CX0, CX1, CB + .18, FL, FL + 2.2, "warmstone", **D); g.parts += q.parts; R.setstate(st)
def kit_group(): g = kit.Group.__new__(kit.Group); g.name, g.o, g.parts = "", (0, 0, 0), []; return g
