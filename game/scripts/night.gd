class_name Night
extends Node3D
## What every night shares: the world and its light, sound, walking, ropes, camera, dawn.
## Each night (night1.gd to night4.gd) adds its land, its puzzles and its words.

enum { TITLE, FIRST_DARK, KINDLING, PLAY, READING, ENDING, OVER, ASKING }

const WORST := 4                          # the coarsest quality
const SKY := ["low", "top", "glow", "moon_dir", "moon_tint", "moon_size", "moon_bite", "stars", "clouds", "day_low", "day_mid", "day_top", "sun_dir", "sun_tint", "day_clouds"]
const SEA := ["low", "day_low", "moon_dir", "moon_tint", "moon_path", "sun_dir", "sun_tint", "haze", "haze_tint"]
const MARK_GAP := 124.0                   # two marks closer than this could take each other's tap
const ACTORS := "res://models/n1/"        # the keeper, the cat and the rope wheel belong to every night

var number := 1
var subtitle := ""             # instead of the name of the night
var spots := {}                # name: {stand, mark, face}; a spot with "edge" stays reachable from the side of the screen
var places := {}               # name: {lo, hi, start, alive}; what one jar can light
var ropes := {}                # spot name: place it belongs to
var wheels := {}               # spot name: wheel
var active := ""               # the place the lamp is burning for
var asking := ""
var loops: Array[String] = ["sea", "drone", "lullaby"]
var motes: MultiMeshInstance3D
var held: Node3D               # what the keeper carries
var pitch := 0.337             # how steeply the camera looks down
var pitch_want := 0.337
var state := TITLE
var beam := Beam.new()
var nav: Nav
var ui := Ui.new()
var keeper := Keeper.new()
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var parts := {}
var mats := {}
var kinds_here := {}           # name of a model: what it is this night, if not what kind_of says
var lamp_halo: MeshInstance3D
var answer_halo: MeshInstance3D
var sounds := {}
var voices: Array[AudioStreamPlayer] = []
var levels := {}

var goal := ""                 # the spot the keeper is walking to
var after_walk := Callable()
var after_letter := Callable()
var at_rope := ""
var rope_target := 0.0
var clicked_x := 0.0
var press_at := Vector2.ZERO
var press_x := 0.0
var pressed := false
var stuck := 0.0                # seconds since the player last got anywhere
var dragged := false
var ever_dragged := false
var reach := 7.0               # how far the light moves for one drag across the screen
var dawn := 0.0
var cut := 0.0
var time := 0.0
var cam_focus := Vector3(1.5, 2.6, -1)
var cam_dist := 20.0
var revealed := false         # the camera stays wide until the player moves
var slow := 0.0
var smooth_for := 0.0          # seconds it has run well at this quality
var patience := 20.0           # how long it must run well before the picture is made finer again
var raised_at := -999.0
var quality := 0
var finest := 0                # phones in a browser never get the glow
var hour := 0                  # which sky, see mood.gd; the number of the night unless set
var wake := 2.0                # what the light brings back: 0 to 1 it rises, 1 to 2 its lamps are lit
var showing := false           # the camera goes to see it
var bloom := 1.0               # the music of a place waits for its walls
var lift := 0.0                # how far the picture is raised so that the dial does not cover the light
var resumed := {}              # what this night went on from, until it begins
var kept_text := ""            # the last snapshot, without what never stands still
var keep_clock := 0.0
var leaving := false
var test := false
var steady := false            # pictures are taken: the quality stays
var test_clock := 0.0
var extra := {}
var notice := Vector3.INF     # something he has just seen from the corner of his eye
var petted := 0.0              # seconds of stroking the cat that are left
var tail_time := 0.0
var hinted := {}               # how many steps of help have been given, for each thing
var traces: Array[Traces] = []  # who is still at home, see traces.gd
var pick := ""                # with keys: the mark that Enter goes to
var picked := false            # and it was the player who chose it
var walk_block := 0.0          # how long he has been walking into something
var lit_mats: Array[ShaderMaterial] = []      # what the edge of the light is drawn on
var heard := {}                # voices one can hear now, for the captions
var shove := 0.0               # he is pushing something
var film: Film                 # only for a night that looks like the film, see film.gd
var small_pictures := false


