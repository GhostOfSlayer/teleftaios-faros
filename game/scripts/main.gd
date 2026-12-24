extends Node3D
## The first night, from dark to dawn.

enum { TITLE, FIRST_DARK, KINDLING, PLAY, READING, ENDING, OVER }

const DOOR_FRONT := Vector2(5.45, -0.8)
const STAIR_FOOT := Vector2(-0.4, 0.0)
const SPOTS := {
	tower = {stand = Vector2(-7.2, -0.1), mark = Vector3(-7.25, 1.7, -0.8), face = PI},
	rope_a = {stand = Vector2(-1.0, 1.75), mark = Vector3(-1.0, 1.15, 1.2), face = PI},
	rope_b = {stand = Vector2(6.5, -3.15), mark = Vector3(6.5, 2.65, -3.7), face = PI},
	letter = {stand = Vector2(8.2, -1.75), mark = Vector3(8.25, 2.45, -2.4), face = PI},
	chair = {stand = Vector2(9.35, -1.9), mark = Vector3(9.25, 2.2, -2.5), face = -PI / 2},
	jar = {stand = Vector2(7.75, -3.35), mark = Vector3(7.45, 3.05, -3.9), face = PI},
	door = {stand = Vector2(5.45, -0.8), mark = Vector3(5.75, 2.5, -1.15), face = PI},
	cat = {stand = Vector2(-2.75, 2.1), mark = Vector3(-3.35, 0.95, 1.95), face = -PI / 2},
}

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
var wheels: Array[MeshInstance3D] = []
var lamp_halo: MeshInstance3D
var answer_halo: MeshInstance3D
var sounds := {}
var voices: Array[AudioStreamPlayer] = []
var levels := {drone = 0.0, lullaby = 0.0, hum = 0.0, sea = 0.0}

var goal := ""                 # the spot the keeper is walking to
var after_walk := Callable()
var at_rope := ""
var rope_target := 0.0
var clicked_x := 0.0
var press_at := Vector2.ZERO
var press_x := 0.0
var pressed := false
var dragged := false
var ever_dragged := false
var seen_blank := false
var read_letter := false
var been_inside := false
var locked_times := 0
var stuck := 0.0
var sea_time := 0.0
var answered := false
var sea_look := 0.0            # seconds left of the camera looking out to sea
var said_rotten := false
var dawn := 0.0
var cut := 0.0
var time := 0.0
var cam_focus := Vector3(1.5, 2.6, -1)
var cam_dist := 20.0
var nav_key := -1
var revealed := false         # the camera stays on the house until the player moves
var slow := 0.0
var quality := 0
var test := false
var test_clock := 0.0


func _ready() -> void:
	nav = Nav.new(beam)
	_build_world()
	_build_sound()
	add_child(ui)
	ui.again.pressed.connect(func() -> void: get_tree().reload_current_scene())
	keeper.arrived.connect(_on_arrived)
	keeper.stepped.connect(func(stone: bool) -> void: play(("step_stone%d" if stone else "step_grass%d") % randi_range(0, 2), -9.0, randf_range(0.92, 1.08)))
	keeper.place(Vector2(-4.6, 1.0), -0.6)
	RenderingServer.global_shader_parameter_set("lamp_pos", parts.lamp.position)
	_apply()
	_camera(0.0, true)
	ui.fade(ui.veil, 0.0, 2.5)
	if OS.has_feature("web"):
		var h := str(JavaScriptBridge.eval("location.hash"))
		test = h.begins_with("#test")
		if h == "#test-room":
			_skip_to_room()

func _skip_to_room() -> void:
	# lets tools/play.mjs check the second half on its own
	state = PLAY
	start_music()
	for l: Label in [ui.title, ui.sub, ui.tap]:
		l.modulate.a = 0.0
	beam.on = 1.0
	beam.x = 0.4
	rope_target = beam.x
	ui.drops = 4
	ui.drops_a = 1.0
	mats.lamp.set_shader_parameter("lamp", 1.25)
	keeper.place(Vector2(5.6, -2.2), PI)

# ------------------------------------------------------------------ building

