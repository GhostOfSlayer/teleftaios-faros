class_name Film
extends RefCounted
## The nights that look like the film. Their models and their baked light come from blender/film, their sky from film/sky.mjs,
## all in models/film/. A night asks for it with Film.new(self, "n1"); the rules know nothing about it.

const DIR := "res://models/film/"
const KIND := {past = 2, front = 2, item = 2, soil = 2, afloat = 2, now = 1, now_front = 1, blank = 1}

const LATER: Array[String] = ["n2", "n3", "n4", "n5", "n6"]
const OF_NIGHT := {1: ["n1"], 2: ["n2"], 3: ["n3"], 4: ["n1", "n4", "n6"], 5: ["n5"]}      # 5 is the rock, before the last night
const HAZE := {3: 0.62, 5: 0.62}      # where the camera looks along the beam there is less of it in the way

static var store := {}         # pictures and sounds of noise that every visit to a night shares

var night: Night
var dir := ""
var info := {}
var mats: Array[ShaderMaterial] = []           # every material of the land, the twins too
var kinds := {}                                # kind: all its materials; the first one is mats[kind] of the night
var twins := {}                                # kind: the materials that follow mats[kind] of the night
var actors: Array[ShaderMaterial] = []
var beam: ShaderMaterial
var grass: MultiMeshInstance3D
var grass_mat: ShaderMaterial
var meadows: Array[MultiMeshInstance3D] = []
var stones: MeshInstance3D
var waking := 2.0
var sky: MeshInstance3D
var strips := []                               # [what, its time, from x, to x]: those the beam cannot reach are not drawn
var small := false                             # phones: pictures of half the size


## The browser does not fetch every night at the start, only the one that is about to begin. Elsewhere they are all there.
static var off := false

