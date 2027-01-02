extends SceneTree
## Takes pictures of any corner of any night, to see it from near without playing up to it.
## Run: xvfb-run -a -s "-screen 0 1700x1700x24" godot --path game --rendering-driver opengl3 --fixed-fps 60 \
##   --script ../tools/look.gd -- night=2 place=cafe x=3 at=3,-2 cam=3,1.4,-3,7 size=1600x900 out=/tmp/look.jpg
## place: which jar burns. x: where the light stands. at: the keeper. cam: what is looked at, and from how far.
## final=home,cafe (night 4): the last picture, with the lamps of these places. choice: home, harbour or sea.
## land=sealed,planted: these facts of the night are true. old=1: the plain models a browser falls back to without a connection.
## pitch, dawn, wake, wait (seconds of play before it), face, zero=1 (no light). tap=x,y;x,y (dots of the picture). moment=N: N pictures of the place being lit.

var a := {night = "1", place = "", x = "", at = "", cam = "", pitch = "", dawn = "0", wake = "2", wait = "4", face = "", zero = "", size = "1600x900", out = "/tmp/look.jpg", moment = "0", crank = "1", every = "0.7", hold = "", sit = "", state = "", tap = "", final = "", choice = "", old = "", land = ""}
var night: Night

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	for s in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	root.size = Vector2i(int(a.size.get_slice("x", 0)), int(a.size.get_slice("x", 1)))
	Save.keep = false
	Save.loaded = true
	Save.night = int(a.night)
	Save.unlocked = 4
	Save.rewind(Save.night)
	Save.crank = a.crank == "1"
	Film.off = a.old != ""
	RenderingServer.render_loop_enabled = false
	for k: String in ["beam_on", "beam_aim", "dawn"]: RenderingServer.global_shader_parameter_set(k, 0.0)
	night = load("res://scripts/night%s.gd" % ("4_rock" if a.night == "4" and a.crank == "0" else a.night)).new()
	root.add_child(night)
	night.steady = true
	night.start_music()
	for c: CanvasItem in [night.ui.title, night.ui.sub, night.ui.tap, night.ui.nights, night.ui.fresh, night.ui.veil]: c.visible = false
	night.state = Night.PLAY
	var beam := night.beam
	if a.place != "":
		night.active = a.place if night.places.has(a.place) else ""
		if night.active != "":
			var p: Dictionary = night.places[a.place]
			p.paid = true
			beam.min_x = p.lo
			beam.max_x = p.hi
			beam.move_to(p.start)
	if a.x != "": beam.move_to(float(a.x))
	for t: String in a.land.split(",", false): night.land.set(t, true)
	night.rope_target = beam.x
	if a.at != "": night.keeper.place(_v2(a.at), float(a.face) if a.face != "" else 0.0)
	if a.hold != "": night.hold_rope_quiet(a.hold)
	if int(a.moment) > 0:
		await _wait(1.0)
		if a.night == "1": night.kindle()
		elif a.place != "" and night.places.has(a.place): night._burn(a.place, night.ropes.find_key(a.place), false)
		else:
			beam.on = 0.0
			night.state = Night.KINDLING
			var tw := night.create_tween()
			tw.tween_method(night.set_lamp, 0.0, 1.25, 0.5)
			night.awaken(tw)
		if a.night == "1": await _wait(5.8)
		for i in int(a.moment):
			await _wait(float(a.every))
			await _shot(a.out.replace(".jpg", "-%02d.jpg" % i))
	else:
		beam.on = 0.0 if a.zero != "" else 1.0
		night.set_lamp(0.0 if a.zero != "" else 1.25)
		night.set_wake(float(a.wake))
		if float(a.dawn) > 0.0: night._set_dawn(float(a.dawn))
		if a.choice != "":
			night.choice = a.choice
			night.revealed = true
		if a.final != "":
			for p: String in ["home", "orchard", "cafe", "school", "chapel", "boat"]: if not Save.lit.has(p): Save.lit.append(p)
			night._from_the_sea()
			beam.on = 0.0
			night.set_lamp(0.0)
			for p: String in a.final.split(",", false): night.lamps[p] = 1.0
		await _wait(float(a.wait))
		for t: String in a.tap.split(";", false):          # then he goes where these dots of the picture say
			night._tap(_v2(t) * root.get_visible_rect().size / Vector2(root.size))
			for i in 4:
				await _wait(1.0)
				print("tap ", t, " -> ", night.keeper.at, " height ", night.keeper.position.y)
		await _shot(a.out)
	quit()

func _v2(s: String) -> Vector2:
	return Vector2(float(s.get_slice(",", 0)), float(s.get_slice(",", 1)))

func _wait(s: float) -> void:
	await create_timer(s, false).timeout

func _shot(to: String) -> void:
	if a.cam != "":
		var c: PackedFloat64Array = a.cam.split_floats(",")
		var pitch := float(a.pitch) if a.pitch != "" else 0.3
		night.cam.position = Vector3(c[0], c[1], c[2]) + Vector3(0, sin(pitch), cos(pitch)) * c[3]
		night.cam.look_at(Vector3(c[0], c[1], c[2]))
		night.cam.v_offset = 0.0
		night.set_process(false)
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(to, 0.92)
	RenderingServer.render_loop_enabled = false
	night.set_process(true)
