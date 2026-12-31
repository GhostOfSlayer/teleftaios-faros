"""Shared by every night's Blender script: shapes, colours, the lighthouse, light baking and export.

Coordinates are the game's: x right, y up, z towards the camera.
Vertex colour rgb = colour x ambient occlusion, alpha = baked warm light (1 on lamps and glass).
"""
import bpy, bmesh, json, math, random, os
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

R = random.Random(11)
TAU = math.tau

C = dict(
    white=(.80, .76, .68), lime=(.70, .70, .68), red=(.45, .05, .03), tile=(.55, .13, .045), tile2=(.43, .095, .035),
    blue=(.02, .15, .46), blue2=(.03, .20, .55), wood=(.20, .115, .06), wood2=(.27, .16, .085), rot=(.085, .07, .06),
    stone=(.20, .20, .215), stone2=(.135, .14, .16), warmstone=(.42, .37, .30), warmstone2=(.34, .30, .25),
    rock=(.095, .10, .125), rock2=(.065, .072, .095), grass=(.12, .27, .04), grass2=(.19, .34, .05), dry=(.115, .11, .10),
    dry2=(.085, .085, .088), dirt=(.36, .27, .16), dirtnow=(.14, .13, .125), pave=(.50, .42, .31), pave2=(.44, .36, .26),
    pink=(.80, .04, .27), pink2=(.62, .03, .30), leaf=(.05, .20, .035), leaf2=(.08, .27, .05), dark=(.012, .012, .016),
    iron=(.05, .05, .06), cloth=(.78, .72, .60), clothr=(.55, .07, .06), clothb=(.09, .20, .42), skin=(.50, .27, .17),
    coat=(.035, .075, .13), coat2=(.025, .055, .10), scarf=(.62, .07, .045), brass=(.60, .38, .10), oil=(.95, .60, .10),
    paper=(.85, .80, .66), bread=(.50, .27, .10), rope=(.46, .37, .23), catw=(.75, .70, .62), cato=(.62, .30, .09),
    ember=(1., .35, .06), glass=(1., .72, .32), moss=(.09, .13, .06),
)

groups = {}
_air = None                                               # what is drawn from here on moves in the wind


def wind(root, high, much=1.0, sprout=False):
    """Still at the height root, moving fully at root + high (high < 0 for what hangs). sprout: grows out of the ground when the light comes."""
    global _air; _air = (root, high, much, sprout)
def still():
    global _air; _air = None


_piece = [0, 0]                                           # number of the piece being made, and how deep in helpers we are
def piece(f):
    """What is drawn by one call of f stays in one piece when it rises out of the ground, see bake()."""
    def g(*a, **k):
        if _piece[1] == 0: _piece[0] += 1
        _piece[1] += 1
        try: return f(*a, **k)
        finally: _piece[1] -= 1
    return g


class Group:
    def __init__(self, name, origin=(0, 0, 0)):
        self.name, self.o, self.v, self.c, self.e, self.w, self.p = name, origin, [], [], [], [], []
        groups[name] = self

    def tri(self, a, b, c, col, emit=0.0):
        self.v += [tuple(a), tuple(b), tuple(c)]
        if _air is None: self.w += [(0, 0)] * 3
        else:
            root, high, much, sprout = _air
            for p in (a, b, c): t = max(0, min(1, (p[1] - root) / high)); self.w.append((much * t, max(0, p[1] - root) if sprout else 0))
        self.c.append(col); self.e.append(emit); self.p.append(_piece[0])

    @piece
    def poly(self, pts, col, emit=0.0):
        for i in range(1, len(pts) - 1): self.tri(pts[0], pts[i], pts[i + 1], col, emit)


def pick(*names): return C[R.choice(names)]
def tint(col, a=.12):
    k = 1 + R.uniform(-a, a); return tuple(min(1, x * k) for x in col)


def rot(p, rx=0, ry=0, rz=0):
    x, y, z = p
    if rx: x, y, z = x, y * math.cos(rx) - z * math.sin(rx), y * math.sin(rx) + z * math.cos(rx)
    if rz: x, y, z = x * math.cos(rz) - y * math.sin(rz), x * math.sin(rz) + y * math.cos(rz), z
    if ry: x, y, z = x * math.cos(ry) + z * math.sin(ry), y, -x * math.sin(ry) + z * math.cos(ry)
    return (x, y, z)


