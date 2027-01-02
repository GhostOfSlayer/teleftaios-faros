"""The last night before its light: the boatyard, the rails and the high rock. Everything stands where blender/build_rock.py puts it (see game/scripts/land4.gd).
Its own: a boatyard with fresh shavings and a fire under the tar, and a great tree that grows out of a boat."""
import mats, kit, old
mats.FLOORS[:] = [.35]; old.CUT = None
from old import *
import cove
TOP, BED, CLIFF, RAIL_Z, BOAT_X = .35, -1.7, 2.5, .75, 8.2
H = {}; N_, L_ = 9, 1.1
def edge(x, z): return smooth(4.0, 5.2, z) + smooth(-7.6, -9.4, z) + smooth(-7.2, -8.8, x) + smooth(22.5, 24.5, x)
def sand(x, z): return max(.45 * smooth(.3, 1.0, z) if x < 8 else 0, 1 - smooth(.20, .55, abs(z + .4 - .3 * math.sin(x))) if x < 7 else 0, .45 * smooth(4.2, 4.9, abs(x)) * (1 if abs(x) < 8 else 0), .8 * smooth(1.3, .5, math.hypot(x - 1.5, z + .4)), .7 * smooth(1.5, .7, math.hypot((x - 1.9) / 1.4, z + 3.7)))
ground_mask = cove.path_mask(sand)
def bed(land_h, always, **k):
    H["h"] = cove.ground(k, -9., 25., -10., 5.4, land_h, edge, .155, sand)
    row = lambda *a, **k: cove.fallen(always, land_h, *a, **k)
    row(40, -6.9, 4.7, 2.0, 2.6, .5, 1.05, .34); row(34, -6.9, 4.4, 2.7, 3.3, .6, 1.3, .0)
    row(12, -3.5, 2.6, -6.9, -6.0, .5, 1.1, .34, True); row(9, 12.3, 14.0, -.30, -.12, .28, .5, .15)
def sea(always, land_h, sea_bed, **k):
    def weed(x, y, z):
        if -2.8 < z < -.6 and x < 12 and R.random() < .8: return
        cove.weed(always, x, y, z)
    sea_bed(150, weed); sea_bed(46, lambda x, y, z: blob(always, (x, y, z), R.uniform(.08, .26), pick("rock", "rock2"), .6, .2)); sea_bed(16, lambda *p: cove.star(always, *p)); sea_bed(16, lambda *p: cove.shell(always, *p)); sea_bed(14, lambda *p: cove.urchin(always, *p))
    for x, z, r in ((7.0, -2.2, .7), (9.6, 2.3, .7), (10.4, -3.6, .6), (16.4, 2.5, .7), (12.9, 2.9, .5)): cove.pool(always, x, H["h"](x, z) + .035, z, r)
