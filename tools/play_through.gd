extends SceneTree
## Plays every way through every night without a screen, by the same taps on marks and ropes a player has.
## Run: godot --headless --path game --script ../tools/play_through.gd [-- PATH...]
## With "resume" the game is closed and opened again after every move, from what it had saved by then.
## With "keys" or "pad" no finger touches the screen: everything is done with the keyboard, or with a gamepad.
## With "fuzz=N" it makes N random moves on every night instead, also closing the game after each.
## With a screen (xvfb-run, --rendering-driver opengl3 --fixed-fps 60) and "shots=DIR" it also takes pictures.

const PATHS: Array[String] = ["1", "2:orchard+cafe", "2:cafe+school", "2:school+orchard", "2:orchard+school", "2:cafe+orchard", "2:school+cafe", "3:chapel", "3:boat", "4:rock", "4:home", "4:harbour", "4:sea"]

var night: Night
var land: Nav
var shots := ""
var last := ""                 # "last=NAME" stops after that picture
var path := ""
var shot_n := 0
var failed := false
var fails := 0
var resume := false
var fuzz := 0
var opened := 0
var hints := false             # "hints" tells which help would be given on the way
var last_hint := ""
var by := ""                    # "keys" or "pad"
var down := {}

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var wanted: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): shots = a.substr(6)
		elif a.begins_with("last="): last = a.substr(5)
		elif a.begins_with("size="): root.size = Vector2i(int(a.substr(5).get_slice("x", 0)), int(a.get_slice("x", 1)))
		elif a.begins_with("text="): Shell.size = float(a.substr(5))
		elif a == "resume": resume = true
		elif a == "hints": hints = true
		elif a in ["keys", "pad"]: by = a
		elif a == "plain":
			Shell.captions = true
			Shell.strong = true
		elif a.begins_with("fuzz="): fuzz = int(a.substr(5))
		elif a in ["en", "el"]: Texts.lang = a
		else: wanted.append(a)
	Save.keep = false
	Save.loaded = true
	# nothing is drawn between pictures, which needs --fixed-fps 60; take this out if the game ever gets GPU particles
	RenderingServer.render_loop_enabled = shots == ""
	for p in PATHS if wanted.is_empty() else wanted:
		await _play(p)
	if resume: print("closed and opened again %d times" % opened)
	print("FAILED %d" % fails if fails else "every way reaches the dawn")
	quit(1 if fails else 0)

func _play(p: String) -> void:
	path = p
	failed = false
	shot_n = 0
	Engine.time_scale = 4.0 if shots != "" or by != "" else 12.0
	var n := int(p[0])
	var way := p.substr(2)
	Save.night = n
	Save.unlocked = 4
	Save.mid = {}
	Save.lit.clear()
	Save.rewind(n)
	if n == 4: Save.light("chapel")
	Save.crank = n == 4 and way != "rock"
	for k: String in ["beam_on", "beam_aim", "dawn"]:
		RenderingServer.global_shader_parameter_set(k, 0.0)
	_open()
	await wait(0.5)
	await wait(2.5)
	await shot("title")
	if by != "":
		await press("ok")
		await at("begun", func() -> bool: return night.state != Night.TITLE)
	else: night._begin()
	if fuzz > 0:
		await _fuzz()
		if failed: fails += 1
		night.queue_free()
		await wait(0.2)
		return
	match n:
		1: await _first()
		2: await _village(way)
		3: await _cove(way)
		4:
			if way == "rock": await _rock()
			else: await _last(way)
	if not failed and p == "4:rock":
		if await until(func() -> bool: return night.state == Night.OVER, "the way back"): print("ok  ", p)
	elif not failed:
		if n == 4:
			await until(func() -> bool: return night.final, "the island from the sea", 60)
			await wait(3.0)
			await shot("dark-island")
			await until(func() -> bool: return night.ui.thought_key == "f_lamps", "their lamps", 60)
			await wait(1.0)
			await shot("lamps")
		if await until(func() -> bool: return night.dawn > 0.75, "dawn", 120): await shot("dawn")
		if await until(func() -> bool: return night.state == Night.OVER, "the end card", 60):
			await wait(2.5)
			await shot("end")
			print("ok  ", p, "   ", night.ui.end2.text.replace("\n", " / "))
	if failed: fails += 1
	night.queue_free()
	await wait(0.2)

