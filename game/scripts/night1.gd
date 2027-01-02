extends Night
## The first night: the house. The stairs need light, the door needs darkness.

const DOOR_FRONT := Vector2(5.45, -0.8)
const STAIR_FOOT := Vector2(-0.4, 0.0)
const CAT := Vector3(-3.35, 0.32, 1.95)

var land: Land1
var seen_blank := false
var read_letter := false
var been_inside := false
var locked_times := 0
var said_rotten := false
var sea_time := 0.0
var answered := false
var her: Traces                # Lenio is still at home, see traces.gd
var sea_look := 0.0            # seconds left of the camera looking out to sea


func setup() -> void:
	number = 1
	spots = {
		tower = {stand = Vector2(-7.2, -0.1), mark = Vector3(-7.25, 1.7, -0.8), face = PI, edge = true},
		rope_a = {stand = Vector2(-1.0, 1.75), mark = Vector3(-1.0, 1.15, 1.2), face = PI, edge = true},
		rope_b = {stand = Vector2(6.5, -3.15), mark = Vector3(6.5, 2.65, -3.7), face = PI, edge = true},
		letter = {stand = Vector2(8.2, -1.75), mark = Vector3(8.25, 2.45, -2.4), face = PI},
		chair = {stand = Vector2(9.35, -1.9), mark = Vector3(9.25, 2.2, -2.5), face = -PI / 2},
		jar = {stand = Vector2(7.75, -3.35), mark = Vector3(7.45, 3.05, -3.9), face = PI},
		door = {stand = Vector2(5.45, -0.8), mark = Vector3(5.75, 2.5, -1.15), face = PI},
		cat = {stand = Vector2(-2.75, 2.1), mark = Vector3(-3.35, 0.95, 1.95), face = -PI / 2, faint = 0.5},
	}
	loops.append("hum")
	beam.move_to(2.8)
	land = Land1.new(beam)
	nav = land
	build_world("n1")
	if film:
		film.add_earth(Rect2(-0.4, -0.9, 3.4, 1.8), -0.03)
		add_cat(CAT)
	set_raised(Vector4(2.6, 99.0, 1.5, 1.5))
	add_fireflies(16)
	add_smoke([Vector3(9.2, 5.87, -3.5)] as Array[Vector3])
	her = add_traces(Traces.lenio(self, inside))
	answer_halo = _halo(Vector3(20, 0.6, -62), 7.0, Vector3(1.0, 0.75, 0.42))
	keeper.nav = nav
	keeper.place(Vector2(-4.6, 1.0), -0.6)
	if test and str(JavaScriptBridge.eval("location.hash")) == "#test-room":
		_skip_to_room()

func _skip_to_room() -> void:
	# lets tools/play.mjs check the second half on its own
	state = PLAY
	(func() -> void:
		start_music()
		for l: Label in [ui.title, ui.sub, ui.tap]:
			l.modulate.a = 0.0).call_deferred()
	beam.on = 1.0
	beam.x = 0.4
	rope_target = beam.x
	ui.drops = 4
	ui.drops_a = 1.0
	set_lamp(1.25)
	keeper.place(Vector2(5.6, -2.2), PI)

func kept() -> Array[String]:
	return ["seen_blank", "read_letter", "been_inside", "locked_times", "said_rotten", "answered", "land.unbolted"]

func begin() -> void:
	ui.say("start", 4.0)
	get_tree().create_timer(4.6, false).timeout.connect(func() -> void:
		if state == FIRST_DARK and goal == "": ui.say("goto", 8.0))

func mix_levels() -> Dictionary:
	var near := beam.on * clampf(1.0 - (absf(beam.x - 6.5) - 4.0) / 5.0, 0.0, 1.0)
	var door := clampf(1.0 - (keeper.at.distance_to(Vector2(6.5, -1.5)) - 1.5) / 7.0, 0.0, 1.0)
	return {
		sea = 0.62 - 0.22 * cut,
		drone = 0.55 * (1.0 - 0.7 * near) * (1.0 - 0.6 * dawn),
		lullaby = near * (0.42 + 0.25 * cut),
		hum = near * door * (0.75 if state != READING else 0.35) * her.voice,
	}

