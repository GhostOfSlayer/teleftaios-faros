extends SceneTree
## Films one scene of the trailer out of the game itself, picture by picture. tools/trailer.sh runs them all and puts them together.
## Run: xvfb-run ... godot --path game --rendering-driver opengl3 --fixed-fps 30 --script ../tools/trailer.gd -- scene=1 out=/tmp/t size=1280x720 [every=10]

const SCENES := {
	"1": {night = 1, secs = 5.0, from = [Vector3(1.0, 3.6, -1.5), 25.0, 0.20], to = [Vector3(1.6, 3.0, -1.5), 20.0, 0.23]},
	"2": {night = 1, secs = 8.6, from = [Vector3(3.4, 2.4, -1.5), 18.0, 0.30], to = [Vector3(5.0, 2.3, -1.6), 13.0, 0.30], sweep = [5.3, 5.3]},
	"3": {night = 2, place = "cafe", secs = 5.2, from = [Vector3(0.6, 1.5, -1.2), 13.0, 0.36], to = [Vector3(3.0, 1.6, -1.6), 11.0, 0.33], sweep = [-1.6, 3.1], at = Vector2(-1.4, 1.4)},
	"4": {night = 1, place = "home", secs = 5.0, from = [Vector3(7.5, 2.5, -3.4), 6.2, 0.26], to = [Vector3(7.8, 2.4, -3.6), 4.9, 0.22], sweep = [7.4, 7.4], at = Vector2(5.5, -1.3)},
	"5": {night = 3, place = "chapel", secs = 5.5, from = [Vector3(8.0, -0.4, -0.6), 14.0, 0.52], to = [Vector3(8.6, -0.7, -0.6), 9.5, 0.42], sweep = [8.6, 8.6], at = Vector2(6.0, 0.4), walk = Vector2(8.9, 0.7)},
	"6": {night = 2, place = "school", secs = 5.0, from = [Vector3(15.5, 1.6, -1.6), 16.0, 0.36], to = [Vector3(16.0, 1.6, -1.8), 13.0, 0.33], burn = true, at = Vector2(12.0, 1.8)},
	"7": {night = 1, place = "home", secs = 6.6, from = [Vector3(2.4, 3.4, -1.5), 19.0, 0.26], to = [Vector3(2.0, 4.4, -1.5), 25.0, 0.18], sweep = [5.4, 5.4], dawn = true, at = Vector2(-4.6, 1.0)},
}

class Eye extends Node:                       # after the night has moved its camera, this one has the last word
	var night: Night
	var s := {}
	var k := 0.0
	func _process(_dt: float) -> void:
		var e := smoothstep(0.0, 1.0, k)
		var f: Vector3 = (s.from[0] as Vector3).lerp(s.to[0], e)
		var pitch := lerpf(s.from[2], s.to[2], e)
		night.cam.fov = 46.0
		night.cam.position = f + Vector3(0, sin(pitch), cos(pitch)) * lerpf(s.from[1], s.to[1], e)
		night.cam.look_at(f)
		night.cam.v_offset = 0.0
		night.ui.visible = false
		if s.has("sweep"):
			night.beam.move_to(lerpf(s.sweep[0], s.sweep[1], smoothstep(0.08, 0.85, k)))
			night.rope_target = night.beam.x
			night.beam.apply()

var a := {scene = "1", out = "/tmp/trailer", size = "1280x720", every = "1"}

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	for s in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	root.size = Vector2i(int(a.size.get_slice("x", 0)), int(a.size.get_slice("x", 1)))
	var s: Dictionary = SCENES[a.scene]
	Save.keep = false
	Save.loaded = true
	Save.night = s.night
	Save.unlocked = 4
	Save.rewind(s.night)
	RenderingServer.render_loop_enabled = false        # only the pictures that are kept are drawn; needs --fixed-fps
	for k: String in ["beam_on", "beam_aim", "dawn"]: RenderingServer.global_shader_parameter_set(k, 0.0)
	var night: Night = load("res://scripts/night%d.gd" % s.night).new()
	root.add_child(night)
	night.steady = true
	var eye := Eye.new()
	eye.night = night
	eye.s = s
	eye.process_priority = 100
	root.add_child(eye)
	night.state = Night.PLAY
	if s.has("at"): night.keeper.place(s.at, PI * 0.9)
	if s.has("place"):
		var p: Dictionary = night.places.get(s.place, {})
		if not p.is_empty():
			night.beam.min_x = p.lo
			night.beam.max_x = p.hi
			night.beam.move_to(p.start)
		if not s.has("burn"):
			night.active = s.place if not p.is_empty() else ""
			night.beam.on = 1.0
			night.set_lamp(1.25)
	await create_timer(3.0).timeout
	if a.scene == "2":
		night.call("kindle")
		await create_timer(4.1).timeout
	if s.has("burn"):
		night._burn(s.place, night.ropes.find_key(s.place), false)
		night.showing = false
		await create_timer(1.3).timeout
	if s.has("walk"): night.go_to(s.walk)
	var frames := int(s.secs * 30.0)
	for i in frames:
		eye.k = float(i) / (frames - 1)
		if s.has("dawn"): night._set_dawn(smoothstep(0.05, 0.9, eye.k))
		var keep := i % int(a.every) == 0
		RenderingServer.render_loop_enabled = keep
		if keep:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s-%04d.jpg" % [a.out, a.scene, i], 0.95)
		else: await process_frame
	quit()