func _open() -> void:
	night = load("res://scripts/night%s.gd" % ("4_rock" if path == "4:rock" else path[0])).new()
	root.add_child(night)
	night.steady = true                   # do not lower the picture for a slow computer
	land = night.nav

# ---- closing the game and opening it again

func _facts() -> Dictionary:                 # all that a player could notice
	var on := {}
	for s: String in night.spots:
		if night.spot_on(s): on[s] = night.nav.reachable(night.keeper.at, night.spots[s].stand)
	return {on = on, lit = snappedf(night.beam.on, 0.1), rope = night.at_rope, active = night.active, drops = night.ui.drops, state = night.state, places = Save.lit.duplicate()}

func close_and_open() -> void:
	if not resume or failed or not night.state in [Night.FIRST_DARK, Night.PLAY] or night.number < 4 and night.state == Night.FIRST_DARK:
		return
	if not await until(func() -> bool: return night._settled() or night.state not in [Night.FIRST_DARK, Night.PLAY], "stand still", 10): return
	await wait(1.0)
	if not night._settled(): return
	var was := _facts()
	var at := night.keeper.at
	var x := night.beam.x
	var words := night.ui.thought_key
	if Save.mid.is_empty(): return
	# through text, as in a file; what is not in it is forgotten
	var file: Variant = JSON.parse_string(JSON.stringify({mid = Save.mid, lit = Save.lit}))
	night.queue_free()
	await process_frame
	Save.mid = {}
	Save._take_mid(file.mid)
	if Save.mid.is_empty(): print("  not taken back in ", path)
	Save.lit.assign(file.lit)
	_open()
	await wait(0.3)
	night._begin()
	night.ui.thought_key = words
	await wait(0.6)
	opened += 1
	var now := _facts()
	if JSON.stringify(was) != JSON.stringify(now) or at.distance_to(night.keeper.at) > 0.25 or absf(x - night.beam.x) > 0.06:
		fails += 1
		print("CHANGED ", path, " after closing: ", was, " ", at, " ", x, "\n   became ", now, " ", night.keeper.at, " ", night.beam.x)

func _fuzz() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(path)
	resume = true
	var night_was := opened
	for i in fuzz:
		if failed: return
		if night.state == Night.READING: night._tap(Vector2(100, 100))
		elif night.state == Night.ASKING: night._answer(r.randf() < 0.8)
		elif night.at_rope != "" and r.randf() < 0.7: night._turn(r.randf_range(night.beam.min_x, night.beam.max_x))
		else:
			var on := night.spots.keys().filter(func(s: String) -> bool: return night.spot_on(s) and s not in ["bench", "chair", "deck", "crank", "cat"])
			if on.size() and r.randf() < 0.7: night.go_spot(on[r.randi() % on.size()])
			else: night.go_to(night.keeper.at + Vector2(r.randf_range(-6, 6), r.randf_range(-4, 4)))
		await until(func() -> bool: return not night.keeper.walking() and night.goal == "" and night.state != Night.KINDLING, "come to rest")
		await wait(0.8)
		if night.state in [Night.ENDING, Night.OVER]: break
		await close_and_open()
	print("ok  %s  random moves, opened again %d times" % [path, opened - night_was])

# ---- a player's hands

func wait(secs: float) -> void:
	await create_timer(secs).timeout

func until(f: Callable, what: String, secs := 40.0) -> bool:
	var t := 0.0
	while not failed and not f.call():
		await process_frame
		t += root.get_process_delta_time()
		if t > secs:
			failed = true
			print("STUCK ", path, ": ", what, "  state ", night.state, " at ", night.keeper.at, " light ", night.beam.x, " said ", night.ui.thought_key)
			await shot("STUCK")
	return not failed

func shot(what: String) -> void:
	if shots == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s-%02d-%s.jpg" % [shots, path.replace(":", "-").replace("+", "-"), shot_n, what], 0.85)
	RenderingServer.render_loop_enabled = false
	if what == last: quit()
	shot_n += 1

func check_hint() -> void:                  # there is always help, and it fits what is left to do
	if night.state != Night.PLAY and not (night.number == 4 and night.state == Night.FIRST_DARK): return
	var h := night.hint()
	if not Hints.STEPS.has(h):
		if not (night.number == 4 and h == "" and (night.get("found") or night.choice != "")): print("  no help in ", path, " for '", h, "'")
	elif hints and h != last_hint: print("  help: ", h, "   ", night.ui.thought_key)
	last_hint = h

