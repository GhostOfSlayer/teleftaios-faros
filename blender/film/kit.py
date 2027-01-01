"""Shapes and groups for the nights that look like the film (film/src). Coordinates are the game's: x right, y up, z to the camera.

A Group is one model of the game. Every piece in it (a stone, a tile, a plank) keeps its own number, so that it can fly to its place.
"""
import math, random
import numpy as np
from mathutils import Vector, noise, Matrix, Euler

TAU = math.tau
R = random.Random(20261)
groups = {}
_state = dict(pid=0, depth=0, wind=None, thin=False, detail=1.0, mat=None)

# what the old colour names are made of: material, tint (the material has its own colour, the tint bends it)
PAL = dict(
    section=("section", (1, 1, 1)), white=("plaster", (1, 1, 1)), lime=("plaster", (.95, .95, .95)), red=("paint", (.42, .075, .055)), tile=("terracotta", (1, 1, 1)), tile2=("terracotta", (.8, .78, .76)),
    blue=("paint", (.17, .31, .70)), blue2=("paint", (.19, .34, .74)), wood=("wood", (.36, .25, .16)), wood2=("wood", (.50, .36, .24)), rot=("oldwood", (.34, .31, .28)),
    stone=("stone", (.9, .9, .92)), stone2=("stone", (.74, .75, .8)), warmstone=("stone", (1.12, 1.06, .98)), warmstone2=("stone", (1.0, .95, .88)),
    rock=("rock", (1, 1, 1)), rock2=("rock", (.85, .86, .9)), dark=("plain", (.02, .02, .022)), iron=("iron", (.05, .055, .06)), cloth=("cloth", (.84, .80, .72)),
    clothr=("cloth", (.50, .13, .10)), clothb=("cloth", (.16, .29, .44)), brass=("metal", (.62, .40, .13)), oil=("glow", (1., .62, .2)), paper=("paper", (.86, .80, .66)),
    bread=("plain", (.62, .38, .17)), rope=("rope", (.46, .37, .24)), ember=("glow", (1., .33, .06)), glass=("glow", (1., .66, .30)), pink=("leaf", (.62, .07, .25)), scarf=("leaf", (.60, .10, .07)),
    leaf=("leaf", (.13, .20, .06)), leaf2=("leaf", (.22, .29, .09)), lemon=("plain", (.92, .66, .10)),
    skin=("plain", (.50, .29, .19)), coat=("plain", (.045, .075, .115)), coat2=("plain", (.032, .055, .085)), wool=("plain", (.52, .11, .07)), hair=("plain", (.60, .575, .53)), catw=("plain", (.72, .67, .59)), cato=("plain", (.56, .30, .11)),
)


def col(name, vary=.0):
    m, t = PAL[name]
    if vary: k = 1 + R.uniform(-vary, vary); t = tuple(x * k for x in t)
    return m, t


class Group:
    def __init__(self, name, origin=(0, 0, 0)):
        self.name, self.o = name, origin
        self.parts = []                                      # (verts, faces, material, tint, pid, wind, thin, weight)
        groups[name] = self

    def add(self, v, f, c, thin=None, weight=1.0):
        m, t = c if isinstance(c, tuple) and isinstance(c[0], str) else col(c)
        pid = _state["pid"]
        if _state["depth"] == 0: _state["pid"] += 1
        self.parts.append((np.asarray(v, float), f, m, t, pid, _state["wind"], _state["thin"] if thin is None else thin, weight * _state["detail"]))


class piece:
    """Everything drawn in `with piece():` flies as one."""
    def __enter__(s):
        if _state["depth"] == 0: _state["pid"] += 1
        _state["depth"] += 1
    def __exit__(s, *a):
        _state["depth"] -= 1
        if _state["depth"] == 0: _state["pid"] += 1

class wind:
    """Moves in the wind from the height root on, fully at root + high."""
    def __init__(s, root, high, much=1.0): s.w = (root, high, much)
    def __enter__(s): s.old = _state["wind"]; _state["wind"] = s.w
    def __exit__(s, *a): _state["wind"] = s.old

