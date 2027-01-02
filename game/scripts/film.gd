class_name Film
extends RefCounted
## The nights that look like the film. Their models and their baked light come from blender/film, their sky from film/sky.mjs,
## all in models/film/. A night asks for it with Film.new(self, "n1"); the rules know nothing about it.

const DIR := "res://models/film/"
const KIND := {past = 2, front = 2, item = 2, soil = 2, now = 1, blank = 1}

static var store := {}         # pictures and sounds of noise that every visit to a night shares

var night: Night
var dir := ""
var info := {}
var mats: Array[ShaderMaterial] = []           # every material of the land, the twins too
var twins := {}                                # kind: the materials that follow mats[kind] of the night
var actors: Array[ShaderMaterial] = []
var beam: ShaderMaterial
var grass: MultiMeshInstance3D
var grass_mat: ShaderMaterial
var stones: MeshInstance3D
var waking := 2.0
var sky: MeshInstance3D
var strips := []                               # [what, its time, from x, to x]: those the beam cannot reach are not drawn
var small := false                             # phones: pictures of half the size


static func exists(d: String) -> bool:
	return FileAccess.file_exists(DIR + d + "/film.json")

static func globals() -> void:
	if store.has("globals"): return
	store.globals = true
	RenderingServer.global_shader_parameter_add("film_lens", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(1.0, 1.15, 0.010))

func _init(n: Night, d: String) -> void:
	night = n
	dir = DIR + d + "/"
	globals()
	small = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile") or n.small_pictures
	info = JSON.parse_string(FileAccess.get_file_as_string(dir + "film.json"))

func picture(n: String, both := true) -> Texture2D:
	var path := (dir if both else DIR) + n + ("_s" if small and both else "") + ".pic"
	if not store.has(path):
		var im := Image.new()
		if im.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK: push_error("film: " + path)
		im.generate_mipmaps()
		store[path] = ImageTexture.create_from_image(im)
	return store[path]

static func noise3() -> ImageTexture3D:
	if not store.has("noise3"):
		var b := FileAccess.get_file_as_bytes(DIR + "noise.raw").decompress(64 * 64 * 64 * 4, FileAccess.COMPRESSION_DEFLATE)
		var data: Array[Image] = []
		for i in 64: data.append(Image.create_from_data(64, 64, false, Image.FORMAT_RGBA8, b.slice(i * 16384, (i + 1) * 16384)))
		var t := ImageTexture3D.new()
		t.create(Image.FORMAT_RGBA8, 64, 64, 64, false, data)
		store.noise3 = t
	return store.noise3

