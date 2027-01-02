"""Draws the older layouts (blender/build_*.py) with the film's shapes and materials, so that nothing one walks on or touches moves.

run("build_village", cuts) executes such a script with this module in place of faros_lib and faros_props.
A box of stone becomes a cut stone, a ball of leaves becomes leaves, a wall gets plaster that is not quite flat.
"""
import math, os, re, sys, types
import numpy as np
from mathutils import Vector, noise
import kit, mats
from kit import R, TAU, groups, piece, n3, mix, smooth, rotm, randrot, leaves, lathe, crisp, tube, boulder, stone, rbox, barrel, grid, slab, voronoi_slabs, beam, PAL

HERE = os.path.dirname(os.path.abspath(__file__))
PAL.update(
    ochre=("plaster", (1.02, .74, .42)), ochre2=("plaster", (.92, .66, .38)), soil=("soil", (.11, .075, .05)), rust=("iron", (.20, .095, .05)), rust2=("iron", (.15, .075, .045)), board=("plain", (.035, .055, .048)),
    chalk=("plain", (.80, .82, .78)), bark=("bark", (1, 1, 1)), bark2=("bark", (.85, .85, .85)), plane=("leaf", (.16, .23, .06)), plane2=("leaf", (.24, .30, .08)), pink2=("leaf", (.50, .04, .22)), moss=("leaf", (.13, .15, .06)),
    grass=("leaf", (.17, .21, .06)), grass2=("leaf", (.24, .28, .09)), dry=("leaf", (.25, .22, .14)), dry2=("leaf", (.20, .18, .12)), dirt=("plain", (.26, .215, .155)), dirtnow=("plain", (.15, .135, .115)),
    pave=("slab", (1, .98, .94)), pave2=("slab", (.92, .88, .82)), sand=("plain", (.44, .36, .25)), sand2=("plain", (.34, .29, .21)), weed=("leaf", (.055, .11, .05)), weed2=("leaf", (.13, .17, .05)),
    star=("plain", (.55, .13, .05)), shell=("plain", (.70, .60, .52)), dome=("dome", (.10, .22, .52)), tar=("tar", (.018, .016, .016)))
PAINTS = dict(blue=(.13, .29, .78), blue2=(.16, .34, .84), tile=(.44, .15, .085), tile2=(.36, .12, .075), leaf2=(.13, .26, .13), leaf=(.12, .24, .12), clothr=(.46, .10, .08), wood=(.30, .21, .14), white=(.78, .74, .66), ochre=(.70, .47, .20), ochre2=(.58, .38, .17))
STONY = ("stone", "slab", "slab_now", "rock")
CUT = None                                                   # height at which front walls are taken away
LAMPS = []                                                   # every lantern drawn: where
BAKED = {}                                                   # what the script told its own bake()


class Col(tuple):
    """An old colour that remembers what it is made of."""
    def __new__(c, name=None, m=None, t=None):
        if name: m, t = PAL[name]
        s = tuple.__new__(c, t); s.m, s.t, s.name = m, tuple(t), name; return s
    def k(s, k): c = Col(None, s.m, tuple(x * k for x in s.t)); c.name = s.name; return c
class Names(dict):
    def __missing__(s, n): s[n] = c = Col(n); return c
    def __contains__(s, n): return n in PAL
    def update(s, **k): [s.__getitem__(n) for n in k]
C = Names()
def pick(*names): return C[R.choice(names)]
def tint(col, a=.12):
    k = 1 + R.uniform(-a, a); return col.k(k) if isinstance(col, Col) else tuple(x * k for x in col)
def mt(c): return (c.m, c.t) if isinstance(c, Col) else c if isinstance(c[0], str) else ("plain", tuple(c))
def nm(c): return getattr(c, "name", None)
def paint(c): n = nm(c); return ("paint", PAINTS[n]) if n in PAINTS else mt(c)

def rot(p, rx=0, ry=0, rz=0): return tuple(rotm(rx, ry, rz) @ np.array(p, float))
def still(): kit._state["wind"] = None
def wind(root, high, much=1.0, sprout=False): kit._state["wind"] = (root, high, much * .8)

class Group(kit.Group):
    def add(self, v, f, c, thin=None, weight=1.0):           # what shines keeps its light in its corners, or it would leak on the atlas
        m = c[0] if isinstance(c, tuple) and isinstance(c[0], str) else PAL[c][0]; super().add(v, f, c, True if m in ("glow", "pane") else thin, weight)
    def poly(self, pts, col, emit=0.0):
        pts = [tuple(p) for p in pts]; self.add(pts, [tuple(range(len(pts)))], mt(col) if emit < .5 else glow(col), None)
    def tri(self, a, b, c, col, emit=0.0): self.poly((a, b, c), col, emit)
def glow(c): t = mt(c)[1]; m = max(t); return ("glow", tuple(x / m for x in t))
kit.Group = Group
real = {}                                                    # groups that are baked far away from the rest: name -> where they belong
GROUND = ("now_ground", "past_ground")

