"""The keeper, the cat and the wheel for the nights of the film:  python actors.py GAME_DIR
Coordinates are each part's own, as scripts/keeper.gd expects them. Writes actors.json and actors.bin."""
import sys, os, json, zlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy
from kit import *
G = sys.argv[1]; P = lambda *c: ("plain", c)
COAT, COAT2, WOOL, SKIN, HAIR, BRASS, LEATHER = P(.050, .080, .120), P(.036, .058, .088), P(.47, .095, .06), P(.52, .30, .20), P(.62, .595, .55), P(.62, .42, .15), P(.060, .045, .036)

body = Group("keeper_body")
def skirt(r, k): return lambda a, y: r
V, Q, S, rows = [], [], 44, [(.290, .125), (.296, .135), (.290, .20), (.268, .30), (.240, .42), (.220, .52), (.205, .60), (.196, .66), (.180, .72), (.150, .775), (.118, .81), (.095, .825)]
for j, (r, y) in enumerate(rows):                            # the coat: folds that open towards the hem, closed at the front
    for i in range(S): a = i * TAU / S; fold = .020 * smooth(.62, .15, y) * math.sin(a * 7 + 1.2 * math.sin(a * 2)) + .007 * n3(math.cos(a) * 3, y * 6, math.sin(a) * 3); k = r + fold; V.append((math.cos(a) * k * 1.04, y, math.sin(a) * k * .94 + .012 * smooth(.3, .6, y)))
for j in range(len(rows) - 1):
    for i in range(S): b = (i + 1) % S; Q.append((j * S + i, (j + 1) * S + i, (j + 1) * S + b, j * S + b))
body.add(V, Q, COAT); lathe(body, (0, .13, 0), [(.285, 0), (.001, .03)], COAT2, 30)
tube(body, [(.030, .15, .290), (.030, .30, .268), (.030, .45, .236), (.030, .60, .205), (.028, .70, .180)], .006, COAT2, 6)
for k in range(4): y = .34 + .105 * k; ball(body, (-.022, y, np.interp(y, [.1, .42, .72], [.300, .246, .182])), .0165, BRASS, 1, sz=.5, sub=2); 
for s in (-1, 1): rbox(body, (s * .125, .40, .232), (.10, .022, .018), COAT2, rotm(-.12, s * .42, 0), .006, weight=1)
lathe(body, (0, .775, .004), [(.135, 0), (.170, .025), (.172, .065), (.150, .10), (.115, .112)], WOOL, 30, wob=.10); lathe(body, (0, .755, .004), [(.150, 0), (.182, .022), (.178, .055), (.150, .075)], WOOL, 30, wob=.12)      # the scarf, twice round
with wind(.80, -.3, 1.2): grid(body, 5, 12, lambda u, v: (.085 + (u - .5) * .095 + .010 * math.sin(v * 5), .80 - .29 * v, .182 + .062 * v + .012 * math.sin(u * 9 + v * 4)), WOOL); grid(body, 5, 12, lambda u, v: (.085 + (u - .5) * .095 + .010 * math.sin(v * 5), .80 - .29 * v, .174 + .062 * v + .012 * math.sin(u * 9 + v * 4)), WOOL, flip=True)
for s in (-1, 1): ball(body, (s * .135, .735, 0), .072, COAT, .8, sub=3)

def arm(name, pts, hand, s):
    g = Group(name); tube(g, [(0, .01, 0)] + pts, [.066, .066, .060, .056, .058], COAT, 16); a = np.array(pts[-1]); d = a - np.array(pts[-2]); d /= np.linalg.norm(d)
    tube(g, [tuple(a - d * .035), tuple(a + d * .006)], [.064, .066], COAT2, 16); ball(g, hand, .043, SKIN, 1.1, .85, 1.0, .10, 3)
    for k in range(4): h = np.array(hand); rod(g, tuple(h + (s * -.008, -.008 - .0 * k, .030 - .018 * k)), tuple(h + (s * -.022, -.052 + .004 * abs(k - 1), .024 - .016 * k)), .0125, SKIN, .010, 8)
    rod(g, tuple(np.array(hand) + (0, .0, .035)), tuple(np.array(hand) + (s * .012, -.032, .050)), .013, SKIN, .011, 8)