func _ready() -> void:
	add_to_group("faros_night")
	add_to_group("faros_ui")
	Keys.setup()
	if OS.has_feature("web"):
		test = str(JavaScriptBridge.eval("location.hash")).begins_with("#test")
	setup()
	keeper.nav = nav
	_build_sound()
	add_child(ui)
	Shell.note("night %d" % number)
	ui.night_key = subtitle if subtitle != "" else "night%d" % number
	ui.again.pressed.connect(func() -> void: play_night(number))
	ui.next.pressed.connect(func() -> void: play_night(number + 1))
	ui.night_chosen.connect(play_night)
	ui.ask_yes.pressed.connect(func() -> void: _answer(true))
	ui.help_button.pressed.connect(help)
	ui.ask_no.pressed.connect(func() -> void: _answer(false))
	keeper.arrived.connect(_on_arrived)
	keeper.stepped.connect(func(hard: bool) -> void: play(("step_stone%d" if hard else "step_grass%d") % randi_range(0, 2), -9.0, randf_range(0.92, 1.08)))
	RenderingServer.global_shader_parameter_set("lamp_pos", parts.lamp.position)
	restyle()
	set_wake(2.0)
	finest = int(OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile"))
	_draw_at(finest)
	if not Save.mid.is_empty() and not Save.quick:
		_resume(Save.mid)
	beam.apply()
	_light()
	_camera(0.0, true)
	ui.fade(ui.veil, 0.0, 2.5)
	if Save.quick:
		Save.quick = false
		ui.title.modulate.a = 0.0
		ui.tap.modulate.a = 0.0
		ui.sub.add_theme_font_size_override("font_size", 46)
		get_tree().create_timer(3.2, false).timeout.connect(func() -> void:
			if state == TITLE: _begin())
	else:
		ui.offer_nights(Save.unlocked, number, not resumed.is_empty())
		ui.fresh.pressed.connect(start_over)
	ui.retext()

## Go to a night, this one again or another, as part of the same visit.
func play_night(n: int) -> void:
	Save.night = clampi(n, 1, 4)
	Save.quick = true
	leaving = true
	Save.store_mid({})
	if get_tree().current_scene: get_tree().reload_current_scene()

func leave() -> void:                       # what is on the table is no longer what is saved
	leaving = true

## The menu has changed something.
func restyle() -> void:
	for m in lit_mats: m.set_shader_parameter("plain_edge", Shell.strong)

func start_over() -> void:
	get_tree().paused = false
	play_night(number if number != 4 or not Save.crank else 5)      # the last night is not begun from its story's start

# ------------------------------------------------------------------ leaving and coming back

## Properties of the night that must be as they were. "land.x" is a property of its land.
func kept() -> Array[String]:
	return []

func kept_loosely() -> Array[String]:       # the same, for what moves by itself: no reason to save again
	return []

func restored() -> void:                    # after a snapshot has been put back
	pass

func _settled() -> bool:                    # nothing is on its way, so this is a place one can come back to
	return state in [FIRST_DARK, PLAY] and not keeper.walking() and goal == "" and absf(rope_target - beam.x) < 0.06 \
		and (state == PLAY or number == 4)

func _get_kept(path: String) -> Variant:
	return get("land").get(path.substr(5)) if path.begins_with("land.") else get(path)

func snapshot() -> Dictionary:
	var things := {}
	for k in kept(): things[k] = _get_kept(k)
	var paid := {}
	for p: String in places:
		if places[p].get("paid", false):
			paid[p] = snappedf(beam.x if p == active else float(places[p].get("x", places[p].start)), 0.01)
	return {night = number, rock = number == 4 and not Save.crank, state = state, lit = Save.lit.duplicate(),
		at = [snappedf(keeper.at.x, 0.01), snappedf(keeper.at.y, 0.01)], face = snappedf(keeper.rotation.y, 0.1),
		x = snappedf(beam.x, 0.01), lo = beam.min_x, hi = beam.max_x, on = beam.on, lamp = mats.lamp.get_shader_parameter("lamp"),
		active = active, paid = paid, rope = at_rope, turned = ever_dragged, drops = ui.drops, things = things.duplicate(true)}

func _keep(dt: float) -> void:
	keep_clock -= dt
	if keep_clock > 0.0 or leaving or not _settled():
		return
	keep_clock = 0.4
	var now := snapshot()
	var text := JSON.stringify(now)
	if text == kept_text:
		return
	kept_text = text
	for k in kept_loosely(): now.things[k] = _get_kept(k)
	Save.store_mid(now)

## A value from a file, only if it is of the kind the night expects.
static func _like(was: Variant, v: Variant) -> Variant:
	match typeof(was):
		TYPE_INT: return int(v) if v is float or v is int else was
		TYPE_FLOAT: return float(v) if (v is float or v is int) and is_finite(v) else was
		TYPE_BOOL: return v if v is bool else was
		TYPE_STRING: return v if v is String else was
		TYPE_DICTIONARY:
			if not v is Dictionary: return was
			var out: Dictionary = v.duplicate()
			for k: Variant in was: out[k] = _like(was[k], v.get(k, was[k]))
			return out
	return was

func _resume(m: Dictionary) -> void:
	resumed = m
	Save.lit.assign(m.lit.filter(func(p: Variant) -> bool: return p is String))
	var things: Dictionary = _like({}, m.get("things"))
	for k in kept() + kept_loosely():
		var v: Variant = _like(_get_kept(k), things.get(k))
		if k.begins_with("land."): get("land").set(k.substr(5), v)
		else: set(k, v)
	var paid: Dictionary = _like({}, m.get("paid"))
	for p: String in paid:
		if places.has(p):
			places[p].paid = true
			places[p].x = clampf(_like(float(places[p].start), paid[p]), places[p].lo, places[p].hi)
	active = _like("", m.get("active"))
	if active != "" and not places.has(active): active = ""
	beam.min_x = _like(beam.min_x, m.get("lo"))
	beam.max_x = maxf(beam.min_x, _like(beam.max_x, m.get("hi")))
	beam.move_to(_like(beam.x, m.get("x")))
	beam.on = clampf(_like(0.0, m.get("on")), 0.0, 1.0)
	rope_target = beam.x
	set_lamp(clampf(_like(0.0, m.get("lamp")), 0.0, 1.5))
	ui.drops = _like(ui.drops, m.get("drops"))
	ever_dragged = _like(false, m.get("turned"))
	restored()
	nav.refresh()
	var at: Variant = m.get("at")
	if at is Array and at.size() == 2:
		var p := Vector2(_like(keeper.at.x, at[0]), _like(keeper.at.y, at[1]))
		if not nav.grid.is_point_solid(nav.nearest_free(p)):      # otherwise he waits where the night begins
			keeper.place(p, _like(0.0, m.get("face")))

## The words of the beginning are not said again: one is simply there.
func _go_on() -> void:
	state = FIRST_DARK if int(_like(PLAY, resumed.get("state"))) == FIRST_DARK else PLAY
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	var rope: String = _like("", resumed.get("rope"))
	if spots.has(rope) and keeper.at.distance_to(spots[rope].stand) < 0.7:
		hold_rope_quiet(rope)
	resumed = {}

# ------------------------------------------------------------------ what each night fills in

func setup() -> void:
	pass

func begin() -> void:                       # the first words, after the title
	pass

func spot_on(_s: String) -> bool:           # can it be used now?
	return false

func use(_s: String) -> void:
	pass

func hint() -> String:                      # what the player is at now: a key of Hints.STEPS
	return ""

func tick(_dt: float) -> void:              # rules, hints and moving parts
	pass

func blocked(_to: Vector2) -> String:       # why one cannot walk there: a text key, or "" to stay silent
	return "no_way"

func before_walk(_to: Vector2) -> void:
	pass

func view(_tall: float) -> Array:           # where the camera looks, from how far
	return [Vector3(keeper.at.x, 1.9, -0.8), 14.0]

func inside() -> bool:                      # the front wall is taken away
	return false

func see_inside() -> bool:                  # also when one looks in from outside
	return inside()

func mix_levels() -> Dictionary:
	return {}

func test_points() -> Dictionary:           # places on the ground that tools/play.mjs taps
	return {}

# ------------------------------------------------------------------ building

func build_world(dir: String) -> Dictionary:
	if Film.exists(dir) and not film: film = Film.new(self, dir)
	if film: _material("actor")
	var info := load_models(dir)
	for s: String in info.stations:
		var p: Array = info.stations[s]
		add_wheel(s, Vector3(p[0], p[1] + 1.15, p[2] + 0.02))
	keeper.body = _mesh(ACTORS + "keeper_body", mats.actor)
	keeper.lantern = _mesh(ACTORS + "keeper_lantern", mats.actor)
	keeper.head = _mesh(ACTORS + "keeper_head", mats.actor)
	keeper.cap = _mesh(ACTORS + "keeper_cap", mats.actor)
	keeper.arm_r = _mesh(ACTORS + "keeper_arm_r", mats.actor)
	keeper.arm_l = _mesh(ACTORS + "keeper_arm_l", mats.actor)
	keeper.arm_r.position = Vector3(0.17, 0.74, 0)
	keeper.arm_l.position = Vector3(-0.17, 0.74, 0)
	for n: Node3D in [keeper.head, keeper.cap, keeper.arm_r, keeper.arm_l]:
		keeper.body.add_child(n)
	for i in 2:
		keeper.boots.append(_mesh(ACTORS + "keeper_boot", mats.actor))
	keeper.glow = OmniLight3D.new()
	keeper.glow.light_color = Color(1.0, 0.68, 0.36)
	keeper.glow.omni_range = 4.2
	keeper.glow.omni_attenuation = 1.3
	keeper.glow.position = Vector3(0.33, 0.62, 0.45)
	for n: Node3D in [keeper.body, keeper.lantern, keeper.boots[0], keeper.boots[1], keeper.glow]:
		keeper.add_child(n)
	add_child(keeper)

	parts.sea = film.add_sea() if film else add_sea(Vector2(230, 170), Vector3(2, -0.85, -45))

	if hour == 0: hour = number
	if film: film.add_beam()
	else:
		for k: String in ["actor", "always", "now", "now_front", "blank"]:
			Mood.give(hour, _material(k), ["haze", "haze_tint"])
		Mood.give(hour, parts.sea.material_override, SEA)
		add_child(tube(14, 48, "cone"))

	motes = MultiMeshInstance3D.new()
	motes.multimesh = MultiMesh.new()
	motes.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	motes.multimesh.mesh = QuadMesh.new()
	motes.multimesh.instance_count = 170
	for i in 170:
		motes.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
	motes.material_override = _shader("motes")
	_never_cull(motes)
	add_child(motes)

	lamp_halo = _halo(parts.lamp.position, 5.0, Vector3(1.0, 0.72, 0.38))

	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	var sky := Sky.new()
	sky.sky_material = _shader("sky")
	Mood.give(hour, sky.sky_material, SKY)
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = false
	env.fog_light_color = Color(0.13, 0.19, 0.30)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 0.98
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam.far = 260.0
	add_child(cam)
	if film:
		film.add_sky()
		film.dress(env)
		sun.visible = false
		keeper.glow.visible = false
	return info

func _material(kind: String) -> ShaderMaterial:
	if film and not mats.has(kind): mats[kind] = film.actor()
	if not mats.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/world.gdshader")
		lit_mats.append(m)
		m.set_shader_parameter("era", {now = 1, blank = 1, now_front = 1, past = 2, front = 2, item = 2, soil = 2, afloat = 2}.get(kind, 0))
		m.set_shader_parameter("rises", kind in ["past", "front", "item"])
		m.set_shader_parameter("front_wall", kind in ["front", "now_front"])
		mats[kind] = m
	return mats[kind]

func set_cut(y: float) -> void:             # height above which the front wall can be taken away
	for k: String in ["front", "now_front"]:
		_material(k).set_shader_parameter("cut_y", y)
	if film: film.set_cut(y)

func kind_of(n: String) -> String:
	if kinds_here.has(n): return kinds_here[n]
	if n in ["past_cut", "past_door", "past_cafe_door", "past_school_door", "past_sash"]: return "front"
	if n == "now_cut": return "now_front"
	if n in ["past_letter", "past_note", "past_tin", "past_list", "past_slate", "past_key"]: return "item"
	if n in ["now_letter", "now_tin"]: return "blank"
	if n == "past_ground": return "soil"
	if n.begins_with("past_boat_"): return "afloat"
	if n.begins_with("past"): return "past"
	if n.begins_with("now"): return "now"
	return "lamp" if n == "lamp" else "always"

func load_models(dir: String) -> Dictionary:
	if film and Film.exists(dir): return film.load_models(dir)
	_material("actor")
	_material("lamp").set_shader_parameter("lamp", 0.0)
	var path := "res://models/%s/" % dir
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + "origins.json"))
	for n: String in info.origins:
		if n == "wheel" or n.begins_with("keeper"):
			continue
		var o: Array = info.origins[n]
		var mi := _mesh(path + n, _material(kind_of(n)))
		mi.position = Vector3(o[0], o[1], o[2])
		add_child(mi)
		parts[n if not parts.has(n) else dir + "_" + n] = mi
	return info