def small_boats(**k):
    """Lenio's boat: with geraniums, then left alone, then a wreck. Its origin is its keel."""
    sec = k["sec"]
    def hull(name, cols, broken):
        g = Group(name, (BOAT_X, 0, RAIL_Z)); cove.caique(g, (0, .0, 0), L_ * 1.03, .475, .56, broken, cols, 14, ("paint", (.72, .68, .60)))
        return g
    def soil(g, c):
        for i in range(N_): pass
        us = [-.93 + 1.86 * i / 18 for i in range(19)]; grid(g, 18, 6, lambda u, v: (mix(-.93, .93, u) * L_, .36 + .035 * n3(u * 9, v * 5, 3), mix(1, -1, v) * (sec(mix(-.93, .93, u), .72)[0] - .02)), ("soil", c))
    w, b, o = ("paint", (.78, .74, .66)), ("paint", (.17, .33, .70)), ("wood", (.42, .29, .18))
    pb = hull("past_boat", [o, o, w, w, b], False); soil(pb, (.12, .08, .052))
    for t in (-.8, -.62, -.42, .42, .62, .8):
        for s in (-.12, .12):
            x, z = t * L_ + R.uniform(-.04, .04), s * (1 if abs(t) < .7 else .4); c = "pink" if t < 0 else "scarf"
            for q in range(5): a = R.uniform(0, TAU); leaves(pb, (x + .07 * math.cos(a), .45 + .1 * R.random(), z + .07 * math.sin(a)), .07, "leaf" if q % 3 else "leaf2", 15, .042)
            for q in range(5): a = R.uniform(0, TAU); leaves(pb, (x + .10 * math.cos(a), .60 + R.uniform(-.03, .06), z + .09 * math.sin(a) + .02), .042, c, 15, .030, "petal")
    def iron(g, c):
        for x in (-.55, .55): rbox(g, (x, -.07, 0), (.11, .09, .82), c, None, .008)
        for z in (-.3, .3): rbox(g, (0, -.07, z), (1.25, .06, .07), c, None, .008); [lathe(g, (x, -.14, z - .03), crisp([(.001, 0), (.12, 0), (.135, .012), (.12, .02), (.12, .06), (.001, .06)], .004), c, 20, rotm(math.pi / 2)) for x in (-.55, .55)]
    iron(pb, "iron"); hl = Group("past_hole", (BOAT_X, 0, RAIL_Z)); [block(hl, (.12 + .16 * q, .2 + .05 * (q % 2), .435), (.13, .09, .05), ("plain", (.012, .01, .01)), (.35, 0, .3 * q), .01) for q in range(3)]
    tr = Group("past_tar", (BOAT_X, 0, RAIL_Z))
    for s in (-1, 1): grid(tr, 20, 3, lambda u, v: (mix(-.80, .80, u) * L_, *(lambda h: (sec(mix(-.8, .8, u), h)[1] * 1.0, s * (sec(mix(-.8, .8, u), h)[0] + .035)))(mix(.02, .44 + .07 * n3(u * 9, s), v))), ("tar", (.018, .016, .016)), flip=s < 0)
    gy, rt = ("oldwood", (.42, .41, .40)), ("oldwood", (.32, .29, .26)); nb = hull("now_boat", [("tar", (.022, .02, .02)), ("tar", (.022, .02, .02)), gy, gy, gy], False); soil(nb, (.15, .13, .11)); iron(nb, "rust")
    wind(.36, .3, .5)
    for _ in range(22): x, z = R.uniform(-.8, .8), R.uniform(-.15, .15); tube(nb, [(x, .34, z), (x + R.uniform(-.1, .1), .5, z + R.uniform(-.06, .06)), (x + R.uniform(-.2, .2), R.uniform(.5, .68), z + R.uniform(-.1, .1))], [.010, .008, .003], ("leaf", (.26, .22, .14)), 4, True)
    still(); nw = hull("now_wreck", [rt] * 5, True); rod(nw, (.95, .3, 0), (1.25, 2.05, .1), .05, C["rot"], 5, r1=.035); rod(nw, (-.5, .2, .1), (-.75, 1.85, .2), .04, C["rot"], 4, r1=.02)
def crown(tr, **k):
    """The tree: limbs one can climb, and a wide crown of leaves the light shines through."""
    L = []; 
    for c, n, r in (((-.5, 2.85, -.1), 20, .52), ((.7, 3.0, -.2), 20, .55), ((2.2, 3.25, -.45), 18, .52), ((-.75, 2.3, .0), 12, .40), ((1.5, 3.1, -.5), 15, .48), ((.1, 3.3, -.4), 12, .45)):
        wind(1.0, 2.2, .5)
        for _ in range(n): d = Vector((R.gauss(0, 1), R.gauss(0, .7), R.gauss(0, 1))).normalized() * r * R.uniform(.3, 1.05); leaves(tr, tuple(a + b for a, b in zip(c, d)), .24, ("leaf", (.155, .215, .07)) if R.random() < .6 else ("leaf", (.24, .29, .10)), 34, .105, "leaf", .2)
        for _ in range(5): a = R.uniform(0, TAU); p = (c[0] + .3 * math.cos(a), c[1] + R.uniform(-.1, .2), c[2] + .3 * math.sin(a)); tube(tr, [(c[0], c[1] - .3, c[2]), tuple(mix(u, v, .5) + .04 for u, v in zip(c, p)), p], [.02, .014, .005], ("bark", (1, 1, 1)), 5, True)
        for _ in range(4): leaves(tr, (c[0] + R.uniform(-.4, .4), c[1] - .15, c[2] + .35), .06, "pink2", 10, .05, "petal")
        still()