func still() -> void:
	await process_frame
	await until(func() -> bool: return not night.keeper.walking() and night.goal == "" and night.state != Night.KINDLING, "stop walking")
	await wait(0.4)
	check_hint()

func tap(s: String) -> void:              # a spot must be on and in sight, as for a finger
	if not await until(func() -> bool: return night.spot_on(s), "spot " + s): return
	await wait(0.6)
	var size := root.get_visible_rect().size
	var at := night._marks_at()
	for a: String in at:
		for b: String in at:              # half a finger to the wrong side must not open the other one
			if a < b and at[a].distance_to(at[b]) < Night.MARK_GAP - 3.0:
				print("  too close in ", path, ": ", a, " and ", b, " ", roundi(at[a].distance_to(at[b])))
	if not at.has(s):
		failed = true
		return
	var p: Vector2 = at[s]
	if not Rect2(Vector2.ZERO, size).grow(-10).has_point(p):
		print("  out of sight in ", path, ": ", s, " ", p)
	elif night._spot_at(p) != s:
		print("  covered in ", path, ": ", s, " by ", night._spot_at(p))
	if by != "":
		var tries := 0
		while night.pick != s and tries < 12:
			await press("next")
			tries += 1
		if night.pick != s: print("  not chosen in ", path, ": ", s, " but ", night.pick)
		await press("ok")
		if night.goal != s and night.keeper.at.distance_to(night.spots[s].stand) > 0.6: print("  Enter did not go in ", path, ": ", s)
	else: night.go_spot(s)
	await still()
	await close_and_open()

const KEY := {ok = KEY_ENTER, next = KEY_TAB, right = KEY_RIGHT, left = KEY_LEFT, up = KEY_W, down = KEY_S, west = KEY_A, east = KEY_D, help = KEY_H}
const PAD := {ok = JOY_BUTTON_A, next = JOY_BUTTON_RIGHT_SHOULDER, right = JOY_BUTTON_DPAD_RIGHT, left = JOY_BUTTON_DPAD_LEFT, help = JOY_BUTTON_Y}

func key(what: String, on: bool) -> void:
	if down.get(what, false) == on: return
	down[what] = on
	if by == "pad":
		var e: InputEvent
		if PAD.has(what):
			e = InputEventJoypadButton.new()
			e.button_index = PAD[what]
			e.pressed = on
		else:
			e = InputEventJoypadMotion.new()
			e.axis = JOY_AXIS_LEFT_X if what in ["west", "east"] else JOY_AXIS_LEFT_Y
			e.axis_value = (-1.0 if what in ["west", "up"] else 1.0) if on else 0.0
		Input.parse_input_event(e)
		return
	var k := InputEventKey.new()
	k.keycode = KEY[what]
	k.physical_keycode = KEY[what]
	k.pressed = on
	Input.parse_input_event(k)

func press(what: String) -> void:
	key(what, true)
	for i in 3: await process_frame
	key(what, false)
	for i in 3: await process_frame

func steer(way: Vector2) -> void:            # the four keys, or the stick pushed right over
	var on := {east = way.x > 0.38, west = way.x < -0.38, up = way.y < -0.38, down = way.y > 0.38}
	for k: String in on:                      # what is let go comes first, or it would undo the other half of the stick
		if not on[k]: key(k, false)
	for k: String in on:
		if on[k]: key(k, true)

func stroll(p: Vector2) -> void:
	var clock := 0.0
	while night.at_rope != "" and clock < 3.0:   # first away from the rope
		steer(Vector2.DOWN if fmod(clock, 1.0) < 0.5 else Vector2.UP)
		await process_frame
		clock += root.get_process_delta_time()
	clock = 0.0
	while clock < 25.0 and night.keeper.at.distance_to(p) > 0.4 and night.state in [Night.FIRST_DARK, Night.PLAY]:
		var to := p
		for q in night.nav.path(night.keeper.at, p).slice(1):
			if q.distance_to(night.keeper.at) > 0.3:
				to = q
				break
		if not night.nav.reachable(night.keeper.at, p): to = p
		steer((to - night.keeper.at).normalized())
		await process_frame
		clock += root.get_process_delta_time()
		if night.walk_block < 0.0: break
	steer(Vector2.ZERO)

func go(p: Vector2) -> void:
	if by != "": await stroll(p)
	else: night.go_to(p)
	await still()
	await close_and_open()