func add_wheel(rope: String, p: Vector3) -> void:
	var m := _mesh(ACTORS + "wheel", _material("wheel" if film else "always"))
	if film: m.material_override.set_shader_parameter("shine", 1.1)
	m.position = p
	add_child(m)
	wheels[rope] = m

func add_sea(size: Vector2, p: Vector3, fine := 1.5) -> MeshInstance3D:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = int(size.x / fine)
	plane.subdivide_depth = int(size.y / fine)
	sea.mesh = plane
	sea.position = p
	sea.material_override = _shader("sea")
	add_child(sea)
	return sea

## Two seas: the one of now, and inside the light the low one of then, with a wall of water between them.
func split_sea(rocks: Array[Array], at_high: float, at_low: float, bed: float) -> void:
	if film:
		film.split_sea(at_high, at_low)
		motes.material_override.set_shader_parameter("ground", bed)
		return
	var high: ShaderMaterial = parts.sea.material_override
	parts.sea.position.y = at_high
	high.set_shader_parameter("level", 1)
	high.set_shader_parameter("shore", Vector4(0, 0, 0.01, 0.01))
	var isles: Array[Vector4] = []
	for i in rocks:
		isles.append(Vector4(i[0], i[1], i[2], i[3]))
	isles.append(Vector4(-1.2, -10.2, 2.4, 1.6))          # what the lighthouse stands on
	high.set_shader_parameter("isle_n", isles.size())
	while isles.size() < 6:
		isles.append(isles[0])
	high.set_shader_parameter("isles", isles)
	var low := add_sea(Vector2(60, 24), Vector3(2, at_low, -1), 0.8)
	Mood.give(hour, low.material_override, SEA)
	low.material_override.set_shader_parameter("level", 2)
	low.material_override.set_shader_parameter("calm", 0.3)
	low.material_override.set_shader_parameter("shore", Vector4(0, 0, 0.01, 0.01))
	var wall := tube(10, 96, "seawall")
	wall.material_override.set_shader_parameter("top", at_high)
	add_child(wall)
	motes.material_override.set_shader_parameter("ground", bed)

## The step of the land where walls stand higher than the rest: x from, x to, z up to, height.
func set_raised(v: Vector4, ground := 0.05) -> void:
	motes.material_override.set_shader_parameter("raised", v)
	for k: String in ["past", "front", "item"]:
		_material(k).set_shader_parameter("raised", v)
		_material(k).set_shader_parameter("ground", ground)

