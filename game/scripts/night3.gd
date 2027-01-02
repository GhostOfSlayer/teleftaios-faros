extends Night
## The third night: the cove. In the light the sea is low. One jar, so the chapel or the boat.

var land: Land3
var said := {}
var done := ""                 # "chapel" or "boat" once its words have been read
var seen_eleven := false
var raft_speed := 0.0
var log_was := true            # up, when it was last heard
var log_heard := -9.0


func setup() -> void:
	number = 3
	land = Land3.new(beam)
	nav = land
	keeper.nav = nav
	places = {
		chapel = {lo = 2.0, hi = 22.0, start = 6.4},
		boat = {lo = -18.5, hi = -2.0, start = -6.2},
	}
	ropes = {chapel = "chapel", middle = "chapel", chapel_top = "chapel", boat = "boat", raft = "boat", ledge = "boat"}
	spots = {
		chapel = {stand = Vector2(4.4, 1.1), mark = Vector3(4.4, 1.5, 0.55), face = PI, edge = true},
		middle = {stand = Vector2(10.3, -2.0), mark = Vector3(10.1, 1.5, -2.7), face = PI, edge = true},
		chapel_top = {stand = Vector2(17.5, -0.4), mark = Vector3(17.5, 1.5, -0.95), face = PI, edge = true},
		boat = {stand = Vector2(-4.4, 1.1), mark = Vector3(-4.4, 1.5, 0.55), face = PI, edge = true},
		push = {stand = Vector2(-7.9, -1.2), mark = Vector3(-8.25, -0.9, -0.6), face = -PI / 2, edge = true},
		raft = {stand = Vector2(-11.6, -1.0), mark = Vector3(-11.8, 1.2, -1.8), face = PI, edge = true},
		ledge = {stand = Vector2(-13.7, -2.3), mark = Vector3(-13.7, 1.5, -2.85), face = PI, edge = true},
		note = {stand = Vector2(20.15, -3.5), mark = Vector3(20.1, 1.35, -3.95), face = PI},
		votive = {stand = Vector2(21.3, -2.8), mark = Vector3(21.3, 2.15, -3.4), face = PI},
		letter = {stand = Vector2(-15.2, -0.3), mark = Vector3(-15.35, 1.6, -1.4), face = PI},
		bench = {stand = Vector2(21.7, -0.6), mark = Vector3(21.7, 0.95, -1.25), face = 0.0},
		deck = {stand = Vector2(-16.6, -0.3), mark = Vector3(-16.6, 1.6, -1.5), face = PI},
		cat = {stand = Vector2(0.2, -0.9), mark = Vector3(0.35, 1.25, -1.75), face = PI, faint = 0.5},
	}
	loops.append_array(["chapel", "boat"])
	pitch = 0.34
	kinds_here = {past_bell = "front", past_votive = "item"}
	build_world("n3")
	set_cut(0.95)
	add_wheel("raft", Vector3(-11.8, 0, -1.8))
	set_raised(Vector4(-5.4, 5.4, 1.7, Land3.TOP), Land3.TOP)
	motes.material_override.set_shader_parameter("ground", Land3.BED)
	split_sea(Land3.ISLES, Land3.HIGH, Land3.LOW, Land3.BED)
	add_cat(Vector3(0.4, Land3.TOP + 0.42, -1.75), 0.4)
	add_traces({at = Vector2(20.4, -3.4), wall = -4.77, y = Land3.FL, room = inside, loop = "prayer", gain = 0.40,
		shadows = [[19.45, 6, 1.0], [20.78, 6, -1.0]], walks = [[Vector2(19.6, -2.4), Vector2(19.8, -3.2), Vector2(20.6, -3.5)]]})
	add_traces({at = Vector2(8.4, 0.4), near = 7.0,         # where one used to walk
		walks = [[Vector2(6.6, 0.8), Vector2(8.4, 1.2), Vector2(10.6, 1.0)], [Vector2(10.2, 0.2), Vector2(8.2, 0.0), Vector2(6.6, 0.6)]]})
	add_traces({at = Vector2(-8.6, 0.4), near = 7.0, walks = [[Vector2(-6.6, 0.8), Vector2(-8.4, 1.0), Vector2(-10.2, 0.6)]]})
	add_traces({at = Vector2(-16.2, -1.4), near = 5.0, steam = [Vector3(-17.0, Land3.TOP + 0.92, -1.75)],
		walks = [[Vector2(-13.1, -1.0), Vector2(-14.4, -0.3), Vector2(-16.4, -0.3)]]})
	parts.small_log = parts.log.duplicate()
	parts.small_log.scale = Vector3.ONE * 0.42
	parts.small_log.position = Vector3(Land3.SMALL_LOG.x, Land3.BED + 0.12, Land3.SMALL_LOG.y)
	parts.small_log.rotation.y = PI
	add_child(parts.small_log)
	Texts.fill = {jar = Save.left_jar()}
	_move_raft(land.raft_x, false)
	ui.drops = 2
	keeper.place(Vector2(0.2, 0.0), 0.2)

