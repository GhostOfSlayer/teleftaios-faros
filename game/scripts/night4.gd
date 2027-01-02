extends Night
## The last night: one jar without a name, and nobody says where to look.
## The house to sit down, the harbour to learn, the open sea to be answered.

const BOATS := 11
const SAIL_FROM := -18.6       # where the boats wait, and where they leave the light behind
const SAIL_TO := -34.0
const ROCKS_AT := -28.0
const SEA_FROM := 10.0         # how far the light turns while he looks for them
const SEA_TO := 27.0

var land: Land1
var her: Traces                # tonight she does not leave when he comes near
var quay: Traces               # and they are on their way to the boats
var choice := ""               # home, harbour or sea
var filled := false
var said := {}
var boats: Array[MeshInstance3D] = []
var lanterns: Array[MeshInstance3D] = []
var answers: Array[MeshInstance3D] = []
var sail := SAIL_FROM
var speed := 0.0
var behind := 0.0              # how far the last boat has stayed from the others
var found := 0                 # lights the player has found far out, before the rest answer by themselves
var held_on := 0.0             # how long his light has rested on the next one
var searching := false
const LAST := 10
const LAST_AT := -21.4         # where it waits
const STOP_AT := -26.4         # and where the others notice
const FAR_ONES: Array[int] = [5, 2, 8]
const FAR_NOTES: Array[float] = [1.0, 1.122, 1.26]
var dark_time := 0.0
var free_sail := false         # past the rocks, they no longer need the light
var fade := 0.0
var look_far := 0.0
var final := false             # the last picture: the island from the sea
var lamps := {}                # place: how brightly its lamps burn again
const LAMP_AT := {home = Vector3(3.9, 4.05, -3.65), orchard = Vector3(-3.95, 2.85, -2.8), cafe = Vector3(0.55, 1.55, -0.6), school = Vector3(4.8, 2.45, -1.65), chapel = Vector3(7.3, 1.3, 0.85), boat = Vector3(-5.3, 1.05, 0.6)}


static func shore_line(x: float) -> float:     # how far back the light falls
	if x < -23.5: return -2.4 - (-23.5 - x) * 0.95
	if x > 15.0: return -1.0 - (x - 15.0) * 1.05
	return lerpf(-1.0, -2.4, smoothstep(-8.0, -16.0, x))

func far_track(x: float) -> float:             # the open sea: it goes out over the water, clear of the island
	return lerpf(shore_line(x), -13.0 - 0.02 * (x - 18.0) * (x - 18.0), look_far)

static func sea_lane(x: float) -> float:      # and where the boats sail inside it
	return shore_line(x) + 1.3

func setup() -> void:
	number = 4
	if Save.fresh_crank: subtitle = "crank_back"
	Save.fresh_crank = false
	land = Land1.new(beam)
	land.no_lock = true
	nav = land
	nav.refresh()
	keeper.nav = nav
	beam.r = Vector2(5.5, 5.2)
	beam.track = far_track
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
	set_raised(Vector4(2.6, 14.0, 1.5, 1.5))
	add_smoke([Vector3(9.2, 5.87, -3.5), Vector3(-23.3, 3.4, -6.6), Vector3(-19.4, 3.8, -6.6)] as Array[Vector3])
	if not film:
		var plain := _material("soil")             # the ground gives no outline, or it would hide the rest
		plain.set_shader_parameter("outline", false)
		for n: String in ["past_ground", "n4_past_ground"]: parts[n].material_override = plain
		var foam: ShaderMaterial = parts.sea.material_override
		foam.set_shader_parameter("isle_n", 4)
		foam.set_shader_parameter("isles", [Vector4(-19.3, -6.0, 4.7, 2.5), Vector4(-26.4, 2.0, 0.35, 0.3), Vector4(-32.6, -0.4, 0.8, 0.7), Vector4(-24.8, -11.4, 1.0, 1.0), Vector4(), Vector4()])
	her = add_traces(Traces.lenio(self, func() -> bool: return land.in_room(keeper.at)))
	quay = add_traces({at = Vector2(-19.4, -4.6), wall = -5.42, y = 0.35, near = 99.0, shadows = [[-22.55, 7, 1.0], [-19.85, 7, 1.0], [-17.0, 6, 1.0]],
		walks = [[Vector2(-22.4, -4.4), Vector2(-20.9, -4.0), Vector2(-19.4, -3.9)], [Vector2(-17.0, -4.6), Vector2(-18.0, -4.0), Vector2(-19.6, -3.9)]]})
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
		if i == LAST: x += behind
		var side := (0.95 if i > 5 else -0.65) + 0.18 * sin(i * 3.1)
		var z := sea_lane(x) + side
		var ahead := Vector2(-1.0, sea_lane(x - 0.6) - sea_lane(x)).normalized() if x < -22.5 else Vector2(-1, 0)
		var b := boats[i]
		b.position = Vector3(x, -0.74 + 0.05 * sin(time * 1.2 + i), z)
		b.rotation = Vector3(0.05 * sin(time * 1.0 + i * 1.3), atan2(-ahead.y, ahead.x), 0.04 * sin(time * 0.8 + i))
		lanterns[i].position = b.position + Vector3(0.8 * b.scale.x * cos(b.rotation.y), 0.7, -0.8 * b.scale.x * sin(b.rotation.y))