def small(s): return max(s) < .13
def block(g, c, s, color, ang=None, e=.014, warp=0., cell=.55, taper=1., thin=None):
    """A box of any size: rounded edges, and enough corners on its sides to be a little uneven and to be seen in part."""
    s = np.array(s, float); e = min(e, .42 * s.min()); T = []
    for a in s: k = max(1, math.ceil((a - 2 * e) / cell)); T.append([-a / 2] + [-a / 2 + e + (a - 2 * e) * i / k for i in range(k + 1)] + [a / 2])
    idx, V, Q = {}, [], []; half = s / 2; o = R.uniform(0, 99)
    def at(p):
        k = tuple(np.round(p, 5))
        if k not in idx: idx[k] = len(V); V.append(p)
        return idx[k]
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3
        for sg in (-1, 1):
            g_ = []
            for b in T[v]:
                row = []
                for a in T[u]: p = [0, 0, 0]; p[ax] = sg * half[ax]; p[u] = a; p[v] = b; row.append(at(p))
                g_.append(row)
            for j in range(len(T[v]) - 1):
                for i in range(len(T[u]) - 1): q = (g_[j][i], g_[j][i + 1], g_[j + 1][i + 1], g_[j + 1][i]); Q.append(q if sg > 0 else q[::-1])
    p = np.array(V, float); inner = half - e; k = np.clip(np.abs(p) - inner, 0, None) * np.sign(p); L = np.linalg.norm(k, axis=1, keepdims=True); p = (p - k) + np.where(L > 1e-9, k / np.maximum(L, 1e-9) * e, 0)
    if warp: p = p + np.array([[warp * n3(*(x * 1.3 + o)), warp * n3(*(x * 1.3 + o + 7)), warp * n3(*(x * 1.3 + o + 13))] for x in p])
    if taper != 1: f = mix(1., taper, p[:, 1] / s[1] + .5); p[:, 0] *= f; p[:, 2] *= f
    if ang is not None and any(ang): p = p @ rotm(*ang).T
    g.add(p + np.array(c), Q, color, thin)

def paved(g, c, s, now, k=.58):
    """A floor: flat stones on a bed, and a kerb of cut ones."""
    x0, x1, z0, z1, y = c[0] - s[0] / 2, c[0] + s[0] / 2, c[2] - s[2] / 2, c[2] + s[2] / 2, c[1] + s[1] / 2
    grid(g, max(2, int(s[0] / .3)), max(2, int(s[2] / .3)), lambda u, v: (mix(x0 + .03, x1 - .03, u), y - .016, mix(z1 - .03, z0 + .03, v)), ("joint_now" if now else "joint", (1, 1, 1)))
    grid(g, max(2, int(s[0] / .4)), 1, lambda u, v: (mix(x0, x1, u), mix(y - s[1], y - .018, v), z1 - .05), ("earth", (1, 1, 1)))
    for p in voronoi_slabs(x0, x1, z0, z1 - .02, k, int(x0 * 7 + 99), 2):
        m = p.mean(0); q = R.uniform(.84, 1.12); w = R.uniform(-.04, .04)
        if now and R.random() < .07: continue
        slab(g, p, y + (R.uniform(-.014, .006) if now else 0), ("slab_now" if now else "slab", (q * (1 + w), q, q * (1 - w))), .018 if not now else .026, .05, .004 if not now else .03)
    a = x0
    while a < x1 - .01: w = min(R.uniform(.5, .95), x1 - a); w = x1 - a if x1 - a - w < .25 else w; stone(g, (a + w / 2, y - .10, z1 - .07), (w * 1.0, .17, .26), ("stone", (.86, .85, .86) if now else (1.16, 1.1, 1.0)), rotm(0, R.gauss(0, .02)), 4); a += w
    if s[1] > .24: dry_wall(g, True, x0, x1, z1 - .06, y - s[1], y - .17, "stone" if now else "warmstone2", n=3)

def box(g, c, s, col, ang=(0, 0, 0), emit=0.0, taper=1.0):
    name, (m, t) = nm(col), mt(col); s = tuple(abs(x) for x in s); a = ang if any(ang) else None
    if name == "glass" and emit and abs(s[0] - s[2]) < .02 and .09 < s[0] < .3: return lantern(g, c, s[0] / .165)
    if emit > .5: return block(g, c, s, glow(col), a, .006)
    if m in STONY and not a and s[0] > 1.6 and s[2] > 1.2 and s[1] < .7: return paved(g, c, s, g.name.startswith("now"))
    if m == "slab" and g.name.startswith("now"): m = "slab_now"
    if m in ("stone", "rock") and max(s) < 1.3: return stone(g, c, [x * 1.03 for x in s], (m, t), rotm(*ang), 4 if max(s) < .55 else 5, .07)
    if m in STONY: return block(g, c, s, (m, t), a, .022, .02, .3)
    if m == "cloth" and s[1] <= .035 and max(s) < 1 and min(s[0], s[2]) > .3: return block(g, c, s, ("slab", (1.3, 1.24, 1.12) if name == "cloth" else (.95, .36, .28)), a, .004)      # tiles of cement
    thin_ = m == "paint" and min(s) < .13 and sorted(s)[1] > .32
    if m in ("paint", "plaster") and min(s) < .03 and m == "plaster" and max(s) > .5: m, t = "paint", PAINTS["white"]
    if name in ("tile", "tile2") and max(s) > 1.5 and sorted(s)[1] < .35: return ridge(g, c, s, (m, t))
    if name in ("tile", "tile2") and min(s) < .1: m, t = paint(col); thin_ = sorted(s)[1] > .32
    if thin_: return boards(g, c, s, (m, t), a)
    e, w = dict(plaster=(.03, .012), wood=(.010, .005), oldwood=(.012, .014), cloth=(.02, .008), iron=(.006, 0), metal=(.006, 0)).get(m, (.008, 0))
    if max(s) < .35: w = 0
    block(g, c, s, (m, t), a, e, w, .55 if m != "plaster" else .4, taper, True if small(s) else None)