func shader(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	return m

func material(kind: String, zone: String, thin: bool) -> ShaderMaterial:
	var key := "%s %s %s" % [kind, zone, thin]
	if twins.has(key): return twins[key]
	var m := shader("film")
	m.set_shader_parameter("era", KIND.get(kind, 0))
	m.set_shader_parameter("thin", thin)
	m.set_shader_parameter("stones", zone == "stones")
	m.set_shader_parameter("rises", kind in ["past", "front", "item"])
	m.set_shader_parameter("front_wall", kind == "front")
	m.set_shader_parameter("noise3", noise3())
	m.set_shader_parameter("pieces", store[dir + "pieces"])
	if not thin:
		if zone in ["now", "always"]: m.set_shader_parameter("light_n", picture(zone + "_n"))
		if zone != "now":
			m.set_shader_parameter("light_l", picture(zone + "_l"))
			m.set_shader_parameter("light_w", picture(zone + "_w"))
			m.set_shader_parameter("light_d", picture(zone + "_d"))
	twins[key] = m
	mats.append(m)
	night.lit_mats.append(m)
	return m

## The models of the night, in place of Night.load_models.
func load_models() -> Dictionary:
	var bin := FileAccess.get_file_as_bytes(dir + "film.bin").decompress(int(info.size), FileAccess.COMPRESSION_DEFLATE)
	var t: Dictionary = info.pieces
	store[dir + "pieces"] = ImageTexture.create_from_image(Image.create_from_data(int(t.w), int(t.h), false, Image.FORMAT_RGBAF, bin.slice(int(t.at), int(t.at) + int(t.w * t.h) * 16)))
	for m: Dictionary in info.meshes:
		var n := int(m.verts)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = bin.slice(int(m.pos), int(m.pos) + n * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = bin.slice(int(m.nor), int(m.nor) + n * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV2] = bin.slice(int(m.uv2), int(m.uv2) + n * 8).to_vector2_array()
		a[Mesh.ARRAY_INDEX] = bin.slice(int(m.index), int(m.index) + int(m.tris) * 12).to_int32_array()
		var format := 0
		if m.thin:
			a[Mesh.ARRAY_COLOR] = _colors(bin.slice(int(m.c0), int(m.c0) + n * 4))
			a[Mesh.ARRAY_CUSTOM0] = bin.slice(int(m.c1), int(m.c1) + n * 4)
			format = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		else: a[Mesh.ARRAY_TEX_UV] = bin.slice(int(m.uv), int(m.uv) + n * 8).to_vector2_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, format)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var kind := night.kind_of(m.name)
		if m.name == "lamp":
			mi.material_override = actor(true)
			night.mats.lamp = mi.material_override
		else:
			mi.material_override = material(kind, m.zone, m.thin)
			if not night.mats.has(kind): night.mats[kind] = mi.material_override
		if m.zone == "stones": stones = mi
		if m.has("x0"):                                 # one strip of a long thing
			mi.extra_cull_margin = 2.0
			strips.append([mi, KIND.get(kind, 0), float(m.x0), float(m.x1)])
			if not night.parts.has(m.name):
				var all := MeshInstance3D.new()
				var at: Array = info.origins.get(m.name, [0, 0, 0])
				all.position = Vector3(at[0], at[1], at[2])
				night.add_child(all)
				night.parts[m.name] = all
		if night.parts.has(m.name):                     # a second part of the same thing: it goes where the first goes
			night.parts[m.name].add_child(mi)
			continue
		var o: Array = info.origins.get(m.name, [0, 0, 0])
		mi.position = Vector3(o[0], o[1], o[2])
		night.add_child(mi)
		night.parts[m.name] = mi
	_grass(bin.slice(int(info.grass_at), int(info.grass_at) + int(info.grass) * 32).to_float32_array())
	return info

## The keeper, the cat, the wheel: parts of the same size and place as in models/n1, drawn anew.
func actor_mesh(n: String) -> Mesh:
	if not store.has("actors"):
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "actors.json"))
		var bin := FileAccess.get_file_as_bytes(DIR + "actors.bin").decompress(int(all.size), FileAccess.COMPRESSION_DEFLATE)
		store.actors = {}
		for m: Dictionary in all.meshes:
			var v := int(m.verts)
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = bin.slice(int(m.pos), int(m.pos) + v * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = bin.slice(int(m.nor), int(m.nor) + v * 12).to_vector3_array()
			a[Mesh.ARRAY_COLOR] = _colors(bin.slice(int(m.c0), int(m.c0) + v * 4))
			a[Mesh.ARRAY_INDEX] = bin.slice(int(m.index), int(m.index) + int(m.tris) * 12).to_int32_array()
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			store.actors[m.name] = mesh
	return store.actors[n]

func _colors(b: PackedByteArray) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(b.size() / 4)
	for i in out.size(): out[i] = Color8(b[i * 4], b[i * 4 + 1], b[i * 4 + 2], b[i * 4 + 3])
	return out

## One tuft, many times: blades that bend, and for some of them a flower.
func _tuft(blades: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades + 1:
		var flower := b == blades
		var r := 0.13 * sqrt(dice.randf())
		var at := Vector3.FORWARD.rotated(Vector3.UP, dice.randf() * TAU) * r
		var out := Vector3.FORWARD.rotated(Vector3.UP, dice.randf() * TAU)
		var side := out.cross(Vector3.UP)
		var h := dice.randf_range(0.13, 0.31) if not flower else 0.30
		var bend := dice.randf_range(0.15, 0.75)
		var w := dice.randf_range(0.0065, 0.0125)
		var shade := dice.randf()
		var at_h := func(t: float) -> Vector3: return at + out * h * bend * t * t + Vector3.UP * h * (t - 0.2 * bend * t * t)
		if not flower:
			for s in 3:
				var t0 := s / 3.0
				var t1 := (s + 1) / 3.0
				var q := [[t0, -1.0], [t0, 1.0], [t1, 1.0], [t0, -1.0], [t1, 1.0], [t1, -1.0]]
				for p: Array in q.slice(0, 3 if s == 2 else 6):
					st.set_uv(Vector2(p[0], shade))
					st.set_uv2(Vector2.ZERO)
					st.add_vertex(at_h.call(p[0]) + side * w * p[1] * (1.0 - p[0] * 0.92))
		else:
			for k in 5:
				var c: Vector3 = at_h.call(1.0)
				var d := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 5.0)
				var e := d.cross(Vector3.UP)
				for v: Vector3 in [c, c + d * 0.022 + e * 0.014 + Vector3.UP * 0.010, c + d * 0.030 - e * 0.004 + Vector3.UP * 0.014, c, c + d * 0.030 - e * 0.004 + Vector3.UP * 0.014, c + d * 0.020 - e * 0.016 + Vector3.UP * 0.010]:
					st.set_uv(Vector2(1.0, shade))
					st.set_uv2(Vector2(1, 0))
					st.add_vertex(v)
	st.index()
	return st.commit()

func _grass(f: PackedFloat32Array) -> void:
	grass = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _tuft(7 if small else 11)
	mm.instance_count = f.size() / 8
	for i in mm.instance_count:
		var o := i * 8
		var turn := Basis(Vector3.UP, f[o + 7] * TAU * 5.0).scaled(Vector3.ONE * f[o + 3])
		mm.set_instance_transform(i, Transform3D(turn, Vector3(f[o], f[o + 1], f[o + 2])))
		mm.set_instance_custom_data(i, Color(f[o + 5], f[o + 6], f[o + 7], f[o + 4] / 3.0))
	grass.multimesh = mm
	grass_mat = shader("film_grass")
	night.lit_mats.append(grass_mat)
	grass.material_override = grass_mat
	night._never_cull(grass)
	night.add_child(grass)

func actor(glass := false) -> ShaderMaterial:
	var m := shader("film_actor")
	m.set_shader_parameter("glass", glass)
	m.set_shader_parameter("lamp", 0.0)
	actors.append(m)
	return m

## Bare earth under what the light puts there: seen only through the gap at the rim of the light.
func add_earth(r: Rect2, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_color(Color(0.50, 0.42, 0.32, 0.5))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(r.position.x + r.size.x * c.x, y, r.position.y + r.size.y * c.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = actor()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	night.add_child(mi)

func add_sky() -> void:
	sky = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 2000.0
	ball.height = 4000.0
	ball.radial_segments = 48
	ball.rings = 24
	sky.mesh = ball
	sky.material_override = shader("film_sky")
	sky.material_override.render_priority = -100
	sky.material_override.set_shader_parameter("still", picture("sky", false))
	sky.material_override.set_shader_parameter("clouds", picture("clouds", false))
	sky.extra_cull_margin = 16000.0
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	night.add_child(sky)

## The sea: small squares near the island, large ones out at the edge of the world.
func add_sea() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var ticks := func(from: float, mid0: float, mid1: float, to: float, step: float, far: int) -> PackedFloat32Array:
		var o := PackedFloat32Array()
		for i in far: o.append(lerpf(mid0, from, pow(float(far - i) / far, 3.4)))
		for i in int((mid1 - mid0) / step) + 1: o.append(mid0 + i * step)
		for i in far: o.append(lerpf(o[-1] if i == 0 else mid1, to, pow(float(i + 1) / far, 3.4)))
		return o
	var step := 0.75 if small else 0.45
	var xs: PackedFloat32Array = ticks.call(-1900.0, -17.0, 22.0, 1900.0, step, 44)
	var zs: PackedFloat32Array = ticks.call(-1500.0, -14.0, 13.0, 30.0, step, 44)
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for z in zs:
		for x in xs: v.append(Vector3(x, 0, z))
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var a := j * xs.size() + i
			var b := a + xs.size()
			ix.append_array([a, a + 1, b + 1, a, b + 1, b])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	mi.mesh = ArrayMesh.new()
	mi.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.position = Vector3(0, -0.85, 0)
	mi.extra_cull_margin = 300.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := shader("film_sea")
	m.set_shader_parameter("noise3", noise3())
	m.set_shader_parameter("shore", _shore())
	night.lit_mats.append(m)
	mi.material_override = m
	night.add_child(mi)
	return mi

func _shore() -> Texture2D:
	var key := dir + "shore.pic"
	if not store.has(key):
		var im := Image.new()
		im.load_webp_from_buffer(FileAccess.get_file_as_bytes(key))
		store[key] = ImageTexture.create_from_image(im)
	return store[key]

func add_beam() -> void:
	var cone := MeshInstance3D.new()
	cone.mesh = SphereMesh.new()
	cone.mesh.radial_segments = 32
	cone.mesh.rings = 16
	cone.extra_cull_margin = 16000.0
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam = shader("film_beam")
	cone.material_override = beam
	beam.set_shader_parameter("noise3", noise3())
	beam.render_priority = 20
	night.add_child(cone)
	var halo := MeshInstance3D.new()
	halo.mesh = QuadMesh.new()
	halo.mesh.size = Vector2(14, 14)
	halo.material_override = shader("film_halo")
	halo.material_override.render_priority = 21
	halo.extra_cull_margin = 16000.0
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	night.add_child(halo)

func dress(env: Environment) -> void:
	night.lamp_halo.visible = false
	night.cam.near = 0.4
	night.cam.far = 2200.0
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.03, 0.035)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = false
	env.glow_intensity = 0.75
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.58
	for i in 7: env.set_glow_level(i, [0.0, 0.3, 0.6, 0.9, 1.0, 1.0, 0.8][i])

## What the night says to its own materials goes on to their twins.
func set_wake(v: float) -> void:
	waking = v
	for m in mats: m.set_shader_parameter("wake", v)
	for m in actors: m.set_shader_parameter("kindled", clampf(v - 1.0, 0.0, 1.0))
	if stones: stones.visible = v < 1.0

func set_cut(y: float) -> void:
	for m in mats: m.set_shader_parameter("cut_y", y)

func draw_at(q: int) -> void:
	grass.multimesh.visible_instance_count = int(grass.multimesh.instance_count * ([1.0, 0.45, 0.35, 0.2, 0.12] if small else [1.0, 0.7, 0.5, 0.35, 0.2])[q])
	if small: night.get_viewport().scaling_3d_scale = [1.0, 0.85, 0.72, 0.6, 0.5][q]        # such screens have more dots than one sees
	if beam: beam.set_shader_parameter("steps", [18, 8, 6, 5, 4][q])

func tick() -> void:
	var k := night.keeper
	var at: Vector3 = k.lantern.global_position if k.lantern else Vector3(0, -99, 0)
	var l := Vector4(at.x, at.y - 0.17, at.z, (0.92 + 0.08 * sin(night.time * 7.3) * sin(night.time * 3.1)) * (1.0 - night.dawn) if k.visible else 0.0)
	var w := Vector4(k.global_position.x, k.global_position.y, k.global_position.z, 1.0 if k.visible else 0.0)
	for m in mats:
		m.set_shader_parameter("lantern", l)
		m.set_shader_parameter("who", w)
	for m in actors: m.set_shader_parameter("lantern", l)
	grass_mat.set_shader_parameter("lantern", l)
	var b := night.beam
	var morning := night.dawn > 0.0
	var half := b.r.x * b.on * 1.04 + (1.6 if waking < 1.0 else 0.15)
	for s: Array in strips:
		if s[1] == 2: s[0].visible = morning or b.on > 0.0 and s[3] > b.x - half and s[2] < b.x + half
		elif s[1] == 1: s[0].visible = night.dawn <= 0.5
