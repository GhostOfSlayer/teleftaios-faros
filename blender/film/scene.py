"""Puts the groups of a night into Blender and lights them the way the film is lit."""
import bpy, math, sys
import numpy as np
from mathutils import Vector
from kit import groups, R
import mats

Z = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)     # the game's y is Blender's z
MOON = Vector((-.62, .56, -.42)).normalized(); LAMPDIR = Vector((-.80, .45, .40)).normalized(); SUNRISE = Vector((.60, .26, -.42)).normalized()      # where the light comes from, in the game's axes
made = {}
def material(k):
    if k not in made: made[k] = mats.build(k)
    return made[k]

def mesh_of(name, parts, origin, mask=None):
    """One Blender object of the given pieces. Keeps for every face: piece, weight, thin; for every corner: tint, grain, wind."""
    V, F, mi, pid, wgt, tint, grain, air = [], [], [], [], [], [], [], []; names = []; o = 0
    for v, f, m, t, p, w, th, k in parts:
        if m not in names: names.append(m)
        v = v + np.array(origin); V.append(v); F += [tuple(i + o for i in q) for q in f]; n = len(f); o += len(v); mi += [names.index(m)] * n; pid += [p] * n; wgt += [k] * n; tint += [t[:3]] * n
        d = v - v.mean(0); c = np.abs(np.linalg.eigh(d.T @ d)[1][:, 2]); grain += [(c[0], c[2], c[1])] * n
        air.append(np.zeros(len(v)) if not w else np.clip((v[:, 1] - w[0]) / w[1], 0, 1) * w[2])
    V = np.concatenate(V); me = bpy.data.meshes.new(name); me.from_pydata((V @ Z.T).tolist(), [], F)
    for m in names: me.materials.append(material(m))
    me.polygons.foreach_set("material_index", mi); loops = np.array([len(q) for q in F]); cor = np.repeat(np.arange(len(F)), loops)
    def paint(n, a): at = me.color_attributes.new(n, 'FLOAT_COLOR', 'CORNER'); at.data.foreach_set("color", np.concatenate([a, np.ones((len(a), 1))], 1).astype('f4').ravel())
    paint("Tint", np.array(tint)[cor]); paint("Grain", np.array(grain)[cor])
    for n, kind, a in (("pid", 'INT', pid), ("wgt", 'FLOAT', wgt)): at = me.attributes.new(n, kind, 'FACE'); at.data.foreach_set("value", a)
    at = me.attributes.new("air", 'FLOAT', 'POINT'); at.data.foreach_set("value", np.concatenate(air).astype('f4'))
    if mask: vi = np.zeros(len(cor), 'i4'); me.loops.foreach_get("vertex_index", vi); M = np.array([mask(p) for p in V]); paint("Mask", M[vi])
    me.polygons.foreach_set("use_smooth", [True] * len(F)); me.set_sharp_from_angle(angle=math.radians(42)); me.update()
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob

def grass_object(name, tufts, lush, seed=3):
    """Blades for the shadows they throw on the ground; the game draws its own."""
    r = np.random.RandomState(seed); V, F, T = [], [], []
    for x, y, z, s, k in tufts:
        if lush and k == 2 or not lush and k == 3: continue
        for _ in range(7):
            a = r.rand() * math.tau; d = .11 * math.sqrt(r.rand()) * s; h = (.24 if lush else .15) * s * r.uniform(.6, 1.2); w = .008; b = r.rand() * math.tau; l = h * r.uniform(.2, .7); p = np.array((x + d * math.cos(a), y, z + d * math.sin(a))); q = np.array((math.cos(b), 0, math.sin(b))); e = np.array((-q[2], 0, q[0])); o = len(V)
            V += [p - e * w, p + e * w, p + q * l * .3 + e * w * .7 + (0, h * .6, 0), p + q * l * .3 - e * w * .7 + (0, h * .6, 0), p + q * l + (0, h, 0)]; F += [(o, o + 1, o + 2, o + 3), (o + 3, o + 2, o + 4)]
    me = bpy.data.meshes.new(name); me.from_pydata((np.array(V) @ Z.T).tolist(), [], F); me.materials.append(material("leaf")); at = me.color_attributes.new("Tint", 'FLOAT_COLOR', 'CORNER'); c = (.20, .22, .06, 1) if lush else (.24, .21, .14, 1); at.data.foreach_set("color", np.tile(c, len(at.data)).astype('f4'))
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob

def start():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.use_adaptive_sampling = False
    c = s.cycles; c.max_bounces = 4; c.diffuse_bounces = 3; c.glossy_bounces = 1; c.transmission_bounces = 0; c.sample_clamp_indirect = 3.; c.caustics_reflective = False; c.caustics_refractive = False
    w = bpy.data.worlds.new("sky"); s.world = w; w.use_nodes = True; s.view_settings.view_transform = 'Standard'; return s

def sky(power=1.0, moon=(.34, .45, .60)):
    """skyBase of the film, as light."""
    t = mats.T.__new__(mats.T); t.t = bpy.context.scene.world.node_tree; t.t.nodes.clear(); out = t.new('ShaderNodeOutputWorld'); bg = t.new('ShaderNodeBackground'); t.t.links.new(bg.outputs[0], out.inputs[0]); co = t.new('ShaderNodeTexCoord').outputs['Generated']
    z = t.xyz(co)[2]; h = t.m('POWER', t.m('MINIMUM', t.mul(t.m('MAXIMUM', z, 0.), 1.9), 1.), .55); c = t.mix((.082, .118, .135), (.014, .024, .040), h); c = t.mix((.010, .014, .016), c, t.step(-.05, .0, z)); t.put(bg.inputs[0], c); bg.inputs[1].default_value = power

def dawn_sky(power=1.0):
    t = mats.T.__new__(mats.T); t.t = bpy.context.scene.world.node_tree; t.t.nodes.clear(); out = t.new('ShaderNodeOutputWorld'); bg = t.new('ShaderNodeBackground'); t.t.links.new(bg.outputs[0], out.inputs[0]); co = t.new('ShaderNodeTexCoord').outputs['Generated']
    x, y, z = t.xyz(co); warm = t.step(-.6, .9, t.add(t.mul(x, .55), t.mul(y, .8))); c = t.mix((.46, .42, .46), (1.05, .62, .36), warm); c = t.mix(c, (.22, .29, .42), t.step(.02, .75, z)); c = t.mix((.16, .14, .13), c, t.step(-.05, .0, z)); t.put(bg.inputs[0], c); bg.inputs[1].default_value = power

def sun(name, d, color, strength, angle):
    l = bpy.data.lights.new(name, 'SUN'); l.energy = strength; l.color = color; l.angle = math.radians(angle); o = bpy.data.objects.new(name, l); d = Vector((d[0], -d[2], d[1])); o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); bpy.context.scene.collection.objects.link(o); return o

def lamp(p, watts, r, color=(1., .56, .22)):
    l = bpy.data.lights.new("lamp", 'POINT'); l.energy = watts; l.color = color; l.shadow_soft_size = r; o = bpy.data.objects.new("lamp", l); o.location = (p[0], -p[2], p[1]); bpy.context.scene.collection.objects.link(o); return o

def camera(focus, dist, pitch, fov, w, h):
    c = bpy.data.cameras.new("cam"); c.sensor_fit = 'VERTICAL'; c.angle_y = math.radians(fov); o = bpy.data.objects.new("cam", c); f = Vector(focus); e = f + Vector((0, math.sin(pitch), math.cos(pitch))) * dist; o.location = (e.x, -e.z, e.y); o.rotation_euler = (math.pi / 2 - pitch, 0, 0); s = bpy.context.scene; s.collection.objects.link(o); s.camera = o; s.render.resolution_x = w; s.render.resolution_y = h