def bx(g, x0, x1, y0, y1, z0, z1, col, emit=0.0): box(g, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), col, emit=emit)

def boards(g, c, s, color, ang):
    """A door or a shutter: upright boards."""
    k = 0 if s[0] >= s[2] else 2; n = max(2, round(s[k] / .165)); M = rotm(*(ang or (0, 0, 0)))
    with piece():
        for i in range(n):
            d = [0, 0, 0]; d[k] = (i + .5) / n * s[k] - s[k] / 2; q = list(s); q[k] = s[k] / n - .004; rbox(g, tuple(M @ np.array(d) + np.array(c)), q, (color[0], tuple(x * R.uniform(.88, 1.1) for x in color[1])), M, .007)

def ridge(g, c, s, color):
    k = 0 if s[0] >= s[2] else 2; n = max(2, round(s[k] / .33)); M = np.array([(0, 0, -1), (0, 1, 0), (1, 0, 0)]).T if k == 0 else np.eye(3)
    for i in range(n): d = np.array(c, float); d[k] += -s[k] / 2 + i * s[k] / n; d[1] += s[1] / 2 - .07; barrel(g, d, M, .105, .12, .36, (color[0], tuple(x * R.uniform(.85, 1.15) for x in color[1])), True)

def cone(g, c, r0, r1, h, col, seg=8, emit=0.0, ang=(0, 0, 0), caps=True, ph=0.0):
    m, t = mt(col) if emit < .5 else glow(col); M = rotm(*ang) if any(ang) else None; r1 = 0 if r1 < .002 else r1; e = min(.008, abs(h) * .3, max(r0, r1) * .3); n = 12 if max(r0, r1) < .08 else 18 if max(r0, r1) < .2 else 30; P = []
    if seg <= 5 and nm(col) in ("dome", "stone"): return boulder(g, c, (r0 * 2, h * 1.2, r0 * 1.6), (m, t), 2)
    if caps: P.append((.0001, 0))
    P += [(r0, 0), (r1, h)] if r1 else [(r0, 0), (.0001, h)]
    if caps and r1: P.append((.0001, h))
    if nm(col) in ("tile",) and h > .2 and r0 < r1 and not any(ang): P = [(.0001, 0), (r0, 0), (r1 * .95, h * .82), (r1 * 1.05, h * .84), (r1 * 1.05, h), (r1 * .88, h), (r1 * .84, h * .88), (.0001, h * .88)]
    P = [(max(a, 0), b) for a, b in P]; lathe(g, c, crisp(P, e) if len(P) > 2 else P, (m, t), n, M, thin=True if max(r0, r1, h) < .09 else None)

PETALS = ("pink", "pink2", "scarf", "white", "oil")
def blob(g, c, r, col, sq=1.0, jit=.18, sub=1, emit=0.0, vary=.08, sx=1.0, sz=1.0):
    name, (m, t) = nm(col), mt(col); k = 1 + R.uniform(-vary, vary); t = tuple(x * k for x in t)
    if emit > .5: return kit.ball(g, c, r, glow(col), sq, sx, sz, jit * .5, 2, thin=True)
    if name in PETALS and r < .09 and m != "glow" and jit > .1: return leaves(g, c, r * 1.25, ("leaf", (.80, .74, .66) if name == "white" else (.85, .58, .12) if name == "oil" else t), 15, max(.03, r * .72), "petal")
    if m == "leaf":
        v = r ** 2 * sq * sx * sz ** .5; return leaves(g, c, r * 1.05, (m, t), int(min(320, 14 + 1000 * v)), min(.105, .040 + r * .16), "leaf", .16)
    if m in ("stone", "rock", "terracotta") or name in ("dirtnow",):
        s = (2.1 * r * sx * 1.12, 2.1 * r * sq, 2.1 * r * sz); big = max(s)
        if m == "stone" and R.random() < .5 and big < .8: return stone(g, c, s, (m, t), randrot() if sq > .5 else rotm(0, R.uniform(0, 6)), 3 if big < .25 else 4)
        return boulder(g, c, s, (m, t), 1 if big < .16 else 2 if big < .55 else 3, rotm(R.uniform(-.25, .25), R.uniform(0, TAU), R.uniform(-.25, .25)) if sq > .3 else rotm(0, R.uniform(0, TAU)))
    kit.ball(g, c, r, (m, t), sq, sx, sz, jit * .6, 2 if r < .07 else 3 if r < .3 else 4, thin=True if r < .05 else None)