func kept() -> Array[String]:
	return ["said", "done", "land.raft_x"]

func kept_loosely() -> Array[String]:
	return ["land.raft_y", "land.log_slope"]

func restored() -> void:
	# always at one of the places a push leaves it
	var left := clampi(roundi((land.raft_x - Land3.RAFT.x) / Land3.PUSH), 0, Land3.PUSHES)
	_move_raft(Land3.RAFT.x + left * Land3.PUSH, false)
	log_was = land.log_up()

func begin() -> void:
	state = PLAY
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	say_then("c_start", 5.5, "c_start2", 8.0)
	revealed = true

func manner() -> String:                    # one takes one's cap off in there
	return "prayer" if Land3.in_chapel(keeper.at) else ""

func mix_levels() -> Dictionary:
	var out := {sea = 0.7 - 0.25 * beam.on, drone = 0.5 * (1.0 - 0.7 * beam.on) * (1.0 - 0.6 * dawn), lullaby = 0.30 * beam.on}
	for p: String in places:
		out[p] = 0.62 * beam.on if active == p else 0.0
	return out

func inside() -> bool:
	return land.in_chapel(keeper.at)

func on_rock(at: Vector2) -> String:           # which piece of land
	if at.x > 16.8: return "chapel_top"
	if at.x > 9.5 and at.x < 11.9 and at.y < -0.5: return "middle"
	if at.x < -12.4: return "ledge"
	if land.on_raft(at): return "raft"
	if absf(at.x) < 6.1: return "shore"
	return "sea"

func spot_on(s: String) -> bool:
	if state != PLAY or at_rope == s:
		return false
	var where := on_rock(keeper.at)
	match s:
		"chapel", "boat": return where == "shore"
		"middle", "raft", "ledge", "chapel_top": return where == s and not inside()
		"note": return inside() and done == ""
		"votive": return inside() and beam.lit(Land3.VOTIVE)
		"letter": return where == "ledge" and beam.lit(Land3.LETTER) and done == ""
		"bench": return done == "chapel" and where == "chapel_top"
		"push": return active == "boat" and not land.raft_docked() and where == "sea" and land.raft_down()
		"deck": return done == "boat" and beam.lit(Vector2(-16.6, -1.6))
		"cat": return where == "shore"
	return false

func once(key: String, secs := 6.0) -> void:
	if not said.has(key):
		said[key] = true
		ui.say(key, secs)

func use(s: String) -> void:
	match s:
		"chapel", "middle", "chapel_top", "boat", "ledge", "raft":
			use_rope(s, 1, "c_no_more")
			if s == "raft": once("raft", 5.0)
		"push":
			_push()
		"note":
			if beam.lit(Land3.NOTE):
				read("letter_chapel", false, func() -> void:
					done = "chapel"
					stuck = 0.0
					say_then("candles", 5.0, "chapel_after", 6.0))
			else:
				play("paper", -8)
				ui.say("blank")
		"votive":
			play("bell", -12)
			ui.say("votive", 5.5)
		"letter":
			read("letter_boat", false, func() -> void:
				done = "boat"
				stuck = 0.0
				ui.say("boat_after", 7.0))
		"cat":
			pet()
			ui.say("v_cat", 5.0)
		"bench":
			sit(Vector3(21.7, 0.62, -1.2), 0.0)
			_leave()
		"deck":
			sit(Vector3(-16.6, 0.92, -1.62), 0.5)
			_leave()

