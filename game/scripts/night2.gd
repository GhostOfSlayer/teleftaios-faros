extends Night
## The second night: the village. Oil for two of the three places.

const TIPPED := 0.42           # how far the scales tip, and where they hang
const PIVOT := Vector3(-3.55, Land2.TH + 2.2, -2.13)
const ARM := 1.2
const POT_DARK := 0.35         # seconds a cutting survives outside the light

var land: Land2
var carrying := ""             # "", "cut" or "key"
var out_of_light := 0.0
var slate := 0                 # how far the talk in chalk has come; see slate0..slate4 in Texts
var slate_left := false        # the light has been away since the last words
var done := {orchard = false, cafe = false, school = false}
var said := {}
var sat := false
var growth := {a = 0.0, b = 0.0}
var lean := 0.0                # the scales now, and how fast they move
var lean_speed := 0.0
var was_tilt := 0
var small_lean := 0.0
var small_was := 0
const SMALL_SIZE := Land2.SMALL_ARM / ARM


func setup() -> void:
	number = 2
	land = Land2.new(beam)
	nav = land
	keeper.nav = nav
	places = {
		orchard = {lo = -14.0, hi = 0.5, start = -9.4},
		cafe = {lo = -4.5, hi = 9.5, start = 3.1},
		school = {lo = 8.5, hi = 20.0, start = 15.6},
	}
	ropes = {rope_orchard = "orchard", rope_terrace = "orchard", rope_cafe = "cafe", rope_school = "school", rope_class = "school"}
	spots = {
		rope_orchard = {stand = Vector2(-13.6, 1.6), mark = Vector3(-13.6, 1.15, 1.05), face = PI, edge = true},
		rope_terrace = {stand = Vector2(-5.35, -3.9), mark = Vector3(-5.35, 3.15, -4.45), face = PI, edge = true},
		rope_cafe = {stand = Vector2(-0.95, 3.2), mark = Vector3(-0.95, 1.15, 2.65), face = PI, edge = true},
		rope_school = {stand = Vector2(10.6, 3.2), mark = Vector3(10.6, 1.15, 2.65), face = PI, edge = true},
		rope_class = {stand = Vector2(14.6, -3.75), mark = Vector3(14.6, 1.3, -4.3), face = PI, edge = true},
		cutting = {stand = Vector2(-11.8, -0.2), mark = Vector3(-11.8, 1.25, -0.9), face = PI},
		bed_a = {stand = Vector2(-9.6, -0.6), mark = Vector3(-9.6, 0.7, -1.5), face = PI},
		bed_b = {stand = Vector2(-7.4, -0.7), mark = Vector3(-7.05, 0.7, -1.5), face = PI, edge = true},
		pin = {stand = Vector2(-3.45, -1.5), mark = Vector3(-3.5, 3.3, -1.9), face = PI},
		tin = {stand = Vector2(-2.35, -1.6), mark = Vector3(-2.35, 2.45, -1.85), face = PI},
		slate = {stand = Vector2(4.25, -0.85), mark = Vector3(4.25, 1.95, -1.35), face = PI},
		pot = {stand = Vector2(2.2, -0.6), mark = Vector3(2.15, 0.95, -1.1), face = PI},
		cafe_door = {stand = Vector2(3.05, -0.8), mark = Vector3(3.3, 1.2, -1.35), face = PI},
		list = {stand = Vector2(2.75, -4.2), mark = Vector3(2.75, 1.65, -4.7), face = PI},
		coffee = {stand = Vector2(2.6, -2.2), mark = Vector3(1.7, 1.2, -2.3), face = -PI / 2},
		cart = {stand = Vector2(10.0, -0.7), mark = Vector3(11.0, 1.15, -0.7), face = PI / 2, edge = true},
		board = {stand = Vector2(17.1, -3.95), mark = Vector3(17.2, 1.8, -4.7), face = PI},
		bench = {stand = Vector2(8.3, -0.7), mark = Vector3(8.3, 0.95, -1.35), face = 0.0, edge = true},
		cat = {stand = Vector2(9.4, -0.75), mark = Vector3(9.5, 1.05, -1.35), face = PI, faint = 0.5},
	}
	loops.append_array(["orchard", "cafe", "school"])
	build_world("n2")
	set_cut(0.42)
	parts.sea.position.x = 2.5
	parts.sea.material_override.set_shader_parameter("shore", Vector4(2.5, -2.4, 24.5, 8.6))
	set_raised(Vector4(-6.4, -1.2, 0.5, Land2.TH))
	add_fireflies(26)
	add_smoke([Vector3(0.95, 3.5, -4.4)] as Array[Vector3])
	add_traces({at = Vector2(3.0, -3.4), wall = -4.74, y = Land2.F, room = func() -> bool: return land.in_cafe(keeper.at), loop = "talk", gain = 0.42,
		shadows = [[2.05, 3, 1.0], [3.62, 3, -1.0]], steam = [Vector3(1.9, 1.02, -2.25)],
		walks = [[Vector2(4.6, -2.0), Vector2(3.9, -2.4), Vector2(2.9, -2.9)], [Vector2(2.8, -1.9), Vector2(3.6, -2.7), Vector2(4.9, -2.9)]]})
	add_traces({at = Vector2(16.0, -3.2), wall = -4.77, y = Land2.F, room = func() -> bool: return land.in_school(keeper.at), loop = "kids", gain = 0.36, foot = 0.72,
		shadows = [[18.65, 5, -1.0, 0.74], [15.55, 5, 1.0, 0.70], [14.25, 5, 1.0, 0.78]],
		walks = [[Vector2(13.9, -2.4), Vector2(15.0, -2.1), Vector2(16.6, -2.2)], [Vector2(18.4, -2.0), Vector2(17.0, -2.2), Vector2(15.4, -2.1)]]})
	add_traces({at = Vector2(-7.0, -0.8), wall = 0.33, y = 0.05, near = 6.0, hush = 3.0, loop = "whistle", gain = 0.40,
		shadows = [[-5.35, 4, -1.0, 1.0, func() -> bool: return land.planted.b and not land.on_terrace(keeper.at)]],
		walks = [[Vector2(-10.8, 0.6), Vector2(-9.2, 0.3), Vector2(-7.6, 0.4)], [Vector2(-7.4, 0.3), Vector2(-9.0, 0.7), Vector2(-10.9, 0.4)]]})
	add_cat(Vector3(9.5, 0.44, -1.35), 0.4)
	for n: String in ["a", "b"]:                   # one fig tree and one sapling for each bed
		for kind: String in ["now_fig", "past_sapling"]:
			var m: MeshInstance3D = parts[kind].duplicate()
			var at := Land2.BED_A if n == "a" else Land2.BED_B
			m.position = Vector3(at.x, 0.05, at.y)
			m.visible = false
			add_child(m)
			parts[kind + "_" + n] = m
	parts.now_fig.visible = false
	for kind: String in ["scale_pan", "past_lemons", "now_lemons"]:      # the second basket
		parts[kind + "_r"] = parts[kind].duplicate()
		add_child(parts[kind + "_r"])
	# the same thing, small, where nothing depends on it
	for kind: String in ["scale_arm", "scale_pan", "past_lemons", "now_lemons"]:
		for side: String in ["_sl", "_sr"]:
			var m: MeshInstance3D = parts[kind].duplicate()
			m.scale = Vector3.ONE * SMALL_SIZE
			m.position = Vector3(Land2.SMALL.x, 0.5, Land2.SMALL.y)
			add_child(m)
			parts[kind + side] = m
	parts.scale_arm_sl.rotation.z = PI / 2          # one of the arms is the post
	held = parts.past_sapling
	parts.past_key.visible = false
	ui.drops = 4
	keeper.place(Vector2(6.9, 1.6), 0.2)