def rod(g, a, b, r, col, seg=5, emit=0.0, r1=None):
    r1 = r if r1 is None else r1; m, t = mt(col) if emit < .5 else glow(col); L = math.dist(a, b); w = max(r, r1)
    if m == "leaf": m, t = ("wood", (.20, .22, .09))
    if m == "stone" and w < .17: m = "bark"
    n = 4 if w < .007 else 6 if w < .016 else 8 if w < .03 else 11 if w < .12 else 20
    if m in ("bark", "oldwood") and w > .05 and L > .5:      # limbs bend
        k = max(3, min(9, int(L / .22))); o = R.uniform(0, 99); f = .07 * min(1.5, L) * (1 if m == "bark" else .35)
        P = [tuple(mix(a[q], b[q], i / k) + f * math.sin(math.pi * i / k) * n3(i * .55 + o, q * 3.1) * 1.6 for q in range(3)) for i in range(k + 1)]
        return tube(g, P, [mix(r, r1, i / k) * (1 + .16 * n3(i * .9 + o, 5)) for i in range(k + 1)], (m, t), n, None)
    tube(g, [a, b], [r, max(r1, .0015)], (m, t), n, True if w < .03 else None)
def rope(g, a, b, sag, col, r=.018, n=10): kit.rope(g, a, b, sag, "rope", .012, 30)
def tuft(*a, **k): pass

def dry_wall(g, horizontal, a0, a1, face, y0, y1, color, depth=.30, hole=0.0, top=None, n=4, row=(.19, .30), length=(.28, .62), slack=0.0, vary=.16):
    """Cut stones in rows; horizontal: the wall runs along x and looks to +z at z = face, otherwise along z and looks to -x."""
    y = y0; color = color if isinstance(color, tuple) else kit.col(color)
    while y < y1 - .03:
        h = min(R.uniform(*row), y1 - y); h = y1 - y if y1 - y - h < .10 else h; a = a0 - R.uniform(0, .3)
        while a < a1 - .01:
            w = R.uniform(*length); lo, hi = max(a, a0), min(a + w, a1); a += w; m = (lo + hi) / 2
            if hi - lo < .07 or top and y + h * .5 > top(m) or R.random() < hole: continue
            s = ((hi - lo) * 1.05, h * 1.10, depth * R.uniform(.92, 1.12)); d = R.uniform(-.03, .03) * (1 + 2 * slack); t = R.gauss(0, .05 * slack); k = 1 + R.uniform(-vary, vary); c = (color[0], tuple(x * k for x in color[1]))
            if horizontal: stone(g, (m, y + h / 2, face - depth / 2 + d), s, c, rotm(0, R.gauss(0, .03 + .05 * slack), t), n)
            else: stone(g, (face + depth / 2 - d, y + h / 2, m), s, c, rotm(0, math.pi / 2 + R.gauss(0, .03 + .05 * slack), t), n)
        y += h
def stone_face(g, horizontal, a0, a1, fixed, y0, y1, cols, depth=.16, hole=0.0, top=None):
    now = "now" in g.name; old = depth > .2; c = PAL[cols[0]]
    dry_wall(g, horizontal, a0, a1, fixed + (.02 if horizontal else -.02), y0, y1, c, .40 if old else .28, hole, top, 4, (.20, .30), (.30, .62), .5 if now else 0.)
    if not old and not top:                                  # a wall that holds earth: dark behind its stones
        if horizontal: grid(g, 3, 2, lambda u, v: (mix(a0 + .05, a1 - .05, u), mix(y0, y1 - .04, v), fixed - .2), ("earth", (1, 1, 1)))
        else: grid(g, 3, 2, lambda u, v: (fixed + .2, mix(y0, y1 - .04, v), mix(a0 + .05, a1 - .05, u)), ("earth", (1, 1, 1)))
    if g.name == "now_cut" and horizontal and CUT and y0 < CUT < y1: section(groups["now"], a0, a1, fixed - .02, .36, ("stone", (.5, .5, .52)))
def section(g, a, b, z, th, c=("stone", (.9, .86, .8))): grid(g, max(1, int((b - a) / .4)), 1, lambda u, v: (mix(a, b, u), CUT - .006, mix(z - .004, z - th + .004, v)), c)

def snapped(lo, hi, marks, cell=.22):
    m = [lo] + sorted(x for x in set(marks) if lo + 1e-3 < x < hi - 1e-3) + [hi]; out = [lo]
    for a, b in zip(m, m[1:]): k = max(1, round((b - a) / cell)); out += [a + (b - a) * i / k for i in range(1, k + 1)]
    return out
