extends SceneTree
## How long one picture of night 1 takes, at every quality of Night._draw_at. Only for comparing versions on the same machine.
##   xvfb-run -a -s "-screen 0 1700x1700x24" godot --path game --rendering-driver opengl3 --script ../tools/speed.gd -- size=1280x720 [small=1] [n=8]
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var a := {size = "1280x720", small = "", n = "8"}
	for s in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	root.size = Vector2i(int(a.size.get_slice("x", 0)), int(a.size.get_slice("x", 1)))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Save.keep = false
	Save.loaded = true
	Save.night = 1
	Save.rewind(1)
	for k: String in ["beam_on", "beam_aim", "dawn"]: RenderingServer.global_shader_parameter_set(k, 0.0)
	var night: Night = load("res://scripts/night1.gd").new()
	if "small_pictures" in night: night.set("small_pictures", a.small != "")
	root.add_child(night)
	night.steady = true
	night.state = Night.PLAY
	night.beam.move_to(6.5)
	night.rope_target = 6.5
	night.keeper.place(Vector2(-1, 1.75), 0.0)
	night.beam.on = 1.0
	night.set_lamp(1.25)
	night.set_wake(2.0)
	for i in 3: await process_frame
	var out := "%s%s ms a picture:" % [a.size, " phone pictures" if a.small != "" else ""]
	for q in 5:
		night._draw_at(q)
		for i in 2: await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec()
		for i in int(a.n): await RenderingServer.frame_post_draw
		out += "  q%d %.0f" % [q, (Time.get_ticks_usec() - t) / 1000.0 / int(a.n)]
	print(out)
	quit()
