"""A quick picture of a night straight from Cycles: python preview.py n1 past|now out.png [x y z dist pitch] [spp]"""
import sys, os, importlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, scene
night, era, out = sys.argv[1:4]; a = [float(x) for x in sys.argv[4:]]; s = scene.start(); N = importlib.import_module(night); from kit import groups
for n, g in groups.items():
    if n.startswith("now" if era == "past" else "past") or len(a) > 6 and a[6] and n == "past_cut" or not g.parts: continue
    scene.mesh_of(n, g.parts, g.o, N.ground_mask if n.endswith("ground") else None)
scene.grass_object("grass", N.grass(4500), era == "past"); scene.sky(1.25)
scene.sun("moon", scene.MOON, (.34, .45, .60), 1., 1.)
if era == "past":
    scene.sun("key", scene.LAMPDIR, (1, .66, .30), 8.6, 1.2)
    for p, w, r in N.LIGHTS: scene.lamp(p, w, r)
x, y, z, d, p = a[:5] if len(a) > 4 else (4, 2.2, -1, 15, .26); scene.camera((x, y, z), d, p, 48, 1280, 720); s.cycles.samples = int(a[5]) if len(a) > 5 else 24
s.cycles.use_denoising = True; s.view_settings.exposure = .6 if era == "past" else 1.6; s.view_settings.view_transform = 'AgX'; s.render.filepath = out; bpy.ops.render.render(write_still=True)
