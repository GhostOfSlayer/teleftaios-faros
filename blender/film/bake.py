"""Bakes the light of the film into a night:  python bake.py n1 OUT [scale] [samples]
Writes OUT/*.npy, one float image for each atlas and each light, and OUT/mesh.npz. compose.py makes the game's files out of them.

Atlases:  out (what the lamp brings back), room (the same, indoors), now (what is left), always (both times, so it is lit twice).
"""
import sys, os, importlib, json, time, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np, scene
from scipy import ndimage
from scene import Z
night, OUT = sys.argv[1:3]; SC = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0; SP = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
os.makedirs(OUT, exist_ok=True); S = scene.start(); N = importlib.import_module(night); from kit import groups
T0 = time.time(); say = lambda *a: print(f"[{time.time() - T0:6.0f}]", *a, flush=True)
SIZE = getattr(N, "SIZES", dict(out=4096, room=3072, now=4096, always=3072))
VIEW = getattr(N, "VIEW", False)                             # the last picture: no beam, both times under the same moon
MOVING = tuple(N.MOVING) + ("lamp",); REAL = getattr(N, "real", {})
# what moves far from where it was drawn is baked out of the way of everything else, over a piece of bare ground
AWAY = {}
for n, w in REAL.items():
    if n in groups: AWAY[n] = (400. + 40. * sorted(set(REAL.values())).index(w), w[1], 0.)
at = lambda n: np.array(AWAY.get(n, groups[n].o), float)
era = lambda n: "past" if n.startswith("past") else "now" if n.startswith("now") else "always"

# ---------------------------------------------------------------- what can ever be seen
from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
def soup(names):
    P = []
    for n in names:
        for v, f, *_ in groups[n].parts:
            v = v + at(n); q = np.array([(a[0], a[i], a[i + 1]) for a in f for i in range(1, len(a) - 1)]); P.append(v[q])
    return np.concatenate(P).astype('f4')
def seen(part, o, tests):
    """One bool for each face: does any eye see a part of it?"""
    v, f = part[0] + np.array(o), part[1]; c = np.array([v[list(q)].mean(0) for q in f]); k = np.array([v[list((q * 2)[:4])] for q in f]); pts = np.concatenate([c[:, None], k * .86 + c[:, None] * .14], 1)
    nn = np.array([np.cross(v[list(q)], np.roll(v[list(q)], -1, 0)).sum(0) for q in (np.asarray(q) for q in f)]); big = np.linalg.norm(nn, axis=1) > .0024; nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-12)
    ok = np.zeros(len(f), bool); E = np.array(N.EYES, 'f4')
    for e in E:
        todo = ~ok & (((e - c) * nn).sum(1) > -.05 * np.linalg.norm(e - c, axis=1))
        if not todo.any(): continue
        p = (pts[todo] + nn[todo][:, None] * .012).reshape(-1, 3); d = e - p; free = np.zeros(len(p), bool)
        for t in tests: free |= t.run(p.astype('f4'), d.astype('f4'), query='OCCLUDED') < 0
        ok[np.where(todo)[0][free.reshape(-1, 5).any(1)]] = True
    if ok.any() and len(f) < 900:                            # and what touches it: a camera stands between the eyes too
        near = np.zeros(len(v), bool); [near.__setitem__(list(q), True) for q, s in zip(f, ok) if s]; ok |= big & np.array([near[list(q)].any() for q in f])
    return ok
def tracer(names): s = rs.EmbreeScene(); TriangleMesh(s, soup(names)); return s
al = [n for n in groups if era(n) == "always"]; pa = [n for n in groups if era(n) == "past" and groups[n].parts]; no = [n for n in groups if era(n) == "now"]; solid = lambda l: [n for n in l if n not in MOVING and n not in REAL]; al_ = solid(al)
closed, opened, ruin, ruin_open = tracer(al_ + solid(pa)), tracer(al_ + [n for n in solid(pa) if n != "past_cut"]), tracer(al_ + solid(no)), tracer(al_ + [n for n in solid(no) if n != "now_cut"])
keep = {}                                                   # (group, zone, thin) -> pieces that stay
hidden = {}
for n, g in groups.items():
    tests = {"past": [closed] + ([opened] if n != "past_cut" else []), "now": [ruin] + ([ruin_open] if n != "now_cut" else []), "always": [closed, opened, ruin]}[era(n)]
    for p in g.parts:
        v, f, m, t, pid, w, th, k = p; zn = ("out" if n in REAL or n == "past_cut" and getattr(N, "CUT_OUT", False) else N.zone((v + np.array(g.o)).mean(0))) if era(n) == "past" else "always" if VIEW else era(n)
        if not th and n not in MOVING and n not in REAL and not (n.endswith("ground") and not os.environ.get("OLD_GROUND")): ok = seen(p, g.o, tests)
        else: ok = np.ones(len(f), bool)
        a, b = [q for q, s in zip(f, ok) if s], [q for q, s in zip(f, ok) if not s]
        if a: keep.setdefault((n, zn, th), []).append((v, a, m, t, pid, w, th, k))
        if b: hidden.setdefault(n, []).append((v, b, m, t, pid, w, th, k))
