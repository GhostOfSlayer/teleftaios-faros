"""Makes the game's files out of a bake:  python compose.py n1 BAKE_DIR GAME_DIR
Light can be weighed here without baking again. Colours are written as sqrt(linear / SCALE), see film.gdshader."""
import sys, os, json, importlib, math, zlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
night, B, G = sys.argv[1:4]; os.makedirs(G, exist_ok=True); import bpy; N = importlib.import_module(night); from kit import R, TAU
VIEW = getattr(N, "VIEW", False); SCALE = dict(n=.34, l=3.0, w=3.0, d=2.6); SKY = 1.25; REAL = getattr(N, "real", {})
M = dict(np.load(f"{B}/mesh.npz")); names = sorted({k.rsplit("|", 1)[0] for k in M})
load = lambda z, w: np.load(f"{B}/{z}_{w}.npy").astype('f4')
def up(a, n):
    k = n / a.shape[0]; return a if k == 1 else np.stack([ndimage.zoom(a[:, :, c], k, order=1, mode='nearest', grid_mode=True) for c in range(3)], 2)
def calm(a, have, s=.8):                                     # takes the grain out of soft light, without drinking from the gaps
    w = ndimage.gaussian_filter(have.astype('f4'), s) + 1e-4; return np.stack([ndimage.gaussian_filter(a[:, :, c] * have, s) / w for c in range(3)], 2) * have[:, :, None]
def fill(a, have):                                           # colours run out into the gaps, so that small pictures of the atlas stay clean
    pyr = [(a * have[:, :, None], have.astype('f4'))]
    while pyr[-1][0].shape[0] > 8:
        c, w = pyr[-1]; n = c.shape[0] // 2; c2 = c[:2 * n, :2 * n].reshape(n, 2, n, 2, 3).sum((1, 3)); w2 = w[:2 * n, :2 * n].reshape(n, 2, n, 2).sum((1, 3)); pyr.append((c2 / np.maximum(w2, 1e-6)[:, :, None] * (w2 > 0)[:, :, None], (w2 > 0).astype('f4')))
    out = pyr[-1][0]
    for c, w in pyr[-2::-1]: n = c.shape[0]; b = out.repeat(2, 0).repeat(2, 1); b = np.pad(b, ((0, n - b.shape[0]), (0, n - b.shape[1]), (0, 0)), mode='edge') if b.shape[0] < n else b[:n, :n]; out = np.where(w[:, :, None] > 0, c, b)
    return out