arm("keeper_arm_r", [(.045, -.07, .030), (.085, -.125, .070), (.118, -.165, .100), (.140, -.196, .128)], (.158, -.228, .148), 1); arm("keeper_arm_l", [(-.030, -.08, .004), (-.060, -.155, .010), (-.080, -.215, .020), (-.096, -.262, .030)], (-.105, -.300, .036), -1)

head = Group("keeper_head"); ball(head, (0, .115, .010), .150, SKIN, 1.03, .96, .98, .05, 4)
ball(head, (0, .120, -.045), .152, HAIR, .98, 1.0, .92, .12, 4)
ball(head, (0, .103, .165), .030, P(.56, .30, .20), .95, .95, 1.15, .05, 3); [ball(head, (s * .020, .096, .158), .017, P(.55, .30, .20), .9, sub=2) for s in (-1, 1)]
for s in (-1, 1):
    ball(head, (s * .078, .088, .118), .034, P(.58, .31, .21), .85, sub=3); ball(head, (s * .052, .136, .142), .0155, P(.025, .020, .018), 1.1, .9, .6, sub=2); ball(head, (s * .050, .1395, .1505), .004, P(.85, .85, .82), sub=1)
    tube(head, [(s * .024, .164, .150), (s * .052, .176, .147), (s * .084, .166, .126)], [.010, .014, .008], HAIR, 8); ball(head, (s * .150, .105, .005), .034, SKIN, 1.2, .45, .8, sub=3)
def beard(u, v):
    a = mix(-1.45, 1.45, u); y = mix(.095, -.055, v); w = 1 - .35 * v; r = .150 * w + .020 * math.sin(v * 3.1) + .006 * math.sin(a * 23 + v * 3) * (.4 + v); return (math.sin(a) * r, y - .030 * math.cos(a) * v + .03 * abs(a) ** 2 * (1 - v), .020 + math.cos(a) * r * .98 + .012 * v)
grid(head, 46, 12, beard, HAIR, flip=True); ball(head, (0, .0, .085), .075, HAIR, .72, 1.1, .8, .12, 3)
for s in (-1, 1): tube(head, [(s * .004, .078, .176), (s * .034, .074, .172), (s * .066, .056, .150), (s * .078, .038, .134)], [.013, .016, .012, .004], P(.68, .655, .61), 8)

cap = Group("keeper_cap"); lathe(cap, (0, 0, 0), crisp([(.165, -.005), (.172, .03), (.172, .065), (.198, .085), (.205, .112), (.180, .140), (.10, .152), (.001, .152)], .008), COAT2, 40, wob=.03); lathe(cap, (0, .012, 0), crisp([(.172, 0), (.177, .004), (.177, .036), (.172, .04)], .003), P(.022, .026, .034), 40)
grid(cap, 20, 5, lambda u, v: (math.sin(mix(-.95, .95, u)) * mix(.168, .225, v) * 1.02, .012 - .034 * v - .010 * math.cos(mix(-.95, .95, u)) * v, math.cos(mix(-.95, .95, u)) * mix(.168, .252, v)), P(.020, .020, .024), flip=True); grid(cap, 20, 5, lambda u, v: (math.sin(mix(-.95, .95, u)) * mix(.168, .225, v) * 1.02, .006 - .034 * v - .010 * math.cos(mix(-.95, .95, u)) * v, math.cos(mix(-.95, .95, u)) * mix(.168, .252, v)), P(.020, .020, .024))
lathe(cap, (0, .060, .188), crisp([(.026, 0), (.024, .006), (.001, .010)], .002), BRASS, 18, rotm(math.pi / 2 - .15)); tube(cap, [(math.sin(a) * .179, .016, math.cos(a) * .179) for a in (mix(-1.1, 1.1, k / 14) for k in range(15))], .0045, BRASS, 6)

boot = Group("keeper_boot"); V, Q = [], []
ball(boot, (0, .046, .075), .075, LEATHER, .62, .84, 1.15, .04, 3); ball(boot, (0, .045, -.020), .062, LEATHER, .72, .95, 1.0, .04, 3); lathe(boot, (0, .04, -.018), [(.058, 0), (.056, .08), (.064, .13), (.060, .135)], LEATHER, 18, wob=.05); rbox(boot, (0, .010, .030), (.118, .020, .245), P(.03, .024, .02), None, .009)

