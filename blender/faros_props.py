"""Trees, roofs, windows, furniture and rubble used by the villages, the cove and the harbour."""
import os
from faros_lib import *
from faros_lib import R, C, TAU

FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../game/fonts/GFSDidot-Regular.ttf")
C.update(ochre=(.72, .52, .27), ochre2=(.62, .43, .21), soil=(.13, .075, .045), rust=(.23, .095, .045), rust2=(.17, .075, .04), board=(.03, .06, .05),
         chalk=(.72, .74, .70), lemon=(.90, .68, .06), bark=(.26, .22, .17), bark2=(.20, .165, .125), plane=(.085, .20, .045), plane2=(.12, .25, .05))

def tree(g, x, y, z, s=1.0, alive=True, leaves=("leaf", "leaf2"), fruit=None, trunk="wood"):
    tc = C[trunk] if alive else C["rot"]
    rod(g, (x, y, z), (x + .1 * s, y + 1.3 * s, z), .17 * s, tc, 7, r1=.11 * s); top = (x + .1 * s, y + 1.25 * s, z)
    for b in ((-.85, .8, .1), (.8, .7, -.15), (.25, 1.15, .2), (-.35, 1.05, -.25)):
        e = tuple(t + q * s for t, q in zip(top, b)); rod(g, top, e, .075 * s, tc, 5, r1=.03 * s)
        for _ in range(3):
            wind(y + .7 * s, 2.0 * s, .5)
            if alive: blob(g, tuple(q + R.uniform(-.28, .28) * s for q in e), R.uniform(.36, .56) * s, pick(*leaves), .8, .14, 2, vary=.16)
            else: rod(g, e, tuple(q + R.uniform(-.4, .5) * s for q in e), .022 * s, C["rot"], 3, r1=.006)
            still()
        if fruit and alive:
            wind(y + .7 * s, 2.0 * s, .5)
            for _ in range(5): blob(g, tuple(q + R.uniform(-.5, .5) * s for q in e[:2]) + (e[2] + R.uniform(.25, .55) * s,), .07 * s, C[fruit], 1, .08)
            still()

def wall(g, x0, x1, z, y0, h, col, holes=(), th=.2):     # front face at z, holes = (x0, x1, y0, y1)
    xs = x0
    for a, b, lo, hi in sorted(holes):
        bx(g, xs, a, y0, y0 + h, z - th, z, col)
        if lo > 0: bx(g, a, b, y0, y0 + lo, z - th, z, col)
        bx(g, a, b, y0 + hi, y0 + h, z - th, z, col); xs = b
    bx(g, xs, x1, y0, y0 + h, z - th, z, col)

def window(g, a, b, y0, y1, z, shutters=True, frame="blue"):
    bx(g, a, b, y0, y1, z - .12, z - .08, C["glass"], 1.0); m, h = (a + b) / 2, (y0 + y1) / 2
    bx(g, m - .025, m + .025, y0, y1, z - .08, z - .03, C[frame]); bx(g, a, b, h - .025, h + .025, z - .08, z - .03, C[frame]); bx(g, a - .08, b + .08, y0 - .09, y0, z - .05, z + .12, C["warmstone"])
    if shutters:
        w = (b - a) / 2 - .03
        for s0, s1 in ((a - w - .03, a - .03), (b + .03, b + w + .03)):
            bx(g, s0, s1, y0 - .04, y1 + .04, z, z + .05, C[frame])
            for k in range(5): d = (y1 - y0) / 5; bx(g, s0 + .05, s1 - .05, y0 + .03 + k * d, y0 + .1 + k * d, z + .05, z + .07, C["blue2"])

def tiles(g, x0, x1, ys, ye, zs, ze, flip, n=8, w=.36):
    m = round((x1 - x0) / w)
    for r in range(n):
        t0, t1 = r / n, (r + 1.18) / n
        for c in range(m):
            xa = x0 + c * (x1 - x0) / m; xb = xa + (x1 - x0) / m - .018; xm = (xa + xb) / 2
            P = lambda x, t, u: (x, ys + (ye - ys) * t + u, zs + (ze - zs) * t); col = tint(pick("tile", "tile", "tile2"), .12)
            for q in ([P(xa, t0, .02), P(xm, t0, .085), P(xm, t1, .05), P(xa, t1, -.01)], [P(xm, t0, .085), P(xb, t0, .02), P(xb, t1, -.01), P(xm, t1, .05)]): g.poly(q[::-1] if flip else q, col)