## Fireflies over the dark meadows, at places picked by dice that always fall the same way.
func add_fireflies(many: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7 * number
	var at: Array[Vector3] = []
	for i in 4000:
		if at.size() >= many: break
		var c := Vector2i(dice.randi_range(nav.grid.region.position.x, nav.grid.region.end.x - 1), dice.randi_range(nav.grid.region.position.y, nav.grid.region.end.y - 1))
		var p := nav.grid.get_point_position(c)
		if not nav.grid.is_point_solid(c) and nav.within(p) and nav.height(p) > -0.2: at.append(Vector3(p.x, nav.height(p), p.y))
	add_child(_swarm(at, 1, "fireflies"))

func add_traces(config: Dictionary) -> Traces:
	var t := Traces.new(self, config)
	traces.append(t)
	if config.has("loop") and config.loop not in loops: loops.append(config.loop)
	add_child(t)
	return t

func add_smoke(from: Array[Vector3]) -> void:
	parts.smoke = _swarm(from, 10, "smoke")
	add_child(parts.smoke)

func _swarm(at: Array[Vector3], each: int, shader: String) -> MultiMeshInstance3D:
	var s := MultiMeshInstance3D.new()
	s.multimesh = MultiMesh.new()
	s.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	s.multimesh.mesh = QuadMesh.new()
	s.multimesh.instance_count = at.size() * each
	for i in at.size() * each:
		s.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at[i / each]))
	s.material_override = _shader(shader)
	_never_cull(s)
	return s

func add_cat(p: Vector3, turn := 0.0) -> void:
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ACTORS + "origins.json")).origins
	var body := _mesh(ACTORS + "cat", _material("actor"))
	var tail := _mesh(ACTORS + "cat_tail", _material("actor"))
	var face := _mesh(ACTORS + "cat_head", _material("actor"))
	body.position = p
	body.rotation.y = turn
	add_child(body)
	body.add_child(tail)
	tail.position = Vector3(o.cat_tail[0] - o.cat[0], o.cat_tail[1] - o.cat[1], o.cat_tail[2] - o.cat[2])
	body.add_child(face)
	face.position = Vector3(o.cat_head[0] - o.cat[0], o.cat_head[1] - o.cat[1], o.cat_head[2] - o.cat[2])
	parts.cat = body
	parts.cat_head = face
	parts.cat_tail = tail

## A sheet with UVs 0..1 both ways; the shader bends it into shape.
func tube(long: int, round_: int, shader: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in long:
		for j in round_:
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_uv(Vector2((i + q.x) / long, float(j + q.y) / round_))
				st.add_vertex(Vector3(q.x, i, j))
	st.index()
	m.mesh = st.commit()
	m.material_override = _shader(shader)
	_never_cull(m)
	return m

func _mesh(n: String, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = film.actor_mesh(n.get_file()) if film and n.begins_with(ACTORS) else load(n + ".res")
	mi.material_override = m
	return mi

func _shader(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	if n in ["world", "sea"]:
		lit_mats.append(m)
		m.set_shader_parameter("plain_edge", Shell.strong)
	return m

func _never_cull(g: GeometryInstance3D) -> void:
	g.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 120))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _halo(p: Vector3, size: float, tint: Vector3) -> MeshInstance3D:
	var h := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	h.mesh = q
	h.position = p
	h.material_override = _shader("halo")
	h.material_override.set_shader_parameter("tint", tint)
	h.material_override.set_shader_parameter("power", 0.0)
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(h)
	return h

# ------------------------------------------------------------------ sound

func _build_sound() -> void:
	for n in loops:
		levels[n] = 0.0
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.ogg" % n)
		p.stream.loop = true
		p.volume_db = -60
		add_child(p)
		sounds[n] = p
	for i in 6:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)

## What was just heard, for those who play without sound.
func caption(key: String) -> void:
	if Shell.captions and state != TITLE: ui.caption(key)

func start_music() -> void:
	for n: String in levels:
		sounds[n].play()

const HEARD := ["ignite", "rise", "pour", "door", "chalk", "pin", "scales", "log", "roll", "answer", "bell", "purr"]
const VOICES := ["hum", "talk", "kids", "prayer", "whistle"]
const MUSIC := ["drone", "lullaby", "orchard", "cafe", "school", "chapel", "boat"]

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if n in HEARD and db > -14.0 or n == "locked" and db == 0.0: caption("cap_" + n)
	db += linear_to_db(maxf(Shell.effects, 0.0005))
	for v in voices:
		if not v.playing:
			v.stream = load("res://audio/%s.ogg" % n)
			v.volume_db = db
			v.pitch_scale = pitch
			v.play()
			return

func _mix(dt: float) -> void:
	if state == TITLE:
		return
	var want := mix_levels()
	for tr in traces:
		if tr.c.has("loop"):
			var far := keeper.at.distance_to(tr.c.at)
			want[tr.c.loop] = float(tr.alive()) * beam.on * tr.voice * tr.c.get("gain", 0.5) * clampf(1.0 - (far - 3.0) / 9.0, 0.0, 1.0)
	for n: String in levels:
		var to: float = want.get(n, 0.0) * (1.0 if n in ["sea", "drone"] else bloom)
		levels[n] = lerpf(levels[n], to, 1.0 - exp(-1.6 * dt))
		sounds[n].volume_db = linear_to_db(maxf(levels[n] * (Shell.music if n in MUSIC else Shell.effects), 0.0005))
		if n in VOICES:
			if levels[n] > 0.10 and not heard.get(n, false):
				heard[n] = true
				caption("cap_" + n)
			elif levels[n] < 0.03: heard[n] = false

