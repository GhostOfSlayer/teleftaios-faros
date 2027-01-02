"""The film's materials (film/src/4_glsl.js) as Blender nodes. Everything is a function of the place in the world and of the piece's tint."""
import bpy
import math


FLOORS = [1.5]                                               # heights where walls meet the ground: whitewash is dirty there

class T:
    """A small language for node trees: numbers, colours and sockets add up as one would write them."""
    def __init__(s, tree): s.t = tree; s.g = s.new('ShaderNodeNewGeometry'); s.P = s.g.outputs['Position']; s.N = s.g.outputs['Normal']; s.mapped = {}
    def new(s, kind, **k):
        n = s.t.nodes.new(kind)
        for a, v in k.items(): setattr(n, a, v)
        return n
    def put(s, sock, v):
        if isinstance(v, bpy.types.NodeSocket): s.t.links.new(v, sock)
        elif hasattr(v, "__len__"): sock.default_value = tuple(v) + (1,) if len(v) == 3 and len(sock.default_value) == 4 else tuple(v)
        else:
            try: sock.default_value = v
            except (TypeError, ValueError): sock.default_value = (v,) * len(sock.default_value)
    def m(s, op, a, b=0., c=0.):
        n = s.new('ShaderNodeMath', operation=op); s.put(n.inputs[0], a); s.put(n.inputs[1], b); s.put(n.inputs[2], c); return n.outputs[0]
    def add(s, a, b): return s.m('ADD', a, b)
    def mul(s, a, b): return s.m('MULTIPLY', a, b)
    def sub(s, a, b): return s.m('SUBTRACT', a, b)
    def v(s, op, a, b): n = s.new('ShaderNodeVectorMath', operation=op); s.put(n.inputs[0], a); s.put(n.inputs[1], b); return n.outputs[0]
    def xyz(s, a): n = s.new('ShaderNodeSeparateXYZ'); s.put(n.inputs[0], a); return n.outputs[0], n.outputs[1], n.outputs[2]
    def vec(s, x, y, z): n = s.new('ShaderNodeCombineXYZ'); s.put(n.inputs[0], x); s.put(n.inputs[1], y); s.put(n.inputs[2], z); return n.outputs[0]
    def step(s, a, b, x):                                     # smoothstep, either way round
        n = s.new('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP', clamp=True); s.put(n.inputs['Value'], x)
        lo, hi, x0, x1 = (a, b, 0., 1.) if a < b else (b, a, 1., 0.); s.put(n.inputs['From Min'], lo); s.put(n.inputs['From Max'], hi); s.put(n.inputs['To Min'], x0); s.put(n.inputs['To Max'], x1); return n.outputs[0]
    def mix(s, a, b, f):
        n = s.new('ShaderNodeMix', data_type='RGBA'); s.put(n.inputs[0], f); s.put(n.inputs[6], a); s.put(n.inputs[7], b); return n.outputs[2]
    def mulc(s, a, b): n = s.new('ShaderNodeMix', data_type='RGBA', blend_type='MULTIPLY'); s.put(n.inputs[0], 1.); s.put(n.inputs[6], a); s.put(n.inputs[7], s.grey(b) if isinstance(b, bpy.types.NodeSocket) and b.type == 'VALUE' else b if hasattr(b, '__len__') or isinstance(b, bpy.types.NodeSocket) else (b, b, b)); return n.outputs[2]
    def grey(s, x): return s.vec(x, x, x)
    def noise(s, f, d=4., rough=.55, off=0., vec=None, stretch=None):
        n = s.new('ShaderNodeTexNoise', noise_dimensions='3D'); p = vec or s.P
        if stretch: p = s.v('MULTIPLY', p, stretch)
        if off: p = s.v('ADD', p, (off, off * 1.7, off * .6))
        s.put(n.inputs['Vector'], p); s.put(n.inputs['Scale'], f); s.put(n.inputs['Detail'], d); s.put(n.inputs['Roughness'], rough); return n.outputs[0]
    def bump(s, h, dist, strength=1., normal=None):
        n = s.new('ShaderNodeBump'); s.put(n.inputs['Height'], h); s.put(n.inputs['Distance'], dist); s.put(n.inputs['Strength'], strength)
        if normal: s.put(n.inputs['Normal'], normal)
        return n.outputs[0]
    def attr(s, name): return s.new('ShaderNodeVertexColor', layer_name=name).outputs[0]
    def wave(s, v, f): return s.m('SINE', s.mul(v, f))