class thin:
    """Too small for the light map: its light is kept in its corners."""
    def __enter__(s): s.old = _state["thin"]; _state["thin"] = True
    def __exit__(s, *a): _state["thin"] = s.old

class detail:
    """How fine the light map is here."""
    def __init__(s, k): s.k = k
    def __enter__(s): s.old = _state["detail"]; _state["detail"] = s.k
    def __exit__(s, *a): _state["detail"] = s.old


def smooth(a, b, x): t = max(0., min(1., (x - a) / (b - a))); return t * t * (3 - 2 * t)
def n3(x, y, z=0.): return noise.noise(Vector((x, y, z)))
def mix(a, b, t): return a + (b - a) * t
def rotm(rx=0, ry=0, rz=0):                                   # the same order as the old helpers: x, then z, then y
    return np.array(Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rz, 3, 'Z') @ Matrix.Rotation(rx, 3, 'X'))
def randrot(): return np.array(Euler((R.uniform(0, TAU), R.uniform(0, TAU), R.uniform(0, TAU))).to_matrix())
def along(a, b):
    """Axes of a beam from a to b: x, y across, z along."""
    d = Vector(b) - Vector(a); L = d.length; z = d.normalized(); x = Vector((0, 1, .01)).cross(z)
    if x.length < 1e-3: x = Vector((1, 0, 0))
    x.normalize(); y = z.cross(x); return np.array([x, y, z]).T, L


