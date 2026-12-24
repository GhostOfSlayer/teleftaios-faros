extends Night
## The last night: one jar without a name, and nobody says where to look.
## The house to sit down, the harbour to learn, the open sea to be answered.

const BOATS := 11
const SAIL_FROM := -18.6       # where the boats wait, and where they leave the light behind
const SAIL_TO := -34.0
const ROCKS_AT := -28.0

var land: Land1
var choice := ""               # home, harbour or sea
var filled := false
var said := {}
var boats: Array[MeshInstance3D] = []
var lanterns: Array[MeshInstance3D] = []
var answers: Array[MeshInstance3D] = []
var sail := SAIL_FROM
var speed := 0.0
var dark_time := 0.0
var free_sail := false         # past the rocks, they no longer need the light
var fade := 0.0
var look_far := 0.0


static func shore_line(x: float) -> float:     # how far back the light falls
	if x < -23.5: return -2.4 - (-23.5 - x) * 0.95
	if x > 15.0: return -1.0 - (x - 15.0) * 1.05
	return lerpf(-1.0, -2.4, smoothstep(-8.0, -16.0, x))

static func sea_lane(x: float) -> float:      # and where the boats sail inside it
	return shore_line(x) + 1.3

func setup() -> void:
	number = 4
	land = Land1.new(beam)
	land.no_lock = true
	nav = land
	nav.refresh()
	keeper.nav = nav
	beam.r = Vector2(5.5, 5.2)
	beam.track = shore_line
	beam.min_x = -34.0
	beam.max_x = 27.0
	beam.move_to(-2.0)
	reach = 11.0
	spots = {
		tower = {stand = Vector2(-7.2, -0.1), mark = Vector3(-7.25, 1.7, -0.8), face = PI, edge = true},
		rope_a = {stand = Vector2(-1.0, 1.75), mark = Vector3(-1.0, 1.15, 1.2), face = PI, edge = true},
		chair = {stand = Vector2(9.35, -1.9), mark = Vector3(9.25, 2.2, -2.5), face = -PI / 2},
		cat = {stand = Vector2(-2.75, 2.1), mark = Vector3(-3.35, 0.95, 1.95), face = -PI / 2, faint = 0.5},
	}
	loops.append("hum")
	for p in ["orchard", "cafe", "school", "chapel", "boat"]:
		if Save.lit.has(p): loops.append(p)
	build_world("n1")
	load_models("n4")
	var foam: ShaderMaterial = parts.sea.material_override
	foam.set_shader_parameter("isle_n", 4)
	foam.set_shader_parameter("isles", [Vector4(-19.3, -6.0, 4.7, 2.5), Vector4(-26.4, 2.0, 0.35, 0.3), Vector4(-32.6, -0.4, 0.8, 0.7), Vector4(-24.8, -11.4, 1.0, 1.0), Vector4(), Vector4()])
	_make_boats()
	for i in BOATS:
		answers.append(_halo(Vector3(0, 1.7 + 0.5 * sin(i * 1.7), -66.0 - 5.0 * cos(i * 1.9)), 4.6, Vector3(1.0, 0.75, 0.42)))
	ui.drops = 1
	ui.here.pressed.connect(_choose)
	keeper.place(Vector2(-4.6, 1.0), -0.6)

func _make_boats() -> void:
	for k: String in ["a", "b", "c"]:
		parts["past_boat_" + k].visible = false
	for i in BOATS:
		var b: MeshInstance3D = parts["past_boat_" + ["a", "b", "c"][i % 3]].duplicate()
		b.visible = true
		b.scale = Vector3.ONE * (0.92 + 0.1 * sin(i * 2.7))
		add_child(b)
		boats.append(b)
		lanterns.append(_halo(Vector3.ZERO, 1.7, Vector3(1.0, 0.72, 0.38)))
	_place_boats()

