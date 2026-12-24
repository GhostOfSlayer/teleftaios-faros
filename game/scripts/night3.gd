extends Night
## The third night: the cove. In the light the sea is low. One jar, so the chapel or the boat.

var land: Land3
var said := {}
var done := ""                 # "chapel" or "boat" once its words have been read
var seen_eleven := false
var raft_speed := 0.0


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
	build_world("n3")
	set_cut(0.95)
	parts.past_bell.material_override = _material("front")
	parts.past_votive.material_override = _material("item")
	add_wheel("raft", Vector3(-11.8, 0, -1.8))
	motes.material_override.set_shader_parameter("raised", Vector4(-5.4, 5.4, 1.7, Land3.TOP))
	motes.material_override.set_shader_parameter("ground", Land3.BED)
	_split_sea()
	add_cat(Vector3(0.4, Land3.TOP + 0.42, -1.75), 0.4)
	Texts.fill = {jar = Save.left_jar()}
	ui.drops = 2
	keeper.place(Vector2(0.2, 0.0), 0.2)

func _split_sea() -> void:
	var high: ShaderMaterial = parts.sea.material_override
	parts.sea.position.y = Land3.HIGH
	high.set_shader_parameter("level", 1)
	high.set_shader_parameter("shore", Vector4(0, 0, 0.01, 0.01))
	var isles: Array[Vector4] = []
	for i in Land3.ISLES:
		isles.append(Vector4(i[0], i[1], i[2], i[3]))
	isles.append(Vector4(-1.2, -10.2, 2.4, 1.6))
	isles.append(isles[0])
	high.set_shader_parameter("isle_n", 5)
	high.set_shader_parameter("isles", isles)
	var low := add_sea(Vector2(60, 24), Vector3(2, Land3.LOW, -1), 0.8)
	low.material_override.set_shader_parameter("level", 2)
	low.material_override.set_shader_parameter("calm", 0.3)
	low.material_override.set_shader_parameter("shore", Vector4(0, 0, 0.01, 0.01))
	var wall := tube(10, 96, "seawall")
	wall.material_override.set_shader_parameter("top", Land3.HIGH)
	add_child(wall)

func begin() -> void:
	state = PLAY
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	say_then("c_start", 5.5, "c_start2", 8.0)
	revealed = true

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
			play("purr", -2)
			ui.say("v_cat", 5.0)
		"bench":
			sit(Vector3(21.7, 0.62, -1.2), 0.0)
			_leave()
		"deck":
			sit(Vector3(-16.6, 0.92, -1.62), 0.5)
			_leave()

func _leave() -> void:
	ui.end_keys.assign(["end3_1", "end3_2"])
	ui.next_key = "next4"
	daybreak(5.0, ["c_dawn", "c_dawn2"], beam.x)

func blocked(to: Vector2) -> String:
	var where := on_rock(keeper.at)
	var there := on_rock(to)
	if where == "middle" and there == "chapel_top" or there == "middle" and where == "chapel_top" or land.on_log(to):
		return "log_down" if active == "chapel" and beam.dist(Land3.LOG[0]) < 1.5 else "sea_shut"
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
	land.log_y = lerpf(land.log_y, Land3.HIGH + 0.03 + bob * 0.6 if land.log_up() else Land3.LOW + 0.06, k)
	raft_speed = (land.raft_y - was) / maxf(dt, 0.001)
	parts.raft.position.y = land.raft_y
	parts.raft.rotation.z = 0.02 * sin(time * 0.9)
	parts.log.position.y = land.log_y
	parts.log.rotation.x = 0.05 * sin(time * 0.7)
	wheels.raft.position.y = land.raft_y + 1.4
	spots.raft.mark.y = land.raft_y + 1.45
	keeper.riding = land.on_raft(keeper.at) or land.on_log(keeper.at) and Land3.land(keeper.at) < Land3.TOP - 0.02
	parts.past_votive.rotation.x = 0.03 * sin(time * 0.8)
	parts.past_bell.rotation.z = 0.10 * sin(time * 0.9)
	mats.item.set_shader_parameter("highlight", 0.25 + 0.25 * sin(time * 2.6) if done == "" else 0.0)
	if state != PLAY:
		return
	if at_rope == "raft" and not land.raft_down() and land.raft_y > -0.3: once("raft_up", 5.0)
	if at_rope == "middle" and land.log_up() and land.log_y > -0.4: once("log_up", 5.0)
	if stuck > 45.0 and ui.thought_left < 0.0 and done == "" and active != "":
		stuck = 0.0
		ui.say("nudge_cove", 7.5)

func view(tall: float) -> Array:
	var at := keeper.at
	pitch_want = 0.34 if state == TITLE else 0.60
	match state:
		TITLE:
			return [Vector3(lerpf(4.5, 1.2, tall), lerpf(3.6, 4.4, tall), -2.5), lerpf(21.0, 25.0, tall)]
		ENDING, OVER:
			var home := Vector3(at.x * 0.96, 1.0, -1.4)
			return [home.lerp(Vector3(at.x * lerpf(0.72, 0.9, tall), 2.2, -2.0), dawn), lerpf(8.0, lerpf(19.0, 21.0, tall), smoothstep(0.1, 1.0, dawn))]
	if revealed:
		return [Vector3(0.0, 0.6, -1.5), lerpf(19.0, 25.0, tall)]
	if at_rope != "" or state == KINDLING:
		var mid := clampf(beam.x, at.x - lerpf(6.0, 3.0, tall), at.x + lerpf(6.0, 3.0, tall))
		return [Vector3(lerpf(at.x, mid, 0.72), 0.0, -1.2), lerpf(14.5, 20.0, tall)]
	if inside():
		return [Vector3(20.7, 1.0, -3.2), lerpf(6.8, 10.5, tall)]
	return [Vector3(at.x, clampf(nav.height(at), -1.2, 0.4) + 0.5, -1.2), lerpf(12.0, 16.0, tall)]

func test_points() -> Dictionary:
	return {shore = Vector3(1.6, 0.35, 0.4), bed_r = Vector3(8.6, -1.7, 0.6), mid = Vector3(10.6, 0.35, -1.6), islet = Vector3(18.0, 0.35, -2.0), chapel = Vector3(20.6, 0.5, -2.9),
		bed_l = Vector3(-8.6, -1.7, -0.4), raft = Vector3(-11.2, land.raft_y + 0.24, -1.1), rock = Vector3(-13.4, 0.35, -1.2)}