_cube = {}
def cube(n, ticks=None):
    """Unit cube with n cells a side, welded."""
    key = (n, tuple(ticks) if ticks else None)
    if key in _cube: return _cube[key]
    t = list(ticks) if ticks else [i / n - .5 for i in range(n + 1)]; n = len(t) - 1
    F = [((1, 0, 0), (0, 1, 0), (0, 0, 1)), ((-1, 0, 0), (0, 1, 0), (0, 0, -1)), ((0, 0, 1), (0, 1, 0), (-1, 0, 0)), ((0, 0, -1), (0, 1, 0), (1, 0, 0)), ((1, 0, 0), (0, 0, -1), (0, 1, 0)), ((1, 0, 0), (0, 0, 1), (0, -1, 0))]
    idx, V, Q = {}, [], []
    def at(p):
        k = tuple(round(x, 5) for x in p)
        if k not in idx: idx[k] = len(V); V.append(p)
        return idx[k]
    for u, v, w in F:
        u, v, w = map(np.array, (u, v, w)); g = [[at(tuple(u * t[i] + v * t[j] + w * .5)) for i in range(n + 1)] for j in range(n + 1)]
        for j in range(n):
            for i in range(n): Q.append((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    _cube[key] = (np.array(V), Q); return _cube[key]


def rbox(g, c, s, color, rot=None, e=.012, warp=0.0, weight=1.0, thin=None):
    """A box with rounded edges, e metres wide. warp: how uneven it is, in metres."""
    s = np.array(s, float); e = min(e, .42 * s.min())
    v, q = cube(0, (-.5, -.44, .44, .5)); p = v.copy()
    big = np.abs(v) > .47                                     # each axis: outer ring or inner ring
    half = s / 2; inner = half - e
    p = np.sign(v) * np.where(big, half, inner)
    k = np.clip(np.abs(p) - inner, 0, None) * np.sign(p); L = np.linalg.norm(k, axis=1, keepdims=True)
    p = (p - k) + np.where(L > 1e-9, k / np.maximum(L, 1e-9) * e, 0)
    if warp:
        o = R.uniform(0, 99); p = p + np.array([[warp * n3(*(x * 3 + o)), warp * n3(*(x * 3 + o + 7)), warp * n3(*(x * 3 + o + 13))] for x in p])
    if rot is not None: p = p @ np.asarray(rot).T
    g.add(p + np.array(c), q, color, thin, weight)


def stone(g, c, s, color, rot=None, n=5, rough=.11, weight=1.0, seed=None):
    """A rough cut wall stone that fills the box s."""
    v, q = cube(n); o = R.uniform(0, 300) if seed is None else seed; out = []
    for x in v:
        e = .17; i = np.clip(x, -.5 + e, .5 - e); d = x - i; l = np.abs(d).max(); r = x if l < 1e-6 else i + d / np.linalg.norm(d) * l
        k = rough * n3(r[0] * 2.1 + o, r[1] * 2.1, r[2] * 2.1 + o) + .05 * n3(r[0] * 5 + o, r[1] * 5, r[2] * 5)
        out.append(r + r / np.linalg.norm(r) * k)
    p = np.array(out) * np.array(s)
    if rot is not None: p = p @ np.asarray(rot).T
    g.add(p + np.array(c), q, color, None, weight)


_ico = {}
def ico(sub):
    if sub not in _ico:
        import bmesh
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        _ico[sub] = (np.array([tuple(v.co) for v in bm.verts]), [tuple(v.index for v in f.verts) for f in bm.faces]); bm.free()
    return _ico[sub]

def boulder(g, c, s, color, sub=3, rot=None, weight=1.0, cuts=15):
    """Limestone with flat worn sides. s: full size."""
    v, f = ico(sub); pl = []
    for _ in range(cuts): z = R.uniform(-1, 1); a = R.uniform(0, TAU); q = math.sqrt(1 - z * z); pl.append((math.cos(a) * q, z, math.sin(a) * q, R.uniform(.72, .97)))
    pl = np.array(pl); inv = (np.clip(v @ pl[:, :3].T / pl[:, 3], 0, None) ** 11).sum(1) ** (1 / 11); r = 1 / np.maximum(inv, .9); o = R.uniform(0, 200)
    r = r + np.array([.09 * n3(x[0] * 2.3 + o, x[1] * 2.3, x[2] * 2.3) + .035 * n3(x[0] * 7 + o, x[1] * 8, x[2] * 8) for x in v])
    p = v * r[:, None] * np.array(s) * .5
    p = p @ (randrot() if rot is None else np.asarray(rot)).T if rot is not False else p
    g.add(p + np.array(c), f, color, None, weight)

def ball(g, c, r, color, sq=1.0, sx=1.0, sz=1.0, jit=.0, sub=3, weight=1.0, thin=None, rot=None):
    v, f = ico(sub); o = R.uniform(0, 99); k = 1 + (jit * np.array([n3(*(x * 1.7 + o)) for x in v]) if jit else 0)
    p = v * np.reshape(k, (-1, 1)) * np.array([r * sx, r * sq, r * sz])
    if rot is not None: p = p @ np.asarray(rot).T
    g.add(p + np.array(c), f, color, thin, weight)


def crisp(pts, e=.008):
    """Doubles the corners of an outline so that a turned shape keeps its edges."""
    o = [pts[0]]
    for a, b, c in zip(pts, pts[1:], pts[2:]):
        for q in (a, c): l = math.hypot(q[0] - b[0], q[1] - b[1]) or 1; s = min(e / l, .4); o.append((mix(b[0], q[0], s), mix(b[1], q[1], s)))
    return o + [pts[-1]]

def lathe(g, c, prof, color, seg=28, rot=None, weight=1.0, thin=None, wob=0.0):
    """prof: (radius, height) from the bottom up on the outside."""
    V, Q, rings = [], [], []; o = R.uniform(0, 99)
    for r, y in prof:
        if r < 1e-4: rings.append([len(V)] * seg); V.append((0, y, 0)); continue
        rings.append(list(range(len(V), len(V) + seg)))
        for i in range(seg): a = i * TAU / seg; k = r * (1 + wob * n3(math.cos(a) * 1.3 + o, y * 2, math.sin(a) * 1.3)); V.append((math.cos(a) * k, y, -math.sin(a) * k))
    for a, b in zip(rings, rings[1:]):
        for i in range(seg):
            j = (i + 1) % seg; q = [a[i], a[j], b[j], b[i]]; q = [x for k, x in enumerate(q) if x != q[k - 1]]
            if len(q) > 2: Q.append(tuple(q))
    p = np.array(V)
    if rot is not None: p = p @ np.asarray(rot).T
    g.add(p + np.array(c), Q, color, thin, weight)

def tube(g, path, rad, color, seg=8, thin=None, weight=1.0, caps=True):
    """A pipe through the points of a path; rad: one radius or one for each point."""
    P = [Vector(p) for p in path]; rad = [rad] * len(P) if not hasattr(rad, "__len__") else rad; V, Q = [], []; ref = Vector((.12, .31, 1)).normalized()
    for k, p in enumerate(P):
        d = (P[min(k + 1, len(P) - 1)] - P[max(k - 1, 0)]).normalized(); x = ref.cross(d)
        if x.length < .05: x = Vector((1, 0, 0)).cross(d)
        x.normalize(); y = d.cross(x); ref = d.cross(x).cross(d) * 0 + y.cross(d) * -1 if False else x.cross(d) * -1
        for i in range(seg): a = i * TAU / seg; V.append(tuple(p + (x * math.cos(a) + y * math.sin(a)) * rad[k]))
    for k in range(len(P) - 1):
        for i in range(seg): j = (i + 1) % seg; Q.append((k * seg + i, k * seg + j, (k + 1) * seg + j, (k + 1) * seg + i))
    if caps: Q.append(tuple(range(seg))[::-1]); Q.append(tuple((len(P) - 1) * seg + i for i in range(seg)))
    g.add(V, Q, color, thin, weight)

def rod(g, a, b, r, color, r1=None, seg=10, thin=None, weight=1.0): tube(g, [a, b], [r, r if r1 is None else r1], color, seg, thin, weight)
def rope(g, a, b, sag, color, r=.016, n=28):
    P = [tuple(a[k] + (b[k] - a[k]) * t - (sag * 4 * t * (1 - t) if k == 1 else 0) for k in range(3)) for t in (i / n for i in range(n + 1))]
    tube(g, P, r, color, 6, True)

def beam(g, a, b, w, color, h=None, warp=.0, e=.012, weight=1.0):
    m, L = along(a, b); rbox(g, tuple((np.array(a) + np.array(b)) / 2), (w, h or w, L), color, m, e, warp, weight)

def grid(g, nu, nv, f, color, hole=None, weight=1.0, flip=False):
    """A sheet: f(u, v) gives a point, u and v from 0 to 1. hole(u, v) leaves a cell out."""
    us = nu if hasattr(nu, "__len__") else [i / nu for i in range(nu + 1)]; vs = nv if hasattr(nv, "__len__") else [i / nv for i in range(nv + 1)]; w = len(us)
    V = [f(u, v) for v in vs for u in us]; Q = []
    for j in range(len(vs) - 1):
        for i in range(w - 1):
            if hole and hole((us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2): continue
            q = (j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i); Q.append(q[::-1] if flip else q)
    g.add(V, Q, color, None, weight)

def barrel(g, at, axes, r0, r1, L, color, up=True, S=7, both=False):
    """Half a clay pipe, L long along the third axis."""
    V, Q = [], []; th = .016
    for r, z in ((r0, 0), (r1, L)):
        for i in range(S + 1): a = math.pi * (.05 + .90 * i / S); V.append((math.cos(a) * r, (math.sin(a) - .25) * r * (1 if up else -1), z))
    for i in range(S + 1): a = math.pi * (.05 + .90 * i / S); V.append((math.cos(a) * (r1 - th), (math.sin(a) - .25) * (r1 - th) * (1 if up else -1), L))
    w = S + 1
    for i in range(S): q = (w + i, w + i + 1, 2 * w + i + 1, 2 * w + i); Q += [(i, i + 1, w + i + 1, w + i), q if up else q[::-1]] + ([(w + i, w + i + 1, i + 1, i)] if both else [])
    g.add(np.array(V) @ np.asarray(axes).T + np.array(at), Q, color)


def voronoi_slabs(x0, x1, z0, z1, size, seed, relax=2):
    """Flat stones that fill a rectangle: lists of corners."""
    from scipy.spatial import Voronoi
    r = np.random.RandomState(seed); n = int((x1 - x0) * (z1 - z0) / size ** 2); p = r.rand(n, 2) * [x1 - x0, z1 - z0] + [x0, z0]
    def cells(p):
        m = [p, p * [-1, 1] + [2 * x0, 0], p * [-1, 1] + [2 * x1, 0], p * [1, -1] + [0, 2 * z0], p * [1, -1] + [0, 2 * z1]]; vo = Voronoi(np.concatenate(m)); return [vo.vertices[vo.regions[vo.point_region[i]]] for i in range(len(p))]
    for _ in range(relax): p = np.array([c.mean(0) for c in cells(p)])
    return cells(p)

def slab(g, poly, y, color, gap=.022, h=.03, tilt=0.0, round_=.35, weight=1.0):
    """A flat stone with worn corners and a soft edge."""
    P = np.array(poly); c = P.mean(0); a = np.arctan2(P[:, 1] - c[1], P[:, 0] - c[0]); P = P[np.argsort(a)]
    n = len(P); inner = []
    for i in range(n):                                       # move every side in by the gap, then cut the corners
        p, q, r = P[i - 1], P[i], P[(i + 1) % n]; e0 = q - p; e1 = r - q; l0, l1 = np.linalg.norm(e0), np.linalg.norm(e1)
        if l0 < 1e-6 or l1 < 1e-6: continue
        n0 = np.array([-e0[1], e0[0]]) / l0; n1 = np.array([-e1[1], e1[0]]) / l1; d = n0 + n1; k = max(np.dot(d, n0), .35); inner.append(q + d / k * gap)
    P = np.array(inner); n = len(P); out = []
    for i in range(n):
        p, q, r = P[i - 1], P[i], P[(i + 1) % n]; k0 = min(.3, .07 / max(np.linalg.norm(p - q), .01)); k1 = min(.3, .07 / max(np.linalg.norm(r - q), .01)); A = q + (p - q) * k0; B = q + (r - q) * k1
        out += [A, (A + B) / 2 * .35 + q * .65 if False else ((A + B) / 2 + q) / 2, B]
        m = (B + (r + (q - r) * min(.3, .07 / max(np.linalg.norm(r - q), .01)))) / 2; out.append(m + np.array([R.uniform(-.008, .008), R.uniform(-.008, .008)]))
    P = np.array(out); c = P.mean(0); n = len(P); tx, tz = R.uniform(-tilt, tilt), R.uniform(-tilt, tilt); V, Q = [], []
    for k, dy in ((1.0, -h), (1.0, -.010), (.985, -.003), (.955, 0.0)):
        for q in P: w = c + (q - c) * k; V.append((w[0], y + dy + (w[0] - c[0]) * tx + (w[1] - c[1]) * tz, w[1]))
    for j in range(3):
        for i in range(n): a = (i + 1) % n; Q.append((j * n + i, j * n + a, (j + 1) * n + a, (j + 1) * n + i)[::-1])
    Q.append(tuple(3 * n + i for i in range(n))[::-1]); g.add(V, Q, color, None, weight)


# ---- leaves ---------------------------------------------------------------
def leaves(g, c, r, color, many, size, kind="leaf", vary=.18, up=.35):
    """A handful of leaves or petals around a point; many small folded blades in one piece."""
    V, Q = [], []; m, t = col(color) if isinstance(color, str) else color
    for _ in range(many):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))).normalized(); p = Vector(c) + d * r * R.uniform(.35, 1.0)
        n = (d + Vector((R.gauss(0, .5), up + R.gauss(0, .5), R.gauss(0, .5)))).normalized(); x = n.orthogonal().normalized(); x = Matrix.Rotation(R.uniform(0, TAU), 3, n) @ x; y = n.cross(x); s = size * R.uniform(.7, 1.25); w = .30 if kind == "leaf" else .44
        o = len(V); V += [tuple(p), tuple(p + x * s * .5 - y * s * w + n * s * .16), tuple(p + x * s), tuple(p + x * s * .5 + y * s * w + n * s * .16)]
        Q += [(o, o + 1, o + 2), (o, o + 2, o + 3)]
    k = 1 + R.uniform(-vary, vary); g.add(V, Q, (m, tuple(x * k for x in t)), True)