func _build_world() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://models/origins.json"))
	var shader: Shader = load("res://shaders/world.gdshader")
	for k: String in ["always", "now", "past", "front", "lamp", "item", "blank", "actor"]:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("era", {now = 1, blank = 1, past = 2, front = 2, item = 2}.get(k, 0))
		m.set_shader_parameter("front_wall", k == "front")
		mats[k] = m
	mats.lamp.set_shader_parameter("lamp", 0.0)
	for n: String in info.origins:
		var o: Array = info.origins[n]
		var kind := "always"
		if n in ["past_cut", "past_door"]: kind = "front"
		elif n in ["past_letter"]: kind = "item"
		elif n == "now_letter": kind = "blank"
		elif n.begins_with("past"): kind = "past"
		elif n.begins_with("now"): kind = "now"
		elif n == "lamp": kind = "lamp"
		elif n.begins_with("keeper"): kind = "actor"
		var mi := _mesh(n, mats[kind])
		mi.position = Vector3(o[0], o[1], o[2])
		if n == "wheel" or n.begins_with("keeper"):
			continue
		add_child(mi)
		parts[n] = mi
	for p: Array in [info.station_a, info.station_b]:
		var w := _mesh("wheel", mats.always)
		w.position = Vector3(p[0], p[1] + 1.15, p[2] + 0.02)
		add_child(w)
		wheels.append(w)

	keeper.body = _mesh("keeper_body", mats.actor)
	keeper.lantern = _mesh("keeper_lantern", mats.actor)
	for i in 2:
		keeper.boots.append(_mesh("keeper_boot", mats.actor))
	keeper.glow = OmniLight3D.new()
	keeper.glow.light_color = Color(1.0, 0.68, 0.36)
	keeper.glow.omni_range = 4.2
	keeper.glow.omni_attenuation = 1.3
	keeper.glow.position = Vector3(0.33, 0.62, 0.45)
	for n: Node3D in [keeper.body, keeper.lantern, keeper.boots[0], keeper.boots[1], keeper.glow]:
		keeper.add_child(n)
	add_child(keeper)

	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(230, 170)
	plane.subdivide_width = 150
	plane.subdivide_depth = 110
	sea.mesh = plane
	sea.position = Vector3(2, -0.85, -45)
	sea.material_override = _shader("sea")
	add_child(sea)

	var cone := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		for j in 48:
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_uv(Vector2((i + q.x) / 14.0, (j + q.y) / 48.0))
				st.add_vertex(Vector3(q.x, i, j))
	st.index()
	cone.mesh = st.commit()
	cone.material_override = _shader("cone")
	_never_cull(cone)
	add_child(cone)

	var motes := MultiMeshInstance3D.new()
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
	answer_halo = _halo(Vector3(20, 0.6, -62), 7.0, Vector3(1.0, 0.75, 0.42))

	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	var sky := Sky.new()
	sky.sky_material = _shader("sky")
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam.far = 260.0
	add_child(cam)

