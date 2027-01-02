extends Night
## The last night, before its light: the lighthouse can only turn everywhere with its crank,
## and the keeper hid the crank on the high rock. Everything learned so far is needed to get there.

const CUT_DARK := 0.35         # seconds a cutting survives outside the light

const OLD_TWIG := Vector3(4.5, Land4.TOP, -0.6)

var land: Land4
var carrying := false
var out_of_light := 0.0
var slate := 0                 # 0 her words, 1 answered, 2 a day has gone by, 3 her answer has been read
var slate_left := false
var said := {}
var growth := 0.0
var found := false


func setup() -> void:
	number = 4
	land = Land4.new(beam)
	nav = land
	keeper.nav = nav
	beam.r = Vector2(4.7, 4.8)
	beam.min_x = 1.0
	beam.max_x = 17.5
	beam.move_to(5.2)
	spots = {
		shore = {stand = Vector2(3.6, 1.4), mark = Vector3(3.6, 1.5, 0.85), face = PI, edge = true},
		ledge = {stand = Vector2(13.5, -2.1), mark = Vector3(13.5, 1.5, -2.5), face = PI, edge = true},
		slate = {stand = Vector2(1.5, -1.8), mark = Vector3(1.5, 1.75, -2.4), face = PI},
		jug = {stand = Vector2(5.3, -1.8), mark = Vector3(5.3, 1.45, -2.5), face = PI},
		boat = {stand = Vector2(6.75, 0.75), mark = Vector3(8.2, -0.3, 0.75), face = PI / 2, edge = true},
		crank = {stand = Vector2(17.4, -0.4), mark = Vector3(17.4, 3.5, -1.2), face = PI},
		cat = {stand = Vector2(0.2, -0.9), mark = Vector3(0.35, 1.25, -1.75), face = PI, faint = 0.5},
	}
	for p: String in ["orchard", "cafe", "school", "chapel", "boat"]:
		if Save.lit.has(p): loops.append(p)
	pitch = 0.34
	hour = 5
	build_world("n5")
	split_sea(Land4.ISLES, Land4.HIGH, Land4.LOW, Land4.BED)
	set_raised(Vector4(-5.4, 5.4, 1.7, Land4.TOP), Land4.TOP)
	motes.material_override.set_shader_parameter("ground", Land4.BED)
	add_fireflies(12)
	add_traces({at = Vector2(1.0, -2.4), wall = -4.55, y = Land4.TOP, near = 5.0, hush = 3.2, loop = "hum", gain = 0.45, steam = [Vector3(1.35, Land4.TOP + 0.55, -0.2)],
		shadows = [[-0.85, 2, 1.0]], walks = [[Vector2(-0.9, -3.4), Vector2(0.4, -2.9), Vector2(2.6, -1.6)], [Vector2(2.6, 0.6), Vector2(4.0, 0.2), Vector2(5.4, 0.6)]]})
	add_cat(Vector3(0.4, Land4.TOP + 0.42, -1.75), 0.4)
	held = parts.past_twig
	parts.now_tree.scale = Vector3.ONE * 0.02
	for kind: String in ["past_twig", "now_tree"]:      # a cutting someone else has planted, to show what becomes of them
		var m: MeshInstance3D = parts[kind].duplicate()
		m.position = OLD_TWIG
		m.scale = Vector3.ONE * (1.2 if kind == "past_twig" else 0.42)
		m.visible = true
		add_child(m)
		parts[kind + "_old"] = m
	ui.drops = 1
	keeper.place(Vector2(0.4, 0.2), 0.2)

func kept() -> Array[String]:
	return ["carrying", "slate", "slate_left", "said", "land.sealed", "land.planted", "land.stop"]

func kept_loosely() -> Array[String]:
	return ["growth", "land.boat_y"]

func restored() -> void:
	land.stop = clampi(land.stop, 0, 3)

func begin() -> void:
	state = KINDLING
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	say_then("r_start", 6.5, "r_light", 7.0)
	revealed = true
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_callback(play.bind("ignite", -4))
	tw.tween_method(set_lamp, 0.0, 0.85, 0.9)
	awaken(tw)
	tw.tween_callback(func() -> void:
		state = PLAY
		stuck = 0.0)

func mix_levels() -> Dictionary:
	var out := {sea = 0.7 - 0.25 * beam.on, drone = 0.5 * (1.0 - 0.7 * beam.on), lullaby = 0.30 * beam.on}
	for p: String in Save.lit:                 # each step brings back one of the people who taught it
		if p in levels: out[p] = 0.4 * beam.on * (float(land.sealed) + float(land.planted) + float(found) + 0.4) / 3.4
	return out

func where(at: Vector2) -> String:
	if land.on_cliff(at): return "cliff"
	if land.on_ledge(at): return "ledge"
	if land.in_boat(at) and land.climbable(): return "tree"
	return "shore" if at.x < 6.2 else "bed"