## Two loose rows that follow the curve of the light.
func _place_boats() -> void:
	for i in BOATS:
		var x := sail + 2.7 - 1.05 * float(i % 6) - (0.5 if i > 5 else 0.0)
		var side := (0.95 if i > 5 else -0.65) + 0.18 * sin(i * 3.1)
		var z := sea_lane(x) + side
		var ahead := Vector2(-1.0, sea_lane(x - 0.6) - sea_lane(x)).normalized() if x < -22.5 else Vector2(-1, 0)
		var b := boats[i]
		b.position = Vector3(x, -0.74 + 0.05 * sin(time * 1.2 + i), z)
		b.rotation = Vector3(0.05 * sin(time * 1.0 + i * 1.3), atan2(-ahead.y, ahead.x), 0.04 * sin(time * 0.8 + i))
		lanterns[i].position = b.position + Vector3(0.8 * b.scale.x * cos(b.rotation.y), 0.7, -0.8 * b.scale.x * sin(b.rotation.y))

func begin() -> void:
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	say_then("l_start", 4.0, "l_start2", 5.0)

func mix_levels() -> Dictionary:
	var room := clampf(1.0 - (keeper.at.distance_to(Vector2(6.5, -1.5)) - 1.5) / 7.0, 0.0, 1.0)
	var song := beam.on if choice != "sea" else look_far
	var out := {sea = 0.66 - 0.2 * song, drone = 0.55 * (1.0 - 0.8 * song) * (1.0 - 0.6 * dawn), lullaby = song * (0.45 if choice != "sea" else 0.30)}
	out.hum = beam.on * room * 0.75 if choice == "home" else 0.0
	for p: String in Save.lit:
		if p in levels: out[p] = 0.42 * song     # everyone who was given light plays along
	return out

func inside() -> bool:
	return land.in_room(keeper.at) or choice == "home" and state in [ENDING, OVER]

func spot_on(s: String) -> bool:
	if state == FIRST_DARK:
		return s == "cat" or s == "tower" and not filled or s == "rope_a" and filled and at_rope == ""
	if state != PLAY or choice != "home":
		return false
	return s == "chair" and land.in_room(keeper.at) or s == "cat" and not land.in_room(keeper.at)

func use(s: String) -> void:
	match s:
		"tower":
			filled = true
			play("pour", -3)
			ui.say("l_oil", 7.0)
		"rope_a":
			hold_rope_quiet(s)
			ever_dragged = false
			ui.say("l_aim", 8.0)
			create_tween().tween_property(beam, "aim", 1.0, 1.5)
		"cat":
			play("purr", -2)
			ui.say("cat", 6.5)
		"chair":
			sit(Vector3(9.25, 1.72, -2.55), -PI / 2)
			get_tree().create_timer(2.0).timeout.connect(func() -> void: ui.say("h_sit", 5.0))
			_the_end("home", 8.5, ["h_dawn"], 6.0)

func blocked(to: Vector2) -> String:
	return "stairs" if land.on_terrace(to) else "dark_wall"

# ------------------------------------------------------------------ choosing

func zone() -> String:                         # what the ring lies on
	if beam.x > 1.5 and beam.x < 9.0: return "home"
	if beam.x > -25.0 and beam.x < -14.5: return "harbour"
	if beam.x > 21.0: return "sea"
	return ""