## Like the cart: it goes only where there is light ahead of it.
func _push() -> void:
	var to := land.raft_x - Land3.PUSH
	if not beam.lit(Vector2(to, Land3.RAFT.y), 0.9):
		play("locked", -8, 0.7)
		ui.say("raft_dark", 6.0)
		return
	state = KINDLING                           # hands on the raft
	play("roll", -6, 0.7)
	var tw := create_tween()
	tw.tween_method(_move_raft.bind(true), land.raft_x, to, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		state = PLAY
		stuck = 0.0
		nav.refresh()
		if land.raft_docked(): ui.say("raft_there", 5.0)
		else: once("raft_push", 3.0))

func _move_raft(x: float, pushing: bool) -> void:
	land.raft_x = x
	parts.raft.position.x = x
	wheels.raft.position.x = x - 0.55
	spots.raft.mark.x = x - 0.55
	spots.raft.stand.x = x - 0.35
	spots.push.mark.x = x + 1.0
	spots.push.stand.x = x + 1.35
	if pushing:
		keeper.at = Vector2(x + 1.35, Land3.RAFT.y)
		keeper.gait += 0.12
		shove = 0.2

func _leave() -> void:
	ui.end_keys.assign(["end3_1", "end3_2"])
	ui.next_key = "next4"
	daybreak(5.0, ["c_dawn", "c_dawn2"], beam.x)

func blocked(to: Vector2) -> String:
	var where := on_rock(keeper.at)
	var there := on_rock(to)
	if active == "chapel" and (there == "chapel_top" and where in ["middle", "sea"] or land.on_log(to)):
		if not land.log_up(): return "log_down"
		return "log_held" if where == "middle" and not land.log_dry() else "cliff" if where == "sea" else "sea_shut"
	if there == "ledge" and (where == "raft" or where == "sea"):
		return "cliff"
	if there in ["middle", "chapel_top"] and where == "sea":
		return "cliff" if beam.lit(to) else "sea_shut"
	return "sea_shut"

func tick(dt: float) -> void:
	var k := 1.0 - exp(-1.7 * dt)
	var bob := 0.05 * sin(time * 1.1)
	var down := active == "boat" and land.raft_down()
	var was := land.raft_y
	land.raft_y = lerpf(land.raft_y, (Land3.BED - 0.02) if down else Land3.HIGH + 0.02 + bob, k)
	land.log_slope = lerpf(land.log_slope, Land3.LOG_UP + bob * 0.12 if land.log_up() else Land3.LOG_LOW, k)
	if active == "chapel" and beam.on > 0.9 and land.log_up() != log_was and time - log_heard > 1.4:     # not at every turn of an unsure hand
		log_was = not log_was
		log_heard = time
		play("log", -4, 1.0 if log_was else 0.82)
	raft_speed = (land.raft_y - was) / maxf(dt, 0.001)
	parts.raft.position.y = land.raft_y
	parts.raft.rotation.z = 0.02 * sin(time * 0.9)
	parts.log.position.y = Land3.LOG_FOOT
	parts.log.rotation.z = land.log_slope
	var small_up := beam.dist(Land3.SMALL_END) > 1.02
	parts.small_log.rotation.z = lerpf(parts.small_log.rotation.z, 0.84 + bob * 0.5 if small_up else -0.04, k)
	if small_up and active == "chapel" and at_rope == "chapel" and beam.on > 0.95 and state == PLAY and ui.thought_left < 0.5: once("log_small", 6.5)
	wheels.raft.position.y = land.raft_y + 1.4
	spots.raft.mark.y = land.raft_y + 1.45
	keeper.riding = land.on_raft(keeper.at) or land.on_log(keeper.at) and Land3.land(keeper.at) < Land3.TOP - 0.02
	parts.past_votive.rotation.x = 0.03 * sin(time * 0.8)
	parts.past_bell.rotation.z = 0.10 * sin(time * 0.9)
	mats.item.set_shader_parameter("highlight", 0.25 + 0.25 * sin(time * 2.6) if done == "" else 0.0)
	if state != PLAY:
		return
	if at_rope == "raft" and not land.raft_down() and land.raft_y > -0.3:
		if land.raft_docked(): once("raft_up", 5.0)
		else: once("raft_far", 6.0)
	if at_rope == "middle" and absf(rope_target - beam.x) < 0.05:
		if not land.log_up(): once("log_down", 6.5)
		elif land.log_ready(): once("log_ramp", 6.0)
		elif land.log_slope > 0.2 and not beam.lit(Land3.LOG): once("log_held", 6.5)