def wall(g, x0, x1, z, y0, h, col, holes=(), th=.2):
    c = mt(col); hol = [(a, b, lo if lo > 0 else -.1, hi) for a, b, lo, hi in holes]; us = snapped(x0, x1, [x for q in hol for x in q[:2]]); vs = snapped(0, h, [y for q in hol for y in q[2:] if y > 0])
    bulge = lambda x, y: .013 * n3(x * 1.1, y * 1.1, 2 + z) + .006 * n3(x * 3.5, y * 3.5, 5)
    for zz, flip in ((z, False), (z - th, True)):
        grid(g, us, vs, lambda x, y: (x, y0 + y, zz + (0 if flip else bulge(x, y))), c, lambda x, y: any(a < x < b and p < y < q for a, b, p, q in hol), flip=flip)
    for a, b, p, q in hol:
        p = max(p, 0)
        for x, fl in ((a, False), (b, True)): grid(g, 1, 6, lambda u, v: (x, y0 + mix(p, q, v), mix(z + .004, z - th, u)), c, flip=fl)
        grid(g, 5, 1, lambda u, v: (mix(a, b, u), y0 + q, mix(z + .004, z - th, v)), c, flip=True)
        if p > 0: grid(g, 5, 1, lambda u, v: (mix(a, b, u), y0 + p, mix(z + .004, z - th, v)), c)
    for x, fl in ((x0, True), (x1, False)): grid(g, 1, 8, lambda u, v: (x, y0 + v * h, mix(z + .004, z - th, u)), c, flip=fl)
    grid(g, max(2, int((x1 - x0) / .5)), 1, lambda u, v: (mix(x0, x1, u), y0 + h, mix(z + .004, z - th, v)), c)
    if "cut" in g.name and CUT and y0 < CUT < y0 + h:
        xs = x0
        for a, b, p, q in sorted(hol) + [(x1, x1, 0, 0)]:
            if y0 + max(p, 0) >= CUT and a < x1: continue
            section(groups["past"], xs, a, z, th); xs = b

def window(g, a, b, y0, y1, z, shutters=True, frame="blue"):
    F_ = ("paint", PAINTS.get(frame, PAINTS["blue"])); F2 = (F_[0], tuple(min(1, x * 1.12) for x in F_[1])); W = b - a; H = y1 - y0; m = (a + b) / 2
    P = lambda *q, c=F_, e=.006: rbox(g, ((q[0] + q[1]) / 2, (q[2] + q[3]) / 2, (q[4] + q[5]) / 2), (q[1] - q[0], q[3] - q[2], q[5] - q[4]), c, None, e)
    ox, oy, _ = g.o
    with piece():
        grid(g, 18, 14, lambda u, v: (mix(a, b, u), mix(y0, y1, v), z - .14), ("pane", (m + ox, (y0 + y1) / 2 + oy, max(W, H * .8))))
        for x in (a + .025, m, b - .025): P(x - .025, x + .025, y0, y1, z - .12, z - .07)
        for y in (y0 + .025, (y0 + y1) / 2 + .06, y1 - .025): P(a, b, y - .022, y + .022, z - .115, z - .072)
        P(a - .09, b + .09, y0 - .075, y0 - .005, z - .06, z + .13, c=("slab", (1.08, 1.04, .97)), e=.018)
    if shutters:
        w = W / 2 - .03
        for s0, s1 in ((a - w - .03, a - .03), (b + .03, b + w + .03)):
            with piece():
                k = max(2, round(w / .13))
                for i in range(k): d = (s1 - s0) / k; P(s0 + i * d + .002, s0 + (i + 1) * d - .002, y0 - .04, y1 + .04, z + .025, z + .055, c=(F_[0], tuple(q * R.uniform(.88, 1.1) for q in F_[1])))
                for y in (.17, .78): P(s0 + .02, s1 - .02, y0 + y * H, y0 + y * H + .065, z + .05, z + .08, c=F2)

def tiles(g, x0, x1, ys, ye, zs, ze, flip, n=8, w=.36):
    """A roof of clay barrels, from the eave (ys, zs) up to the ridge (ye, ze). The side nobody sees is only a sheet."""
    L = math.hypot(ye - ys, ze - zs); sn, cs = (ye - ys) / L, (zs - ze) / L; D = np.array((0, -sn, cs)); N = np.array((0, abs(cs), sn * (1 if cs > 0 else -1))); X = np.cross(N, D); A = np.array([X, N, D]).T
    P = lambda x, d, up: tuple(np.array((x, ye, ze)) + D * d + N * up)
    grid(g, 8, 5, lambda u, v: P(mix(x0, x1, u), v * L, .012), "tile", flip=not flip); nb = max(4, round(L / .17))
    for k in range(nb):
        d0, d1 = k * L / nb, (k + 1) * L / nb; q = [P(x, d, -.02) for x in (x0 + .03, x1 - .03) for d in (d0 + .001, d1 - .001)]; g.add([q[0], q[2], q[3], q[1]], [(0, 1, 2, 3), (3, 2, 1, 0)], ("wood", tuple(c * R.uniform(.75, 1.15) for c in (.34, .225, .14))))
    for k in range(max(2, round((x1 - x0) / .75))): x = mix(x0 + .2, x1 - .2, k / (max(2, round((x1 - x0) / .75)) - 1)); beam(g, P(x, .05, -.07), P(x, L - .03, -.07), .075, ("wood", (.26, .17, .10)), .085, .006)
    for x in (x0 - .005, x1 + .005): beam(g, P(x, 0, -.01), P(x, L, -.01), .03, ("wood", (.33, .24, .16)), .10)
    if flip: return
    m = max(2, round((x1 - x0) / .205)); pit = (x1 - x0) / m; rows = max(2, round((L - .05) / .31))
    for j in range(rows):
        d = j * (L - .33) / max(1, rows - 1)
        for i in range(m + 1):
            x = x0 + i * pit; k = R.uniform(.66, 1.3); t = ("terracotta", (k, k * R.uniform(.92, 1.06), k * R.uniform(.9, 1.08)))
            barrel(g, P(x, d, .052 + R.uniform(-.004, .006)), A @ rotm(R.gauss(0, .012), R.gauss(0, .025), R.gauss(0, .012)), .083, .098, .37, t, True)
            if i < m: barrel(g, P(x + pit / 2, d, .022), A, .095, .082, .37, t, False, 5)

