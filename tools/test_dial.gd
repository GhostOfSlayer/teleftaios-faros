extends SceneTree
## Two things the playtesters of 2.0 found: a tap on the arrows of the dial turns the light and he stays at the rope,
## and the oil and the ? never lie over the burning lamp.   godot --headless --fixed-fps 60 --path game --script ../tools/test_dial.gd

var bad := 0

func _init() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("ok  " if ok else "BAD ", what)

func _run() -> void:
	Save.keep = false
	Save.loaded = true
	Save.night = 1
	Save.rewind(1)
	for s: Vector2i in [Vector2i(1600, 900), Vector2i(780, 1688)]:
		root.size = s
		for k: String in ["beam_on", "beam_aim", "dawn"]: RenderingServer.global_shader_parameter_set(k, 0.0)
		var n: Night = load("res://scripts/night1.gd").new()
		root.add_child(n)
		n.steady = true
		n.state = Night.PLAY
		n.revealed = true
		n.ui.drops_a = 1.0
		n.beam.move_to(3.0)
		n.rope_target = 3.0
		n.set_lamp(1.25)
		n.beam.on = 1.0
		n.keeper.place(Vector2(-1.5, 1.0), 0.0)
		n.hold_rope_quiet("rope_a")
		await create_timer(2.0, false).timeout
		var size := root.get_visible_rect().size
		var wide := Ui.wide(size)
		for side: float in [1.0, -1.0]:
			var was := n.rope_target
			var at := Vector2(size.x / 2.0 + side * (20.0 if wide else 62.0), size.y - (37.0 if wide else 128.0))
			for down: bool in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = at
				n._unhandled_input(e)
			await create_timer(1.5, false).timeout
			_check(signf(n.rope_target - was) == side and n.at_rope == "rope_a", "%s: arrow %s turns the light from %.1f to %.1f, he holds %s" % [s, ">" if side > 0 else "<", was, n.rope_target, n.at_rope])
		for x: float in [-4.0, 0.0, 3.0, 7.0]:
			n.beam.move_to(x)
			n.rope_target = x
			await create_timer(3.0, false).timeout
			var lamp: Vector2 = n.ui.lamp_at
			var r := Rect2(n.ui.corner + Vector2(20, 20), Vector2(290, 100))
			_check(not lamp.is_finite() or lamp.distance_to(lamp.clamp(r.position, r.end)) > 55.0, "%s: light at %.0f, lamp at %s, oil and ? at %s" % [s, x, lamp.round() if lamp.is_finite() else "nowhere", r.position.round()])
			for lang: String in ["el", "en"]:              # and the words end before the oil begins
				Texts.lang = lang
				n.ui.say("rope", 6.0)
				await create_timer(1.2, false).timeout
				var words: Rect2 = n.ui.thought.get_global_rect()
				_check(n.ui.thought.modulate.a > 0.5 and not words.intersects(Rect2(n.ui.corner + Vector2(20, 20), Vector2(290, 100))), "%s: light at %.0f, words (%s) at %s" % [s, x, lang, words])
				n.ui.hush()
				await create_timer(1.0, false).timeout
		_check(n.parts.has("cat") and n.parts.cat.is_visible_in_tree(), "%s: the cat is on its stone" % s)
		n.queue_free()
		await process_frame
	print("all well" if bad == 0 else "%d wrong" % bad)
	quit(1 if bad else 0)