func inside() -> bool:
	return land.in_room(keeper.at) or state in [ENDING, OVER]

func spot_on(s: String) -> bool:
	if state == FIRST_DARK:
		return s in ["tower", "cat"]
	if state != PLAY or at_rope == s:
		return false
	var room := land.in_room(keeper.at)
	match s:
		"cat": return not room
		"rope_a": return not land.on_terrace(keeper.at)
		"rope_b": return room
		"door": return not room and land.on_terrace(keeper.at) and not land.door_gone() and not land.unbolted
		"letter": return room and not read_letter and (beam.lit(Land1.LETTER) or not seen_blank)
		"jar": return room and beam.lit(Land1.JAR) and read_letter
		"chair": return room and read_letter and beam.lit(Land1.CHAIR)
	return false

func before_walk(to: Vector2) -> void:
	if land.in_room(keeper.at) and not land.in_room(to) and not land.door_open():
		land.unbolted = true
		nav.refresh()
		play("door", -3)
		ui.say("unbolt", 3.0)

func go_to(p: Vector2) -> void:
	var up := land.on_terrace(keeper.at)
	if land.in_room(p) and not land.in_room(keeper.at) and not land.door_open():
		if up:
			go_spot("door")
			return
		p = DOOR_FRONT
	if not nav.reachable(keeper.at, p) and not land.in_room(keeper.at) and (up != land.on_terrace(p) or land.on_stairs(p)):
		revealed = false
		_leave_rope()
		goal = ""
		after_walk = ui.say.bind("stairs")
		keeper.walk(nav.path(keeper.at, Vector2(3.0, 0.0) if up else STAIR_FOOT))
		return
	super(p)

func hidden(him: Vector3, eye: Vector3) -> bool:      # he went round behind the stairs
	if him.z > -0.75 or him.y > 1.2 or land.in_room(Vector2(him.x, him.z)): return false
	var k := (him.z + 0.7) / (him.z - eye.z)
	var at := him.lerp(eye, k)
	return beam.lit(Vector2(at.x, -0.7)) and at.x > 0.0 and at.y < minf(2.1, 0.75 + at.x * 0.52) or at.x > 2.6 and at.y < 1.6

func blocked(to: Vector2) -> String:
	return "dark_wall" if land.in_room(to) else "stairs"

func use(s: String) -> void:
	match s:
		"tower":
			kindle()
		"rope_a", "rope_b":
			hold_rope(s)
		"door":
			locked_times += 1
			play("locked")
			if land.door_whole():
				ui.say("locked" if locked_times < 2 else "locked2", 6.5)
			else:
				ui.say("half")
		"letter":
			if beam.lit(Land1.LETTER):
				read("letter", false, func() -> void:
					read_letter = true
					ui.say("sit", 7.0))
			else:
				seen_blank = true
				play("paper", -8)
				ui.say("blank")
		"jar":
			ui.say("jar", 6.5)
		"cat":
			pet()
			ui.say("cat", 6.5)
		"chair":
			sit(Vector3(9.25, 1.72, -2.55), -PI / 2)
			daybreak(5.7, ["dawn"], 8.7)

func kindle() -> void:
	state = KINDLING
	Save.light("home")
	Save.remember("home")
	ui.say("oil", 6.0)
	create_tween().tween_property(ui, "drops_a", 1.0, 1.0)
	var tw := create_tween()
	tw.tween_interval(4.6)
	tw.tween_callback(func() -> void:
		play("ignite")
		ui.drops = 4)
	tw.tween_method(set_lamp, 0.0, 1.25, 1.1)
	tw.tween_interval(0.35)
	awaken(tw, 2.8, false)
	tw.tween_interval(0.3)
	tw.tween_callback(func() -> void:
		state = PLAY
		revealed = true
		rope_target = beam.x
		ui.say("alive", 6.0))