func kept() -> Array[String]:
	return ["carrying", "slate", "slate_left", "done", "said", "land.planted", "land.unlocked", "land.pinned", "land.cart"]

func kept_loosely() -> Array[String]:
	return ["lean", "growth"]

func restored() -> void:
	land.cart = clampi(land.cart, 0, 3)
	slate = clampi(slate, 0, 4)
	was_tilt = land.tilt()

func begin() -> void:
	state = PLAY
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	say_then("v_start", 5.0, "v_start2", 7.0)
	revealed = true

func paid(p: String) -> bool:
	return places[p].get("paid", false)

func both_done() -> bool:
	var n := 0
	for p: String in done:
		n += int(done[p])
	return n >= 2

func manner() -> String:                    # hands behind his back in the school, a greeting in the coffee house
	return "pupil" if land.in_school(keeper.at) else "guest" if land.in_cafe(keeper.at) and beam.lit(keeper.at) else ""

func mix_levels() -> Dictionary:
	var out := {sea = 0.5 - 0.15 * cut, drone = 0.5 * (1.0 - 0.7 * beam.on) * (1.0 - 0.6 * dawn), lullaby = 0.34 * beam.on}
	for p: String in places:
		var mine := beam.on if active == p else 0.0
		if state in [ENDING, OVER]:
			mine = 0.55 * (1.0 - 0.7 * dawn) if done[p] else 0.0     # both places play together at the end
		out[p] = mine * 0.62
	return out