lan = Group("keeper_lantern"); IRON = P(.06, .058, .055)
lathe(lan, (0, -.285, 0), crisp([(.001, 0), (.072, 0), (.070, .030), (.055, .042), (.001, .042)], .004), IRON, 20); lathe(lan, (0, -.245, 0), [(.040, 0), (.056, .035), (.056, .085), (.042, .125)], ("glow", (1, .62, .26)), 18); lathe(lan, (0, -.122, 0), crisp([(.066, 0), (.060, .016), (.030, .045), (.026, .062), (.014, .068), (.001, .069)], .004), IRON, 20)
for k in range(4): a = k * TAU / 4 + .78; tube(lan, [(.060 * math.cos(a), -.245, .060 * math.sin(a)), (.068 * math.cos(a), -.18, .068 * math.sin(a)), (.060 * math.cos(a), -.118, .060 * math.sin(a))], .0055, IRON, 6)
tube(lan, [(math.sin(a) * .060, -.085 + math.cos(a) * .085, 0) for a in (mix(-1.9, 1.9, k / 16) for k in range(17))], .0045, IRON, 6)

cat = Group("cat"); CW = P(.72, .67, .59); ball(cat, (0, .115, 0), .170, CW, .78, 1.38, 1.0, .06, 4); ball(cat, (.105, .120, .045), .125, CW, .86, 1.0, .95, .05, 4); ball(cat, (-.145, .125, .015), .115, CW, .95, 1.0, .95, .05, 4)
for z in (.085, -.02): tube(cat, [(-.16, .035, z), (-.25, .028, z + .015), (-.305, .026, z + .03)], [.040, .034, .030], CW, 12); ball(cat, (-.312, .028, z + .033), .033, CW, .8, sub=3)
tube(cat, [(.13, .03, .13), (.06, .028, .155), (.01, .026, .15)], [.045, .036, .030], CW, 12)
chd = Group("cat_head"); o = np.array((-.02, .00, .02)); ball(chd, tuple(o), .098, CW, .88, 1.0, .98, .03, 4); ball(chd, tuple(o + (-.03, -.030, .070)), .044, P(.78, .73, .66), .72, 1.1, .9, .02, 3); ball(chd, tuple(o + (-.035, -.014, .108)), .011, P(.60, .28, .24), .7, 1.2, sub=2)
for s in (-1, 1):
    c = o + (s * .052 - .010, .062, .0); M = rotm(-.12, 0, -s * .30); lathe(chd, tuple(c), [(.036, 0), (.024, .034), (.004, .066), (.001, .068)], CW, 14, M @ np.diag((1, 1, .55))); lathe(chd, tuple(c + (0, .006, .010)), [(.022, 0), (.013, .028), (.001, .050)], P(.55, .28, .24), 10, M @ np.diag((1, 1, .5)))
    tube(chd, [tuple(o + (s * .022 - .022, .016, .096)), tuple(o + (s * .036 - .022, .010, .095)), tuple(o + (s * .052 - .020, .018, .084))], .0032, P(.05, .035, .03), 5)      # asleep
    for k in range(3): rod(chd, tuple(o + (s * .03 - .03, -.030 + .008 * k, .095)), tuple(o + (s * .105 - .03, -.038 + .020 * k, .098)), .0011, P(.8, .78, .74), .0005, 4)
tail = Group("cat_tail"); tube(tail, [(.17 * math.sin(k * .21), -.01 * k + .001 * k * k, .0175 * k) for k in range(15)], [mix(.036, .018, k / 14) for k in range(15)], CW, 12)