@piece
def box(g, c, s, col, ang=(0, 0, 0), emit=0.0, taper=1.0):
    """c centre, s full size."""
    a, b, d = s[0] / 2, s[1] / 2, s[2] / 2
    p = [(-a, -b, d), (a, -b, d), (a, -b, -d), (-a, -b, -d)]
    p += [(x * taper, b, z * taper) for x, _, z in p]
    p = [tuple(q + w for q, w in zip(rot(v, *ang), c)) for v in p]
    for f in ((0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)):
        g.poly([p[i] for i in f], col, emit)


def bx(g, x0, x1, y0, y1, z0, z1, col, emit=0.0):
    box(g, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), col, emit=emit)


@piece
def cone(g, c, r0, r1, h, col, seg=8, emit=0.0, ang=(0, 0, 0), caps=True, ph=0.0):
    ring = lambda r, y: [tuple(q + w for q, w in zip(rot((r * math.cos(i * TAU / seg + ph), y, -r * math.sin(i * TAU / seg + ph)), *ang), c)) for i in range(seg)]
    a, b = ring(r0, 0), ring(r1, h)
    for i in range(seg):
        j = (i + 1) % seg
        if r1 < 1e-4: g.tri(a[i], a[j], b[i], col, emit)
        else: g.poly([a[i], a[j], b[j], b[i]], col, emit)
    if caps:
        if r1 > 1e-4: g.poly(b, col, emit)
        g.poly(a[::-1], col, emit)


_ico = {}
def ico(sub):
    if sub not in _ico:
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        _ico[sub] = ([tuple(v.co) for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces]); bm.free()
    return _ico[sub]


@piece
def blob(g, c, r, col, sq=1.0, jit=.18, sub=1, emit=0.0, vary=.08, sx=1.0, sz=1.0):
    vs, fs = ico(sub); th = R.uniform(0, 6); ct, st = math.cos(th), math.sin(th)
    p = []
    for x, y, z in vs:
        k = r * (1 + R.uniform(-jit, jit)); x, z = x * ct - z * st, x * st + z * ct
        p.append((c[0] + x * k * sx, c[1] + y * k * sq, c[2] + z * k * sz))
    for f in fs: g.tri(p[f[0]], p[f[1]], p[f[2]], tint(col, vary), emit)


@piece
def rod(g, a, b, r, col, seg=5, emit=0.0, r1=None):
    a, b = Vector(a), Vector(b); d = b - a; u = d.orthogonal().normalized(); w = d.normalized().cross(u)
    r1 = r if r1 is None else r1
    A = [a + (u * math.cos(i * TAU / seg) + w * math.sin(i * TAU / seg)) * r for i in range(seg)]
    B = [b + (u * math.cos(i * TAU / seg) + w * math.sin(i * TAU / seg)) * r1 for i in range(seg)]
    for i in range(seg):
        j = (i + 1) % seg; g.poly([A[i], A[j], B[j], B[i]], col, emit)
    g.poly(A[::-1], col, emit); g.poly(B, col, emit)


def rope(g, a, b, sag, col, r=.018, n=10):
    P = []
    for i in range(n + 1):
        t = i / n; P.append([a[k] + (b[k] - a[k]) * t for k in range(3)]); P[-1][1] -= sag * 4 * t * (1 - t)
    for p, q in zip(P, P[1:]): rod(g, p, q, r, col, 3)