@piece
def text(g, s, x, y, z, size, col, emit=0.0):            # real letters, from the game's own font
    cu = bpy.data.curves.new("t", "FONT"); cu.body = s; cu.font = bpy.data.fonts.load(FONT, check_existing=True); cu.size = size; cu.align_x = "CENTER"; cu.resolution_u = 2
    ob = bpy.data.objects.new("t", cu); me = ob.to_mesh(); me.calc_loop_triangles()
    for t in me.loop_triangles:
        p = [me.vertices[i].co for i in t.vertices]
        if (p[1] - p[0]).cross(p[2] - p[0]).z < 0: p = p[::-1]
        g.tri(*[(x + q.x, y + q.y, z) for q in p], col, emit)
    ob.to_mesh_clear(); bpy.data.objects.remove(ob)

def winch(always, p, h=1.15):
    x, y, z = p
    for s in (-.17, .17): rod(always, (x + s, y, z), (x + s, y + h, z), .045, C["wood2"], 5)
    rod(always, (x - .22, y + h, z), (x + .22, y + h, z), .035, C["wood"], 5)

def chair(g, x, y, z, ry, col, broken=False):
    P = lambda p: tuple(a + b for a, b in zip(rot(p, 1.4 if broken else 0, ry, 0), (x, y + (.2 if broken else 0), z)))
    for sx in (-.17, .17):
        for sz in (-.17, .17): rod(g, P((sx, 0, sz)), P((sx, .42 if sz > 0 else .92, sz)), .025, col, 4)
    q = [P(v) for v in ((-.2, .43, .2), (.2, .43, .2), (.2, .43, -.2), (-.2, .43, -.2))]; g.poly(q, C["rope"] if not broken else C["rot"]); g.poly(q[::-1], C["wood"])
    for h in (.62, .82): rod(g, P((-.17, h, -.17)), P((.17, h, -.17)), .022, col, 4)

def table(g, x, y, z, r=.42, top="white"):
    cone(g, (x, y, z), .2, .16, .04, C["iron"], 8); rod(g, (x, y, z), (x, y + .7, z), .03, C["iron"], 5); cone(g, (x, y + .7, z), r, r, .04, C[top], 14)
def cup(g, x, y, z): cone(g, (x, y, z), .075, .075, .01, C["white"], 9); cone(g, (x, y + .01, z), .03, .045, .06, C["white"], 9); cone(g, (x, y + .06, z), .038, .038, .008, C["dark"], 8)
def pot(g, x, y, z, s=1.0, flower="pink"):
    cone(g, (x, y, z), .12 * s, .18 * s, .27 * s, C["tile"], 8); wind(y + .25 * s, .5 * s, .25); blob(g, (x, y + .42 * s, z), .2 * s, C["leaf2"], .9)
    for _ in range(7): blob(g, (x + R.uniform(-.17, .17) * s, y + (.45 + R.uniform(-.08, .16)) * s, z + R.uniform(-.05, .19) * s), .05 * s, C[flower], 1, .2)
    still()
def rubble(g, x0, x1, y, z0, z1, n, big=.24, top=0.0):
    for _ in range(n): blob(g, (R.uniform(x0, x1), y + R.uniform(0, top), R.uniform(z0, z1)), R.uniform(.08, big), pick("stone", "stone2", "stone2"), .65, .25)
def jag(seed, lo, hi, y=0): return lambda a: y + lo + (hi - lo) * (.5 + .8 * noise.noise(Vector((a * 1.3, seed, 0)))) + .12 * noise.noise(Vector((a * 5, seed, 3)))
def weeds(now, x, y, z, n=9):
    wind(y, .45, .8)
    for _ in range(n): a = R.uniform(0, TAU); rod(now, (x, y, z), (x + .16 * math.cos(a), y + R.uniform(.2, .45), z + .16 * math.sin(a)), .012, C["moss"], 3, r1=.003)
    still()
STONES = ("stone", "stone", "stone2")