# ------------------------------------------------------------------ input

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed: ui.use_keys(false)
	if (e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed() and not e.is_echo() or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		Keys.pad = not e is InputEventKey
		_key(e)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			pressed = true
			dragged = false
			press_at = e.position
			press_x = rope_target
		elif pressed:
			pressed = false
			if dragged and at_rope != "":
				Shell.note("turn %.1f" % rope_target)
			if not dragged:
				_tap(e.position)
	elif e is InputEventMouseMotion and pressed:
		if e.position.distance_to(press_at) > 14.0:
			dragged = true
		if dragged and at_rope != "":
			var w := get_viewport().get_visible_rect().size
			_turn(press_x + (e.position.x - press_at.x) / minf(w.x, 1000.0) * reach)

## Everything a finger can do, with keys: see keys.gd.
func _key(e: InputEvent) -> void:
	var use_it := e.is_action_pressed("ui_accept") or e.is_action_pressed("faros_use")
	if not use_it and not InputMap.get_actions().any(func(a: StringName) -> bool: return (a.begins_with("faros_") or a in [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]) and e.is_action(a)):
		return
	ui.use_keys(true)
	match state:
		TITLE, READING:
			if use_it: _tap(Vector2(-1000, -1000))
			elif state == TITLE and not e is InputEventJoypadMotion: ui.focus_title()
		ASKING:
			if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B: _answer(false)
		FIRST_DARK, PLAY:
			if not Keys.told:
				Keys.told = true
				ui.caption("keys_pad" if Keys.pad else "keys_how", 9.0)
			if e.is_action_pressed("faros_help"): help()
			elif e.is_action_pressed("faros_prev") or e.is_action_pressed("faros_next") and e is InputEventKey and e.shift_pressed: _next_mark(-1)
			elif e.is_action_pressed("faros_next"): _next_mark(1)
			elif use_it:
				if ui.here.visible and not ui.here.disabled and not picked: ui.here.pressed.emit()
				elif spots.has(pick) and spot_on(pick): go_spot(pick)
			elif not e is InputEventJoypadMotion:
				for way: Array in [["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN], ["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT]]:
					if not e.is_action_pressed(way[0]): continue
					if at_rope == "": _mark_towards(way[1])
					elif way[1].x == 0.0: _next_mark(int(way[1].y))

func _next_mark(step: int) -> void:
	var at := _marks_at()
	var names := at.keys()
	if names.is_empty(): return
	names.sort_custom(func(a: String, b: String) -> bool: return at[a].x < at[b].x)
	var i := names.find(pick)
	pick = names[posmod(i + step, names.size()) if i >= 0 else 0]
	picked = true

func _mark_towards(way: Vector2) -> void:
	var at := _marks_at()
	var from: Vector2 = at[pick] if at.has(pick) else cam.unproject_position(keeper.position + Vector3(0, 0.6, 0))
	var best := INF
	for s: String in at:
		var to: Vector2 = at[s] - from
		var along := to.normalized().dot(way)
		if s == pick or along < 0.3: continue
		var cost := to.length() * (2.0 - along)
		if cost < best:
			best = cost
			pick = s
			picked = true

func can_walk() -> bool:
	return true

## Walking by hand. He slides along what is in the way; if he keeps on, it is as if one had tapped behind it.
func _stroll(dt: float) -> void:
	var way := Input.get_vector("faros_left", "faros_right", "faros_up", "faros_down", 0.25)
	if at_rope != "" and absf(way.y) < maxf(0.6, absf(way.x)): way = Vector2.ZERO        # sideways turns the light
	if way == Vector2.ZERO or state not in [FIRST_DARK, PLAY] or not can_walk():
		walk_block = 0.0
		return
	if walk_block < 0.0: return                     # it was answered; let go first
	way = way.normalized()
	picked = false
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]:
		var p := keeper.at + way.rotated(turn) * 0.5
		if nav.grid.is_point_solid(nav.cell(p)) or not nav.within(p) or not nav._clear(nav.pos(nav.nearest_free(keeper.at)), p): continue
		walk_block = 0.0 if turn == 0.0 else walk_block + dt * absf(turn)
		if walk_block > 0.9: break
		if keeper.walking() and goal != "" or at_rope != "": revealed = false
		_leave_rope()
		revealed = false
		goal = ""
		after_walk = Callable()
		before_walk(p)
		keeper.walk(PackedVector2Array([keeper.at, p]))
		if turn == 0.0: return
		break
	walk_block += dt
	if walk_block < 0.45: return
	for far: float in [0.8, 1.2, 1.7, 2.3]:
		var q := keeper.at + way * far
		if not nav.within(q) or nav.reachable(keeper.at, q) or not nav.walkable(q): continue
		walk_block = -1.0
		go_to(q)
		return
	walk_block = 0.0

func _turn(x: float) -> void:
	rope_target = clampf(x, beam.min_x, beam.max_x)
	ever_dragged = true
	stuck = 0.0

func _tap(p: Vector2) -> void:
	match state:
		TITLE:
			_begin()
		READING:
			if ui.letter.modulate.a > 0.9:
				state = PLAY
				play("paper", -4)
				ui.fade(ui.letter, 0.0, 0.5)
				if after_letter.is_valid():
					after_letter.call()
		FIRST_DARK, PLAY:
			var side := ui.on_dial(p, get_viewport().get_visible_rect().size) if at_rope != "" else 0
			if side != 0:
				_turn(rope_target + side * 1.0)
				return
			var s := _spot_at(p)
			if s != "":
				go_spot(s)
			else:
				var q: Variant = _pick(p)
				if q != null:
					go_to(q)

func _begin() -> void:
	state = FIRST_DARK
	Shell.count("night-%d-start" % number)
	start_music()
	ui.nights.visible = false
	ui.fresh.visible = false
	for l: Label in [ui.title, ui.sub, ui.tap]:
		ui.fade(l, 0.0, 1.0)
	if resumed.is_empty(): begin()
	else: _go_on()

## Say one thing, then another, unless something else has been said by then.
func say_then(a: String, secs: float, b: String, secs_b := 6.0) -> void:
	ui.say(a, secs)
	get_tree().create_timer(secs + 0.5, false).timeout.connect(func() -> void:
		if ui.thought_key == a and state in [FIRST_DARK, PLAY, ENDING]: ui.say(b, secs_b))

func read(key: String, on_slate := false, then := Callable()) -> void:
	state = READING
	Shell.note("read " + key)
	Shell.buzz(15)
	after_letter = then
	play("chalk" if on_slate and key.begins_with("slate") else "paper")
	ui.hush()
	ui.open_letter(key, on_slate)

func _spot_at(p: Vector2) -> String:
	var best := ""
	var bd := 62.0
	var at := _marks_at()
	for s: String in at:
		var d: float = at[s].distance_to(p)
		if d < bd:
			bd = d
			best = s
	return best

## Where each usable spot shows on the screen. Those that wait at the side of it
## never cover another one: of two in the same place, the farther stands below,
## where there is only shore: above it could hide the way to somewhere else.
func _marks_at() -> Dictionary:
	var out := {}
	var size := get_viewport().get_visible_rect().size
	var low := Vector2(44, 140)
	var high := size - Vector2(44, 150)
	var waiting: Array[Array] = []           # [how far outside, name, place]
	for s: String in spots:
		if not spot_on(s) or cam.is_position_behind(spots[s].mark):
			continue
		var p := cam.unproject_position(spots[s].mark)
		var q := p.clamp(low, high)
		if spots[s].has("edge") and q != p: waiting.append([p.distance_to(q), s, q])
		else: out[s] = p
	waiting.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for h in waiting:
		var q := _free_place(h[2], out.values(), 1.0)
		out[h[1]] = q if q.y <= high.y else _free_place(h[2], out.values(), -1.0)
	_spread(out, low, high)
	return out

## No two marks so close that a finger could mean either: they give way to each other, half each.
## Every step depends only on where they are, so they do not jump while the camera moves.
func _spread(at: Dictionary, low: Vector2, high: Vector2) -> void:
	var names := at.keys()
	for k in 24:
		var moved := false
		for i in names.size():
			for j in range(i + 1, names.size()):
				var a: Vector2 = at[names[i]]
				var b: Vector2 = at[names[j]]
				var d := a.distance_to(b)
				if d >= MARK_GAP:
					continue
				moved = true
				var way := (b - a) / d if d > 1.0 else Vector2.DOWN
				var push := way * (MARK_GAP - d + 0.5) / 2.0
				at[names[i]] = _inside(a, a - push, low, high)
				at[names[j]] = _inside(b, b + push, low, high)
		if not moved:
			return

func _inside(was: Vector2, p: Vector2, low: Vector2, high: Vector2) -> Vector2:
	return p.clamp(low.min(was), high.max(was))       # a mark that is out of sight already is not pulled in