func turn(x: float) -> void:
	if by != "":
		var clock := 0.0
		while absf(night.rope_target - x) > 0.09 and clock < 30.0:
			key("right" if x > night.rope_target else "left", true)
			key("left" if x > night.rope_target else "right", false)
			await process_frame
			clock += root.get_process_delta_time()
		key("left", false)
		key("right", false)
	else: night._turn(x)
	await until(func() -> bool: return absf(night.beam.x - x) < (0.02 if by == "" else 0.2), "light to %.1f" % x)
	await wait(0.8)
	await close_and_open()

func light(rope: String) -> void:
	await tap(rope)
	if not await until(func() -> bool: return night.state == Night.ASKING, "question at " + rope): return
	await wait(0.6)
	await shot("ask")
	if by != "":
		await press("right")
		await press("ok")
	else: night._answer(true)
	await until(func() -> bool: return night.state == Night.PLAY and night.beam.on > 0.99, "light at " + rope)
	await wait(1.0)
	await shot("lit")

func letter(what: String) -> void:
	if not await until(func() -> bool: return night.state == Night.READING and night.ui.letter.modulate.a > 0.95, "letter " + what): return
	await shot(what)
	if by != "": await press("ok")
	else: night._tap(Vector2(100, 100))
	await wait(0.2)
	await close_and_open()

func said(key: String) -> void:
	if night.ui.thought_key != key:
		print("  expected to hear ", key, " but heard ", night.ui.thought_key, " in ", path)

func at(what: String, f: Callable) -> void:
	if not f.call(): await until(func() -> bool: return false, "should be " + what, 0.1)

# ---- the ways

func _first() -> void:
	await tap("tower")
	await until(func() -> bool: return night.state == Night.PLAY, "lit")
	await shot("alive")
	await tap("rope_a")
	await turn(0.4)
	await go(Vector2(6.2, -2.2))
	await at("inside", func() -> bool: return night.land.in_room(night.keeper.at))
	await tap("letter")
	await tap("rope_b")
	await turn(7.6)
	await tap("letter")
	await letter("letter")
	await tap("chair")

func _village(way: String) -> void:
	await wait(3.0)
	await shot("village")
	var a := way.get_slice("+", 0)
	var b := way.get_slice("+", 1)
	await call("_" + a)
	await call("_" + b)
	for p: String in ["orchard", "cafe", "school"]:
		if p != a and p != b:
			await tap("rope_" + p)
			said("no_more")
			await shot("no-more")
	await tap("rope_" + a)                 # the first place can be lit again
	await at("lit again", func() -> bool: return night.active == a and night.state == Night.PLAY)
	await tap("bench")
	await wait(3.0)
	await shot("bench")

func _orchard() -> void:
	await light("rope_orchard")
	await turn(-9.4)
	await tap("cutting")
	await turn_away_check()
	await tap("bed_b")
	await shot("planted")
	await tap("rope_orchard")
	await turn(-13.4)
	await wait(1.0)
	await shot("grown")
	await go(Vector2(-4.6, -0.4))
	await at("on the terrace", func() -> bool: return night.land.on_terrace(night.keeper.at))
	await wait(1.5)
	await shot("terrace")
	said("scale")
	await tap("tin")
	said("tin_under")
	await tap("pin")
	said("pin_level")
	await tap("rope_terrace")
	await turn(-0.4)                           # the wrong half
	await wait(1.0)
	said("scale_down")
	await shot("scales-wrong")
	await turn(-7.2)
	await wait(2.0)
	said("scale_up")
	await shot("scales-half")
	await tap("tin")
	said("tin_dark")
	await tap("rope_terrace")
	await turn(-3.6)
	await wait(1.5)
	said("scale_back")
	await shot("scales-level")
	await turn(-7.2)
	await tap("pin")
	said("pinned")
	await tap("rope_terrace")
	await turn(-1.2)
	await wait(1.0)
	await shot("scales-pinned")
	await tap("tin")
	await letter("markos")
	await go(Vector2(-7.8, 0.6))
	await at("down again", func() -> bool: return not night.land.on_terrace(night.keeper.at))

func turn_away_check() -> void:            # a cutting withers outside the light
	await go(Vector2(-14.0, 0.2))
	await wait(3.0)
	said("withered")
	await at("empty handed", func() -> bool: return night.carrying == "")
	await tap("cutting")