tri = lambda ps: sum(len(q) - 2 for p in ps for q in p[1]); say("seen", sum(tri(p) for p in keep.values()), "never seen", sum(tri(p) for p in hidden.values()))

# ---------------------------------------------------------------- objects, and a place on the atlas for each face
obs, shade = {}, {"past": [], "now": [], "always": []}
for (n, zn, th), ps in keep.items(): obs[n, zn, th] = scene.mesh_of(f"{n}|{zn}|{int(th)}", ps, at(n), N.ground_mask if n.endswith("ground") else None); shade[era(n)].append(obs[n, zn, th])
for n, ps in hidden.items(): shade[era(n)].append(scene.mesh_of(n + "|hidden", ps, groups[n].o, N.ground_mask if n.endswith("ground") else None))
tufts = N.grass(getattr(N, "GRASS", 6500)); shade["past"].append(scene.grass_object("grass1", tufts, True)); shade["now"].append(scene.grass_object("grass0", tufts, False))
if AWAY:
    from kit import Group, lathe
    for x in sorted({a[0] for a in AWAY.values()}): G = Group(f"away{int(x)}"); lathe(G, (x, -.02, 0), [(9, 0), (.001, .002)], ("plain", (.30, .27, .20)), 40); shade["always"].append(scene.mesh_of(G.name, G.parts, (0, 0, 0))); del groups[G.name]
json.dump(tufts, open(f"{OUT}/grass.json", "w"))
def select(l):
    bpy.ops.object.select_all(action='DESELECT')
    for o in l: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = l[0]