func _free_place(p: Vector2, taken: Array, way: float) -> Vector2:
	for k in taken.size() + 1:            # each step passes one of them for good
		var before := p
		for o: Vector2 in taken:
			if p.distance_to(o) < MARK_GAP - 0.1:
				p.y = o.y + way * sqrt(MARK_GAP * MARK_GAP - (p.x - o.x) * (p.x - o.x))
		if p == before: break
	return p

## Does something of this night stand between the eye and him?
func hidden(_him: Vector3, _eye: Vector3) -> bool:
	return false

func _pick(p: Vector2) -> Variant:
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	if d.y > -0.01:
		return null
	for h in nav.levels:
		var q := o + d * ((h - o.y) / d.y)
		var v := Vector2(q.x, q.z)
		if h == nav.levels[-1] or absf(nav.height(v) - h) < 0.36:
			return v if nav.within(v) else null
	return null

# ------------------------------------------------------------------ walking and using

func go_spot(s: String) -> void:
	Shell.note("to " + s)
	revealed = false
	_leave_rope()
	goal = s
	after_walk = Callable()
	before_walk(spots[s].stand)
	keeper.walk(nav.path(keeper.at, spots[s].stand))

func go_to(p: Vector2) -> void:
	Shell.note("walk %.1f %.1f" % [p.x, p.y])
	revealed = false
	_leave_rope()
	goal = ""
	after_walk = Callable()
	before_walk(p)
	if not nav.reachable(keeper.at, p):
		var why := blocked(p)
		if why != "":
			after_walk = ui.say.bind(why)
	keeper.walk(nav.path(keeper.at, p))

func _leave_rope() -> void:
	at_rope = ""
	rope_target = beam.x

func _on_arrived() -> void:
	if goal == "":
		if after_walk.is_valid():
			after_walk.call()
			after_walk = Callable()
		return
	var s := goal
	goal = ""
	if keeper.at.distance_to(spots[s].stand) > 0.6:
		ui.say(blocked(spots[s].stand))
		return
	create_tween().tween_property(keeper, "rotation:y", keeper.rotation.y + angle_difference(keeper.rotation.y, spots[s].face), 0.3)
	use(s)

func hold_rope(s: String) -> void:
	at_rope = s
	rope_target = beam.x
	clicked_x = beam.x
	if not ever_dragged:
		ui.say("rope", 7.0)

# ------------------------------------------------------------------ one jar, one place

## A rope whose place has no light yet asks for oil; a paid place can be lit again for nothing.
func use_rope(s: String, jars_tonight: int, refusal: String) -> void:
	var place: String = ropes[s]
	if active == place:
		hold_rope(s)
	elif places[place].get("paid", false):
		_burn(place, s, true)
	elif places.values().filter(func(p: Dictionary) -> bool: return p.get("paid", false)).size() >= jars_tonight:
		ui.say(refusal, 6.5)
	else:
		asking = s
		state = ASKING
		ui.ask("ask_" + place)

func _answer(yes: bool) -> void:
	if state != ASKING:
		return
	ui.fade(ui.ask_box, 0.0, 0.25).tween_callback(func() -> void: ui.ask_box.visible = false)
	state = PLAY
	Shell.note(("yes " if yes else "no ") + asking)
	if yes:
		_burn(ropes[asking], asking, false)