func kept() -> Array[String]:
	return ["choice", "filled", "said", "found"]

func kept_loosely() -> Array[String]:
	return ["sail", "behind"]

func restored() -> void:
	if choice not in ["", "home", "harbour", "sea"]: choice = ""
	found = clampi(found, 0, FAR_ONES.size() - 1)
	behind = clampf(behind, 0.0, 12.0)
	if choice == "sea":
		searching = true
		look_far = 1.0
		for i in found: _shine(1.5, FAR_ONES[i])
	sail = clampf(sail, SAIL_TO, SAIL_FROM)
	if choice == "": beam.on = 0.0
	ui.drops = int(choice == "")

func _go_on() -> void:
	super()
	if choice in ["harbour", "sea"]: hold_rope_quiet("rope_a")
	elif choice == "" and at_rope != "": create_tween().tween_property(beam, "aim", 1.0, 1.5)

func begin() -> void:
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	say_then("l_start", 4.0, "l_start2", 5.0)

func mix_levels() -> Dictionary:
	if final:
		var end := {sea = 0.6, drone = 0.4 * (1.0 - dawn), lullaby = 0.18 + 0.05 * lamps.size()}
		for p: String in lamps:
			if p in levels: end[p] = 0.42 * lamps[p]
		return end
	var room := clampf(1.0 - (keeper.at.distance_to(Vector2(6.5, -1.5)) - 1.5) / 7.0, 0.0, 1.0)
	var song := beam.on if choice != "sea" else look_far
	var out := {sea = 0.66 - 0.2 * song, drone = 0.55 * (1.0 - 0.8 * song) * (1.0 - 0.6 * dawn), lullaby = song * (0.45 if choice != "sea" else 0.30)}
	out.hum = beam.on * room * 0.75 * her.voice if choice == "home" else 0.0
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
			pet()
			ui.say("cat", 6.5)
		"chair":
			sit(Vector3(9.25, 1.72, -2.55), -PI / 2)
			get_tree().create_timer(2.0, false).timeout.connect(func() -> void: ui.say("h_sit", 5.0))
			_the_end("home", 8.5, ["h_dawn"], 6.0)

func can_walk() -> bool:
	return choice not in ["harbour", "sea"]

func go_to(p: Vector2) -> void:
	if can_walk(): super(p)     # there he stays at the rope to the end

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
	awaken(tw, 2.8, false)
	tw.tween_interval(0.3)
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
			state = PLAY
			beam.min_x = SEA_FROM
			beam.max_x = SEA_TO
			ever_dragged = false
			_wait_for_answer()