FONT = os.path.join(HERE, "../../game/fonts/GFSDidot-Regular.ttf")
def text(g, s, x, y, z, size, col, emit=0.0):
    import bpy
    cu = bpy.data.curves.new("t", "FONT"); cu.body = s; cu.font = bpy.data.fonts.load(FONT, check_existing=True); cu.size = size; cu.align_x = "CENTER"; cu.resolution_u = 3
    ob = bpy.data.objects.new("t", cu); me = ob.to_mesh(); me.calc_loop_triangles(); V = [(x + v.co.x, y + v.co.y, z) for v in me.vertices]; F = []
    for t in me.loop_triangles: a, b, c = (me.vertices[i].co for i in t.vertices); F.append(tuple(t.vertices) if (b - a).cross(c - a).z > 0 else tuple(t.vertices)[::-1])
    ob.to_mesh_clear(); bpy.data.objects.remove(ob); g.add(V, F, ("plain", mt(col)[1]), True)

# ---------------------------------------------------------------- things
WOOD_OUT = ("wood_out", (.42, .33, .24))
def winch(g, p, h=1.15):
    x, y, z = p
    for s in (-.17, .17): rod_(g, (x + s * 1.15, y - .05, z), (x + s, y + h + .03, z), .050, WOOD_OUT, .042)
    rod_(g, (x - .24, y + h, z), (x + .24, y + h, z), .036, ("wood_out", (.36, .28, .2))); rbox(g, (x, y + .30, z), (.34, .07, .05), ("wood_out", (.38, .30, .22)), None, .01)
def rod_(g, a, b, r, c, r1=None, seg=12, thin=None): tube(g, [a, b], [r, r if r1 is None else r1], c, seg, thin)
def chair(g, x, y, z, ry, col, broken=False):
    M = rotm(0, ry, 0) @ rotm(1.4 if broken else 0); c = ("paint", PAINTS.get(nm(col), PAINTS["blue2"])) if not broken else ("oldwood", (.34, .31, .28)); P = lambda p: tuple(M @ np.array(p) + np.array((x, y + (.2 if broken else 0), z)))
    with piece():
        for sx in (-.17, .17):
            tube(g, [P((sx, 0, .17)), P((sx * .97, .25, .17)), P((sx, .45, .16))], [.019, .023, .020], c, 9); tube(g, [P((sx, 0, -.18)), P((sx, .45, -.17)), P((sx * .96, .93, -.215))], [.019, .023, .016], c, 9)
            for h in (.14, .28): rod_(g, P((sx, h, -.17)), P((sx, h, .17)), .010, c, seg=7)
        rbox(g, P((0, .435, 0)), (.40, .035, .38), ("rope", (.72, .56, .33) if not broken else (.30, .26, .20)), M, .016, .01)
        for h in (.60, .73, .86): rbox(g, P((0, h, -.185 - .03 * (h - .6) / .26)), (.335, .055, .016), c, M, .006)
def table(g, x, y, z, r=.42, top="white"):
    with piece():
        lathe(g, (x, y, z), crisp([(.001, 0), (.20, 0), (.17, .03), (.05, .05), (.028, .10), (.028, .66), (.10, .70), (.001, .70)], .01), "iron", 22)
        lathe(g, (x, y + .70, z), crisp([(.001, 0), (r - .01, 0), (r, .012), (r, .030), (r - .01, .04), (.001, .04)], .005), ("slab", (1.5, 1.45, 1.36)), 44)
def cup(g, x, y, z):
    with piece(): lathe(g, (x, y, z), crisp([(.001, .002), (.055, .002), (.078, .012), (.074, .015), (.001, .008)], .003), ("ceramic", (.84, .82, .76)), 22); lathe(g, (x, y + .008, z), crisp([(.001, 0), (.024, 0), (.040, .055), (.036, .055), (.001, .045)], .003), ("ceramic", (.84, .82, .76)), 18); lathe(g, (x, y + .05, z), [(.034, 0), (.001, .001)], ("plain", (.06, .035, .02)), 14, thin=True)