func _cafe() -> void:
	await light("rope_cafe")
	await tap("cafe_door")
	said("cafe_locked")
	for k in 2:
		await tap("slate")
		await letter("slate")
		await letter("slate-mine")
		await tap("rope_cafe")
		await turn(-1.5)
		if k == 0: await shot("half")
		await turn(3.1)
		said("answered")
	await tap("pot")
	await shot("key")
	await tap("cafe_door")
	await go(Vector2(3.6, -2.3))
	await at("in the coffee house", func() -> bool: return night.land.in_cafe(night.keeper.at))
	await wait(2.0)
	await shot("inside")
	await tap("list")
	said("counter")
	await go(Vector2(3.05, 0.9))
	await tap("rope_cafe")
	await turn(0.2)                            # too far: the paper is in the dark as well
	await wait(1.0)
	await go(Vector2(3.6, -2.3))
	await tap("list")
	said("list_dark")
	await go(Vector2(3.05, 0.9))
	await tap("rope_cafe")
	await turn(1.6)
	await wait(1.0)
	await shot("counter")
	await go(Vector2(3.6, -2.3))
	await go(Vector2(5.5, -2.6))
	await shot("flap")
	await tap("list")
	await letter("stratis")
	await tap("coffee")
	await go(Vector2(3.05, 0.9))
	await at("outside", func() -> bool: return not night.land.in_cafe(night.keeper.at))

func _school() -> void:
	await light("rope_school")
	await turn(13.8)
	for i in 3: await tap("cart")
	said("cart_there")
	await shot("cart")
	await tap("rope_school")
	await turn(10.8)
	await shot("dark")
	await go(Vector2(16.7, -2.15))
	await at("in the school", func() -> bool: return night.land.in_school(night.keeper.at))
	await wait(1.5)
	await shot("inside")
	await tap("rope_class")
	await turn(17.2)
	await shot("class")
	await tap("board")
	await letter("anthi")
	await tap("rope_class")
	await turn(11.0)
	await go(Vector2(14.0, 1.6))
	await at("outside", func() -> bool: return not night.land.in_school(night.keeper.at))

func _cove(way: String) -> void:
	await wait(3.0)
	await shot("cove")
	if way == "chapel":
		await light("chapel")
		await turn(8.6)
		await shot("low")
		await go(Vector2(8.6, 0.6))
		await shot("bed")
		await go(Vector2(10.6, -1.6))
		await at("on the middle rock", func() -> bool: return night.on_rock(night.keeper.at) == "middle")
		await tap("middle")
		await turn(14.6)
		await wait(2.0)
		said("log_down")
		await shot("log-down")
		await turn(5.6)
		await wait(2.5)
		said("log_held")
		await shot("log-held")
		await go(Vector2(18.0, -0.6))
		said("log_held")
		await tap("middle")
		await turn(11.9)
		await wait(2.5)
		said("log_ramp")
		await shot("log-ramp")
		if by != "": stroll(Vector2(18.0, -0.4))
		else: night.go_to(Vector2(18.0, -0.4))
		await until(func() -> bool: return night.keeper.at.x > 13.8 and night.land.on_log(night.keeper.at), "on the log")
		await shot("on-the-log")
		await still()
		await at("on the chapel rock", func() -> bool: return night.on_rock(night.keeper.at) == "chapel_top")
		await shot("chapel")
		await tap("chapel_top")
		await turn(21.3)
		await go(Vector2(20.6, -2.9))
		await wait(1.5)
		await shot("inside")
		await tap("votive")
		await tap("note")
		await letter("note")
		await tap("bench")
	else:
		await light("boat")
		await turn(-8.6)
		await shot("low")
		await go(Vector2(-9.2, -1.1))                  # aboard too early: it rises far from the rock
		await tap("raft")
		await turn(-15.8)
		await wait(2.0)
		said("raft_far")
		await shot("raft-far")
		await turn(-8.6)
		await wait(2.0)
		await go(Vector2(-7.6, 0.4))
		for k in 2:
			await tap("push")
			await until(func() -> bool: return night.state == Night.PLAY, "the push")
			await shot("push%d" % k)
		await go(Vector2(-11.2, -1.1))
		await at("on the raft", func() -> bool: return night.land.on_raft(night.keeper.at))
		await shot("raft")
		await tap("raft")
		await turn(-15.8)
		await wait(2.5)
		await shot("raft-up")
		await go(Vector2(-13.4, -1.2))
		await at("on the rock", func() -> bool: return night.on_rock(night.keeper.at) == "ledge")
		await tap("letter")
		await letter("letter")
		await tap("deck")
	await wait(3.0)
	await shot("sit")