func hint() -> String:
	if state == FIRST_DARK: return "tower"
	if read_letter: return "plate"
	return "room" if land.in_room(keeper.at) else "door"

func tick(dt: float) -> void:
	parts.past_door.rotation.y = lerp_angle(parts.past_door.rotation.y, 1.75 if land.unbolted else 0.0, 1.0 - exp(-5.0 * dt))
	parts.past_rocker.rotation.z = 0.10 * sin(time * 1.55) * her.rocking
	parts.past_swing.rotation.x = 0.20 * sin(time * 1.35)
	var pulse := 0.35 + 0.35 * sin(time * 2.6)
	mats.item.set_shader_parameter("highlight", pulse if not read_letter else 0.0)
	mats.blank.set_shader_parameter("highlight", pulse if not seen_blank else 0.0)
	sea_look -= dt
	if state != PLAY:
		return
	var room := land.in_room(keeper.at)
	if room and not been_inside:
		been_inside = true
		stuck = 0.0
	if at_rope == "rope_a" and not said_rotten and land.stairs_whole() and land.door_gone() and locked_times > 0 and absf(rope_target - beam.x) < 0.05:
		said_rotten = true
		ui.say("rotten")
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

func view(tall: float) -> Array:
	if film: pitch_want = 0.33 if see_inside() else lerpf(0.25, 0.29, tall)          # lower, as in the film: more sky
	if sea_look > 0.0:
		return [Vector3(11.0, 3.4, -1.0), lerpf(15.0, 19.0, tall)]
	match state:
		TITLE:
			return [Vector3(lerpf(1.0, -5.6, tall), lerpf(3.4, 4.1, tall), -1), lerpf(18.5, 20.0, tall)]
		FIRST_DARK:
			return [Vector3(lerpf(-2.5, -5.4, tall), 2.9, -1), lerpf(16.0, 18.0, tall)]
		KINDLING:
			var k := smoothstep(0.0, 0.5, beam.on)
			return [Vector3(-6.0, 4.6, -1).lerp(Vector3(lerpf(2.4, 2.9, tall), 2.6, -1), k), lerpf(lerpf(15.0, 17.0, k), lerpf(19.0, 24.0, k), tall)]
		ENDING, OVER:
			return [Vector3(8.4, lerpf(2.4, 3.3, dawn), -2.4), lerpf(6.6, lerpf(12.5, 15.0, tall), smoothstep(0.35, 1.0, dawn))]
	if revealed:
		return [Vector3(lerpf(2.4, 3.2, tall), 2.6, -1), lerpf(17.0, 23.0, tall)]
	if land.in_room(keeper.at):
		if at_rope != "":
			return [Vector3(lerpf(6.6, clampf(beam.x, 5.0, 8.0), 0.6), 2.35, -2.6), lerpf(9.0, 14.0, tall)]
		return [Vector3(7.4, 2.35, -2.6), lerpf(6.6, 11.0, tall)]
	if at_rope != "":
		return [Vector3(clampf(lerpf(2.6, beam.x, 0.55), 0.6, 9.5), 2.4, -1), lerpf(14.5, 20.0, tall)]
	return [Vector3(clampf(keeper.at.x + lerpf(0.6, 1.7, tall) * smoothstep(8.0, 3.0, keeper.at.x), -6.0, 11.0), 1.9, -0.8), lerpf(13.5, 17.0, tall)]

func test_points() -> Dictionary:
	return {room = Vector3(6.2, 1.5, -2.2), yard = Vector3(4.0, 1.5, 0.3), path = Vector3(-2.2, 0.0, 0.4), foot = Vector3(-0.4, 0, 0)}
