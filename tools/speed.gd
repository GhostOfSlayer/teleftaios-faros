extends SceneTree
## How long one picture of a night takes, at every quality of Night._draw_at. Only for comparing versions on the same machine.
##   xvfb-run -a -s "-screen 0 1700x1700x24" godot --path game --rendering-driver opengl3 --script ../tools/speed.gd -- size=1280x720 [night=2 place=cafe x=3 at=-1,3] [small=1] [n=8]
## night=4r is the rock. Also prints how many triangles the picture has.
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var a := {size = "1280x720", small = "", n = "8", night = "1", place = "", x = "6.5", at = "-1,1.75"}
	for s in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	root.size = Vector2i(int(a.size.get_slice("x", 0)), int(a.size.get_slice("x", 1)))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Save.keep = false
	Save.loaded = true
	Save.night = int(a.night[0])
	Save.unlocked = 4
	Save.rewind(Save.night)
	Save.crank = a.night == "4"
	for k: String in ["beam_on", "beam_aim", "dawn"]: RenderingServer.global_shader_parameter_set(k, 0.0)
	var night: Night = load("res://scripts/night%s.gd" % ("4_rock" if a.night == "4r" else a.night)).new()
	if "small_pictures" in night: night.set("small_pictures", a.small != "")
	root.add_child(night)
	night.steady = true
	night.state = Night.PLAY
	if a.place != "":
		night.active = a.place
		night.places[a.place].paid = true
		night.beam.min_x = night.places[a.place].lo
		night.beam.max_x = night.places[a.place].hi
	night.beam.move_to(float(a.x))
	night.rope_target = float(a.x)
	night.keeper.place(Vector2(float(a.at.get_slice(",", 0)), float(a.at.get_slice(",", 1))), 0.0)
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
	print("night ", a.night, " ", out, "   ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k triangles, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " calls")
	quit()