func inside() -> bool:
	return land.in_cafe(keeper.at) or land.in_school(keeper.at)

func see_inside() -> bool:                   # from the rope one looks into the coffee house, once it is open
	return inside() or at_rope == "rope_cafe" and land.unlocked and not done.cafe

# ------------------------------------------------------------------ what can be used

func spot_on(s: String) -> bool:
	if state != PLAY or at_rope == s:
		return false
	var at := keeper.at
	var up := land.on_terrace(at)
	var in_room := inside()
	if s == "rope_terrace": return up
	if s == "rope_class": return land.in_school(at)
	if s == "tin": return up and not done.orchard
	if s == "pin": return up and not land.pinned
	if s == "board": return land.in_school(at) and not done.school
	if s in ["list", "coffee"]: return land.in_cafe(at) and (s == "list" or done.cafe)
	if up or in_room:
		return false
	match s:
		"rope_orchard", "rope_cafe", "rope_school": return true
		"cutting": return active == "orchard" and beam.lit(Land2.POT) and carrying == "" and not land.planted.b
		"bed_a": return carrying == "cut" and beam.lit(Land2.BED_A) and not land.planted.a
		"bed_b": return carrying == "cut" and beam.lit(Land2.BED_B)
		"slate": return beam.lit(Land2.SLATE) and active == "cafe" and slate < 4 and not said.has("wait%d" % slate)
		"pot": return beam.lit(Land2.KEY_POT) and slate == 4 and carrying == "" and not land.unlocked
		"cafe_door": return active == "cafe" and beam.all_lit(Land2.CAFE_DOOR) and not land.unlocked and (carrying == "key" or not said.has("cafe_locked"))
		"cart": return active == "school" and beam.on > 0.9 and land.cart < 3 and (beam.lit(land.cart_at()) or not said.has("cart_rust"))
		"bench": return both_done()
		"cat": return true
	return false

func once(key: String, secs := 6.0) -> void:
	if not said.has(key):
		said[key] = true
		ui.say(key, secs)

func use(s: String) -> void:
	match s:
		"rope_orchard", "rope_terrace", "rope_cafe", "rope_school", "rope_class":
			use_rope(s, 2, "no_more")
		"cutting":
			carrying = "cut"
			play("click", -6, 0.8)
			ui.say("cut", 4.5)
		"bed_a", "bed_b":
			carrying = ""
			land.planted[s[4]] = true
			nav.refresh()
			play("step_grass1", -2, 0.7)
			ui.say("planted", 5.0)
			stuck = 0.0
		"tin":
			if not land.tin_free():
				play("locked", -12, 0.8)
				ui.say("tin_under", 6.0)
			elif beam.lit(Land2.TIN):
				read("letter_markos", false, _found.bind("orchard", "markos_after"))
			else:
				play("locked", -10, 1.4)
				ui.say("tin_rust" if land.pinned else "tin_dark", 5.5)
		"pin":
			_pin()
		"slate":
			_talk()
		"pot":
			carrying = "key"
			play("click", -4, 1.5)
			ui.say("key", 5.0)
		"cafe_door":
			if carrying == "key":
				carrying = ""
				land.unlocked = true
				nav.refresh()
				play("door", -3)
				ui.say("unlocked", 3.0)
			else:
				play("locked")
				said.cafe_locked = true
				ui.say("cafe_locked", 6.0)
		"list":
			if beam.lit(Land2.LIST):
				read("letter_stratis", false, _found.bind("cafe", "stratis_after"))
			else:
				ui.say("list_dark", 6.0)
		"coffee":
			play("click", -8, 1.8)
			ui.say("coffee", 5.0)
		"cart":
			_push()
		"board":
			if beam.all_lit(Land2.BOARD):
				read("letter_anthi", true, _found.bind("school", "anthi_after"))
			else:
				ui.say("board_dark", 5.0)
		"cat":
			pet()
			ui.say("v_cat", 5.0)
		"bench":
			sat = true
			sit(Vector3(8.3, 0.3, -1.3), 0.0)
			ui.end_keys.assign(["end2_1", "dark_" + Save.dark_place()])
			ui.next_key = "next3"
			daybreak(4.5, ["dawn"], beam.x)