static func bring(names: Array, to: Node, shown := true) -> void:
	if shown: off = false
	for d: String in names:
		if off or exists(d) or not OS.has_feature("web"): continue
		var path := "/tmp/film_%s.pck" % d
		var ask := HTTPRequest.new()
		to.add_child(ask)
		var bar := ColorRect.new()
		if shown:                                       # a thin line that fills, no words
			bar.color = Color(0.98, 0.78, 0.42, 0.8)
			var layer := CanvasLayer.new()
			layer.add_child(bar)
			ask.add_child(layer)
		for again in 4 if shown else 2:
			if exists(d): break
			ask.request(JavaScriptBridge.eval("new URL('film_%s.pck', location.href).href" % d))
			var done := [false, PackedByteArray()]
			ask.request_completed.connect(func(r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
				done[0] = true
				if r == HTTPRequest.RESULT_SUCCESS and code == 200: done[1] = body, CONNECT_ONE_SHOT)
			while not done[0]:
				await to.get_tree().process_frame
				if shown:
					var s := to.get_viewport().get_visible_rect().size
					bar.size = Vector2(s.x * 0.36 * clampf(ask.get_downloaded_bytes() / maxf(ask.get_body_size(), 1.0), 0.02, 1.0), 2.0)
					bar.position = Vector2(s.x * 0.32, s.y * 0.5)
			if done[1].size() > 0:
				var f := FileAccess.open(path, FileAccess.WRITE)
				f.store_buffer(done[1])
				f.close()
				ProjectSettings.load_resource_pack(path)
			if not exists(d): await to.get_tree().create_timer(2.0).timeout
		if shown and not exists(d): off = true              # no connection: the night is played with the plain models of before
		ask.queue_free()

static func exists(d: String) -> bool:
	return not off and FileAccess.file_exists(DIR + d + "/film.json")

static func globals() -> void:
	if store.has("globals"): return
	store.globals = true
	RenderingServer.global_shader_parameter_add("film_lens", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(1.0, 1.15, 0.010))
	for i in Mood.FILM_NAMES.size(): RenderingServer.global_shader_parameter_add(Mood.FILM_NAMES[i], RenderingServer.GLOBAL_VAR_TYPE_VEC3, Mood.FILM[1][i])

func _init(n: Night, d: String) -> void:
	night = n
	dir = DIR + d + "/"
	globals()
	small = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile") or n.small_pictures
	for i in Mood.FILM_NAMES.size(): RenderingServer.global_shader_parameter_set(Mood.FILM_NAMES[i], Mood.FILM[n.hour if n.hour else n.number][i])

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
	var key := "%s %s %s %s" % [dir, kind, zone, thin]
	if twins.has(key): return twins[key]
	var m := shader("film")
	m.set_shader_parameter("era", KIND.get(kind, 0))
	m.set_shader_parameter("thin", thin)
	m.set_shader_parameter("stones", zone == "stones")
	m.set_shader_parameter("rises", kind in ["past", "front", "item"])
	m.set_shader_parameter("front_wall", kind in ["front", "now_front"])
	m.set_shader_parameter("noise3", noise3())
	if not dir.ends_with("/n1/"): m.set_shader_parameter("lift", 1.5)
	m.set_shader_parameter("pieces", store[dir + "pieces"])
	if info.get("view", false):
		m.set_shader_parameter("view", true)
		if not thin:
			m.set_shader_parameter("light_n", picture(zone + ("_l" if kind == "past" else "_n")))
			m.set_shader_parameter("light_w", picture(zone + "_w"))
			m.set_shader_parameter("light_d", picture(zone + "_d"))
	elif not thin:
		if zone in ["now", "always"]: m.set_shader_parameter("light_n", picture(zone + "_n"))
		if zone != "now":
			m.set_shader_parameter("light_l", picture(zone + "_l"))
			m.set_shader_parameter("light_w", picture(zone + "_w"))
			m.set_shader_parameter("light_d", picture(zone + "_d"))
	twins[key] = m
	if not kinds.has(kind): kinds[kind] = []
	kinds[kind].append(m)
	mats.append(m)
	night.lit_mats.append(m)
	return m

## The models of the night, in place of Night.load_models. A night can hold more than one place.
func load_models(d: String) -> Dictionary:
	dir = DIR + d + "/"
	info = JSON.parse_string(FileAccess.get_file_as_string(dir + "film.json"))
	var others := {}                                # what an earlier place has put under the same names
	for p: String in night.parts: others[p] = true
	var bin := FileAccess.get_file_as_bytes(dir + "film.bin").decompress(int(info.size), FileAccess.COMPRESSION_ZSTD)
	var t: Dictionary = info.pieces
	store[dir + "pieces"] = ImageTexture.create_from_image(Image.create_from_data(int(t.w), int(t.h), false, Image.FORMAT_RGBAF, bin.slice(int(t.at), int(t.at) + int(t.w * t.h) * 16)))
	for m: Dictionary in info.meshes:
		var mesh := ArrayMesh.new()                     # written by tools/pack_film.gd in the form the graphics card wants
		RenderingServer.mesh_add_surface(mesh.get_rid(), {primitive = RenderingServer.PRIMITIVE_TRIANGLES, format = int(m.format), vertex_count = int(m.verts), index_count = int(m.tris) * 3,
			vertex_data = bin.slice(int(m.v[0]), int(m.v[0] + m.v[1])), attribute_data = bin.slice(int(m.a[0]), int(m.a[0] + m.a[1])), index_data = bin.slice(int(m.i[0]), int(m.i[0] + m.i[1])),
			aabb = AABB(Vector3(m.box[0], m.box[1], m.box[2]), Vector3(m.box[3], m.box[4], m.box[5])), uv_scale = Vector4(m.scale[0], m.scale[1], m.scale[2], m.scale[3])})
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var kind := night.kind_of(m.name)
		var name: String = m.name if not others.has(m.name) else d + "_" + m.name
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
			if not night.parts.has(name):
				var all := MeshInstance3D.new()
				var at: Array = info.origins.get(m.name, [0, 0, 0])
				all.position = Vector3(at[0], at[1], at[2])
				night.add_child(all)
				night.parts[name] = all
		if night.parts.has(name):                       # a second part of the same thing: it goes where the first goes
			night.parts[name].add_child(mi)
			continue
		var o: Array = info.origins.get(m.name, [0, 0, 0])
		mi.position = Vector3(o[0], o[1], o[2])
		night.add_child(mi)
		night.parts[name] = mi
	if others.is_empty():
		var rooms: Array[Vector4] = []
		var glow: Array[Vector3] = []
		for r: Array in info.get("rooms", [[4.6, 10.0, -4.3, -1.2]]): rooms.append(Vector4(r[0], r[2], r[1], r[3]))
		for g: Array in info.get("glow", [[8.25, 2.6, -2.6], [9.1, 1.95, -3.6]]): glow.append(Vector3(g[0], g[1], g[2]))
		while rooms.size() < 2: rooms.append(Vector4(0, 0, -1, -1))
		while glow.size() < 4: glow.append(Vector3(0, -99, 0))
		for m in actors:
			m.set_shader_parameter("rooms", rooms)
			m.set_shader_parameter("lamps", glow)
			m.set_shader_parameter("floor_y", info.get("floor", 1.4))
	else: _sea_of_this_place()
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
	meadows.append(grass)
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
	mi.mesh = _sea_mesh()
	mi.position = Vector3(0, -0.85, 0)
	mi.extra_cull_margin = 300.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := shader("film_sea")
	m.set_shader_parameter("noise3", noise3())
	m.set_shader_parameter("shore", _shore())
	m.set_shader_parameter("shore_at", sea_at())
	night.lit_mats.append(m)
	mi.material_override = m
	night.add_child(mi)
	return mi

## A second place has brought its own shores.
func _sea_of_this_place() -> void:
	if not night.parts.has("sea") or not info.get("sea"): return
	night.parts.sea.mesh = _sea_mesh()
	night.parts.sea.material_override.set_shader_parameter("shore", _shore())
	night.parts.sea.material_override.set_shader_parameter("shore_at", sea_at())

## In the last picture each place has its own lamps. lamps: name of the place, how bright.
func light_homes(lamps: Dictionary) -> void:
	var at: Array[Vector4] = []
	for p: String in info.homes: at.append(Vector4(info.homes[p][0], info.homes[p][1], info.homes[p][2], lamps.get(p, 0.0)))
	for m in mats: m.set_shader_parameter("homes", at)
	for i in at.size(): at[i] += Vector4(0, 0.7, 0.3, 0)
	night.parts.sea.material_override.set_shader_parameter("homes", at)
	night.parts.sea.material_override.set_shader_parameter("homes_n", at.size())

func _sea_mesh() -> ArrayMesh:
	var ticks := func(from: float, mid0: float, mid1: float, to: float, step: float, far: int) -> PackedFloat32Array:
		var o := PackedFloat32Array()
		for i in far: o.append(lerpf(mid0, from, pow(float(far - i) / far, 3.4)))
		for i in int((mid1 - mid0) / step) + 1: o.append(mid0 + i * step)
		for i in far: o.append(lerpf(o[-1] if i == 0 else mid1, to, pow(float(i + 1) / far, 3.4)))
		return o
	var step := 0.75 if small else 0.45
	var s: Vector4 = sea_at()
	var xs: PackedFloat32Array = ticks.call(-1900.0, s.x - 2.0, s.x + s.z + 2.0, 1900.0, step * maxf(1.0, s.z / 40.0), 44)
	var zs: PackedFloat32Array = ticks.call(-1500.0, s.y - 1.5, s.y + s.w + 1.0, 30.0, step, 44)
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
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

## The high sea of now and, inside the light, the low one of then. See Night.split_sea.
func split_sea(at_high: float, at_low: float) -> void:
	var high: ShaderMaterial = night.parts.sea.material_override
	night.parts.sea.position.y = at_high
	high.set_shader_parameter("level", 1)
	high.set_shader_parameter("sea_y", at_high)
	var s := sea_at()
	var low := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(s.z + 4.0, s.w + 2.0)
	plane.subdivide_width = int(plane.size.x / 0.6)
	plane.subdivide_depth = int(plane.size.y / 0.6)
	low.mesh = plane
	low.position = Vector3(s.x + s.z / 2.0, at_low, s.y + s.w / 2.0)
	low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := shader("film_sea")
	m.set_shader_parameter("noise3", noise3())
	m.set_shader_parameter("shore", _shore("shore_low.pic"))
	m.set_shader_parameter("shore_at", s)
	m.set_shader_parameter("level", 2)
	m.set_shader_parameter("sea_y", at_low)
	night.lit_mats.append(m)
	low.material_override = m
	night.add_child(low)
	var wall := night.tube(14, 160, "film_wall")
	wall.material_override.set_shader_parameter("top", at_high)
	wall.material_override.set_shader_parameter("noise3", noise3())
	night.add_child(wall)
	for k in mats: k.set_shader_parameter("water", at_high)

func sea_at() -> Vector4:
	var s: Variant = info.get("sea")
	return Vector4(s.x0, s.z0, s.w, s.h) if s else Vector4(-15, -12.5, 35, 24.5)

func _shore(n := "shore.pic") -> Texture2D:
	var key := dir + n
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
	for g in meadows: g.multimesh.visible_instance_count = int(g.multimesh.instance_count * ([1.0, 0.45, 0.35, 0.2, 0.12] if small else [1.0, 0.7, 0.5, 0.35, 0.2])[q])
	if small: night.get_viewport().scaling_3d_scale = [1.0, 0.85, 0.72, 0.6, 0.5][q]        # such screens have more dots than one sees
	if beam: beam.set_shader_parameter("steps", [18, 8, 6, 5, 4][q])

func tick() -> void:
	var k := night.keeper
	var at: Vector3 = k.lantern.global_position if k.lantern else Vector3(0, -99, 0)
	var l := Vector4(at.x, at.y - 0.17, at.z, (0.92 + 0.08 * sin(night.time * 7.3) * sin(night.time * 3.1)) * (1.0 - night.dawn) if k.visible else 0.0)
	for kind: String in ["item", "blank"]:          # what shines so that one sees it can be taken
		if kinds.has(kind) and kinds[kind].size() > 1:
			for m: ShaderMaterial in kinds[kind].slice(1): m.set_shader_parameter("highlight", night.mats[kind].get_shader_parameter("highlight"))
	var w := Vector4(k.global_position.x, k.global_position.y, k.global_position.z, 1.0 if k.visible else 0.0)
	for m in mats:
		m.set_shader_parameter("lantern", l)
		m.set_shader_parameter("who", w)
	for m in actors: m.set_shader_parameter("lantern", l)
	for g in meadows: g.material_override.set_shader_parameter("lantern", l)
	var b := night.beam
	var morning := night.dawn > 0.0
	if beam:
		var less := 1.0                     # where much of the beam stands between the eye and what it lights
		if night.number == 4 and not night.hour: less = lerpf(1.0, 0.13, smoothstep(-5.0, -15.0, b.x))
		elif night.number == 2: less = lerpf(1.0, 0.6, smoothstep(-3.0, -7.0, b.x))
		beam.set_shader_parameter("strength", 2.7 * HAZE.get(night.hour if night.hour else night.number, 1.0) * less)
	var half := b.r.x * b.on * 1.04 + (1.6 if waking < 1.0 else 0.15)
	for s: Array in strips:
		if s[1] == 2: s[0].visible = morning or b.on > 0.0 and s[3] > b.x - half and s[2] < b.x + half
		elif s[1] == 1: s[0].visible = night.dawn <= 0.5
