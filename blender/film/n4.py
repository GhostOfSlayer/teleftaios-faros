"""The harbour of the last night, left of the first night's island. Everything stands where blender/build_harbour.py puts it.
Its own: nets and floats on the quay, lanterns doubled in the wet stones, eleven boats with whoever left in them."""
import mats, kit, old
mats.FLOORS[:] = [.35]; old.CUT = None
from old import *
import cove
T, QX0, QX1 = .4, -24.0, -14.6
def land_h(x, z): return T - .03 + smooth(-5.6, -8.4, z) * (1.3 + .7 * math.sin(x * .8))
def edge(x, z): return smooth(-4.75, -4.2, z) + smooth(-9.9, -11.6, z) + smooth(-24.1, -25.4, x) + smooth(-14.5, -13.0, x)
def sand(x, z): return max(.9 * smooth(-5.7, -5.2, z), *(.9 * smooth(1.9, 1.4, math.hypot((x - c), (z + 5.9))) for c in (-22.9, -20.0, -17.0)))
ground_mask = cove.path_mask(sand); H = {}
def bed(k): H["h"] = cove.ground(k, -27., -11.5, -12.5, -3.9, land_h, edge, .155, sand)
def nets(past, now):
    """What lies on a quay: a heap of net with its floats, coiled rope, baskets of fish, oars against the wall."""
    for x, z in ((-20.6, -3.75), (-15.5, -4.2)):
        for _ in range(26):
            a, b = R.uniform(0, TAU), R.uniform(0, TAU); P = [(x + .42 * math.cos(a + t * (b - a)) * (1 - .35 * math.sin(t * 3)), T + .03 + .17 * math.sin(math.pi * t) * R.uniform(.6, 1.2), z + .26 * math.sin(a + t * (b - a) * 1.6)) for t in (i / 7 for i in range(8))]; tube(past, P, [.008] * 8, ("rope", (.16, .30, .30) if _ % 3 else (.34, .27, .17)), 4, True)
        for k in range(7): a = k * 1.1; kit.ball(past, (x + .40 * math.cos(a), T + .07 + .05 * (k % 2), z + .25 * math.sin(a)), .050, ("paint", (.62, .22, .10) if k % 2 else (.72, .60, .34)), .8, sub=2, thin=True)
    for x, z in ((-21.95, -3.85), (-19.55, -3.9), (-16.2, -3.75)):
        for k in range(4): tube(past, [(x + (.19 - .03 * k) * math.cos(a), T + .025 + .032 * k, z + (.19 - .03 * k) * math.sin(a)) for a in (i * TAU / 20 for i in range(21))], [.018] * 21, "rope", 6, True)
    for x, z in ((-18.95, -4.15), (-18.5, -3.85)):
        lathe(past, (x, T, z), crisp([(.001, .0), (.15, 0), (.20, .17), (.215, .18), (.205, .20), (.18, .19), (.15, .06), (.001, .06)], .006), ("rope", (.62, .48, .28)), 22)
        for _ in range(16): a = R.uniform(0, TAU); r = .14 * math.sqrt(R.random()); tube(past, [(x + r * math.cos(a) - .05, T + .15, z + r * math.sin(a)), (x + r * math.cos(a), T + .19, z + r * math.sin(a)), (x + r * math.cos(a) + .07, T + .16, z + r * math.sin(a) + .03)], [.006, .022, .004], ("metal", (.55, .60, .64)), 6, True)
    for x in (-21.35, -21.22): rod_(past, (x, T, -5.15), (x - .12, T + 1.9, -5.42), .018, ("wood_out", (.48, .37, .25))); rbox(past, (x - .115, T + 1.72, -5.38), (.10, .42, .02), ("paint", (.17, .33, .70)), None, .006)
    for x in (-20.9, -16.6): boards(now, (x, T + .02, -4.1), (.9, .03, .30), ("oldwood", (.3, .27, .24)), (.05, .4, .06))
SAIL = ("plain", (.74, .67, .54))
space = run("build_harbour", [
    ("g.poly(t, C[\"cloth\"]); g.poly(t[::-1], C[\"cloth\"])", "", "grid(g, 5, 8, lambda u, v: (mix(.12, mix(-.78, .12, v), u), mix(.5, 1.48, v) + .05 * u * (1 - v), .02 + .13 * math.sin(math.pi * u) * (1 - v) + .14 * u * (1 - v)), SAIL, flip=True); grid(g, 5, 8, lambda u, v: (mix(.12, mix(-.78, .12, v), u), mix(.5, 1.48, v) + .05 * u * (1 - v), .010 + .13 * math.sin(math.pi * u) * (1 - v) + .14 * u * (1 - v)), SAIL)"),
    ("def h_at(x, z)", "for _ in range(80):", "bed(globals())\n"),
    ("for _ in range(420):", "still()\ntree(past", "nets(past, now)\n"),
], dict(past_boat_a=(0, 0, 0), past_boat_b=(0, 0, .001), past_boat_c=(0, 0, .002)), dict(bed=bed, nets=nets, SAIL=SAIL))
TURNED = ("past_boat_a", "past_boat_b", "past_boat_c")       # they sail towards -x, away from the lamp: lit as they lie in the game
for n in TURNED: groups[n].parts = [(np.asarray(p[0]) * (-1, 1, -1), *p[1:]) for p in groups[n].parts]
def grass(n, seed=9):
    import random
    r = random.Random(seed); out = []
    while len(out) < n:
        x, z = r.uniform(-25, -13.5), r.uniform(-10.6, -4.95)
        if edge(x, z) > .12 or any(abs(x - c) < 1.5 and -7.4 < z < -5.4 for c in (-22.9, -20.0, -17.0)): continue
        s = sand(x, z) + .3 * n3(x * 1.6, z * 1.6, 5); dens = .55 + .6 * n3(x * .55, z * .55, 12)
        if s > .5 or r.random() > .5 + dens: continue
        out.append((x, H["h"](x, z) - .012, z, (.7 + .5 * max(0, dens)) * r.uniform(.75, 1.25), 1 if r.random() < .16 else 0))
    return out
GRASS = 1500
KEY = (.80, .46, .38)                                        # here the lamp stands on the other side
LIGHTS = [((x + .52, T + 1.0, -5.0), 7, .2) for x in (-22.9, -20.0, -17.0)] + [((x, T + 2.25, -4.1), 11, .05) for x in (-22.3, -17.9)]
INFO = dict(stations={})
def zone(c): return "out"
EYES = [(x, y, z) for x in (-30, -26, -22, -18, -14, -10) for y, z in ((6.5, 9), (8.5, 11), (11, 15), (9, 18))]
SIZES = dict(out=3072, now=2048, always=2048)
SEA = dict(x0=-38., z0=-13.5, w=58., h=25.5); SHORE_WITH = ("n1", (-15., -12.5, 35., 24.5))
ROOMS = []; MOVING = (); STRIP = 3.0; FLOOR_Y = .3; GLOW = []
def floor_at(c): return T
def held(c): return False
def wall_stones(g): pass