func _mesh(n: String, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://models/%s.res" % n)
	mi.material_override = m
	return mi

func _shader(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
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
	for n: String in levels:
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

func start_music() -> void:
	for n: String in levels:
		sounds[n].play()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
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
	var near := beam.on * clampf(1.0 - (absf(beam.x - 6.5) - 4.0) / 5.0, 0.0, 1.0)
	var door := clampf(1.0 - (keeper.at.distance_to(Vector2(6.5, -1.5)) - 1.5) / 7.0, 0.0, 1.0)
	var want := {
		sea = 0.62 - 0.22 * cut,
		drone = 0.55 * (1.0 - 0.7 * near) * (1.0 - 0.6 * dawn),
		lullaby = near * (0.42 + 0.25 * cut),
		hum = near * door * (0.75 if state != READING else 0.35),
	}
	for n: String in levels:
		levels[n] = lerpf(levels[n], want[n], 1.0 - exp(-1.6 * dt))
		sounds[n].volume_db = linear_to_db(maxf(levels[n], 0.0005))

# ------------------------------------------------------------------ input

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			pressed = true
			dragged = false
			press_at = e.position
			press_x = rope_target
		elif pressed:
			pressed = false
			if not dragged:
				_tap(e.position)
	elif e is InputEventMouseMotion and pressed:
		if e.position.distance_to(press_at) > 14.0:
			dragged = true
		if dragged and at_rope != "":
			var w := get_viewport().get_visible_rect().size
			_turn(press_x + (e.position.x - press_at.x) / minf(w.x, 1000.0) * 7.0)
	elif e.is_action_pressed("ui_accept") and state != PLAY:
		_tap(Vector2(-1000, -1000))

func _turn(x: float) -> void:
	rope_target = clampf(x, Beam.MIN_X, Beam.MAX_X)
	ever_dragged = true
	stuck = 0.0

func _tap(p: Vector2) -> void:
	match state:
		TITLE:
			state = FIRST_DARK
			start_music()
			for l: Label in [ui.title, ui.sub, ui.tap]:
				ui.fade(l, 0.0, 1.0)
			ui.say("start", 4.0)
			get_tree().create_timer(4.6).timeout.connect(func() -> void:
				if state == FIRST_DARK and goal == "": ui.say("goto", 8.0))
		READING:
			if ui.letter.modulate.a > 0.9:
				state = PLAY
				read_letter = true
				play("paper", -4)
				ui.fade(ui.letter, 0.0, 0.5)
				ui.say("sit", 7.0)
		FIRST_DARK, PLAY:
			var s := _spot_at(p)
			if s != "":
				go_spot(s)
			else:
				var q: Variant = _pick(p)
				if q != null:
					go_to(q)

func _spot_at(p: Vector2) -> String:
	var best := ""
	var bd := 62.0
	for s: String in SPOTS:
		if spot_on(s) and not cam.is_position_behind(SPOTS[s].mark):
			var d := _mark_at(s).distance_to(p)
			if d < bd:
				bd = d
				best = s
	return best

func _mark_at(s: String) -> Vector2:
	# the rope and the lighthouse door stay reachable from the edge of the screen
	var p := cam.unproject_position(SPOTS[s].mark)
	if s in ["rope_a", "rope_b", "tower"]:
		var size := get_viewport().get_visible_rect().size
		p = p.clamp(Vector2(44, 140), size - Vector2(44, 150))
	return p

func _pick(p: Vector2) -> Variant:
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	if d.y > -0.01:
		return null
	for h: float in [1.5, 0.75, 0.0]:
		var q := o + d * ((h - o.y) / d.y)
		var v := Vector2(q.x, q.z)
		if h == 1.5 and Nav.on_terrace(v) or h == 0.75 and Nav.on_stairs(v) or h == 0.0:
			# taps on the open sea do nothing
			return v if ((v - Vector2(2.6, -1.6)) / Vector2(13.2, 7.4)).length() < 1.2 else null
	return null

# ------------------------------------------------------------------ what can be used, and when

func spot_on(s: String) -> bool:
	if state == FIRST_DARK:
		return s in ["tower", "cat"]
	if state != PLAY or at_rope == s:
		return false
	var inside := Nav.in_room(keeper.at)
	match s:
		"tower": return false
		"cat": return not inside
		"rope_a": return not Nav.on_terrace(keeper.at)
		"rope_b": return inside
		"door": return not inside and Nav.on_terrace(keeper.at) and not beam.door_gone() and not beam.unbolted
		"letter": return inside and not read_letter and (beam.lit(Beam.LETTER) or not seen_blank)
		"jar": return inside and beam.lit(Beam.JAR) and read_letter
		"chair": return inside and read_letter and beam.lit(Beam.CHAIR)
	return false

func go_spot(s: String) -> void:
	revealed = false
	_leave_rope()
	goal = s
	after_walk = Callable()
	_open_from_inside(SPOTS[s].stand)
	keeper.walk(nav.path(keeper.at, SPOTS[s].stand))

func go_to(p: Vector2) -> void:
	revealed = false
	_leave_rope()
	goal = ""
	after_walk = Callable()
	_open_from_inside(p)
	var from := keeper.at
	var up := Nav.on_terrace(from)
	if Nav.in_room(p) and not Nav.in_room(from) and not beam.door_open():
		if up:
			go_spot("door")
			return
		p = DOOR_FRONT
	if not nav.reachable(from, p):
		if up != Nav.on_terrace(p) or Nav.on_stairs(p):
			after_walk = ui.say.bind("stairs")
			if not up: p = STAIR_FOOT
			else: p = Vector2(3.0, 0.0)
	keeper.walk(nav.path(from, p))

func _open_from_inside(to: Vector2) -> void:
	if Nav.in_room(keeper.at) and not Nav.in_room(to) and not beam.door_open():
		beam.unbolted = true
		nav.refresh()
		play("door", -3)
		ui.say("unbolt", 3.0)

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
	if keeper.at.distance_to(SPOTS[s].stand) > 0.6:
		ui.say("stairs" if s != "door" else "dark_wall")
		return
	create_tween().tween_property(keeper, "rotation:y", keeper.rotation.y + angle_difference(keeper.rotation.y, SPOTS[s].face), 0.3)
	use(s)

func use(s: String) -> void:
	match s:
		"tower":
			kindle()
		"rope_a", "rope_b":
			at_rope = s
			rope_target = beam.x
			clicked_x = beam.x
			if not ever_dragged:
				ui.say("rope", 7.0)
		"door":
			locked_times += 1
			play("locked")
			if beam.door_whole():
				ui.say("locked" if locked_times < 2 else "locked2", 6.5)
			else:
				ui.say("half")
		"letter":
			if beam.lit(Beam.LETTER):
				state = READING
				play("paper")
				ui.hush()
				ui.fade(ui.letter, 1.0, 0.7)
			else:
				seen_blank = true
				play("paper", -8)
				ui.say("blank")
		"jar":
			ui.say("jar", 6.5)
		"cat":
			play("purr", -2)
			ui.say("cat", 6.5)
		"chair":
			finish()

# ------------------------------------------------------------------ the two big moments

func kindle() -> void:
	state = KINDLING
	ui.say("oil", 6.0)
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	var tw := create_tween()
	tw.tween_interval(4.6)
	tw.tween_callback(func() -> void:
		play("ignite")
		ui.drops = 4)
	tw.tween_method(func(v: float) -> void: mats.lamp.set_shader_parameter("lamp", v), 0.0, 1.25, 1.1)
	tw.tween_interval(0.35)
	tw.tween_method(func(v: float) -> void: beam.on = v, 0.0, 1.0, 3.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.6)
	tw.tween_callback(func() -> void:
		state = PLAY
		revealed = true
		rope_target = beam.x
		ui.say("alive", 6.0))

func finish() -> void:
	state = ENDING
	ui.hush()
	keeper.sitting = true
	keeper.at = Vector2(9.25, -2.55)
	var tw := create_tween()
	tw.tween_property(keeper, "position", Vector3(9.25, 1.72, -2.55), 0.7)
	tw.tween_interval(5.0)
	tw.tween_method(_set_dawn, 0.0, 1.0, 11.0)
	tw.parallel().tween_property(beam, "x", 8.7, 7.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(beam, "on", 0.0, 8.5).set_delay(2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_method(func(v: float) -> void: mats.lamp.set_shader_parameter("lamp", v), 1.25, 0.0, 7.0).set_delay(3.5)
	tw.parallel().tween_callback(ui.say.bind("dawn", 4.0)).set_delay(5.0)
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		state = OVER
		ui.end_box.visible = true
		ui.fade(ui.end_box, 1.0, 1.8))

func _set_dawn(v: float) -> void:
	dawn = v
	_light()

func _light() -> void:
	RenderingServer.global_shader_parameter_set("dawn", dawn)
	env.ambient_light_color = Color(0.30, 0.42, 0.74).lerp(Color(0.86, 0.68, 0.70), dawn)
	env.ambient_light_energy = lerpf(1.6, 1.9, dawn)
	sun.light_color = Color(0.55, 0.70, 1.0).lerp(Color(1.0, 0.66, 0.38), dawn)
	sun.light_energy = lerpf(1.15, 2.3, dawn)
	sun.look_at_from_position(Vector3(0.45, 0.80, 0.42).lerp(Vector3(0.95, 0.42, 0.30), dawn) * 20.0, Vector3.ZERO)

# ------------------------------------------------------------------ every frame

func _process(dt: float) -> void:
	dt = minf(dt, 0.35 if test else 0.1)
	time += dt
	_keep_smooth(dt)
	if at_rope != "":
		var k := Input.get_axis("ui_left", "ui_right")
		if k != 0.0:
			_turn(rope_target + k * dt * 2.6)
		var was := beam.x
		beam.move_to(lerpf(beam.x, rope_target, 1.0 - exp(-7.0 * dt)))
		for i in 2:
			wheels[i].rotation.z -= (beam.x - was) * 2.6
		if absf(beam.x - clicked_x) > 0.22:
			clicked_x = beam.x
			play("click", -10, randf_range(0.94, 1.06))
	_apply()
	_hints(dt)
	_mix(dt)
	_camera(dt, false)
	_marks(dt)
	_animate(dt)
	if test:
		_report(dt)

func _apply() -> void:
	beam.apply()
	var key := int(beam.stairs_whole()) + 2 * int(beam.door_open())
	if key != nav_key:
		nav_key = key
		nav.refresh()
	if time < 0.2:
		_light()

func _hints(dt: float) -> void:
	if state != PLAY:
		return
	var inside := Nav.in_room(keeper.at)
	if inside and not been_inside:
		been_inside = true
		stuck = 0.0
	if at_rope == "rope_a" and not said_rotten and beam.stairs_whole() and beam.door_gone() and locked_times > 0 and absf(rope_target - beam.x) < 0.05:
		said_rotten = true
		ui.say("rotten")
	stuck += dt
	if stuck > 45.0 and ui.thought_left < 0.0 and not read_letter:
		stuck = 0.0
		ui.say("nudge_room" if inside else "nudge_stairs", 6.0)
	# turned towards the open sea, something out there turns back
	sea_time = sea_time + dt if beam.x > 13.6 else 0.0
	if sea_time > 2.2 and not answered:
		answered = true
		sea_look = 7.5
		play("answer")
		ui.say("sea", 7.0)
		var m: ShaderMaterial = answer_halo.material_override
		var tw := create_tween()
		tw.tween_interval(1.6)
		for i in 3:
			tw.tween_method(func(v: float) -> void: m.set_shader_parameter("power", v), 0.0, 1.5, 0.5)
			tw.tween_method(func(v: float) -> void: m.set_shader_parameter("power", v), 1.5, 0.0, 1.1)

func _camera(dt: float, snap: bool) -> void:
	var s := get_viewport().get_visible_rect().size
	var tall := clampf(inverse_lerp(1.5, 0.55, s.x / s.y), 0.0, 1.0)
	var f := Vector3(keeper.at.x + lerpf(0.6, 1.7, tall) * smoothstep(8.0, 3.0, keeper.at.x), 1.9, -0.8)
	var dist := lerpf(13.5, 17.0, tall)
	var inside := Nav.in_room(keeper.at)
	match state:
		TITLE:
			f = Vector3(lerpf(1.0, -5.6, tall), lerpf(3.4, 4.1, tall), -1)
			dist = lerpf(18.5, 20.0, tall)
		FIRST_DARK:
			f = Vector3(lerpf(-2.5, -5.4, tall), 2.9, -1)
			dist = lerpf(16.0, 18.0, tall)
		KINDLING:
			var k := smoothstep(0.0, 0.5, beam.on)
			f = Vector3(-6.0, 4.6, -1).lerp(Vector3(lerpf(2.4, 2.9, tall), 2.6, -1), k)
			dist = lerpf(lerpf(15.0, 17.0, k), lerpf(19.0, 24.0, k), tall)
		ENDING, OVER:
			f = Vector3(8.4, lerpf(2.4, 3.3, dawn), -2.4)
			dist = lerpf(6.6, lerpf(12.5, 15.0, tall), smoothstep(0.35, 1.0, dawn))
		_:
			if revealed:
				f = Vector3(lerpf(2.4, 3.2, tall), 2.6, -1)
				dist = lerpf(17.0, 23.0, tall)
			elif inside:
				f = Vector3(7.4, 2.35, -2.6)
				dist = lerpf(6.6, 11.0, tall)
				if at_rope != "":
					f.x = lerpf(6.6, clampf(beam.x, 5.0, 8.0), 0.6)
					dist = lerpf(9.0, 14.0, tall)
			elif at_rope != "":
				f = Vector3(clampf(lerpf(2.6, beam.x, 0.55), 0.6, 9.5), 2.4, -1)
				dist = lerpf(14.5, 20.0, tall)
	sea_look -= dt
	if sea_look > 0.0:
		f = Vector3(11.0, 3.4, -1.0)
		dist = lerpf(15.0, 19.0, tall)
	f.x = clampf(f.x, -6.0, 11.0)
	var r := 1.0 if snap else 1.0 - exp(-1.9 * dt)
	cam_focus = cam_focus.lerp(f, r)
	cam_dist = lerpf(cam_dist, dist, r)
	var sway := Vector3(sin(time * 0.21) * 0.12, sin(time * 0.17 + 1.0) * 0.07, 0)
	cam.fov = lerpf(46.0, 54.0, tall)
	cam.position = cam_focus + Vector3(0, 0.33, 0.944) * cam_dist + sway
	cam.look_at(cam_focus + sway * 0.4)

	var see_in := inside or state >= ENDING
	cut = move_toward(cut, 1.0 if see_in else 0.0, dt * 1.6)
	RenderingServer.global_shader_parameter_set("cutaway", cut)

func _marks(dt: float) -> void:
	ui.marks.clear()
	for s: String in SPOTS:
		if spot_on(s) and goal != s and ui.letter.modulate.a < 0.3 and not cam.is_position_behind(SPOTS[s].mark):
			var near := clampf(1.6 - keeper.at.distance_to(SPOTS[s].stand) / 5.0, 0.35, 1.0)
			ui.marks.append({at = _mark_at(s), a = near if s != "cat" else near * 0.5})
	ui.dial = move_toward(ui.dial, 1.0 if at_rope != "" else 0.0, dt * 3.5)
	ui.hand = move_toward(ui.hand, 1.0 if at_rope != "" and not ever_dragged else 0.0, dt * 2.0)
	ui.dial_x = beam.x

func _animate(dt: float) -> void:
	var open := beam.unbolted
	parts.past_door.rotation.y = lerp_angle(parts.past_door.rotation.y, 1.75 if open else 0.0, 1.0 - exp(-5.0 * dt))
	parts.past_rocker.rotation.z = 0.10 * sin(time * 1.55)
	parts.past_swing.rotation.x = 0.20 * sin(time * 1.35)
	parts.cat_tail.rotation.y = 0.35 * sin(time * 0.9) + 0.15 * sin(time * 2.3)
	var pulse := 0.35 + 0.35 * sin(time * 2.6)
	mats.item.set_shader_parameter("highlight", pulse if not read_letter else 0.0)
	mats.blank.set_shader_parameter("highlight", pulse if not seen_blank else 0.0)
	var l: float = mats.lamp.get_shader_parameter("lamp")
	lamp_halo.material_override.set_shader_parameter("power", l * (0.85 + 0.05 * sin(time * 9.0)))

func _keep_smooth(dt: float) -> void:
	# weaker phones: draw the 3D a little coarser, then drop the shadows
	if time < 4.0 or quality > 2 or test:
		return
	slow = slow + dt if Engine.get_frames_per_second() < 34 else maxf(0.0, slow - dt)
	if slow > 2.5:
		slow = 0.0
		quality += 1
		get_viewport().scaling_3d_scale = [1.0, 0.8, 0.65, 0.65][quality]
		sun.shadow_enabled = quality < 3

func _report(dt: float) -> void:
	test_clock -= dt
	if test_clock > 0.0:
		return
	test_clock = 0.1
	var size := get_viewport().get_visible_rect().size
	var pts := {}
	for s: String in SPOTS:
		if spot_on(s):
			var p := _mark_at(s)
			pts[s] = [p.x / size.x, p.y / size.y]
	var ground := {}
	for g: Array in [["room", 6.2, 1.5, -2.2], ["yard", 4.0, 1.5, 0.3], ["path", -2.2, 0.0, 0.4], ["foot", -0.4, 0.0, 0.0]]:
		var p := cam.unproject_position(Vector3(g[1], g[2], g[3]))
		ground[g[0]] = [p.x / size.x, p.y / size.y]
	JavaScriptBridge.eval("window.faros=" + JSON.stringify({ground = ground, state = state, spots = pts, x = beam.x, rope = at_rope, walking = keeper.walking(), at = [keeper.at.x, keeper.at.y], said = ui.thought_key, fps = Engine.get_frames_per_second(), letter = ui.letter.modulate.a}))