func _the_end(which: String, delay: float, words: Array[String], light_to: float) -> void:
	if not Save.endings.has(which):
		Save.endings.append(which)
	Shell.count("ending-" + which)
	for p: String in Save.lit: Save.remember(p)     # also when the last night was opened by itself
	Texts.fill = {e = Save.endings.size(), p = Save.ever.size()}
	ui.end_keys.assign(["fin", "fin_" + which, "fin_count"])
	ui.next_key = "last_again"
	ui.again_key = "from_start"
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(ui.say.bind("f_dark", 4.0))
	tw.tween_property(beam, "x", light_to, 3.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(beam, "on", 0.0, 3.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_method(set_lamp, 1.25, 0.0, 3.4)
	tw.tween_callback(func() -> void: ui.fade(ui.veil, 1.0, 1.5))
	tw.tween_interval(1.8)
	tw.tween_callback(func() -> void:
		_from_the_sea()
		ui.fade(ui.veil, 0.0, 2.0))
	tw.tween_interval(2.6)
	# whoever was given light gives it back, one after the other; the others stay in the dark
	var notes: Array[float] = [1.0, 1.122, 1.26, 1.5, 1.68, 2.0]
	var n := 0
	for p: String in ["home", "orchard", "cafe", "school", "chapel", "boat"]:
		if Save.lit.has(p):
			tw.tween_callback(func() -> void:
				play("answer", -6.0, notes[n])
				ui.say("f_" + p, 2.0))
			tw.tween_method(_lamp_of.bind(p), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(0.9)
			n += 1
	tw.tween_callback(ui.say.bind("f_lamps", 6.0))
	tw.tween_interval(5.0)
	tw.tween_callback(func() -> void: daybreak(0.5, words, beam.x))

func _lamp_of(v: float, p: String) -> void:
	lamps[p] = v

## The whole island in one look, all of it in ruins until the lamps come.
func _from_the_sea() -> void:
	final = true
	ui.end_side = true
	for c in get_children():
		if c is MeshInstance3D and c != parts.sea and not (film and c == film.sky) or c is MultiMeshInstance3D: c.visible = false
	var before := parts.keys()
	var info := load_models("n6")
	for n: String in parts.keys():
		if n in before: continue
		var place := n.get_slice("_", 1)
		if n.begins_with("past_") or n.begins_with("now_"):
			if not film:
				var m := _shader("world")
				m.set_shader_parameter("lamp", 0.0)
				parts[n].material_override = m
			parts[n].visible = n.begins_with("now_")
	if not film:
		var foam: ShaderMaterial = parts.sea.material_override
		foam.set_shader_parameter("shore", Vector4(0.3, -4.2, 7.5, 6.1))
		foam.set_shader_parameter("isle_n", 2)
		foam.set_shader_parameter("isles", [Vector4(6.5, 0.6, 0.9, 0.7), Vector4(-6.2, 0.7, 0.8, 0.6), Vector4(), Vector4(), Vector4(), Vector4()])
	lamp_halo.position = Vector3(info.lamp[0], info.lamp[1], info.lamp[2])
	lamp_halo.visible = not film
	for p: String in LAMP_AT:
		if Save.lit.has(p):
			parts["glow_" + p] = _halo(LAMP_AT[p], 3.4, Vector3(1.0, 0.68, 0.34))
	# the eleven, if this was their night: on their way behind the cape, or answering from far away
	if choice != "home":
		for i in BOATS:
			answers[i].visible = true
			answers[i].position = Vector3(-15.0 + 3.1 * i, 0.0, -40.0 - 2.2 * i + 1.5 * sin(i * 2.1)) if choice == "harbour" else Vector3((i - 5.0) * 5.2 + 1.3 * sin(i * 2.4), 0.9, -58.0)
	keeper.sitting = true
	keeper.scale = Vector3.ONE * 0.5
	keeper.position = Vector3(1.35, 3.42, -3.55) if choice == "home" else Vector3(-1.35, 4.5, -4.9)
	keeper.rotation.y = 0.3
	_camera(0.0, true)

func _tick_final() -> void:
	for p: String in lamps:
		var v: float = lamps[p] * (1.0 + 0.04 * sin(time * 6.0 + hash(p) % 7))
		var whole: bool = lamps[p] > 0.35              # it comes back inside the first flash of its lamp
		parts["past_" + p].visible = whole
		parts["now_" + p].visible = not whole
		if not film: parts["past_" + p].material_override.set_shader_parameter("lamp", 1.7 * v)
		parts["glow_" + p].material_override.set_shader_parameter("power", (0.75 * v + 1.3 * sin(PI * minf(lamps[p], 1.0))) * (1.0 - 0.55 * dawn))
	if film: film.light_homes(lamps)
	if choice != "home":
		for i in BOATS:
			if choice == "harbour": answers[i].position += Vector3(0.002, 0, -0.002)
			answers[i].material_override.set_shader_parameter("power", (0.8 + 0.1 * sin(time * 3.0 + i)) * (1.0 - 0.5 * dawn) * minf(1.0, look_far + float(choice == "harbour")))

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
	tw.tween_property(self, "look_far", 1.0, 6.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:             # now it is for him to turn towards them
		searching = true
		hold_rope_quiet("rope_a")
		ui.say("s_glimmer", 7.0))

## Something flickers on the horizon. It answers when the light has rested on it for a moment.
func _search(dt: float) -> void:
	for i in answers.size():
		if i not in FAR_ONES.slice(0, found + 1): _shine(0.0, i)
	var i := FAR_ONES[found]
	var flicker := 0.28 + 0.22 * sin(time * 2.1) * sin(time * 3.7)
	var way := _screen_x(answers[i].position) - _screen_x(Vector3(beam.x, 0, beam.centre().y))
	var near := absf(way) < 0.055
	held_on = move_toward(held_on, 1.6 if near else 0.0, dt * (1.0 if near else 2.0))
	_shine(flicker * (1.0 + 0.5 * smoothstep(20.0, 40.0, stuck)) + 1.1 * held_on / 1.6, i)
	if held_on < 1.6: return
	held_on = 0.0
	stuck = 0.0
	found += 1
	play("answer", -2.0, FAR_NOTES[found - 1])
	Shell.buzz(25)
	create_tween().tween_method(_shine.bind(i), 1.4, 1.6, 0.5)
	if found == 1: ui.say("s_one", 4.0)
	if found == FAR_ONES.size():
		searching = false
		state = ENDING
		at_rope = ""
		_all_answer()

func _screen_x(p: Vector3) -> float:                 # -0.5 to 0.5 of the height of the screen
	var s := get_viewport().get_visible_rect().size
	return cam.unproject_position(p).x / s.y

func _all_answer() -> void:
	var tw := create_tween()
	tw.tween_interval(1.6)
	var order: Array[int] = [4, 9, 1, 6, 10, 3, 7, 0]
	for i in order.size():
		tw.tween_callback(func() -> void: play("answer", -5.0, [1.335, 1.5, 0.75, 1.0, 1.26, 1.5, 2.0, 1.68][i]))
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
	# one stays where it was. The others stop before the rocks until it has come, and only his light can bring it.
	var alone := Vector2(boats[LAST].position.x, boats[LAST].position.z)
	var missing := sail <= STOP_AT and not said.has("together")
	if not missing and not said.has("together"): behind = maxf(behind, LAST_AT - (sail + 2.7 - 1.05 * float(LAST % 6) - 0.5))
	if missing and not said.has("last"):
		said.last = true
		stuck = 0.0
		ui.say("b_last", 6.0)
	if missing and beam.lit(alone, 0.9):
		if not said.has("found"):
			said.found = true
			ui.say("b_found", 4.0)
		behind = maxf(0.0, behind - 1.25 * dt)
		stuck = 0.0
		if behind <= 0.0:
			said.together = true
			ui.say("b_all", 5.0)
	var going := free_sail or state == PLAY and beam.on > 0.95 and lead < 2.6 and not missing
	# far out they almost stand still, so they are there for as long as one looks at them
	speed = move_toward(speed, 0.62 * clampf((sail + 48.0) / 6.0, 0.015, 1.0) if going else 0.0, dt * 0.5)
	sail -= speed * dt
	_place_boats()
	if state == PLAY:
		dark_time = 0.0 if going or missing else dark_time + dt
		if dark_time > 7.0:
			dark_time = 0.0
			ui.say("b_wait", 5.5)
		if sail < ROCKS_AT + 1.5 and said.has("together") and ui.thought_left < 1.5 and not said.has("rocks"):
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
	if final:
		_tick_final()
		return
	extra = {sail = sail}
	parts.past_door.rotation.y = 1.75
	her.company = choice == "home" and state in [ENDING, OVER]
	her.visible = choice == "home"
	quay.visible = choice == "harbour" and state in [KINDLING, PLAY]
	parts.past_rocker.rotation.z = 0.10 * sin(time * 1.55) * her.rocking
	parts.past_swing.rotation.x = 0.20 * sin(time * 1.35)
	mats.item.set_shader_parameter("highlight", 0.0)
	if choice == "harbour": _sail(dt)
	elif choice == "sea" and searching and state == PLAY: _search(dt)
	elif absf(beam.x - SAIL_FROM) < 14.0: _place_boats()
	var lonely := said.has("last") and not said.has("together")
	for i in BOATS:
		# in the light a lantern is only a lantern; beyond it, it is all one sees of them
		var p := Vector2(boats[i].position.x, boats[i].position.z)
		var glow := clampf(1.2 - beam.dist(p), 0.0, 1.0) * 0.5 + 0.9 * fade
		if lonely: glow = maxf(glow, 0.95 if i == LAST else 0.4)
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
	if state in [FIRST_DARK, KINDLING]:           # something out there, as long as the ring is up
		answers[0].position.x = 20.0
		answers[0].material_override.set_shader_parameter("power", 0.5 * beam.aim * smoothstep(13.0, 23.0, beam.x) * (0.75 + 0.25 * sin(time * 1.7) * sin(time * 2.9)))
	if state == PLAY and choice == "home":
		if land.in_room(keeper.at) and not said.has("in"):
			said["in"] = true
			ui.say("h_in", 5.0)

func hint() -> String:
	if state == FIRST_DARK: return "fill" if not filled else "wheel" if at_rope == "" else "aim"
	match choice:
		"home": return "home"
		"harbour": return "last" if behind > 0.3 and said.has("last") else "lead"
		"sea": return "far"
	return ""

func view(tall: float) -> Array:
	if final:
		pitch = 0.13
		pitch_want = 0.13
		return [Vector3(0.3 - 8.0 * dawn * (1.0 - tall), lerpf(3.3, 5.2, tall) + 0.5 * dawn, -2.0), lerpf(22.0, 33.0, tall) + 2.0 * dawn]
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
				answers[i].position.x = 18.0 + (i - 5.0) * lerpf(6.4, 3.7, tall) + lerpf(1.3, 0.5, tall) * sin(i * 2.4)
			reach = lerpf(11.0, 15.0, look_far)
			var k := smoothstep(0.0, 1.0, look_far)
			return [(near[0] as Vector3).lerp(Vector3(18.0, 5.4, -14.0), k), lerpf(near[1], lerpf(24.0, 34.0, tall), k)]
	return _wide(tall)

func _wide(tall: float) -> Array:              # follows the ring over land and water
	var x := beam.x
	var c := beam.centre()
	return [Vector3(clampf(x, -30.0, 24.0), lerpf(2.0, 3.0, smoothstep(12.0, 22.0, x)), lerpf(-1.5, c.y, 0.75)), lerpf(17.0, 24.0, tall)]

func test_points() -> Dictionary:
	return {room = Vector3(6.2, 1.5, -2.2), yard = Vector3(4.0, 1.5, 0.3), path = Vector3(-2.2, 0.0, 0.4)}