wheel = Group("wheel"); W1 = P(.40, .27, .15)
tube(wheel, [(.27 * math.cos(a), .27 * math.sin(a), 0) for a in (i * TAU / 48 for i in range(49))], .024, W1, 12, caps=False)
for s in (-1, 1): tube(wheel, [(.27 * math.cos(a), .27 * math.sin(a), s * .021) for a in (i * TAU / 48 for i in range(49))], .007, BRASS, 6, caps=False)
for i in range(8):
    a = i * TAU / 8; c, s_ = math.cos(a), math.sin(a); tube(wheel, [(.05 * c, .05 * s_, 0), (.12 * c, .12 * s_, 0), (.18 * c, .18 * s_, 0), (.25 * c, .25 * s_, 0)], [.014, .019, .013, .015], W1, 10); tube(wheel, [(.28 * c, .28 * s_, 0), (.315 * c, .315 * s_, 0), (.345 * c, .345 * s_, 0), (.372 * c, .372 * s_, 0)], [.013, .018, .012, .015], W1, 10)
lathe(wheel, (0, 0, -.03), crisp([(.001, 0), (.055, 0), (.058, .03), (.045, .06), (.02, .075), (.001, .078)], .006), BRASS, 24, rotm(math.pi / 2))

from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
rays = np.array([(math.cos(TAU * i * .618) * math.sqrt((i + .5) / 40), math.sin(TAU * i * .618) * math.sqrt((i + .5) / 40), math.sqrt(1 - (i + .5) / 40)) for i in range(40)])
blob, meta = bytearray(), []
def put(a, t): o = len(blob); blob.extend(np.ascontiguousarray(a.astype(t)).tobytes()); return o
for n, g in groups.items():
    Vs, Ns, Cs, Is = [], [], [], []; o = 0
    for v, f, m, t, pid, *_ in g.parts:
        tr = np.array([(q[0], q[i], q[i + 1]) for q in f for i in range(1, len(q) - 1)]); fn = np.cross(v[tr[:, 1]] - v[tr[:, 0]], v[tr[:, 2]] - v[tr[:, 0]]); vn = np.zeros_like(v); [np.add.at(vn, tr[:, j], fn) for j in range(3)]; vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-12)
        c = np.tile(np.array(t[:3], float), (len(v), 1))
        if n.startswith("cat") and t == CW[1]: w = {"cat": 0, "cat_head": 5, "cat_tail": 9}[n]; k = np.array([smooth(.02, .10, n3(*(x * 7 + w)) + (.35 if n == "cat_tail" else .25 if n == "cat_head" and x[1] > .03 else .0) * 1.0) for x in v])[:, None]; st = np.array([.82 + .18 * math.sin(x[0] * 95 + 4 * n3(*(x * 9))) for x in v])[:, None]; c = c * (1 - k) + np.array((.52, .26, .095)) * st * k
        elif m != "glow": c = c * np.array([.86 + .30 * (n3(*(x * 23)) * .5 + .5) for x in v])[:, None]
        Vs.append(v); Ns.append(vn); Cs.append(np.concatenate([c, np.full((len(v), 1), 2. if m == "glow" else 0.)], 1)); Is.append(tr + o); o += len(v)
    v, nn, c, ix = map(np.concatenate, (Vs, Ns, Cs, Is)); s = rs.EmbreeScene(); TriangleMesh(s, v[ix].astype('f4'))
    u = np.cross(nn, np.where(np.abs(nn[:, :1]) > .8, (0, 1, 0), (1, 0, 0))); u /= np.linalg.norm(u, axis=1, keepdims=True); w = np.cross(nn, u); ao = np.zeros(len(v))
    for r in rays: d = u * r[0] + w * r[1] + nn * r[2]; h = s.run((v + nn * .003).astype('f4'), d.astype('f4'), query='DISTANCE'); ao += np.clip(h / .22, 0, 1)
    ao = (ao / len(rays)) ** 1.1; a = np.where(c[:, 3] > 1, 1., np.minimum(ao, .98)); rgba = (np.concatenate([np.sqrt(np.clip(c[:, :3], 0, 1)), a[:, None]], 1) * 255 + .5).astype('u1')
    meta.append(dict(name=n, verts=len(v), tris=len(ix), pos=put(v, '<f4'), nor=put(nn, '<f4'), c0=put(rgba, 'u1'), index=put(ix[:, ::-1].ravel(), '<i4'))); print(n, len(v), len(ix))
open(f"{G}/actors.bin", "wb").write(zlib.compress(bytes(blob), 9)); json.dump(dict(size=len(blob), meshes=meta), open(f"{G}/actors.json", "w"))