func _rock() -> void:
	await until(func() -> bool: return night.state == Night.PLAY, "the small light")
	await wait(3.0)
	await shot("shore")
	await tap("slate")
	await letter("slate0")
	await letter("slate1")
	await tap("jug")
	await go(Vector2(-4.0, 0.4))              # out of the light it withers
	await wait(2.0)
	said("withered")
	await tap("shore")
	await turn(8.4)                            # the slate stays in the dark for a day
	await wait(1.0)
	await shot("low")
	await turn(1.0)
	said("answered")
	await wait(6.0)
	said("r_empty")
	await shot("empty")
	await tap("slate")
	await letter("slate2")
	await tap("shore")
	await turn(9.0)
	await tap("boat")
	await tap("jug")
	await shot("cut")
	await tap("boat")
	said("r_planted")
	await shot("planted")
	await tap("shore")
	await turn(1.5)
	await wait(6.0)
	said("r_far")
	await shot("far")
	await turn(9.8)
	await go(Vector2(16.2, 0.2))
	said("r_high")
	for i in 2: await tap("boat")
	said("r_there")
	await shot("there")
	await go(Vector2(12.9, -1.3))
	await at("on the ledge", func() -> bool: return night.where(night.keeper.at) == "ledge")
	await shot("ledge")
	await tap("ledge")
	await turn(5.0)
	await wait(7.0)
	said("r_tree")
	await shot("tree")
	if by != "": stroll(Vector2(16.4, 0.2))
	else: night.go_to(Vector2(16.4, 0.2))
	await until(func() -> bool: return night.keeper.at.x > 13.9 and night.land.in_boat(night.keeper.at), "in the tree")
	await shot("climb")
	await still()
	await at("on the rock", func() -> bool: return night.where(night.keeper.at) == "cliff")
	await wait(1.0)
	await shot("cliff")
	await tap("crank")
	await wait(1.5)
	await shot("crank")

func _last(way: String) -> void:
	await tap("tower")
	await tap("rope_a")
	await wait(1.6)
	await shot("ring")
	if way != "home":
		await turn({harbour = -9.0, sea = 14.0}[way])
		await wait(1.0)
		await shot("turning")
	await turn({home = 5.0, harbour = -18.0, sea = 24.0}[way])
	await wait(1.5)
	await shot("aim")
	said("l_" + way)
	if by != "": await press("ok")
	else: night._choose()
	await until(func() -> bool: return night.state != Night.KINDLING, "lit")
	await shot("lit")
	match way:
		"home":
			await go(Vector2(6.2, -2.2))
			await at("inside", func() -> bool: return night.land.in_room(night.keeper.at))
			await tap("chair")
			await wait(3.0)
			await shot("sit")
		"harbour":
			var k := 0
			var came_back := false
			while night.state == Night.PLAY and not failed and k < 80:
				var back: bool = night.sail <= night.STOP_AT and not night.said.has("together")
				if back and not came_back:
					await wait(2.0)
					said("b_last")
					await shot("ten")
					await close_and_open()
				var aim: float = night.boats[night.LAST].position.x - 0.8 if back else maxf(-34.0, night.sail - 1.2)
				if by != "": await turn(aim)
				else: night._turn(aim)
				await wait(1.0)
				if back and not came_back: await shot("the-last")
				came_back = came_back or back
				if k % 6 == 0: await shot("sail")
				k += 1
			await wait(4.0)
			await shot("past")
		"sea":
			await until(func() -> bool: return night.ui.thought_key == "s_wait", "silence")
			await shot("silence")
			await until(func() -> bool: return night.searching, "the search")
			await wait(1.5)
			await shot("search")
			for k in night.FAR_ONES.size():
				var far: float = night._screen_x(night.answers[night.FAR_ONES[k]].position)
				var best := 0.0
				var least := 9.0
				for i in 60:
					var x := lerpf(night.beam.min_x, night.beam.max_x, i / 59.0)
					var off := absf(night._screen_x(Vector3(x, 0, night.far_track(x))) - far)
					if off < least:
						least = off
						best = x
				if by != "": await turn(best)
				else: night._turn(best)
				await until(func() -> bool: return night.found > k, "far light %d" % k, 12)
				if k == 0: said("s_one")
				await wait(0.8)
				await shot("far%d" % k)
				await close_and_open()
				if resume: await wait(4.0)          # the camera comes back from the title
			await until(func() -> bool: return night.ui.thought_key == "s_eleven", "eleven lights", 90)
			await wait(1.0)
			await shot("eleven")