func hint() -> String:
	var here := on_rock(keeper.at)
	if done != "": return "rest" if done == "chapel" else "deck"
	if active == "": return "pick1"
	if active == "chapel":
		if here == "chapel_top": return "note"
		return "log" if here == "middle" or said.has("log_down") or said.has("log_held") else "bed"
	if here == "ledge": return "words"
	return "rise" if land.raft_docked() else "raft"

func view(tall: float) -> Array:
	var at := keeper.at
	pitch_want = 0.34 if state == TITLE else 0.60
	if film: pitch_want = 0.25 if state == TITLE else lerpf(0.53, 0.22, smoothstep(0.0, 0.8, dawn))      # the sky of the morning is part of it
	match state:
		TITLE:
			return [Vector3(lerpf(4.5, 1.2, tall), lerpf(3.6, 4.4, tall), -2.5), lerpf(21.0, 25.0, tall)]
		ENDING, OVER:
			var home := Vector3(at.x * 0.96, 1.0, -1.4)
			return [home.lerp(Vector3(at.x * lerpf(0.72, 0.9, tall), 2.2, -2.0), dawn), lerpf(8.0, lerpf(19.0, 21.0, tall), smoothstep(0.1, 1.0, dawn))]
	if revealed:
		return [Vector3(0.0, 0.6, -1.5), lerpf(19.0, 25.0, tall)]
	# the log is one thing: from its foot to its barrels it stays in the picture
	var log_mid := (Land3.LOG.x + Land3.BARRELS.x) / 2.0 - 0.6
	if at_rope == "middle":
		return [Vector3(clampf(lerpf(log_mid, beam.x, 0.2), log_mid - 0.4, log_mid + 0.8), 0.0, -1.2), lerpf(14.5, 20.0, tall)]
	if at_rope != "" or state == KINDLING:
		var mid := clampf(beam.x, at.x - lerpf(6.0, 3.0, tall), at.x + lerpf(6.0, 3.0, tall))
		return [Vector3(lerpf(at.x, mid, 0.72), 0.0, -1.2), lerpf(14.5, 20.0, tall)]
	if inside():
		return [Vector3(20.7, 1.0, -3.2), lerpf(6.8, 10.5, tall)]
	if active == "chapel" and at.x > 9.5 and at.x < 16.8:
		return [Vector3(lerpf(at.x, log_mid, 0.75), clampf(nav.height(at), -1.2, 0.4) * 0.5 + 0.2, -1.2), lerpf(12.5, 18.0, tall)]
	return [Vector3(at.x, clampf(nav.height(at), -1.2, 0.4) + 0.5, -1.2), lerpf(12.0, 16.0, tall)]

func test_points() -> Dictionary:
	return {shore = Vector3(1.6, 0.35, 0.4), bed_r = Vector3(8.6, -1.7, 0.6), mid = Vector3(10.6, 0.35, -1.6), foot = Vector3(11.0, -1.7, 1.5), islet = Vector3(18.0, 0.35, -2.0), chapel = Vector3(20.6, 0.5, -2.9),
		bed_l = Vector3(-7.6, -1.7, 0.4), raft = Vector3(land.raft_x + 0.05, land.raft_y + 0.24, -1.1), rock = Vector3(-13.4, 0.35, -1.2)}