## The iron pin holds the scales, but only where they have tipped to: level is of no use.
func _pin() -> void:
	stuck = 0.0
	match land.tilt():
		1:
			land.pinned = true
			play("pin", -3)
			Shell.buzz(30)
			ui.say("pinned", 6.0)
		0: ui.say("pin_level", 6.5)
		_: ui.say("pin_wrong", 6.0)

func _weigh(dt: float) -> void:
	var t := land.tilt()
	if land.on_terrace(keeper.at) and not land.pinned and not done.orchard and state == PLAY:
		if t != was_tilt: play("scales", -6, randf_range(0.94, 1.04))
		if at_rope != "" and absf(rope_target - beam.x) < 0.05:      # words wait until the light has come to rest
			if t == 1: once("scale_up", 6.0)
			elif t == -1: once("scale_down", 6.0)
			elif said.has("scale_up") and beam.lit(Land2.PAN_R): once("scale_back", 6.5)
	was_tilt = t
	# pushed down, the right basket is stopped by the tin
	var want := TIPPED if land.tin_free() else -0.02 if t == -1 else 0.0
	var steps := maxi(1, ceili(dt * 60.0))
	for i in steps:
		lean_speed += ((want - lean) * 22.0 - lean_speed * 4.5) * dt / steps
		lean += lean_speed * dt / steps
		if lean < -0.02:
			lean = -0.02
			lean_speed = 0.0
	parts.scale_arm.rotation.z = lean
	for side: float in [-1.0, 1.0]:
		var end := PIVOT + Vector3(ARM * side * cos(lean), ARM * side * sin(lean), 0)
		for kind: String in ["scale_pan", "past_lemons", "now_lemons"]:
			var pan: MeshInstance3D = parts[kind + ("_r" if side > 0.0 else "")]
			pan.position = end
			pan.rotation.z = lean_speed * 0.12
	parts.scale_pin.position.z = move_toward(parts.scale_pin.position.z, PIVOT.z + (0.03 if land.pinned else 0.17), dt * 0.6)

func _weigh_small(dt: float) -> void:
	var t := land.small_tilt() if beam.on > 0.9 and active == "orchard" else 0
	if t != small_was and at_rope == "rope_orchard" and state == PLAY:
		play("scales", -15, 1.5)
		if t != 0 and not done.orchard: once("scale_small", 7.0)
	small_was = t
	small_lean = lerpf(small_lean, TIPPED * t, 1.0 - exp(-4.0 * dt))
	parts.scale_arm_sr.position.y = 0.95
	parts.scale_arm_sr.rotation.z = small_lean
	for side: float in [-1.0, 1.0]:
		for kind: String in ["scale_pan", "past_lemons", "now_lemons"]:
			parts[kind + ("_sr" if side > 0.0 else "_sl")].position = Vector3(Land2.SMALL.x + Land2.SMALL_ARM * side * cos(small_lean), 0.95 + Land2.SMALL_ARM * side * sin(small_lean), Land2.SMALL.y)

func _found(place: String, words: String) -> void:
	done[place] = true
	stuck = 0.0
	say_then(words, 4.5, "both_done" if both_done() else "one_done", 6.0)

## Every line needs a day to be answered: the light has to go and come back.
func _talk() -> void:
	match slate:
		0:
			read("slate0", true, func() -> void:
				slate = 1
				read("slate1", true, _wrote.bind("wrote")))
		2:
			read("slate2", true, func() -> void:
				slate = 3
				read("slate3", true, _wrote.bind("wrote2")))

func _wrote(words: String) -> void:
	said["wait%d" % slate] = true
	slate_left = false
	stuck = 0.0
	ui.say(words, 6.5)