sets = {z: [o for (n, q, th), o in obs.items() if q == z and not th] for z in SIZE}
LAYOUT = f"{OUT}/layout.npz"; kept = np.load(LAYOUT) if os.path.exists(LAYOUT) else None
for z, l in sets.items():
    for o in l: o.data.uv_layers.new(name="UV")
    if kept is not None:
        for o in l: o.data.uv_layers[0].data.foreach_set("uv", kept[o.name])
        continue
    small = [o for o in l if "ground" not in o.name]; select(small); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0., scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT'); say(z, "unwrapped")
    for o in l:
        if "ground" in o.name:                              # laid out along the slope, so that the cliffs are not stretched
            vi = np.zeros(len(o.data.loops), 'i4'); o.data.loops.foreach_get("vertex_index", vi); co = np.zeros(len(o.data.vertices) * 3, 'f4'); o.data.vertices.foreach_get("co", co); co = co.reshape(-1, 3); st = np.sort(np.unique(np.round(co[:, 0], 3))); st = np.median(np.diff(st)); ij = np.round((co[:, :2] - co[:, :2].min(0)) / st).astype(int); H = np.full(ij.max(0) + 1, np.nan); H[ij[:, 0], ij[:, 1]] = co[:, 2]
            o.data.calc_loop_triangles(); tv = np.zeros(len(o.data.loop_triangles) * 3, 'i4'); o.data.loop_triangles.foreach_get("vertices", tv); tv = tv.reshape(-1, 3)
            for sigma in (1.5, 2.5, 4., 7., 12., 25.):         # smoother until no part of it lies over another
                uv2 = []
                for ax in (0, 1):
                    d = np.diff(H, axis=ax); L = np.sqrt(np.where(np.isnan(d), 0, d) ** 2 + st * st); L = ndimage.gaussian_filter(L, sigma); C = np.concatenate([np.zeros_like(np.take(L, [0], ax)), np.cumsum(L, ax)], ax); C = C - np.take(C, [C.shape[ax] // 2], ax); uv2.append(C[ij[:, 0], ij[:, 1]])
                q = np.stack(uv2, 1)[tv]; e1, e2 = q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]; area = e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]; bad = (area * np.sign(np.median(area)) < .15 * st * st).mean()
                if bad < 2e-4: break
            say(o.name, "smoothed by", sigma, "folded", round(float(bad), 5))
            o.data.uv_layers[0].data.foreach_set("uv", (np.stack(uv2, 1)[vi] * .025 + .5).astype('f4').ravel())
    select(l); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    for o in l:
        k = np.zeros(len(o.data.polygons), 'f4'); o.data.attributes["wgt"].data.foreach_get("value", k); ls = np.zeros(len(k), 'i4'); o.data.polygons.foreach_get("loop_total", ls); u = np.zeros(len(o.data.loops) * 2, 'f4'); o.data.uv_layers[0].data.foreach_get("uv", u); u = u.reshape(-1, 2) * np.repeat(k * (.85 if "ground" in o.name else 1), ls)[:, None]; o.data.uv_layers[0].data.foreach_set("uv", u.ravel())
    select(l); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, rotate_method='CARDINAL', margin_method='FRACTION', margin=2.5 / SIZE[z], shape_method='CONVEX'); bpy.ops.object.mode_set(mode='OBJECT')
    ar = 0; a3 = 0
    for o in l:
        o.data.calc_loop_triangles(); lt = np.zeros(len(o.data.loop_triangles) * 3, 'i4'); o.data.loop_triangles.foreach_get("loops", lt); u = np.zeros(len(o.data.loops) * 2, 'f4'); o.data.uv_layers[0].data.foreach_get("uv", u); q = u.reshape(-1, 2)[lt].reshape(-1, 3, 2); d1, d2 = q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]; ar += np.abs(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]).sum() / 2; t = np.zeros(len(o.data.loop_triangles), 'f4'); o.data.loop_triangles.foreach_get("area", t); a3 += t.sum()
    say(z, "packed, used", round(float(ar), 3), "surface m2", round(float(a3), 1), "pixels a metre", round(math.sqrt(ar / a3) * SIZE[z]))

# ---------------------------------------------------------------- what an older run spoiled: its margins ran over the pieces of other objects
from PIL import Image, ImageDraw
PATCH = bool(os.environ.get("PATCH"))                       # only the faces near another object are baked, into the pictures that are there
def raster(size, tris, val): im = Image.new("I", (size, size), -1); D = ImageDraw.Draw(im); [D.polygon([tuple(a) for a in t], fill=int(v)) for t, v in zip((tris * size).tolist(), val)]; return np.array(im)
class Spoiled:
    def __init__(s, l, size):
        U, L3, ob, po, base, pb = [], [], [], [], 0, 0
        for k, o in enumerate(l):
            me = o.data; n = len(me.loops); u = np.zeros(n * 2, 'f4'); me.uv_layers[0].data.foreach_get("uv", u); me.calc_loop_triangles(); nt = len(me.loop_triangles); t = np.zeros(nt * 3, 'i8'); me.loop_triangles.foreach_get("loops", t); f = np.zeros(nt, 'i4'); me.loop_triangles.foreach_get("polygon_index", f); U.append(u.reshape(-1, 2)); L3.append(t.reshape(-1, 3) + base); ob.append(np.full(nt, k)); po.append(f + pb); base += n; pb += len(me.polygons)
        s.l, s.U, s.L3, ob, po = l, np.concatenate(U), np.concatenate(L3), np.concatenate(ob), np.concatenate(po); s.q = s.U[s.L3]; I = raster(size, s.q, ob); hi = ndimage.maximum_filter(I, 19); lo = ndimage.minimum_filter(np.where(I < 0, 999, I), 19); bad = (I >= 0) & ((hi != I) | (lo != I)); T = raster(size, s.q, np.arange(len(ob))); m = np.zeros(len(ob), bool); m[np.unique(T[bad])] = True
        c = (s.q.mean(1) * size).astype(int).clip(0, size - 1); m |= bad[c[:, 1], c[:, 0]]; s.mine = np.isin(po, np.unique(po[m])); s.maps = {}; say("spoiled", round(float(bad.sum() / (I >= 0).sum()), 4), "faces to bake", int(s.mine.sum()), "of", len(ob))
        s.loops = np.zeros(len(s.U), bool); s.loops[s.L3[s.mine].ravel()] = True
    def put(s, U):
        k = 0
        for o in s.l: n = len(o.data.loops); o.data.uv_layers[0].data.foreach_set("uv", U[k:k + n].astype('f4').ravel()); k += n
    def merge(s, was, new, size):
        if size not in s.maps: a, b = raster(size, s.q[s.mine], np.ones(s.mine.sum())) > 0, raster(size, s.q[~s.mine], np.ones((~s.mine).sum())) > 0; s.maps[size] = (a & ~b, a | b)
        mine, all_ = s.maps[size]; was[mine] = new[mine]; return spread(np.where(all_[:, :, None], was, -1), size)