G = random.Random(23)                                     # its own dice, so that the rest of the island stays where it was
def tuft(g, x, y, z, wild=1.0):
    """A handful of grass: bent blades, dark at the root and light at the tip."""
    for _ in range(3): R.uniform(0, TAU); R.uniform(.12, .27); tint(pick("grass", "grass2", "leaf2"))
    base = C[G.choice(("grass", "grass2", "grass2", "leaf2"))]
    for _ in range(10):
        a = G.uniform(0, TAU); r = G.uniform(0, .20); h = G.uniform(.13, .30) * wild; w = G.uniform(.014, .024); lean = h * G.uniform(.15, .5); t = G.uniform(0, TAU); k = G.uniform(.8, 1.2)
        p = (x + r * math.cos(a), z + r * math.sin(a)); s = (w * math.cos(t), w * math.sin(t)); d = (-math.sin(t), math.cos(t))
        q = lambda u, v, f: (p[0] + d[0] * lean * u * u + s[0] * v, y - .02 + h * f, p[1] + d[1] * lean * u * u + s[1] * v)
        lo = tuple(min(1, c * .80 * k) for c in base); hi = tuple(min(1, c * 1.6 * k + e) for c, e in zip(base, (.05, .04, 0)))
        g.poly([q(0, -1, 0), q(0, 1, 0), q(.55, .8, .58), q(.55, -.8, .58)], lo); g.tri(q(.55, -.8, .58), q(.55, .8, .58), q(1, 0, 1), hi)


def smooth(a, b, x):
    t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t)


def stone_face(g, horizontal, a0, a1, fixed, y0, y1, cols, depth=.16, hole=0.0, top=None):
    y = y0
    while y < y1 - .02:
        h = min(R.uniform(.22, .32), y1 - y)
        if y1 - y - h < .12: h = y1 - y
        a = a0
        while a < a1 - .02:
            w = min(R.uniform(.35, .75), a1 - a)
            if a1 - a - w < .2: w = a1 - a
            lim = top(a + w / 2) if top else 1e9
            if y < lim and R.random() >= hole:
                d = depth * R.uniform(.8, 1.15); m = .015
                if horizontal: bx(g, a + m, a + w - m, y + m, y + h - m, fixed - .2, fixed + d - .16, tint(pick(*cols), .12))
                else: bx(g, fixed - d + .16, fixed + .2, y + m, y + h - m, a + m, a + w - m, tint(pick(*cols), .12))
            a += w
        y += h


def lighthouse(always, LX, LY, LZ):
    """Tower, gallery, door. Returns where the lamp burns."""
    y, r = LY, 1.35
    for k in range(6):
        cone(always, (LX, y, LZ), r, r - .115, 1.05, C["white"] if k % 2 == 0 else C["red"], 16, caps=False); y += 1.05; r -= .115
    cone(always, (LX, y - .12, LZ), .72, 1.08, .16, C["lime"], 16); cone(always, (LX, y + .04, LZ), 1.1, 1.1, .08, C["iron"], 16); y += .12
    for i in range(14):
        a = i * TAU / 14; b = (i + 1) * TAU / 14; q = lambda t, h: (LX + 1.02 * math.cos(t), y + h, LZ + 1.02 * math.sin(t))
        rod(always, q(a, 0), q(a, .42), .018, C["iron"], 3)
        for h in (.22, .42): rod(always, q(a, h), q(b, h), .014, C["iron"], 3)
    cone(always, (LX, y, LZ), .55, .55, .22, C["white"], 12)
    for i in range(8): a = i * TAU / 8; rod(always, (LX + .53 * math.cos(a), y + .2, LZ + .53 * math.sin(a)), (LX + .53 * math.cos(a), y + 1.0, LZ + .53 * math.sin(a)), .025, C["iron"], 4)
    lampg = Group("lamp", (LX, y + .6, LZ)); cone(lampg, (0, -.34, 0), .26, .36, .3, C["glass"], 10, 1.0); cone(lampg, (0, -.04, 0), .36, .22, .34, C["glass"], 10, 1.0)
    cone(always, (LX, y + 1.0, LZ), .74, .1, .55, C["red"], 12); blob(always, (LX, y + 1.62, LZ), .1, C["brass"], 1, .02, 2); rod(always, (LX, y + 1.6, LZ), (LX, y + 2.1, LZ), .014, C["iron"], 3)
    lamp = (LX, y + .6, LZ)
    dz = LZ + 1.28
    box(always, (LX + .35, LY + .72, dz + .02), (.72, 1.5, .24), C["warmstone"]); box(always, (LX + .35, LY + .68, dz + .1), (.52, 1.3, .14), C["blue"]); box(always, (LX + .52, LY + .68, dz + .19), (.05, .07, .05), C["brass"])
    for i in range(3): bx(always, LX - .1 - .06 * i, LX + .8 + .06 * i, LY - .16 - .14 * i, LY - .02 - .14 * i, dz + .1, dz + .42 + .26 * i, C["warmstone2"])
    for h in (2.4, 4.4): box(always, (LX + .2, LY + h, LZ + 1.33 - h * .11), (.24, .4, .16), C["dark"]); box(always, (LX + .2, LY + h - .24, LZ + 1.36 - h * .11), (.36, .06, .2), C["warmstone"])
    return lamp