func _push() -> void:
	if not beam.lit(land.cart_at(), 0.9):
		said.cart_rust = true
		play("locked", -8, 0.7)
		ui.say("cart_rust", 5.0)
	elif not land.cart_rolls():
		play("locked", -8, 0.7)
		ui.say("cart_half", 6.0)
	else:
		state = KINDLING                         # hands on the cart
		land.cart += 1
		nav.refresh()
		play("roll", -3)
		var x := Land2.CART_X[land.cart]
		var tw := create_tween()
		tw.tween_method(_move_cart, x - 1.9, x, 1.7).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			state = PLAY
			stuck = 0.0
			if land.cart == 3: ui.say("cart_there", 6.5)
			else: once("cart_go", 3.0))

func _move_cart(x: float) -> void:
	for n: String in ["past_cart", "now_cart"]:
		parts[n].position = Vector3(x, 0, Land2.CART_Z)
	keeper.at = Vector2(x - 1.0, Land2.CART_Z)
	keeper.gait += 0.12
	shove = 0.2

func blocked(to: Vector2) -> String:
	if land.on_terrace(to) or land.on_terrace(keeper.at):
		return "wall_lit" if land.planted.b else "wall"
	if land.in_cafe(to):
		if land.cafe_open(): return "counter"
		return "cafe_locked" if beam.all_lit(Land2.CAFE_DOOR) else "cafe_rubble"
	if land.in_school(to) or land.in_school(keeper.at):
		if not land.window_gone(): return "window_whole" if land.cart == 3 or land.in_school(keeper.at) else "school_locked"
		return "school_high" if active == "school" else "school_rubble"
	return "no_way"

# ------------------------------------------------------------------ every frame

func tick(dt: float) -> void:
	var fresh := 1.0 - exp(-3.0 * dt)
	for n: String in ["a", "b"]:
		var up: bool = land.planted[n]
		parts["past_sapling_" + n].visible = up
		parts["now_fig_" + n].visible = up
		growth[n] = lerpf(growth[n], 1.0 if up else 0.0, fresh)
		parts["now_fig_" + n].scale = Vector3.ONE * maxf(growth[n], 0.02)
	var x := land.cart_at().x
	if state != KINDLING:
		for n: String in ["past_cart", "now_cart"]:
			parts[n].position = Vector3(x, 0, Land2.CART_Z)
	spots.cart.stand = Vector2(x - 1.0, Land2.CART_Z)
	spots.cart.mark = Vector3(x, 1.15, Land2.CART_Z)
	parts.past_cafe_door.rotation.y = lerp_angle(parts.past_cafe_door.rotation.y, 1.9 if land.unlocked else 0.0, fresh)
	_weigh(dt)
	_weigh_small(dt)
	parts.past_bell.rotation.z = 0.12 * sin(time * 1.3)
	parts.past_pot.position.x = lerpf(parts.past_pot.position.x, 2.15 - (0.42 if slate == 4 and (carrying == "key" or land.unlocked) else 0.0), fresh)
	# in the hand
	var hand := keeper.hand()
	held.visible = carrying == "cut"
	held.position = hand
	parts.past_key.visible = carrying == "key"
	parts.past_key.position = hand + Vector3(0, 0.12, 0)
	var pulse := 0.35 + 0.35 * sin(time * 2.6)
	mats.item.set_shader_parameter("highlight", pulse * 0.6)
	mats.blank.set_shader_parameter("highlight", pulse if not done.orchard else 0.0)

	# what belongs to the light does not last outside it
	if carrying != "" and state == PLAY:
		out_of_light = out_of_light + dt if not beam.lit(keeper.at, 1.02) else 0.0
		if out_of_light > POT_DARK:
			play("step_grass2", -4, 0.6)
			ui.say("withered" if carrying == "cut" else "key_lost", 6.5)
			carrying = ""
			out_of_light = 0.0
	if active == "cafe" and slate in [1, 3]:
		if beam.on > 0.9 and beam.dist(Land2.SLATE) > 1.05:
			slate_left = true
		elif slate_left and beam.lit(Land2.SLATE):
			slate += 1
			slate_left = false
			play("chalk", -2)
			ui.say("answered", 6.0)
	elif slate in [1, 3] and active != "cafe":
		slate_left = true
	if state == PLAY:
		_hints()