def shavings(past, **k):
    for _ in range(120): a = R.uniform(0, TAU); r = .9 * math.sqrt(R.random()); x, z = 1.85 + 1.5 * r * math.cos(a), -3.75 + .7 * r * math.sin(a); t = R.uniform(0, 6); q = .05 * R.uniform(.6, 1.4); past.add([(x + q * math.cos(t + i * 1.1) * (1 + .2 * i), TOP + .03 + .012 * i + e, z + q * math.sin(t + i * 1.1)) for i in range(4) for e in (0, .03)], [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6), (2, 3, 1, 0), (4, 5, 3, 2), (6, 7, 5, 4)], ("plain", (.66, .50, .32)), True)

space = run("build_rock", [
    ("S = .40; X0", "def rocks(", "bed(**globals())\n"),
    ("def weed(x, y, z):", "for s in (-.3, .3):                                          # the rails", "sea(**globals())\n"),
    ("def hull(g, cols, gaps", "pick_leaf = lambda", "small_boats(**globals())\n"),
    ("for c, n, r in (((-.5, 2.85", "for a in range(6): rod(tr", "crown(**globals())\n"),
    ("for _ in range(620):", "bake(", "shavings(**globals())\n"),
], dict(past_boat=(BOAT_X, 0, RAIL_Z), past_hole=(BOAT_X, 0, RAIL_Z), past_tar=(BOAT_X, 0, RAIL_Z), now_boat=(BOAT_X, 0, RAIL_Z), now_wreck=(BOAT_X, 0, RAIL_Z), now_tree=(BOAT_X, 0, RAIL_Z), now_stump=(BOAT_X, 0, RAIL_Z), past_twig=(BOAT_X + .001, 0, RAIL_Z), crank=(17.4, CLIFF + .5, -1.2)),
    dict(bed=bed, sea=sea, small_boats=small_boats, crown=crown, shavings=shavings))
land_h = space["land_h"]
def grass(n, seed=9):
    import random
    r = random.Random(seed); out = []
    while len(out) < n:
        x, z = r.uniform(-5.8, 19.8), r.uniform(-6.9, 1.6); y = land_h(x, z)
        if y < TOP - .03 or TOP + .03 < y < CLIFF - .03 or abs(x + 1.7) < 1.6 and z < -4.3 or math.hypot(x - 1.35, z + .2) < .55 or x > 8 and y < 1 and r.random() < .5: continue
        s = (sand(x, z) if y < 1 else 0) + .3 * n3(x * 1.6, z * 1.6, 5); dens = .55 + .6 * n3(x * .55, z * .55, 12) + .35 * n3(x * 1.7, z * 1.7, 14)
        if s > .62 or r.random() > .55 + dens: continue
        out.append((x, H["h"](x, z) - .012, z, (.65 + .5 * max(0, dens)) * r.uniform(.75, 1.25) * (1 - .8 * max(0, s)), 1 if r.random() < .16 else 0))
    return out
GRASS = 6500
LIGHTS = [((-2.1, TOP + 1.25, -5.3), 14, .15), ((1.35, TOP + .14, -.05), 9, .06), ((-.51, TOP + 1.0, -4.3), 5, .2)] + [((x, y, z + .2), 5, .05) for x, y, z, _ in old.LAMPS]
INFO = dict(lamp=space["LAMP"], stations=space["STATIONS"])
def zone(c): return "out"
EYES = [(x, y, z) for x in (-5, -1, 3, 7, 11, 15, 19) for y, z in ((6.5, 9), (8.5, 11), (11, 15), (9, 18))] + [(8, 20, 34), (16.6, 6, 7), (16.6, 7, 10)]
SIZES = dict(out=3072, now=2048, always=4096)
SEA = dict(x0=-11., z0=-13.5, w=38., h=21., y=-.1, low=-2.0)
ROOMS = []; MOVING = ("past_slate",); STRIP = 3.0; FLOOR_Y = .3; GLOW = []
def floor_at(c): return max(land_h(c[0], c[2]), BED)
def held(c): return False
def wall_stones(g): pass