POT = crisp([(.001, 0), (.115, 0), (.165, .235), (.185, .24), (.19, .285), (.165, .29), (.15, .24), (.001, .235)], .008)
def pot(g, x, y, z, s=1.0, flower="pink"):
    c = {"white": ("leaf", (.80, .74, .66)), "oil": ("leaf", (.85, .58, .12))}.get(flower, flower); keep = kit._state["wind"]
    lathe(g, (x, y, z), [(r * s, h * s) for r, h in POT], ("terracotta", (.95, .88, .84)), 26, wob=.02); wind(y + .25 * s, .5 * s, .3)
    for k in range(16): a = R.uniform(0, TAU); d = .15 * s * math.sqrt(R.random()); leaves(g, (x + d * math.cos(a), y + (.34 + .24 * R.random()) * s, z + d * math.sin(a)), .09 * s, "leaf" if k % 3 else "leaf2", 24, .050 * s)
    for k in range(9): a = R.uniform(0, TAU); d = .19 * s * math.sqrt(R.random()); leaves(g, (x + d * math.cos(a), y + (.48 + .20 * R.random()) * s, z + d * math.sin(a) + .02), .050 * s, c, 17, .034 * s, "petal")
    kit._state["wind"] = keep
def lantern(g, p, s=1.0):
    x, y, z = p; LAMPS.append((x + g.o[0], y + g.o[1], z + g.o[2], g.name))
    with piece():
        lathe(g, (x, y - .15 * s, z), crisp([(.001, 0), (.085 * s, 0), (.08 * s, .025 * s), (.001, .03 * s)], .004), "iron", 14, thin=True); lathe(g, (x, y - .12 * s, z), [(.050 * s, 0), (.064 * s, .11 * s), (.05 * s, .23 * s)], "glass", 12, thin=True)
        for k in range(4): a = k * TAU / 4 + .78; rod_(g, (x + .078 * s * math.cos(a), y - .13 * s, z + .078 * s * math.sin(a)), (x + .078 * s * math.cos(a), y + .12 * s, z + .078 * s * math.sin(a)), .007 * s, "iron", seg=5, thin=True)
def rubble(g, x0, x1, y, z0, z1, n, big=.24, top=0.0):
    for _ in range(n):
        s = .05 + (big * 1.9 - .05) * R.random() ** 1.5; p = (R.uniform(x0, x1), y + s * .2 + R.uniform(0, top), R.uniform(z0, z1)); k = R.uniform(.8, 1.12); c = ("stone", (.8 * k, .8 * k, .84 * k))
        if s > .18: stone(g, p, (s * 1.25, s * .75, s), c, randrot(), 3 if s < .3 else 4)
        else: boulder(g, p, (s * 1.2, s * .8, s), c, 2 if s > .11 else 1)
def jag(seed, lo, hi, y=0): return lambda a: y + lo + (hi - lo) * (.5 + .8 * n3(a * 1.3, seed)) + .12 * n3(a * 5, seed, 3)
def weeds(g, x, y, z, n=9):
    wind(y, .45, .8)
    for _ in range(n * 2): a = R.uniform(0, TAU); d = R.uniform(.05, .18); h = R.uniform(.15, .42); tube(g, [(x + d * .3 * math.cos(a), y - .02, z + d * .3 * math.sin(a)), (x + d * .7 * math.cos(a), y + h * .6, z + d * .7 * math.sin(a)), (x + d * 1.5 * math.cos(a), y + h, z + d * 1.5 * math.sin(a))], [.009, .006, .002], ("leaf", tuple(q * R.uniform(.8, 1.2) for q in (.20, .18, .10))), 3, True, caps=False)
    still()