func _hints() -> void:
	if land.fig_open(): once("grown_b", 6.5)
	elif land.planted.a and not land.planted.b and beam.dist(Land2.BED_A) > 1.1: once("grown_a", 6.0)
	if land.on_terrace(keeper.at) and not done.orchard: once("scale", 6.5)
	if land.in_cafe(keeper.at) and keeper.at.x > 4.7 and not done.cafe and land.flap_gone(): once("counter_gone", 5.0)

func hint() -> String:
	var at := keeper.at
	if land.in_school(at) and not done.school: return "board"
	if land.on_terrace(at) and not done.orchard: return "tin" if land.pinned else "scales"
	if both_done(): return "bench"
	if active == "" or done[active]: return "pick2"
	match active:
		"orchard": return "climb" if land.planted.b else "fig"
		"cafe":
			if land.unlocked: return "counter"
			return "key" if slate == 4 else "day" if slate in [1, 3] else "slate"
	return "window" if land.cart == 3 else "cart"

func view(tall: float) -> Array:
	var at := keeper.at
	if film: pitch_want = lerpf(0.337 if at_rope != "" or land.in_cafe(at) or land.in_school(at) else 0.29, 0.22, dawn)      # more sky
	match state:
		TITLE:
			return [Vector3(lerpf(-2.2, 3.2, tall), 3.2, -2), lerpf(25.0, 25.0, tall)]
		ENDING, OVER:
			return [Vector3(lerpf(8.4, lerpf(5.0, 8.4, tall), dawn), lerpf(1.5, lerpf(3.0, 4.6, tall), dawn), -1.4), lerpf(8.0, lerpf(22.0, 25.0, tall), smoothstep(0.1, 1.0, dawn))]
	if revealed:
		return [Vector3(lerpf(4.0, 5.6, tall), 2.4, -1.5), lerpf(20.0, 24.0, tall)]
	if at_rope != "" or state == KINDLING and beam.on > 0.02 and land.cart_at().distance_to(at) > 1.6:
		var mid := clampf(beam.x, at.x - lerpf(6.0, 2.6, tall), at.x + lerpf(6.0, 2.6, tall))
		if land.in_school(at): return [Vector3(lerpf(15.8, mid, 0.5), 1.5, -2.6), lerpf(10.0, 15.0, tall)]
		if see_inside() and not land.in_school(at):       # the room, and the end of the counter
			return [Vector3(clampf(lerpf(3.1, beam.x, 0.25), 2.2, 4.0), lerpf(1.0, 1.5, tall), lerpf(-1.8, -2.4, tall)), lerpf(12.5, 15.0, tall)]
		if land.on_terrace(at) and not done.orchard:      # both baskets, and where the light ends
			return [Vector3(clampf(lerpf(PIVOT.x, beam.x, 0.3), PIVOT.x - lerpf(1.3, 0.5, tall), PIVOT.x + lerpf(1.0, 0.4, tall)), 3.1, -1.6), lerpf(9.6, 12.8, tall)]
		return [Vector3(lerpf(at.x, mid, 0.75), 2.0 + 0.6 * float(land.on_terrace(at)), -1), lerpf(14.5, 21.0, tall)]
	if land.in_cafe(at): return [Vector3(3.1 + clampf(at.x - 3.6, 0.0, 2.0) * 0.5 * tall, 1.25, -3.0), lerpf(6.8, 11.0, tall)]
	if land.in_school(at): return [Vector3(clampf(at.x, 15.0, 17.4), 1.3, -3.0), lerpf(7.4, 11.0, tall)]
	if land.on_terrace(at): return [Vector3(-3.8, 3.1, -1.8), lerpf(8.6, 12.4, tall)]
	return [Vector3(clampf(at.x, -11.5, 17.5), 1.7, -1.0), lerpf(12.5, 16.5, tall)]

func test_points() -> Dictionary:
	return {square = Vector3(8.4, 0, 1.2), terrace = Vector3(-4.6, 2.0, -0.4), below = Vector3(-7.6, 0, 0.6), cafe = Vector3(3.6, 0.15, -2.3), flap = Vector3(5.5, 0.15, -2.6), class_in = Vector3(16.7, 0.15, -2.15),
		out = Vector3(3.05, 0, 0.9), street = Vector3(14.0, 0, 1.6), orchard = Vector3(-10.6, 0, 0.8)}