def build(kind):
    """kind -> a material; the tint comes from the corner colour Tint."""
    m = bpy.data.materials.new(kind); m.use_nodes = True; tr = m.node_tree; tr.nodes.clear(); t = T(tr)
    out = t.new('ShaderNodeOutputMaterial'); bs = t.new('ShaderNodeBsdfPrincipled'); tr.links.new(bs.outputs[0], out.inputs[0]); m["bsdf"] = bs.name
    tint = t.attr("Tint"); x, yb, z = t.xyz(t.P); nz = t.xyz(t.N)[2]; col, rough, nor, emit = (.5, .5, .5), .85, None, None      # z is up here
    if kind in ("stone", "joint", "joint_now", "slab", "slab_now", "soot", "earth"):
        a, b, c = t.noise(1.9, 4), t.noise(7.5, 4), t.noise(26., 3)
        col = t.mix((.30, .285, .26), (.47, .44, .385), t.step(.36, .64, a)); col = t.mulc(col, t.add(.60, t.mul(.80, b))); col = t.mulc(col, t.add(.82, t.mul(.36, c)))
        nor = t.bump(a, .10, .7); nor = t.bump(b, .035, .9, nor); nor = t.bump(c, .010, .8, nor)
        if kind == "stone":
            li = t.mul(t.step(.54, .68, t.noise(1.3, 3, off=5.)), t.mul(t.step(-.3, .8, nz), .55)); col = t.mix(col, (.20, .215, .155), li)
        if kind in ("slab", "slab_now"): col = t.mix(t.mulc(col, 1.05), (.52, .47, .39), .25 if kind == "slab" else 0.); rough = .68
        if kind == "slab_now": col = t.mix(t.mulc(col, .78), (.135, .125, .095), t.mul(t.step(.50, .64, t.noise(1.5, 4, off=3.)), .8))
        if kind == "joint": col = t.mulc((.76, .71, .62), t.add(.72, t.mul(.55, b)))
        if kind == "joint_now": col = t.mix((.13, .115, .085), (.19, .175, .12), c)
        if kind == "earth": col = (.07, .06, .045)
        if kind == "soot": col = t.mulc((.16, .13, .11), t.add(.3, b))
        col = t.mulc(col, tint) if kind in ("stone", "slab", "slab_now", "soot") else col
    elif kind == "rock":
        a, b, c = t.noise(.8, 4), t.noise(3.6, 5), t.noise(15., 4)
        col = t.mix((.25, .24, .225), (.44, .42, .375), t.step(.36, .64, a)); col = t.mulc(col, t.add(.50, t.mul(1.0, b))); col = t.mulc(col, t.add(.78, t.mul(.44, c))); wet = t.step(-.28, -.72, t.add(z, t.mul(.35, a)))
        ms = t.mul(t.mul(t.step(.52, .66, t.noise(1.6, 4, off=2.)), t.step(.25, .8, nz)), .65); col = t.mix(col, (.16, .17, .08), ms); col = t.mix(col, t.mulc(col, .30), wet); rough = t.add(.92, t.mul(-.55, wet))
        cr = t.new('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE'); t.put(cr.inputs['Vector'], t.v('ADD', t.P, t.v('MULTIPLY', t.grey(b), (.4, .4, .4)))); t.put(cr.inputs['Scale'], 1.35); k = t.step(.0, .045, cr.outputs[0]); col = t.mulc(col, t.add(.55, t.mul(.45, k)))
        nor = t.bump(a, .25, .8); nor = t.bump(b, .09, .9, nor); nor = t.bump(c, .02, .8, nor); nor = t.bump(k, .03, .7, nor); col = t.mulc(col, tint)
    elif kind in ("ground_now", "ground_past", "garden"):
        mk = t.xyz(t.attr("Mask")) if kind != "garden" else (0., 0., 0.); a, b, c, d = t.noise(.5, 3, off=1.), t.noise(2.6, 5), t.noise(10., 4), t.noise(38., 3)
        dirt = t.mulc(t.mix((.17, .145, .115), (.30, .26, .20), b), t.add(.62, t.mul(.76, c))); past = kind != "ground_now"
        green = t.mix((.10, .125, .035), (.215, .215, .070), b) if past else t.mix((.15, .135, .10), (.25, .22, .155), b); green = t.mulc(green, t.add(.45, t.mul(1.05, d)))
        col = t.mix(dirt, green, t.mul(t.step(.38, .54, t.add(t.mul(a, .45), t.mul(b, .55))), t.mul(t.m('SUBTRACT', 1., mk[0]), .90))); col = t.mix(col, t.mulc((.34, .29, .215) if past else (.24, .215, .175), t.add(.5, c)), t.mul(mk[0], .75))
        rock = t.mulc(t.mix((.24, .23, .215), (.40, .38, .34), a), t.add(.45, t.mul(1.1, t.noise(3.4, 5, off=7.)))); rk = t.m('MAXIMUM', t.step(.35, .65, t.add(mk[1], t.mul(t.sub(b, .5), .5))), t.step(.90, .74, t.add(nz, t.mul(t.sub(b, .5), .16)))); col = t.mix(col, rock, rk)
        wet = t.step(-.28, -.72, t.add(z, t.mul(.35, b))); col = t.mix(col, t.mulc(col, .55), wet); rough = t.add(.95, t.mul(-.5, wet))
        nor = t.bump(b, .10, .8); nor = t.bump(c, .035, .9, nor); nor = t.bump(d, .012, .9, nor)
    elif kind == "plaster":
        a, b, c = t.noise(.8, 3), t.noise(4.6, 4), t.noise(17., 3); col = t.mix((.84, .79, .70), (.80, .745, .645), a); col = t.mulc(col, t.add(.88, t.mul(.24, b))); fl = t.step(.50, .0, t.sub(t.m('ABSOLUTE', t.sub(z, FLOORS[0])), t.mul(.22, b)))
        for y in FLOORS[1:]: fl = t.m('MAXIMUM', fl, t.step(.50, .0, t.sub(t.m('ABSOLUTE', t.sub(z, y)), t.mul(.22, b))))
        low = t.mul(fl, .32); col = t.mix(col, (.56, .47, .37), low)
        cr = t.mul(t.step(.014, .0, t.m('ABSOLUTE', t.sub(t.noise(1.5, 5, .6, 9.), .5))), t.step(.48, .62, a)); col = t.mulc(col, t.sub(1., t.mul(.32, cr)))
        st = t.step(.55, .72, t.noise(3.2, 3, stretch=(1, 1, .10))); col = t.mulc(col, t.sub(1., t.mul(.10, st))); col = t.mulc(col, tint); rough = .93; nor = t.bump(a, .11, .5); nor = t.bump(b, .035, .75, nor); nor = t.bump(c, .007, .8, nor)
    elif kind == "tower":
        a, b = t.noise(.75, 4), t.noise(5., 5); col = t.mulc((.80, .765, .69), t.add(.72, t.mul(.5, b))); h = t.mul(t.sub(z, t.add(t.xyz(tint)[0], .22)), 1 / 1.005); h = t.mul(h, t.xyz(tint)[1]); band = t.m('MODULO', h, 2.); red = t.mul(t.m('GREATER_THAN', band, 1.), t.m('GREATER_THAN', h, 0.)); red = t.mul(red, t.m('LESS_THAN', h, 6.02))
        chip = t.step(.575, .625, t.add(t.mul(a, .5), t.mul(t.noise(9., 5, .65), .5))); col = t.mix(col, t.mulc((.50, .135, .105), t.add(.55, t.mul(.9, b))), t.mul(red, t.sub(1., t.mul(chip, .8)))); st = t.step(.50, .68, t.noise(5.2, 4, stretch=(1, 1, .07))); col = t.mulc(col, t.mix((1, 1, 1), (.66, .58, .48), t.mul(st, .75)))
        nor = t.bump(a, .10, .6); nor = t.bump(b, .03, .8, nor); nor = t.bump(chip, .008, .8, nor)
    elif kind in ("terracotta", "terracotta_old"):
        a, b, c = t.noise(3., 3), t.noise(9., 4), t.noise(1.9, 4, off=4.); col = t.mix((.245, .112, .072), (.33, .180, .118), a); col = t.mulc(t.mulc(col, tint), t.add(.45, t.mul(.95, b))); col = t.mix(col, (.22, .205, .145), t.mul(t.step(.50, .66, c), .62))
        if kind == "terracotta_old": col = t.mix(t.mulc(col, .55), (.20, .17, .13), .35)
        nor = t.bump(b, .02, .8); rough = .8
    elif kind in ("wood", "oldwood", "wood_out", "paint", "paint_old", "bark", "bark_now"):
        # the grain runs along the longest side of the piece: Grain holds its axes
        g = t.attr("Grain"); gx, gy, gz = t.xyz(g); fine = t.v('ADD', t.v('MULTIPLY', t.P, t.v('SUBTRACT', (1.06, 1.06, 1.06), g)), t.v('MULTIPLY', tint, (37., 53., 71.)))
        a, b, c = t.noise(16., 4, .6, vec=fine), t.noise(60., 3, vec=fine), t.noise(3.5, 4)
        if kind.startswith("paint"):
            col = t.mulc(tint, t.add(.76, t.mul(.48, a))); worn = t.step(.585, .635, t.add(t.mul(t.noise(7., 5, .65), .62), t.mul(a, .38))) if kind == "paint" else t.step(.46, .56, t.add(t.mul(t.noise(7., 5, .65), .6), t.mul(a, .4)))
            col = t.mix(col, t.mulc((.33, .29, .24), t.add(.5, t.mul(.8, a))), worn); rough = t.add(.50, t.mul(.35, worn)); nor = t.bump(t.add(a, t.mul(worn, -.5)), .010, .7)
        elif kind.startswith("bark"):
            col = t.mulc(t.mix((.13, .105, .085), (.27, .225, .18), t.noise(5., 5, .65, stretch=(1, 1, .35))), t.add(.6, t.mul(.8, a))); nor = t.bump(t.noise(7., 5, .65, stretch=(1, 1, .3)), .06, .9); rough = .9
            if kind == "bark_now": col = t.mulc(t.mix(col, (.20, .19, .18), .4), .85)
        else: col = t.mulc(tint, t.add(.42, t.mul(.85, a))); col = t.mulc(col, t.add(.75, t.mul(.5, c))); col = t.mulc(col, t.add(.8, t.mul(.4, b))); nor = t.bump(a, .012, .8); nor = t.bump(b, .004, .8, nor); rough = .62 if kind == "wood" else .85
    elif kind in ("cloth", "tablecloth", "blanket", "sheet", "rope", "yarn", "lace"):
        a = t.noise(5., 3); w1, w2 = t.wave(x, 620.), t.wave(t.add(yb, z), 620.); wv = t.mul(t.add(w1, w2), .5); col = tint
        if kind == "tablecloth": u = t.m('ABSOLUTE', t.sub(x, 8.2)); w = t.m('ABSOLUTE', t.add(yb, -2.6)); e = t.m('MAXIMUM', t.sub(u, .68), t.sub(w, .40)); drop = t.sub(2.252, z); col = t.mix((.84, .80, .72), (.16, .29, .44), t.mul(t.step(.014, .008, t.m('ABSOLUTE', t.sub(drop, .165))), .85)); col = t.mix(col, (.16, .29, .44), t.mul(t.step(.006, .002, t.m('ABSOLUTE', t.sub(drop, .195))), .8))
        if kind == "blanket": s = t.m('FRACT', t.mul(t.add(yb, 0.), 4.4)); col = t.mix((.48, .12, .09), (.80, .73, .60), t.mul(t.m('LESS_THAN', s, .22), 1.)); col = t.mix(col, (.16, .29, .44), t.mul(t.m('LESS_THAN', t.m('ABSOLUTE', t.sub(s, .11)), .045), 1.))
        if kind == "rope": wv = t.wave(t.add(x, t.add(yb, z)), 190.); col = t.mulc(tint, t.add(.8, t.mul(.35, wv)))
        if kind == "yarn": wv = t.wave(t.add(t.mul(x, .8), t.add(t.mul(yb, -.6), t.mul(z, 1.3))), 520.); col = t.mulc(tint, t.add(.72, t.mul(.35, wv)))
        col = t.mulc(col, t.add(.82, t.mul(.36, a))); col = t.mulc(col, t.add(.96, t.mul(.07, wv))); rough = .95; nor = t.bump(wv, .0016 if kind in ("cloth", "tablecloth", "blanket", "sheet", "lace") else .006, .6); nor = t.bump(a, .02, .5, nor)
    elif kind in ("ceramic", "oil", "dome", "crust"):
        a = t.noise(12., 4); col = t.mulc(tint, t.add(.82, t.mul(.34, a))); rough = .28; nor = t.bump(a, .004, .5)
        if kind == "oil": col = t.mix((.80, .48, .09), (.95, .66, .18), t.step(1.45, 1.62, t.sub(z, 1.3))); rough = .15; emit = t.mulc(col, .35)
        if kind == "dome": rough = .5
        if kind == "crust": col = t.mix((.40, .21, .08), (.74, .52, .28), t.step(.42, .62, t.noise(9., 5, .65))); rough = .8; nor = t.bump(t.noise(22., 4), .02, .8)
    elif kind in ("metal", "iron"):
        a = t.noise(9., 4); col = t.mulc(tint, t.add(.7, t.mul(.6, a))); rough = .42 if kind == "metal" else .55; nor = t.bump(a, .004, .5)
        if kind == "iron": col = t.mix(col, (.17, .085, .05), t.mul(t.step(.54, .66, t.noise(6., 5, .65)), .7))
    elif kind in ("paper", "letter", "picture"):
        a = t.noise(14., 4); col = t.mulc(tint, t.add(.84, t.mul(.3, a))); rough = .9
        if kind == "letter":                                  # a page of her writing
            px, py = t.mul(t.sub(x, 8.23), 1.), t.add(yb, -2.38); u = t.add(t.mul(px, math.cos(.2)), t.mul(py, math.sin(.2))); w = t.sub(t.mul(py, math.cos(.2)), t.mul(px, math.sin(.2)))
            line = t.step(.30, .18, t.m('ABSOLUTE', t.sub(t.m('FRACT', t.mul(w, 52.)), .5))); inkk = t.mul(t.mul(line, t.step(.45, .52, t.noise(95., 2, stretch=(1, .5, 1)))), t.mul(t.step(.086, .078, t.m('ABSOLUTE', u)), t.step(.108, .1, t.m('ABSOLUTE', w)))); col = t.mix(t.mulc((.88, .82, .68), t.add(.84, t.mul(.3, a))), (.10, .085, .09), t.mul(inkk, .85))
        if kind == "picture":                                 # a painted sea with one sail
            u = t.mul(t.sub(x, 5.55), 6.); w = t.mul(t.sub(z, 3.05), 4.3); b = t.noise(22., 4); col = t.mix((.62, .58, .45), (.25, .38, .46), t.step(-.15, .9, t.add(w, t.mul(t.sub(b, .5), .5)))); col = t.mix(col, t.mix((.06, .17, .25), (.13, .30, .36), b), t.step(-.10, -.13, w))
            sail = t.mul(t.step(.0, .05, t.sub(.34, t.add(t.mul(t.m('ABSOLUTE', t.sub(u, .15)), 2.0), w))), t.mul(t.step(-.16, -.12, w), t.step(.17, .13, t.m('ABSOLUTE', t.sub(u, .22))))); col = t.mix(col, (.86, .80, .68), sail)
    elif kind == "section":                                  # a wall cut open: never lit, so it carries a little light of its own
        a = t.noise(9., 4); col = t.mulc((.5, .43, .34), t.add(.6, t.mul(.8, a))); emit = t.mulc((.120, .085, .050), t.add(.45, t.mul(1.1, a)))
    elif kind == "pane":                                     # a lamp behind thin curtains; the tint says where the window is: middle, height, width
        px, py, pw = t.xyz(tint); u = t.m('DIVIDE', t.mul(t.sub(x, px), 2.), pw); w = t.m('DIVIDE', t.mul(t.sub(z, py), 2.), pw); q = t.add(t.m('POWER', t.sub(u, .22), 2.), t.mul(t.m('POWER', t.add(w, .42), 2.), 1.32)); lampg = t.add(t.mul(.62, t.m('EXPONENT', t.mul(q, -2.2))), t.mul(1.1, t.m('EXPONENT', t.mul(q, -26.))))
        cur = t.add(.72, t.mul(.28, t.wave(t.add(u, t.mul(.06, t.wave(w, 2.))), 19.))); op = t.step(.16, .5, t.m('ABSOLUTE', t.add(u, t.add(.08, t.mul(.05, w))))); k = t.mul(t.add(.40, t.mul(1.25, lampg)), t.add(.9, t.mul(op, t.sub(t.mul(.72, cur), .9)))); emit = t.mulc(t.mix((1, .50, .16), (1, .78, .42), lampg), t.mul(k, 2.2)); col = (.02, .02, .02)
    elif kind == "seabed":                                   # sand in ripples, rock where it is steep, all of it wet
        a, b, c, d = t.noise(.5, 3, off=1.), t.noise(2.6, 5), t.noise(10., 4), t.noise(60., 2)
        rip = t.wave(t.add(t.mul(yb, 1.), t.add(t.mul(x, .35), t.mul(a, 1.9))), 24.); soft = t.step(.42, .60, t.noise(.7, 3, off=6.)); rip = t.mul(t.add(t.mul(rip, .5), .5), soft)
        col = t.mix((.235, .195, .135), (.42, .355, .25), t.add(t.mul(a, .5), t.mul(b, .5))); col = t.mulc(col, t.add(.70, t.mul(.34, rip))); col = t.mulc(col, t.add(.78, t.mul(.44, d))); col = t.mix(col, (.10, .11, .05), t.mul(t.step(.56, .70, t.noise(1.1, 4, off=9.)), .6))
        rk = t.step(.86, .68, t.add(nz, t.mul(t.sub(b, .5), .22))); rock = t.mulc(t.mix((.115, .11, .10), (.22, .205, .175), a), t.add(.45, t.mul(1.1, t.noise(3.4, 5, off=7.)))); rock = t.mix(rock, (.07, .085, .03), t.mul(t.step(.48, .62, t.noise(2.1, 4, off=3.)), .7)); rock = t.mix(rock, t.mulc(t.mix((.24, .23, .215), (.40, .38, .34), a), t.add(.45, t.mul(1.1, t.noise(3.4, 5, off=7.)))), t.step(-1.05, -.40, t.add(z, t.mul(.5, t.sub(b, .5))))); col = t.mix(col, rock, rk); rough = .45
        nor = t.bump(rip, .020, .8); nor = t.bump(b, .08, .8, nor); nor = t.bump(c, .03, .8, nor)
    elif kind == "pool":
        col = (.020, .030, .032); rough = .12
    elif kind == "tar":
        a = t.noise(6., 4); col = t.mulc(tint, t.add(.6, a)); rough = .22; nor = t.bump(a, .02, .7)
    elif kind == "soil":
        a, b = t.noise(5., 5), t.noise(22., 4); col = t.mulc(tint, t.add(.4, t.mul(1.2, a))); nor = t.bump(a, .05, .9); nor = t.bump(b, .02, .9, nor); rough = .95
    elif kind in ("glow", "window"):
        emit = t.mulc(tint, 6.); col = (.02, .02, .02)
        if kind == "window":                                  # a lamp behind thin curtains
            s = t.mul(t.m('FRACT', t.mul(t.sub(x, 6.75), 1 / 1.95)), 1.95); u = t.mul(t.sub(s, .425), 2.35); w = t.mul(t.sub(z, 2.8), 2.2); q = t.add(t.m('POWER', t.sub(u, .22), 2.), t.mul(t.m('POWER', t.add(w, .42), 2.), 1.32)); lampg = t.add(t.mul(.62, t.m('EXPONENT', t.mul(q, -2.2))), t.mul(1.1, t.m('EXPONENT', t.mul(q, -26.))))
            cur = t.add(.72, t.mul(.28, t.wave(t.add(u, t.mul(.06, t.wave(w, 2.))), 19.))); op = t.step(.16, .5, t.m('ABSOLUTE', t.add(u, t.add(.08, t.mul(.05, w))))); k = t.mul(t.add(.40, t.mul(1.25, lampg)), t.add(.9, t.mul(op, t.sub(t.mul(.72, cur), .9)))); k = t.mul(k, t.sub(1., t.mul(.88, t.mul(t.step(.13, .11, t.add(t.m('ABSOLUTE', t.add(u, .42)), t.mul(.5, t.m('POWER', t.m('MAXIMUM', t.add(w, .55), 0.), 2.)))), t.step(-.40, -.44, w))))); emit = t.mulc(t.mix((1, .50, .16), (1, .78, .42), lampg), t.mul(k, 2.2))
    else: col = t.mulc(tint, t.add(.85, t.mul(.3, t.noise(11., 4)))) ; rough = .8                       # plain, leaf
    t.put(bs.inputs['Base Color'], col); t.put(bs.inputs['Roughness'], rough); t.put(bs.inputs['Specular IOR Level'], .35)
    if nor: t.put(bs.inputs['Normal'], nor)
    if emit: t.put(bs.inputs['Emission Color'], emit); bs.inputs['Emission Strength'].default_value = 1.
    return m