def refine(lights):
    """Cut large faces near a lamp into smaller ones, or its light would have no corner to fall on."""
    for name, g in groups.items():
        if not name.startswith("past") or name == "past_ground": continue
        v, c, e, w, pc = [], [], [], [], []
        if len(g.p) != len(g.c): g.p = [0] * len(g.c)
        todo = [(g.v[3 * i:3 * i + 3], g.w[3 * i:3 * i + 3], i, 0) for i in range(len(g.c))]
        while todo:
            t, a, i, deep = todo.pop()
            P = [Vector(p) + Vector(g.o) for p in t]; L = [(P[(k + 1) % 3] - P[k]).length for k in range(3)]; k = L.index(max(L))
            n = (P[1] - P[0]).cross(P[2] - P[0])
            if deep < 11 and L[k] > .5 and n.length > .06 and any((Vector(l) - P[0]).dot(n) > 0 and all(min(p[q] for p in P) - 2.4 < l[q] < max(p[q] for p in P) + 2.4 for q in range(3)) for l, _ in lights):
                p, q, r = t[k], t[(k + 1) % 3], t[(k + 2) % 3]; m = tuple((x + y) / 2 for x, y in zip(p, q)); wm = tuple((x + y) / 2 for x, y in zip(a[k], a[(k + 1) % 3]))
                todo += [((p, m, r), (a[k], wm, a[(k + 2) % 3]), i, deep + 1), ((m, q, r), (wm, a[(k + 1) % 3], a[(k + 2) % 3]), i, deep + 1)]; continue
            v += [tuple(p) for p in t]; w += list(a); c.append(g.c[i]); e.append(g.e[i]); pc.append(g.p[i])
        g.v, g.c, g.e, g.w, g.p = v, c, e, w, pc


def rise(g, P):
    """For every corner: when its piece gets up (0 first, 1 last; low ones before high ones) and how high the piece reaches."""
    ids = np.repeat(np.array(g.p if len(g.p) == len(g.c) else [0] * len(g.c)), 3); _, at = np.unique(ids, return_inverse=True); m = at.max() + 1
    lo, hi = np.full((m, 3), 1e9), np.full((m, 3), -1e9); np.minimum.at(lo, at, P); np.maximum.at(hi, at, P); c = (lo + hi) / 2
    when = .62 * np.clip(c[:, 1] / 5.5, 0, 1) + .38 * (.5 + .25 * np.sin(c[:, 0] * 1.3 + 1) + .25 * np.sin(c[:, 2] * 1.7 + c[:, 0] * .6))
    return np.stack([when, hi[:, 1]], 1)[at].astype("<f4")