func _choose() -> void:
	if state != FIRST_DARK or at_rope == "" or zone() == "" or choice != "":
		return
	choice = zone()
	state = KINDLING
	at_rope = ""
	Save.unlocked = 4
	ui.hush()
	ui.drops = 0
	play("ignite")
	var to: float = {home = 4.55, harbour = SAIL_FROM, sea = maxf(beam.x, 23.0)}[choice]
	var tw := create_tween()
	tw.tween_method(set_lamp, 0.0, 1.25, 1.1)
	tw.parallel().tween_property(beam, "aim", 0.0, 2.5)
	tw.parallel().tween_property(beam, "x", to, 2.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(beam, "on", 1.0, 3.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.8)
	tw.tween_callback(_lit)

func _lit() -> void:
	match choice:
		"home":
			state = PLAY
			revealed = true
			ui.say("alive", 5.0)
		"harbour":
			state = PLAY
			beam.max_x = SAIL_FROM + 1.5
			hold_rope_quiet("rope_a")
			ui.say("b_go", 7.0)
		"sea":
			state = ENDING
			_wait_for_answer()

func _the_end(which: String, delay: float, words: Array[String], light_to: float) -> void:
	if not Save.endings.has(which):
		Save.endings.append(which)
	Texts.fill = {e = Save.endings.size(), p = Save.ever.size()}
	ui.end_keys.assign(["fin", "fin_" + which, "fin_count"])
	ui.next_key = "last_again"
	ui.again_key = "from_start"
	daybreak(delay, words, light_to)

func play_night(n: int) -> void:
	# on the last card "next" means another direction, and "again" the whole story
	super(4 if n == 5 else 1 if n == 4 else n)

# ------------------------------------------------------------------ the open sea

func _wait_for_answer() -> void:
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_callback(ui.say.bind("s_none", 4.5))
	tw.tween_interval(8.0)
	tw.tween_callback(ui.say.bind("s_wait", 4.5))
	tw.tween_interval(8.5)
	tw.tween_callback(func() -> void: play("answer"))
	tw.tween_method(_shine.bind(0), 0.0, 1.7, 1.4)
	tw.tween_interval(0.6)
	tw.tween_callback(ui.say.bind("s_one", 3.5))
	tw.parallel().tween_property(self, "look_far", 1.0, 9.0)
	tw.tween_interval(4.6)
	var order: Array[int] = [5, 2, 8, 4, 9, 1, 6, 10, 3, 7]
	for i in order.size():
		tw.tween_callback(func() -> void: play("answer", -5.0, [1.0, 1.122, 1.26, 1.335, 1.5, 0.75, 1.0, 1.26, 1.5, 2.0][i]))
		tw.tween_method(_shine.bind(order[i]), 0.0, 1.5, maxf(1.3 - 0.09 * i, 0.5))
		tw.tween_interval(maxf(0.8 - 0.07 * i, 0.12))
	tw.tween_interval(1.2)
	tw.tween_callback(ui.say.bind("s_eleven", 5.0))
	tw.tween_callback(func() -> void: _the_end("sea", 6.0, ["dawn"], beam.x))

func _shine(v: float, i: int) -> void:
	answers[i].material_override.set_shader_parameter("power", v)

# ------------------------------------------------------------------ the harbour

func _sail(dt: float) -> void:
	var lead := absf(beam.x - sail)
	var going := free_sail or state == PLAY and beam.on > 0.95 and lead < 2.6
	# far out they almost stand still, so they are there for as long as one looks at them
	speed = move_toward(speed, 0.62 * clampf((sail + 48.0) / 6.0, 0.015, 1.0) if going else 0.0, dt * 0.5)
	sail -= speed * dt
	_place_boats()
	if state == PLAY:
		dark_time = 0.0 if going else dark_time + dt
		if dark_time > 7.0:
			dark_time = 0.0
			ui.say("b_wait", 5.5)
		if sail < ROCKS_AT + 1.5 and not said.has("rocks"):
			said.rocks = true
			ui.say("b_rocks", 5.0)
		if sail < SAIL_TO + 2.5:
			state = ENDING
			free_sail = true
			at_rope = ""
			ui.say("b_past", 6.5)
			create_tween().tween_property(self, "fade", 1.0, 5.0)
			_the_end("harbour", 9.0, ["b_dawn"], SAIL_TO)

func tick(dt: float) -> void:
	extra = {sail = sail}
	parts.past_door.rotation.y = 1.75
	parts.past_rocker.rotation.z = 0.10 * sin(time * 1.55)
	parts.past_swing.rotation.x = 0.20 * sin(time * 1.35)
	mats.item.set_shader_parameter("highlight", 0.0)
	if choice == "harbour": _sail(dt)
	elif absf(beam.x - SAIL_FROM) < 14.0: _place_boats()
	for i in BOATS:
		# in the light a lantern is only a lantern; beyond it, it is all one sees of them
		var p := Vector2(boats[i].position.x, boats[i].position.z)
		var glow := clampf(1.2 - beam.dist(p), 0.0, 1.0) * 0.5 + 0.9 * fade
		lanterns[i].material_override.set_shader_parameter("power", glow * (1.0 if choice == "harbour" else 0.0) * (1.0 + 0.1 * sin(time * 5.0 + i)))
	var ring := state == FIRST_DARK and at_rope != ""
	var z := zone() if ring else ""
	var want := 1.0 if z != "" and beam.aim > 0.9 else 0.0
	ui.here.modulate.a = move_toward(ui.here.modulate.a, want, dt * 3.0)
	ui.here.visible = ui.here.modulate.a > 0.05
	ui.here.disabled = want < 0.5
	if ring and ever_dragged and absf(rope_target - beam.x) < 0.1 and z != "" and not said.has(z):
		said[z] = true
		ui.say("l_" + z, 6.5)
	if state == PLAY and choice == "home":
		if land.in_room(keeper.at) and not said.has("in"):
			said["in"] = true
			ui.say("h_in", 5.0)

func view(tall: float) -> Array:
	match state:
		TITLE:
			return [Vector3(lerpf(-4.0, -6.4, tall), 4.2, -2), lerpf(22.0, 24.0, tall)]
		FIRST_DARK:
			if at_rope == "": return [Vector3(lerpf(-3.0, -5.0, tall), 2.9, -1), lerpf(16.0, 19.0, tall)]
			return _wide(tall)
		KINDLING:
			return _wide(tall)
	match choice:
		"home":
			if state in [ENDING, OVER]:
				return [Vector3(8.4, lerpf(2.4, 3.3, dawn), -2.4), lerpf(6.4, lerpf(12.5, 15.0, tall), smoothstep(0.35, 1.0, dawn))]
			if land.in_room(keeper.at): return [Vector3(7.4, 2.35, -2.6), lerpf(6.6, 11.0, tall)]
			if revealed: return [Vector3(lerpf(3.2, 4.0, tall), 2.6, -1), lerpf(17.0, 23.0, tall)]
			return [Vector3(clampf(keeper.at.x + 1.0, -6.0, 11.0), 1.9, -0.8), lerpf(13.5, 17.0, tall)]
		"harbour":
			var c := Vector3(clampf(lerpf(beam.x, sail, 0.5), -36.0, 0.0), -0.5, shore_line(clampf(sail, -34.0, 0.0)) - 1.0)
			if state != PLAY:
				return [Vector3(-34.0, lerpf(2.0, 4.6, dawn), -14.0), lerpf(17.0, 24.0, dawn) * lerpf(1.0, 1.2, tall)]
			return [c, lerpf(14.0, 19.0, tall)]
		"sea":
			var near := _wide(tall)
			for i in BOATS:                   # all eleven fit, on a wide screen and on a narrow one
				answers[i].position.x = 18.0 + (i - 5.0) * lerpf(6.4, 3.5, tall) + 1.3 * sin(i * 2.4)
			var k := smoothstep(0.0, 1.0, look_far)
			return [(near[0] as Vector3).lerp(Vector3(18.0, 5.4, -14.0), k), lerpf(near[1], lerpf(24.0, 34.0, tall), k)]
	return _wide(tall)

func _wide(tall: float) -> Array:              # follows the ring over land and water
	var x := beam.x
	var c := beam.centre()
	return [Vector3(clampf(x, -30.0, 24.0), lerpf(2.0, 3.0, smoothstep(12.0, 22.0, x)), lerpf(-1.5, c.y, 0.75)), lerpf(17.0, 24.0, tall)]

func test_points() -> Dictionary:
	return {room = Vector3(6.2, 1.5, -2.2), yard = Vector3(4.0, 1.5, 0.3), path = Vector3(-2.2, 0.0, 0.4)}