def tree(g, x, y, z, s=1.0, alive=True, leaves_=("leaf", "leaf2"), fruit=None, trunk="wood", lean=(.10, 0), many=430, size=.074, dense=20, seed=None):
    """The same tree for both times: where it stands decides how it grew."""
    import random
    r = random.Random(seed or int(abs(x) * 1000 + abs(z) * 37)); twigs = []; rn = lambda: (r.random() + r.random() + r.random() - 1.5) / 1.5; kind = ("bark", (1, 1, 1)) if alive else ("bark_now", (1, 1, 1)); keep = kit._state["wind"]
    def grow(p, d, rad, ln, lv):
        n = 6 if lv == 0 else 5 if lv < 3 else 3; path, rr = [tuple(p)], [rad * (1.5 if lv == 0 else 1)]; q = Vector(p); dr = Vector(d); r1 = rad * (.68 if lv == 0 else .55)
        for k in range(1, n + 1):
            dr = (dr + Vector((rn() * .26, rn() * .18 + (.05 if lv else .03), rn() * .26))).normalized(); q = q + dr * (ln / n); path.append(tuple(q)); rr.append(mix(rad, r1, k / n) * (1.12 if lv == 0 and k == 1 else 1))
            if lv >= 3: twigs.append(tuple(q))
        show = r.random()
        if lv < 4 or not alive or show < .6: wind(y + 1.0 * s, 3 * s, .35); tube(g, path, rr, kind, 12 if lv < 2 else 6 if lv < 4 else 4, lv > 0, caps=False)
        if lv >= (5 if s > .7 else 4): return
        kids = 4 if lv == 0 else 3 if lv < 3 else 2; ph = r.uniform(0, TAU); a = dr.orthogonal().normalized(); b = dr.cross(a)
        for c in range(kids):
            t = ph + c / kids * TAU + rn() * .5; sp = (.75 if lv == 0 else .6) * r.uniform(.7, 1.25); nd = (dr * math.cos(sp) + (a * math.cos(t) + b * math.sin(t)) * math.sin(sp)).normalized(); at = n if c == 0 else max(2, n - int(r.random() * 3)); at = min(at, n)
            if nd.z < -.5: nd.z *= .7; nd.normalize()
            grow(path[at], nd, rr[at] * (.74 if lv < 3 else .62), ln * (.72 if lv == 0 else .76) * r.uniform(.8, 1.12), lv + 1)
    grow((x, y - .05, z), (lean[0], 1, lean[1]), .155 * s, 1.1 * s, 0)
    if alive:
        r.shuffle(twigs); wind(y + .7 * s, 2.4 * s, .5)
        for k, t in enumerate(twigs[:int(many * min(1, s * 1.05))]):
            p = [t[i] + r.gauss(0, .07) * s for i in range(3)]; leaves(g, p, .18 * s, leaves_[0] if k % 3 else leaves_[1], dense, size * max(.75, s), "leaf", .2)
        if fruit:
            for t in twigs[::max(1, len(twigs) // 34)]: kit.ball(g, (t[0] + r.gauss(0, .05), t[1] - .07, t[2] + .05), .052 * s + .012, fruit, 1.18, sub=2, thin=True)
    kit._state["wind"] = keep

def lighthouse(g, X, Y, Z_):
    import tower; return tower.lighthouse(g, X, Y, Z_)

def bake(out, blend, nows, pasts, always, lights, info): BAKED.update(lights=lights, info=info)

# ---------------------------------------------------------------- ground
def sheet(names, x0, x1, z0, z1, dx, h, keep, mat):
    """Fine ground for the given groups: one grid, the same for all, so that the two times meet."""
    nx, nz = int((x1 - x0) / dx), int((z1 - z0) / dx); H = {}
    def at(i, j):
        if (i, j) not in H: x, z = x0 + i * dx, z0 + j * dx; H[i, j] = (x, h(x, z), z)
        return H[i, j]
    for n in names:
        idx, V, Q = {}, [], []
        def ix(i, j):
            if (i, j) not in idx: idx[i, j] = len(V); V.append(at(i, j))
            return idx[i, j]
        for j in range(nz):
            for i in range(nx):
                if keep(x0 + (i + .5) * dx, z0 + (j + .5) * dx, n): Q.append((ix(i, j + 1), ix(i + 1, j + 1), ix(i + 1, j), ix(i, j)))
        groups[n].add(V, Q, (mat(n), (1, 1, 1)))
def ledges(h, x, z, steep, hi=1.0):
    """Limestone that breaks in ledges towards the water."""
    if steep <= 0: return h
    h += steep * hi * (.34 * n3(x * .8, z * .8, 7) + .20 * (1 - abs(n3(x * 1.5, z * 1.5, 9)) * 2) - .10); q = h * 2.3 + .9 * n3(x * .5, z * .5, 3); f = math.floor(q); led = (f + smooth(.55, .95, q - f) - .9 * n3(x * .5, z * .5, 3)) / 2.3
    return mix(h, led + .07 * n3(x * 2.1, z * 2.1, 2), steep * .75)

# ---------------------------------------------------------------- running a script
def run(name, edits=(), away={}, extra=None):
    """edits: (from, to, new): the text from the first words up to the second is replaced. away: groups that move in the game, see bake.py."""
    src = open(os.path.join(HERE, "..", name + ".py"), encoding="utf8").read()
    for a, b, new in edits:
        i = src.find(a); assert i >= 0, ("not found", a); j = src.find(b, i + len(a)) if b else i + len(a); assert j >= 0, ("not found", b); src = src[:i] + new + src[j:]
    me = types.ModuleType("faros_lib"); keep = globals(); me.__dict__.update({k: v for k, v in keep.items() if not k.startswith("__")}); import bpy; me.bpy, me.os, me.math, me.sys = bpy, os, math, sys
    me.__dict__["leaves"] = leaves; old_tree = tree
    def tree_(g, x, y, z, s=1.0, alive=True, leaves=("leaf", "leaf2"), fruit=None, trunk="wood"): return old_tree(g, x, y, z, s, alive, leaves, fruit, trunk)
    me.tree = tree_; me.STONES = ("stone", "stone", "stone2"); sys.modules["faros_lib"] = sys.modules["faros_props"] = me
    space = dict(__name__="old_" + name, __file__=os.path.join(HERE, "..", name + ".py")); space.update(extra or {}); exec(compile(src, name, "exec"), space)
    for n, where in away.items(): real[n] = where
    return space