def bake(out, blend, nows, pasts, always, lights, info):
    """Ambient occlusion and warm light into vertex colours, then meshes.bin, meshes.json and a .blend file."""
    refine(lights)
    W = {n: np.array(g.v, dtype=np.float64).reshape(-1, 3) + np.array(g.o) for n, g in groups.items()}
    def bvh(names):
        a = np.concatenate([W[n] for n in names]); return BVHTree.FromPolygons([Vector(p) for p in a], [(i, i + 1, i + 2) for i in range(0, len(a), 3)], all_triangles=True)
    trees = {"now": bvh(nows), "past": bvh(pasts), "always": bvh(always)}
    LIGHTS = lights
    rays = []
    for i in range(28):
        u, v = (i + .5) / 28, (i * .618034) % 1; rr = math.sqrt(u); rays.append((rr * math.cos(TAU * v), rr * math.sin(TAU * v), math.sqrt(1 - u)))
    meta, blobout = [], bytearray(); total = 0
    for name, g in groups.items():
        P = W[name]; n = len(P); T = P.reshape(-1, 3, 3)
        N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); L = np.linalg.norm(N, axis=1, keepdims=True); N = N / np.maximum(L, 1e-12)
        era = "past" if name.startswith("past") else "now" if name.startswith("now") else "always"
        free = name.startswith(("keeper", "wheel", "lamp"))
        tr = trees[era]; col = np.zeros((n, 4), np.float32); cache = {}
        for f in range(n // 3):
            nn = Vector(N[f]); cen = T[f].mean(0); u = nn.orthogonal().normalized(); w_ = nn.cross(u); base = g.c[f]; em = g.e[f]
            for k in range(3):
                p = T[f, k] + (cen - T[f, k]) * .06; key = (*(round(q, 2) for q in T[f, k]), *(round(q, 1) for q in N[f]))
                if key not in cache:
                    ao, warm = 1.0, 0.0
                    if not free:
                        o = Vector(p) + nn * .012; s = 0.0
                        for a, b, c in rays:
                            hit = tr.ray_cast(o, u * a + w_ * b + nn * c, 1.3)
                            s += 1 if hit[0] is None else .55 * hit[3] / 1.3
                        ao = (s / len(rays)) ** 1.15
                        if era == "past":
                            for lp, li in LIGHTS:
                                d = Vector(lp) - o; dl = d.length
                                if dl > 4.5: continue
                                d /= dl; nl = nn.dot(d)
                                if nl <= 0 or tr.ray_cast(o, d, dl - .14)[0] is not None and dl > .3: continue
                                warm += li * nl / (1 + 1.1 * dl * dl) * (1 - dl / 4.5)
                    cache[key] = (ao, min(.56, warm))
                ao, warm = cache[key]; q = max(em, warm)
                if g.w[f * 3 + k][1] > 0: ao = max(ao, .85)              # grass is lit like the ground it stands on
                col[f * 3 + k] = [(c * (1 if em > .5 else .22 + .78 * ao)) for c in base] + [q]
        rgb8 = np.clip(np.power(np.clip(col[:, :3], 0, 1), 1 / 2.2) * 255 + .5, 0, 255).astype(np.uint8); a8 = np.clip(col[:, 3:] * 255 + .5, 0, 255).astype(np.uint8)
        pos = (P - np.array(g.o)).astype("<f4"); nor = np.repeat(N, 3, 0); blades = np.array(g.w).reshape(-1, 2)[:, 1] > 0; blades = np.repeat(blades.reshape(-1, 3).any(1), 3); nor[blades] = nor[blades] * .35 + np.array([0, .94, .1]); nor = (nor / np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)).astype("<f4")
        meta.append(dict(name=name, count=n, origin=list(g.o), offset=len(blobout))); blobout += pos.tobytes() + nor.tobytes() + np.concatenate([rgb8, a8], 1).tobytes() + np.array(g.w, "<f4").tobytes() + rise(g, P).tobytes(); total += n // 3
        # the same mesh in Blender, z up
        me = bpy.data.meshes.new(name); pb = P * [1, 1, 1]; me.from_pydata([(x, -z, y) for x, y, z in pb], [], [(i, i + 1, i + 2) for i in range(0, n, 3)])
        at = me.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER'); at.data.foreach_set("color", np.concatenate([np.clip(col[:, :3], 0, 1), np.ones((n, 1), np.float32)], 1).ravel())
        ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
        print(name, n // 3, flush=True)
    os.makedirs(out, exist_ok=True)
    json.dump(dict(meshes=meta, **info), open(f"{out}/meshes.json", "w")); open(f"{out}/meshes.bin", "wb").write(blobout)
    for o in list(bpy.data.objects):
        if o.name in ("Cube", "Light", "Camera"): bpy.data.objects.remove(o)
    bpy.ops.wm.save_as_mainfile(filepath=f"{os.path.abspath(out)}/{blend}.blend", compress=True)
    print("triangles", total, "bytes", len(blobout))