def spread(a, size):
    """What was not baked takes the colour of the nearest dot that was, as far as a piece of another thing could be."""
    no = a[:, :, 0] < 0
    if no.all(): return np.zeros_like(a)
    d, (y, x) = ndimage.distance_transform_edt(no, return_indices=True); a = a[y, x]; a[d > max(3, size // 400)] = 0; return a
if kept is None: np.savez_compressed(LAYOUT, **{o.name: (lambda b: (o.data.uv_layers[0].data.foreach_get("uv", b), b)[1])(np.zeros(len(o.data.loops) * 2, 'f4')) for l in sets.values() for o in l})
patch = {z: Spoiled(l, SIZE[z]) for z, l in sets.items() if len(l) > 1 and z in os.environ.get("ZONES", z)} if PATCH else {}
for p in patch.values(): p.put(np.where(p.loops[:, None], p.U, -5.))

# ---------------------------------------------------------------- light
lights = {k: [] for k in ("moon", "key", "warm", "sun")}
lights["moon"].append(scene.sun("moon", scene.MOON, (.34, .45, .60), 1., 1.2)); lights["key"].append(scene.sun("key", scene.MOON, (.34, .45, .60), 1., 1.2) if VIEW else scene.sun("key", scene.Vector(getattr(N, "KEY", scene.LAMPDIR)).normalized(), (1, .66, .30), 8.6, 1.3)); lights["sun"].append(scene.sun("sun", scene.SUNRISE, (1., .56, .26), 7.5, 2.0))
for p, w, r in N.LIGHTS: lights["warm"].append(scene.lamp(p, w, r))
def lit(*on, sky=0.):
    for k, l in lights.items():
        for o in l: o.hide_render = k not in on
    scene.sky(max(sky, 0), ) if sky >= 0 else scene.dawn_sky(1.)
def era_on(*on):
    for k, l in shade.items():
        for o in l: o.hide_render = k not in on
slots = {}
for k, m in scene.made.items(): n = m.node_tree.nodes.new('ShaderNodeTexImage'); slots[k] = n; m.node_tree.nodes.active = n
S.render.bake.use_clear = False                              # one object after another, so nothing may be drawn round the pieces
def bake(z, what, size, spp, kind='DIFFUSE', flt={'DIRECT', 'INDIRECT'}):
    """The same light on the atlas and on the corners of the thin things. What an earlier run has finished is not baked again."""
    done = f"{OUT}/{z}_{what}_thin.npz"; thin = [o for (n, q, th), o in obs.items() if q == z and th and not o.hide_render]
    fix = patch.get(z)
    if os.path.exists(done):
        d = np.load(done)
        for o in thin: o.data.color_attributes.new(what, 'FLOAT_COLOR', 'CORNER').data.foreach_set("color", d[o.name].astype('f4'))
        if not fix: return say(z, what, "was there")
    size = int(size * SC); im = bpy.data.images.new("b", size, size, alpha=False, float_buffer=True)
    for n in slots.values(): n.image = im
    S.cycles.samples = max(1, int(spp * SP)); S.render.bake.target = 'IMAGE_TEXTURES'; S.render.bake.margin = 0; im.pixels.foreach_set(np.full(size * size * 4, -1, 'f4'))
    kw = dict(type=kind) if kind != 'DIFFUSE' else dict(type=kind, pass_filter=flt)
    select([o for o in sets[z] if not o.hide_render]); bpy.ops.object.bake(**kw); a = np.empty(size * size * 4, 'f4'); im.pixels.foreach_get(a)
    a = a.reshape(size, size, 4)[:, :, :3]; a = spread(a, size); bpy.data.images.remove(im)
    if fix: np.save(f"{OUT}/{z}_{what}.npy", fix.merge(np.load(f"{OUT}/{z}_{what}.npy").astype('f4'), a, size).astype('f2')); return say(z, what, "patched")
    np.save(f"{OUT}/{z}_{what}.npy", a.astype('f2'))
    if thin:
        S.render.bake.target = 'VERTEX_COLORS'; S.cycles.samples = max(1, int(spp * SP * 1.5))
        for o in thin:
            at = o.data.color_attributes.get(what) or o.data.color_attributes.new(what, 'FLOAT_COLOR', 'CORNER'); o.data.color_attributes.active_color = at
        select(thin); bpy.ops.object.bake(**kw)
    np.savez(done, **{o.name: (lambda b: (o.data.color_attributes[what].data.foreach_get("color", b), b.astype('f2'))[1])(np.zeros(len(o.data.loops) * 4, 'f4')) for o in thin})
    say(z, what, size)
COLOR, DIRECT, BOUNCE, ALL = {'COLOR'}, {'DIRECT'}, {'INDIRECT'}, {'DIRECT', 'INDIRECT'}
def night_side(z):
    era_on("always", "now"); s = SIZE[z]
    lit("moon"); bake(z, "moon", s, 10, flt=DIRECT); lit(sky=1.); bake(z, "sky", s // 2, 56, flt=ALL)
def lamp_side(z):
    era_on("always", "now" if VIEW and z == "always" else "past"); s = SIZE[z]
    lit("key"); bake(z, "key", s, 12, flt=DIRECT); bake(z, "bounce", s // 2, 56, flt=BOUNCE); lit(sky=1.); bake(z, "dim", s // 4, 48, flt=ALL); lit("warm"); bake(z, "warm", s // 2, 150 if z == "room" else 40, flt=ALL); lit("sun", sky=-1)
    for o in shade["past"]: o.hide_render = z == "room" and o.name.startswith("past_cut")          # the room is only ever seen cut open
    bake(z, "day", s // 2, 48, flt=ALL)
for z in SIZE:
    era_on("always", "now" if z in ("now", "always") else "past"); lit("key"); bake(z, "albedo", SIZE[z], 6, flt=COLOR)
    if z in ("out", "room"): bake(z, "emit", SIZE[z] if z == "room" else SIZE[z] // 2, 4, kind='EMIT')
    if z in ("now", "always"): night_side(z)
    if z != "now": lamp_side(z)

# ---------------------------------------------------------------- meshes
out = {}
for p in patch.values(): p.put(p.U)
for (n, z, th), o in obs.items():
    me = o.data; me.calc_loop_triangles(); nl = len(me.loops); nt = len(me.loop_triangles); g = lambda c, a, k, t='f4': (lambda b: (c.foreach_get(a, b), b.reshape(-1, k) if k > 1 else b)[1])(np.zeros(len(c) * k, t))
    vi = g(me.loops, "vertex_index", 1, 'i4'); lt = g(me.loop_triangles, "loops", 3, 'i4'); pf = g(me.loop_triangles, "polygon_index", 1, 'i4'); key = f"{n}|{z}|{int(th)}|"; r = lt.ravel()
    out[key + "pos"] = (g(me.vertices, "co", 3) @ Z)[vi][r] - at(n); out[key + "nor"] = (g(me.corner_normals, "vector", 3) @ Z)[r]; out[key + "pid"] = np.repeat(g(me.attributes["pid"].data, "value", 1, 'i4')[pf], 3); out[key + "air"] = g(me.attributes["air"].data, "value", 1)[vi][r]
    if th:
        for a in me.color_attributes:
            if a.name not in ("Tint", "Grain", "Mask"): out[key + "c_" + a.name] = g(a.data, "color", 4)[r][:, :3]
    else: out[key + "uv"] = g(me.uv_layers[0].data, "uv", 2)[r]
np.savez_compressed(f"{OUT}/mesh.npz", **out); json.dump(dict(origins={n: list(REAL.get(n, g.o)) for n, g in groups.items()}, sea=getattr(N, "SEA", None), **N.INFO), open(f"{OUT}/info.json", "w"))
bpy.ops.wm.save_as_mainfile(filepath=f"{os.path.abspath(OUT)}/{night}.blend", compress=True); say("done")