func spot_on(s: String) -> bool:
	if state != PLAY or at_rope == s:
		return false
	var here := where(keeper.at)
	if s == "crank": return here == "cliff" and not found
	if s == "ledge": return here == "ledge"
	var steps_bare := beam.lit(Vector2(11.4, -2.0), 0.94)
	if here not in ["shore", "bed"] and not (here == "ledge" and steps_bare): return false
	match s:
		"shore": return true
		"slate": return (slate == 0 or slate == 2) and beam.lit(Land4.SLATE)
		"jug": return not carrying and not land.planted and beam.lit(Land4.JUG)
		"boat": return beam.lit(land.boat_at()) and (carrying or land.stop < 3)
		"cat": return here == "shore"
	return false

func once(key: String, secs := 6.0) -> void:
	if not said.has(key):
		said[key] = true
		ui.say(key, secs)

func use(s: String) -> void:
	match s:
		"shore", "ledge":
			hold_rope(s)
		"slate":
			_talk()
		"jug":
			carrying = true
			play("click", -6, 0.8)
			ui.say("r_cut", 5.0)
		"boat":
			if carrying: _plant()
			else: _push()
		"cat":
			pet()
			ui.say("v_cat", 5.0)
		"crank":
			_take()

func _talk() -> void:
	if slate == 0:
		read("r_slate0", true, func() -> void:
			slate = 1
			read("r_slate1", true, func() -> void:
				slate_left = false
				stuck = 0.0
				if Save.lit.has("cafe"): ui.say("wrote", 6.5)
				else: say_then("wrote", 5.5, "nudge_cafe", 7.0)))
	else:
		read("r_slate2", true, func() -> void:
			slate = 3
			stuck = 0.0)

func _plant() -> void:
	carrying = false
	land.planted = true
	nav.refresh()
	play("step_grass1", -2, 0.7)
	ui.say("r_planted", 5.5)
	stuck = 0.0

func _push() -> void:
	if not land.rolls():
		play("locked", -8, 0.7)
		ui.say("r_rust", 6.0)
		return
	state = KINDLING                             # hands on the boat
	land.stop += 1
	nav.refresh()
	play("roll", -3)
	var x := Land4.BOAT_X[land.stop]
	var tw := create_tween()
	tw.tween_method(_move_boat, x - 1.5, x, 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		state = PLAY
		stuck = 0.0
		if land.stop == 3: ui.say("r_there", 6.0)
		elif not Save.lit.has("school") and not said.has("r_teach_iron"): once("r_teach_iron", 6.5)
		elif not land.sealed: once("r_hole", 5.0))

func _move_boat(x: float) -> void:
	_place_boat(x)
	keeper.at = Vector2(x - 1.45, Land4.BOAT_Z)
	keeper.gait += 0.12
	shove = 0.2

func _place_boat(x: float) -> void:
	for n: String in ["past_boat", "past_tar", "past_hole"]:
		parts[n].position = Vector3(x, Land4.DOWN, Land4.BOAT_Z)
	for n: String in ["now_boat", "now_tree"]:
		parts[n].position = Vector3(x, land.boat_y, Land4.BOAT_Z)
	for n: String in ["now_wreck", "now_stump"]:
		parts[n].position = Vector3(x, -1.5, Land4.BOAT_Z)