enc = lambda x, k: np.clip(np.sqrt(np.clip(x / SCALE[k], 0, 1)), 0, 1)
lights = {}
def write(name, a, k, small, q=88):
    r = np.random.RandomState(1); v = enc(a[::-1], k) * 255; im = Image.fromarray(np.clip(v + r.uniform(0, 1, v.shape[:2] + (1,)), 0, 255).astype('u1'))
    im.save(f"{G}/{name}.pic", "WEBP", quality=q, method=5); im.resize((small, small), Image.LANCZOS).save(f"{G}/{name}_s.pic", "WEBP", quality=q - 2, method=5)
    print(name, a.shape[0], os.path.getsize(f"{G}/{name}.pic") // 1024, "KB,", small, os.path.getsize(f"{G}/{name}_s.pic") // 1024, "KB")
for z in [q for q in ("out", "room", "now", "always") if q in getattr(N, "SIZES", dict(out=1, room=1, now=1, always=1))]:
    alb = load(z, "albedo"); n = alb.shape[0]; have = alb.sum(2) > 1e-5; half = lambda w: (lambda a: up(calm(a, a.sum(2) > 0), n))(load(z, w))
    if z in ("now", "always"):
        L = load(z, "moon") + half("sky") * SKY; write(f"{z}_n", fill(alb * L, have), "n", n // 2); lights[z, "n"] = L
    if z != "now":
        L = load(z, "key") + half("bounce") * 1.15 + half("dim") * SKY * 1.1; lights[z, "l"] = L; write(f"{z}_l", fill(alb * L, have), "n" if VIEW else "l", n // 2)
        clean = lambda a: np.stack([np.minimum(a[:, :, c], ndimage.median_filter(a[:, :, c], 3) * 1.12 + .002) for c in range(3)], 2)      # sparks of the bake
        W = alb * (clean(load(z, "warm")) if load(z, "warm").shape[0] == n else half("warm"))
        if z in ("out", "room"): W = W + up(load(z, "emit"), n)
        k = 1 if z == "room" else 4; W = fill(W, have); W = W.reshape(n // k, k, n // k, k, 3).mean((1, 3)) if k > 1 else W; write(f"{z}_w", W, "w", W.shape[0] // 2, 86)
        lights[z, "d"] = half("day"); D = fill(alb * lights[z, "d"], have); D = D.reshape(n // 2, 2, n // 2, 2, 3).mean((1, 3)); write(f"{z}_d", D, "d", n // 4, 84)

def ground_light(z, k, groups):
    P, V = [], []
    for key in names:
        n, zz, th = key.split("|")
        if n not in groups or zz != z or th == "1": continue
        p = M[key + "|pos"].reshape(-1, 3, 3); u = M[key + "|uv"].reshape(-1, 3, 2); nn = M[key + "|nor"].reshape(-1, 3, 3).mean(1)[:, 1] > .6; P.append(p.mean(1)[nn]); L = lights[z, k]; s = L.shape[0]; q = np.clip((u.mean(1)[nn] * s).astype(int), 0, s - 1); V.append(L[q[:, 1], q[:, 0]])
    P, V = np.concatenate(P), np.concatenate(V); t = cKDTree(P * (1, 2, 1)); return lambda x: V[t.query(x * (1, 2, 1), k=6)[1]].mean(1)

# ground that the bake left out because it lies under paving: one sees it between the stones
from kit import groups
for g_ in [n for n in groups if n.endswith("_ground") and not VIEW]:
    z = "out" if g_[0] == "p" else "now"; key = f"{g_}|{z}|0"
    if key not in names: continue
    F = np.concatenate([v[np.array([(q[0], q[i], q[i + 1]) for q in f for i in range(1, len(q) - 1)])] for v, f, *_ in groups[g_].parts]); have_ = M[key + "|pos"].reshape(-1, 3, 3).mean(1); lost = cKDTree(have_).query(F.mean(1))[0] > .012; F = F[lost]; print(g_, "under the paving", len(F))
    if not len(F): continue
    P_ = F.reshape(-1, 3); k2 = f"{g_}|{z}|1"; names.append(k2); M[k2 + "|pos"] = P_; M[k2 + "|nor"] = np.tile((0., 1., 0.), (len(P_), 1)); M[k2 + "|pid"] = np.full(len(P_), M[key + "|pid"][0]); M[k2 + "|air"] = np.zeros(len(P_)); M[k2 + "|c_albedo"] = np.tile((.16, .135, .10), (len(P_), 1))
    for k, w in ((("n", "moon"),) if z == "now" else (("l", "key"), ("d", "day"))): M[k2 + "|c_" + w] = ground_light(z, k, (g_,))(P_) * .5
# ---------------------------------------------------------------- meshes, welded
ids = {}; pieces = []                                       # every piece that can fly: see film.gd
def piece_table(pos, pid, group):
    for p in np.unique(pid):
        q = pos[pid == p]; lo, hi = q.min(0), q.max(0); c = (lo + hi) / 2; size = (hi - lo).max(); thing = group not in ("past_ground", "past_letter") and group not in REAL
        up_ = N.floor_at(c); h = max(0, c[1] - up_); flat = hi[1] < up_ + .10
        held = N.held(c)                                     # what holds up earth stands there as soon as the light does: behind it there is nothing
        kind = 0 if not thing or flat or held else 2 if size > 2.0 else 1; d = np.array((R.gauss(0, 1.0), 0, R.gauss(0, .8) + .5)); x, z = c[0] + d[0] * (.4 + .35 * h), c[2] + d[2] * (.4 + .3 * h)
        for hx0, hx1, hb, hf in N.ROOMS:
            if kind == 1 and hx0 < c[0] < hx1 and hb < c[2] < hf + 1: x = min(max(x, hx0 - 1.2), hx1 + 1.2); z = min(max(z, hb + .4), hf + 1.6)
        when = min(1, .62 * min(h / 3.9, 1) + .30 * R.random() * (.5 + .5 * min(1, h)) + .06 * min([1.5] + [abs(c[0] - (a + b) / 2) / 5 for a, b, _, _ in N.ROOMS])); rest = (x - c[0], up_ + .06 + .22 * R.random() - c[1], z - c[2]); a = np.array((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))); a /= np.linalg.norm(a)
        ids[group, p] = len(pieces); pieces.append([*c, when, *rest, R.uniform(1.2, 3.6) * min(1, .45 / size) * R.choice((-1, 1)), *a, kind])
blob = bytearray(); meta = []
def put(a, t): a = np.ascontiguousarray(a.astype(t)); o = len(blob); blob.extend(a.tobytes()); return o
enc8 = lambda c, k: np.concatenate([(enc(c, k) * 255 + .5).astype('u1'), np.full((len(c), 1), 255, 'u1')], 1)
for key in names:
    n, z, th = key.split("|"); g = lambda a: M[key + "|" + a]; pos = g("pos") * ((-1, 1, -1) if n in getattr(N, "TURNED", ()) else (1, 1, 1)); count = len(pos); past = n.startswith("past"); moving = n in N.MOVING or n in REAL
    if past: piece_table(pos + np.array(json.load(open(f"{B}/info.json"))["origins"][n]), g("pid"), n if not moving else n)
    id_ = np.array([ids[n, p] for p in g("pid")], 'f4') if past else np.zeros(count, 'f4')
    cols = [np.round(pos, 4), np.round(g("nor") * ((-1, 1, -1) if n in getattr(N, "TURNED", ()) else (1, 1, 1)), 2), id_[:, None], np.round(g("air"), 3)[:, None]]
    if th == "1":
        c = lambda w: (lambda e: M[e] if e in M else np.zeros((count, 3)))(key + "|c_" + w); alb = c("albedo")
        NI = alb * (c("moon") + c("sky") * SKY); LI = alb * (c("key") + c("bounce") * 1.15 + c("dim") * SKY * 1.1); W = alb * c("warm") + c("emit"); D = alb * c("day")
        if VIEW: a, b = enc8(NI if z == "always" else LI, "n"), enc8(D, "d"); a[:, 3] = (enc(W, "w").max(1) * 255).astype('u1')
        elif z == "now": a, b = enc8(NI, "n"), enc8(NI, "n")
        elif z == "always": a, b = enc8(NI, "n"), enc8(LI, "l")
        else: a, b = enc8(LI, "l"), enc8(D, "d"); a[:, 3] = (enc(W, "w").max(1) * 255).astype('u1')
        cols += [a // 6, b // 6]
    else: cols += [np.round(g("uv"), 5)]
    K = np.concatenate([x.reshape(count, -1).astype('f4') for x in cols], 1); _, first, inv = np.unique(K.view([('', 'f4')] * K.shape[1]).ravel(), return_index=True, return_inverse=True); nv = len(first)
    ix = inv.reshape(-1, 3)[:, ::-1]; ok = (ix[:, 0] != ix[:, 1]) & (ix[:, 1] != ix[:, 2]) & (ix[:, 0] != ix[:, 2]); ix = ix[ok]   # Godot's front faces are clockwise
    # cut into strips from left to right, so that the game leaves out those that the beam or the eye does not reach
    x0 = json.load(open(f"{B}/info.json"))["origins"][n][0]; wx = pos[first][:, 0] + x0; px = np.array([pieces[int(i)][0] for i in id_[first]]) if past else None
    strip = np.floor(((px[ix[:, 0]] if past else wx[ix].mean(1)) + 60) / getattr(N, "STRIP", 2.6)).astype(int) if len(ix) > 1500 and not moving and n != "lamp" else np.zeros(len(ix), int)
    for s_ in np.unique(strip):
        iy = ix[strip == s_]; use, flat_ = np.unique(iy, return_inverse=True); iy = flat_.reshape(-1, 3); f_ = first[use]
        m = dict(name=n, zone=z, thin=th == "1", verts=len(use), tris=len(iy), index=put(iy.ravel(), '<i4'), pos=put(np.round(pos[f_] * 2048) / 2048, '<f4'), nor=put(np.round(cols[1][f_] * 32) / 32, '<f4'), uv2=put(np.stack([id_[f_], g("air")[f_]], 1), '<f4'))
        if len(np.unique(strip)) > 1: m.update(x0=round(float(wx[use].min()), 2), x1=round(float(wx[use].max()), 2))
        if th == "1": m.update(c0=put(a[f_], 'u1'), c1=put(b[f_], 'u1'))
        else: u = g("uv")[f_]; m.update(uv=put(np.stack([u[:, 0], 1 - u[:, 1]], 1), '<f4'))
        meta.append(m)
# the stones of the walls: they fly together in the first light and then vanish under the plaster. Lit by the shader, not baked.
import kit
ps = kit.Group("stones"); n0 = len(pieces); N.wall_stones(ps); P, Nn, U, C, I = [], [], [], [], []; o = 0
for v, f, mt, t, pid, *_ in ps.parts:
    piece_table(v, np.zeros(len(v), int), f"stones{pid}"); k = len(pieces) - 1; pieces[k][3] = min(.62, pieces[k][3] * .8); pieces[k][11] = 1
    tr = np.array([(q[0], q[i], q[i + 1]) for q in f for i in range(1, len(q) - 1)]); fn = np.cross(v[tr[:, 1]] - v[tr[:, 0]], v[tr[:, 2]] - v[tr[:, 0]]); vn = np.zeros_like(v); [np.add.at(vn, tr[:, j], fn) for j in range(3)]; vn /= np.linalg.norm(vn, axis=1, keepdims=True)
    P.append(v); Nn.append(vn); U.append(np.full((len(v), 2), (k, 0))); C.append(np.tile((*[min(1, x * .42) for x in t], 1), (len(v), 1))); I.append(tr[:, ::-1] + o); o += len(v)
if P: P, Nn, U, C, I = map(np.concatenate, (P, Nn, U, C, I)); c8 = (np.sqrt(C) * 255).astype('u1'); meta.append(dict(name="past_stones", zone="stones", thin=True, verts=len(P), tris=len(I), index=put(I.ravel(), '<i4'), pos=put(P, '<f4'), nor=put(Nn, '<f4'), uv2=put(U, '<f4'), c0=put(c8, 'u1'), c1=put(c8, 'u1')))

# ---------------------------------------------------------------- grass: each tuft takes the light of the ground it stands on
T = np.array(json.load(open(f"{B}/grass.json"))); xyz = T[:, :3]; ln = ground_light(*(("always", "n", ("always_ground",)) if VIEW else ("now", "n", ("now", "now_ground"))))(xyz); ll = ln * 8 if VIEW else ground_light("out", "l", ("past", "past_ground"))(xyz)
r = np.random.RandomState(4); T = np.concatenate([T, (ln @ [.3, .5, .2])[:, None], (ll @ [.6, .35, .05])[:, None], r.rand(len(T), 1)], 1); T = T[r.permutation(len(T))]
meta_g = dict(grass=len(T), grass_at=put(T, '<f4'))

# ---------------------------------------------------------------- how deep the sea is round the island
from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
s = rs.EmbreeScene(); V = np.concatenate([M[k + "|pos"] for k in names if k.startswith(("always|", "always_ground|", "past_ground|", "bed|")) and k.endswith("|0")]).reshape(-1, 3, 3); TriangleMesh(s, V.astype('f4'))
SE = getattr(N, "SEA", dict(x0=-15., z0=-12.5, w=35., h=24.5)); w, h = (320, 224) if SE["w"] < 40 else (448, 224); gx, gz = np.meshgrid(SE["x0"] + (np.arange(w) + .5) * SE["w"] / w, SE["z0"] + (np.arange(h) + .5) * SE["h"] / h); o = np.stack([gx.ravel(), np.full(w * h, 12.), gz.ravel()], 1).astype('f4'); d = np.tile((0, -1, 0), (w * h, 1)).astype('f4'); dist = s.run(o, d, query='DISTANCE'); hit = np.where(dist < 1e6, 12 - dist, -6.).reshape(h, w)
for y0, name in ((SE.get("y", -.85), "shore"), (SE.get("low"), "shore_low")):
    if y0 is None: continue
    yy = np.clip(hit, y0 - 3.15, y0 + 1.85); far = ndimage.distance_transform_edt(yy < y0) * (SE["w"] / w); deep = np.where(yy < y0, np.minimum(y0 - yy, far * .85), y0 - yy); deep = ndimage.gaussian_filter(deep, .7)
    if hasattr(N, "SHORE_WITH"):                             # the island of another bake stands in the same sea
        f, (ax, az, aw, ah) = N.SHORE_WITH; q = np.asarray(Image.open(f"{os.path.dirname(os.path.abspath(G))}/{f}/shore.pic").convert("L"), "f4") / 255 * 5 - 1; u, v_ = (gx - ax) / aw * q.shape[1] - .5, (gz - az) / ah * q.shape[0] - .5; e = np.maximum(0, np.maximum(np.maximum(ax - gx, gx - ax - aw), np.maximum(az - gz, gz - az - ah))); deep = np.minimum(deep, ndimage.map_coordinates(q, [v_, u], order=1, mode="nearest") + e * .8)
    Image.fromarray(np.clip((deep + 1) / 5 * 255, 0, 255).astype('u1')).save(f"{G}/{name}.pic", "WEBP", lossless=True)
pt = np.array(pieces, '<f4'); pw = 192; ph = math.ceil(len(pt) * 3 / pw); flat = np.zeros((ph * pw, 4), '<f4'); flat[:len(pt) * 3] = pt.reshape(-1, 3, 4) if False else np.stack([pt[:, 0:4], pt[:, 4:8], pt[:, 8:12]], 1).reshape(-1, 4)
po = put(flat, '<f4'); info = json.load(open(f"{B}/info.json"))
json.dump(dict(**info, view=VIEW, rooms=N.ROOMS, glow=getattr(N, "GLOW", []), floor=getattr(N, "FLOOR_Y", 1.4), size=len(blob), scale=SCALE, meshes=meta, pieces=dict(w=pw, h=ph, at=po, count=len(pt)), **meta_g), open(f"{B}/film.json", "w")); open(f"{B}/film.raw", "wb").write(bytes(blob))     # tools/pack_film.gd makes film.bin of it
print("vertices", sum(m["verts"] for m in meta), "triangles", sum(m["tris"] for m in meta), "pieces", len(pieces), "bin", len(blob) // 1024, "KB"); [print("  ", m["name"], m["zone"], m["thin"], m["verts"], m["tris"]) for m in meta]