func _burn(place: String, rope: String, again: bool) -> void:
	state = KINDLING
	var tw := create_tween()
	if active != "":
		places[active].x = beam.x
		tw.tween_property(beam, "on", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		active = place
		var p: Dictionary = places[place]
		beam.min_x = p.lo
		beam.max_x = p.hi
		beam.move_to(p.get("x", p.start))
		if not again:
			p.paid = true
			Save.light(place)
			Save.remember(place)
			play("ignite")
			Shell.buzz(60)
			ui.drops -= 1)
	var lamp: float = mats.lamp.get_shader_parameter("lamp")
	tw.tween_method(set_lamp, lamp, 1.25, 0.9)
	if again: tw.tween_property(beam, "on", 1.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	else: awaken(tw)
	tw.tween_callback(func() -> void:
		state = PLAY
		rope_target = beam.x
		stuck = 0.0
		if again: ui.say("rope_again", 3.0)
		else: ui.say("alive_" + place if Texts.T.has("alive_" + place) else "sea_low", 6.0)
		hold_rope_quiet(rope))

## The first light of a place. It runs over the ground and the grass comes up behind it, then the walls
## stand up from the middle outwards, then their lamps are lit one by one, and only then there is music.
func awaken(tw: Tween, spread := 2.4, follow := true) -> void:
	tw.tween_callback(func() -> void:
		showing = follow
		bloom = 0.0
		set_wake(0.0))
	tw.tween_property(beam, "on", 1.0, spread).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_callback(play.bind("rise", -5.0)).set_delay(spread * 0.45)
	tw.parallel().tween_method(set_wake, 0.0, 1.0, 3.9).set_delay(spread * 0.5)
	tw.tween_callback(Shell.buzz.bind(25))
	tw.tween_method(set_wake, 1.0, 2.0, 1.1)
	tw.parallel().tween_property(self, "bloom", 1.7, 0.8)
	tw.tween_callback(func() -> void:                  # it swells once, then stays with him quietly
		set_wake(2.0)
		get_tree().create_timer(1.6, false).timeout.connect(func() -> void: showing = false)
		create_tween().tween_property(self, "bloom", 1.0, 7.0).set_delay(2.0))

func set_wake(v: float) -> void:
	wake = v
	for k: String in ["past", "front", "item", "afloat"]:
		if mats.has(k): mats[k].set_shader_parameter("wake", v)
	if film: film.set_wake(v)
	motes.material_override.set_shader_parameter("burst", sin(PI * clampf(v, 0.0, 1.0)))
	if parts.has("smoke"): parts.smoke.material_override.set_shader_parameter("strength", clampf(v - 1.0, 0.0, 1.0))

func hold_rope_quiet(s: String) -> void:
	at_rope = s
	rope_target = beam.x
	clicked_x = beam.x

func set_lamp(v: float) -> void:
	mats.lamp.set_shader_parameter("lamp", v)

# ------------------------------------------------------------------ dawn

func sit(seat: Vector3, face: float) -> void:
	state = ENDING
	_leave_rope()
	ui.hush()
	keeper.sitting = true
	keeper.at = Vector2(seat.x, seat.z)
	create_tween().tween_property(keeper, "position", seat, 0.7)
	create_tween().tween_property(keeper, "rotation:y", keeper.rotation.y + angle_difference(keeper.rotation.y, face), 0.5)

## The sky turns, the lamp burns out, the last words, the card.
func daybreak(delay: float, words: Array[String], light_to: float) -> void:
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_method(_set_dawn, dawn, 1.0, 11.0)
	tw.parallel().tween_property(beam, "x", light_to, 7.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(beam, "on", 0.0, 8.5).set_delay(2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_method(set_lamp, float(mats.lamp.get_shader_parameter("lamp")), 0.0, 7.0).set_delay(3.5)
	for i in words.size():
		tw.parallel().tween_callback(ui.say.bind(words[i], 4.6)).set_delay(3.0 + 5.2 * i)
	tw.tween_interval(1.0 + 2.5 * (words.size() - 1))
	tw.tween_callback(func() -> void:
		state = OVER
		Save.finished(number)
		Shell.count("night-%d-done" % number)
		ui.hush()
		ui.retext()
		ui.end_box.visible = true
		ui.fade(ui.end_box, 1.0, 1.8))

func _set_dawn(v: float) -> void:
	dawn = v
	_light()

func _light() -> void:
	RenderingServer.global_shader_parameter_set("dawn", dawn)
	var m: Dictionary = Mood.ALL[hour]
	env.ambient_light_color = m.ambient[0].lerp(m.ambient[1], dawn)
	env.ambient_light_energy = lerpf(m.ambient_power[0], m.ambient_power[1], dawn)
	sun.light_color = m.light[0].lerp(m.light[1], dawn)
	sun.light_energy = lerpf(m.light_power[0], m.light_power[1], dawn)
	sun.look_at_from_position(Vector3(0.45, 0.80, 0.42).lerp(Vector3(0.95, 0.42, 0.30), dawn) * 20.0, Vector3.ZERO)

# ------------------------------------------------------------------ every frame

func _process(dt: float) -> void:
	dt = minf(dt, 0.35 if test else 0.1)
	time += dt
	_keep_smooth(dt)
	if at_rope != "":
		var k := clampf(Input.get_axis("ui_left", "ui_right") + Input.get_axis("faros_left", "faros_right"), -1.0, 1.0)
		if k != 0.0:
			_turn(rope_target + k * dt * (0.8 if Input.is_action_pressed("faros_slow") else 2.6))
		var was := beam.x
		beam.move_to(lerpf(beam.x, rope_target, 1.0 - exp(-7.0 * dt)))
		for m: MeshInstance3D in wheels.values():
			m.rotation.z -= (beam.x - was) * 2.6
		if absf(beam.x - clicked_x) > 0.22:
			clicked_x = beam.x
			play("click", -10, randf_range(0.94, 1.06))
			Shell.buzz(8)
	beam.apply()
	nav.update()
	_stroll(dt)
	if state == PLAY:
		stuck += dt
	tick(dt)
	_help()
	_keep(dt)
	_mix(dt)
	_camera(dt, false)
	_marks(dt)
	_animate(dt)
	if film: film.tick()
	if test:
		_report(dt)

## One step of help more. By itself it goes no further than the rule: the answer is only for those who ask.
func help(asked := true) -> void:
	var h := hint()
	if h == "" or state not in [FIRST_DARK, PLAY]:
		return
	var steps: Array = Hints.STEPS[h]
	var n := mini(int(hinted.get(h, 0)) + 1, steps.size() if asked else clampi(steps.size() - 1, 1, 2))
	hinted[h] = maxi(n, int(hinted.get(h, 0)))
	stuck = 0.0
	ui.say(steps[n - 1], 8.0)
	if asked: play("click", -12, 1.5)
	Shell.note("help %s %d" % [h, n])

func _help() -> void:
	var h := hint() if state in [FIRST_DARK, PLAY] and not showing else ""
	ui.help_on = h != ""
	ui.help_step = 0 if h == "" else int(hinted.get(h, 0))
	ui.help_of = 3 if h == "" else (Hints.STEPS[h] as Array).size()
	ui.help_call = smoothstep(25.0, 40.0, stuck) if state == PLAY else 0.0
	if h != "" and state == PLAY and stuck > 45.0 and ui.thought_left <= 0.0 and not (at_rope != "" and absf(rope_target - beam.x) > 0.05):
		help(false)

func _camera(dt: float, snap: bool) -> void:
	var s := get_viewport().get_visible_rect().size
	var tall := clampf(inverse_lerp(1.5, 0.55, s.x / s.y), 0.0, 1.0)
	var v := view(tall)
	var f: Vector3 = v[0]
	var dist: float = v[1]
	if showing:                               # all of the light, and slowly nearer while the walls rise
		var c := beam.centre()
		f = f.lerp(Vector3(c.x, maxf(nav.height(c), 0.0) + lerpf(1.6, 1.2, tall), c.y - 0.6), 0.9)
		dist = clampf(beam.r.x * 1.45 / (tan(deg_to_rad(cam.fov / 2.0)) * minf(s.x / s.y, 1.35)), 11.0, 26.0) * lerpf(1.08, 0.96, wake / 2.0)
	var r := 1.0 if snap else 1.0 - exp(-1.9 * dt)
	cam_focus = cam_focus.lerp(f, r)
	cam_dist = lerpf(cam_dist, dist, r)
	var sway := Vector3(sin(time * 0.21) * 0.12, sin(time * 0.17 + 1.0) * 0.07, 0)
	cam.fov = lerpf(46.0, 54.0, tall)
	pitch = lerpf(pitch, pitch_want, r)
	cam.position = cam_focus + Vector3(0, sin(pitch), cos(pitch)) * cam_dist + sway
	cam.look_at(cam_focus + sway * 0.4)
	lift = lerpf(lift, _lift_for_dial(s) if ui.dial > 0.0 and at_rope != "" else 0.0, r)
	cam.v_offset = -lift

	cut = move_toward(cut, 1.0 if see_inside() else 0.0, dt * 1.6)
	RenderingServer.global_shader_parameter_set("cutaway", cut)

## On a wide screen the near edge of the light would lie under the dial.
func _lift_for_dial(s: Vector2) -> float:
	if not Ui.wide(s) or maxf(beam.on, beam.aim) < 0.5:
		return 0.0
	var c := beam.centre()
	var near := Vector3(c.x, nav.height(Vector2(c.x, c.y + beam.r.y)), c.y + beam.r.y * 1.03)
	var depth := -(cam.global_transform.affine_inverse() * near).z
	if depth < 1.0:
		return lift
	var px := 2.0 * depth * tan(deg_to_rad(cam.fov / 2.0)) / s.y         # one point of the screen, that far away
	var y := cam.unproject_position(near).y + lift / px                  # without the lift it has now
	return clampf(y - (s.y - Ui.DIAL_WIDE), 0.0, s.y * 0.16) * px

func _marks(dt: float) -> void:
	ui.marks.clear()
	var at := _marks_at()
	if ui.keys and not (picked and at.has(pick)):          # the nearest one, until the player chooses
		var near_ := INF
		pick = ""
		picked = false
		for s: String in at:
			var d: float = keeper.at.distance_to(spots[s].stand) + 3.0 * float(s == "cat")
			if d < near_:
				near_ = d
				pick = s
	for s: String in at:
		if goal != s and ui.letter.modulate.a < 0.3:
			var near := clampf(1.6 - keeper.at.distance_to(spots[s].stand) / 5.0, 0.35, 1.0)
			var home := cam.unproject_position(spots[s].mark)
			ui.marks.append({at = at[s], on = ui.keys and s == pick, a = near * spots[s].get("faint", 1.0), home = home if not spots[s].has("edge") or get_viewport().get_visible_rect().has_point(home) else at[s]})
	ui.dial = move_toward(ui.dial, 1.0 if at_rope != "" else 0.0, dt * 3.5)
	ui.hand = move_toward(ui.hand, 1.0 if at_rope != "" and not ever_dragged else 0.0, dt * 2.0)
	ui.dial_x = beam.x
	var chest := keeper.position + Vector3(0, 0.75, 0)
	ui.lost = cam.unproject_position(chest) if state == PLAY and hidden(chest, cam.position) and not cam.is_position_behind(chest) else Vector2.INF
	ui.lamp_at = cam.unproject_position(lamp_halo.position) if beam.on > 0.05 and not cam.is_position_behind(lamp_halo.position) else Vector2.INF

func _animate(dt: float) -> void:
	_live(dt)
	var l: float = mats.lamp.get_shader_parameter("lamp")
	lamp_halo.material_override.set_shader_parameter("power", l * (0.85 + 0.05 * sin(time * 9.0)))

## How he stands in this place, when nothing else keeps him busy.
func manner() -> String:
	return ""

## What he looks at when no mark near him says anything: usually the light, if it is not too far.
func _interest() -> Vector3:
	if state in [ENDING, OVER]:
		var s: Vector3 = Mood.ALL[hour].sun_dir
		return keeper.position + s.normalized() * 40.0 + Vector3(0, 4.0, 0) if dawn > 0.12 else Vector3.INF
	if state == KINDLING or at_rope != "":
		return Vector3(beam.centre().x, nav.height(beam.centre()) + 1.2, beam.centre().y) if beam.on > 0.05 else parts.lamp.global_position
	if notice != Vector3.INF:
		return notice
	var best := Vector3.INF
	var near := 3.6
	for s: String in spots:
		var d: float = keeper.position.distance_to(spots[s].mark)
		if d < near and spot_on(s):
			near = d
			best = spots[s].mark
	if best == Vector3.INF and beam.on > 0.5 and beam.centre().distance_to(keeper.at) < 9.0 and not beam.lit(keeper.at):
		best = Vector3(beam.centre().x, nav.height(beam.centre()) + 1.0, beam.centre().y)
	return best

func pet() -> void:
	petted = 4.5
	play("purr", -2)

func _live(dt: float) -> void:
	petted -= dt
	shove -= dt
	if shove > 0.0: keeper.pace = 0.39
	keeper.busy = held != null and held.visible
	keeper.interest = _interest()
	keeper.work = beam.x
	keeper.pose = "push" if shove > 0.0 else "crouch" if petted > 0.0 else "rope" if at_rope != "" else "read" if state == READING else manner()
	if not parts.has("cat_tail"):
		return
	var happy := smoothstep(0.0, 1.0, petted) * smoothstep(4.5, 3.7, petted)
	tail_time += dt * (1.0 + 1.4 * happy)
	parts.cat_tail.rotation.y = 0.35 * sin(tail_time * 0.9) + 0.15 * sin(tail_time * 2.3)
	parts.cat_tail.rotation.x = -0.9 * happy
	parts.cat.scale.y = 1.0 + 0.022 * sin(time * (1.9 + 1.0 * happy))
	# it follows him with its eyes when he passes, and sleeps on when he does not
	var face: Node3D = parts.cat_head
	var d: Vector3 = parts.cat.to_local(keeper.global_position + Vector3(0, 0.9, 0)) - Vector3(-0.21, 0.22, 0.03)
	var awake := smoothstep(4.2, 2.6, d.length()) if petted <= 0.0 else 1.0
	var to := Vector3(clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.2) * awake + 0.22 * (1.0 - awake), clampf(atan2(d.x, d.z), -0.9, 0.9) * awake, 0.30 * happy * sin(time * 2.4))
	face.rotation = face.rotation.lerp(to, 1.0 - exp(-3.0 * dt))

## Weaker machines: first without the glow, then draw the 3D a little coarser, then drop the shadows. When it runs well for long
## enough it becomes finer again; if that was too much, the next try waits twice as long.
func _keep_smooth(dt: float) -> void:
	if time < 4.0 or test or steady:
		return
	var fps := Engine.get_frames_per_second()
	slow = slow + dt if fps < 34 else maxf(0.0, slow - dt)
	smooth_for = smooth_for + dt if fps >= 52 else maxf(0.0, smooth_for - 3.0 * dt)
	if slow > 2.5 and quality < WORST:
		if time - raised_at < 30.0: patience = minf(patience * 2.0, 320.0)
		_draw_at(quality + 1)
	elif smooth_for > patience and quality > finest:
		raised_at = time
		_draw_at(quality - 1)

func _draw_at(q: int) -> void:
	quality = clampi(q, finest, WORST)
	slow = 0.0
	smooth_for = 0.0
	get_viewport().scaling_3d_scale = [1.0, 1.0, 0.8, 0.65, 0.65][quality]
	env.glow_enabled = quality == 0
	parts.sea.material_override.set_shader_parameter("fine", quality < 2)
	sun.shadow_enabled = quality < WORST
	if film: film.draw_at(quality)

func _report(dt: float) -> void:
	test_clock -= dt
	if test_clock > 0.0:
		return
	test_clock = 0.1
	var size := get_viewport().get_visible_rect().size
	var pts := {}
	var at := _marks_at()
	for s: String in at:
		pts[s] = [at[s].x / size.x, at[s].y / size.y]
	var ground := {}
	var points := test_points()
	for g: String in points:
		var p := cam.unproject_position(points[g])
		ground[g] = [p.x / size.x, p.y / size.y]
	JavaScriptBridge.eval("window.faros=" + JSON.stringify({ground = ground, state = state, spots = pts, x = beam.x, rope = at_rope, walking = keeper.walking(), at = [keeper.at.x, keeper.at.y], said = ui.thought_key, fps = Engine.get_frames_per_second(), letter = ui.letter.modulate.a, night = number, active = active, cam = [cam_focus.x, cam_dist], buttons = _buttons(size), extra = extra}))

func _buttons(size: Vector2) -> Dictionary:
	var out := {}
	for b: Array in [["yes", ui.ask_yes], ["no", ui.ask_no], ["next", ui.next], ["again", ui.again], ["here", ui.here]]:
		var c: Button = b[1]
		if c.is_visible_in_tree():
			var q := c.get_global_rect().get_center()
			out[b[0]] = [q.x / size.x, q.y / size.y]
	return out