## With the crank in hand, back to the tower. What is left of last night's oil burns out on the way.
func _take() -> void:
	found = true
	state = ENDING
	_leave_rope()
	play("click", -2, 0.6)
	ui.say("r_crank", 5.5)
	Save.crank = true
	Save.fresh_crank = true
	Save.store_mid({})
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(beam, "on", 0.0, 3.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_method(set_lamp, 0.85, 0.0, 3.0)
	tw.tween_callback(func() -> void: ui.fade(ui.veil, 1.0, 1.6))
	tw.tween_interval(1.9)
	tw.tween_callback(func() -> void:
		state = OVER
		play_night(4))

func blocked(to: Vector2) -> String:
	var there := where(to)
	if there == "cliff" or keeper.at.x > 14.6: return "r_high"
	if where(keeper.at) == "ledge" and land.in_boat(to): return "r_high"
	return "sea_shut"

func tick(dt: float) -> void:
	var dark := land.boat_dark()
	var k := 1.0 - exp(-1.5 * dt)
	land.boat_y = lerpf(land.boat_y, Land4.UP + 0.05 * sin(time * 1.1) if land.sealed and dark else Land4.DOWN, k)
	growth = lerpf(growth, 1.0 if land.planted and dark else 0.12, 1.0 - exp(-1.2 * dt))
	if state != KINDLING or beam.on < 0.99:
		_place_boat(land.boat_at().x)
	spots.boat.stand = land.boat_at() - Vector2(1.45, 0)
	spots.boat.mark = Vector3(land.boat_at().x - (0.0 if carrying else 0.7), -0.25, Land4.BOAT_Z)
	parts.past_tar.visible = land.sealed
	parts.past_hole.visible = not land.sealed
	parts.now_boat.visible = land.sealed
	parts.now_tree.visible = land.sealed and land.planted
	parts.now_tree.scale = Vector3.ONE * growth
	parts.now_tree.rotation.z = 0.012 * sin(time * 0.9)
	parts.now_wreck.visible = not land.sealed
	parts.now_stump.visible = not land.sealed and land.planted
	parts.crank.visible = not found
	keeper.riding = land.in_boat(keeper.at) and land.climbable()
	# in the hand; the same small tree stands in the boat once it is planted
	held.visible = carrying or land.planted
	held.scale = Vector3.ONE * (1.0 if carrying else 1.3)
	held.position = keeper.hand() if carrying else parts.past_boat.position + Vector3(0, 0.34, 0)
	if carrying and state == PLAY:
		out_of_light = out_of_light + dt if not beam.lit(keeper.at, 1.02) else 0.0
		if out_of_light > CUT_DARK:
			play("step_grass2", -4, 0.6)
			ui.say("withered", 6.5)
			carrying = false
			out_of_light = 0.0
	if slate == 1:
		if beam.dist(Land4.SLATE) > 1.05:
			slate_left = true
		elif slate_left and beam.lit(Land4.SLATE):
			slate = 2
			land.sealed = true
			play("chalk", -2)
			ui.say("answered", 6.0)
	# on the rock there is only the moon, so let it show more
	env.ambient_light_energy = lerpf(env.ambient_light_energy, 2.6 if where(keeper.at) in ["ledge", "tree", "cliff"] else 2.0, 1.0 - exp(-1.2 * dt))
	if state == PLAY:
		_hints(dark)

func _hints(dark: bool) -> void:
	if not Save.lit.has("orchard") and beam.on > 0.9 and not land.planted and at_rope == "shore" and beam.dist(Land4.JUG) > 1.1 and beam.dist(Vector2(4.5, -0.6)) > 1.05 and ui.thought_left < 0.5 and absf(beam.x - rope_target) < 0.3:
		once("r_teach_plant", 7.0)
	if dark and beam.on > 0.9 and ui.thought_left < 0.5 and absf(beam.x - rope_target) < 0.3:
		if not land.sealed: once("r_sunk", 6.0)
		elif land.boat_y > Land4.UP - 0.2:
			if land.climbable(): once("r_tree", 6.5)
			elif land.planted: once("r_far", 6.5)
			else: once("r_empty", 6.5)

func hint() -> String:
	if found: return ""
	if where(keeper.at) == "cliff": return "crank"
	if slate == 1: return "day"
	if not land.sealed: return "tar"
	if not land.planted: return "twig"
	return "rails" if land.stop < 3 else "tree"

func view(tall: float) -> Array:
	var at := keeper.at
	pitch_want = 0.34 if state == TITLE else 0.56
	if film: pitch_want = 0.25 if state == TITLE else lerpf(0.50, 0.22, smoothstep(0.0, 0.8, dawn))
	if state == TITLE:
		return [Vector3(lerpf(5.0, 2.2, tall), lerpf(3.4, 4.4, tall), -2.5), lerpf(21.0, 25.0, tall)]
	var here := where(at)
	if state == ENDING:
		pitch_want = 0.30
		return [Vector3(16.6, 3.4, -1.0), lerpf(8.5, 12.0, tall)]
	if revealed:                               # the shore and the rock in one look, before the first step
		return [Vector3(lerpf(8.0, 9.0, tall), 0.7, -1.5), lerpf(19.0, 44.0, tall)]
	if at_rope != "":
		var mid := clampf(beam.x, at.x - lerpf(7.0, 3.6, tall), at.x + lerpf(7.0, 3.6, tall))
		if here == "ledge": return [Vector3(lerpf(13.6, mid, 0.3), 1.2, -0.8), lerpf(13.0, 16.5, tall)]
		return [Vector3(lerpf(at.x, mid, 0.75), 0.2, -1.0), lerpf(15.5, 21.0, tall)]
	if here in ["ledge", "tree", "cliff"]:
		return [Vector3(lerpf(at.x, 14.6, 0.5), lerpf(1.2, 2.6, float(here == "cliff")), -0.6), lerpf(11.0, 14.0, tall)]
	return [Vector3(at.x + 0.5, clampf(nav.height(at), -1.2, 0.4) + 0.5, -0.9), lerpf(12.0, 16.5, tall)]

func test_points() -> Dictionary:
	return {yard = Vector3(3.4, 0.35, 0.4), bed = Vector3(9.4, -1.7, -1.4), ledge = Vector3(12.9, 0.35, -1.3), tree = Vector3(12.6, 0.2, 0.5), cliff = Vector3(16.2, 2.5, 0.2)}
