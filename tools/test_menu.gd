extends SceneTree
## The menu of the computer version, by keys alone: every page, every button, and the progress code.
## Run: godot --headless --path game --script ../tools/test_menu.gd [-- shots=DIR size=1600x900 el]

var bad := 0
var shots := ""

func _init() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("WRONG: ", what)

func press(k: int) -> void:
	for on: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = on
		Input.parse_input_event(e)
		for i in 3: await process_frame

func shot(what: String) -> void:
	if shots == "": return
	RenderingServer.render_loop_enabled = true
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/menu-%s.jpg" % [shots, what], 0.88)
	RenderingServer.render_loop_enabled = false

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): shots = a.substr(6)
		elif a.begins_with("size="): root.size = Vector2i(int(a.substr(5).get_slice("x", 0)), int(a.get_slice("x", 1)))
		elif a.begins_with("text="): Shell.size = float(a.substr(5))
		elif a in ["en", "el"]: Texts.lang = a
	Save.keep = false                          # nothing of this may reach the player's file
	Save.loaded = true
	RenderingServer.render_loop_enabled = shots == ""      # needs --fixed-fps 60, see play_through.gd
	# the code
	Save.become({unlocked = 3.0, lit = ["home", "cafe", "school"], ever = ["home"], endings = [], crank = false, mid = {night = 3, lit = ["home"], at = [1.5, 2.0]}})
	var text := Save.code()
	var back: Variant = Save.read_code("  " + text + "\n")
	check(back is Dictionary, "its own code is read back")
	Save.become({})
	check(Save.unlocked == 1 and Save.lit.is_empty() and Save.mid.is_empty(), "erased")
	Save.become(back)
	check(Save.unlocked == 3 and Save.lit == (["home", "cafe", "school"] as Array[String]) and int(Save.mid.night) == 3 and Save.night == 3, "taken in")
	# as the page of the browser writes it
	var web := Marshalls.utf8_to_base64('{"game":"faros","save":{"unlocked":4,"lit":["home"],"ever":[],"endings":["sea"],"crank":true,"mid":{}}}')
	check(Save.read_code(web) is Dictionary, "a code from the browser")
	for t: String in ["", "abc", "!!!", Marshalls.utf8_to_base64('{"game":"other"}'), Marshalls.utf8_to_base64('{"game":"faros","save":{"unlocked":9,"lit":[],"ever":[],"endings":[]}}'), Marshalls.utf8_to_base64('{"game":"faros","save":{"unlocked":2,"lit":"x","ever":[],"endings":[]}}'), Marshalls.utf8_to_base64("[1,2,3]                 ")]:
		check(Save.read_code(t) == null, "refused: " + t)
	Save.become({unlocked = 4.0})
	if shots == "": print("web code for menu.js: ", text)
	# the pages
	var n: Night = load("res://scripts/night2.gd").new()
	root.add_child(n)
	var m: CanvasLayer = load("res://scripts/desktop_menu.gd").new()
	root.add_child(m)
	await create_timer(3.0).timeout
	await shot("title")
	await press(KEY_RIGHT)
	check(root.gui_get_focus_owner() == n.ui.nights.get_child(0), "the arrows find the nights on the title")
	await shot("title-keys")
	await press(KEY_ESCAPE)
	check(paused and m.page == "main", "Esc opens it")
	await shot("main")
	for p: String in ["settings", "progress", "controls", "again", "erase", "load"]:
		m.show_page(p)
		await process_frame
		check(m.rows.get_combined_minimum_size().y <= root.get_visible_rect().size.y, p + " fits the screen: %d of %d" % [m.rows.get_combined_minimum_size().y, root.get_visible_rect().size.y])
		check(root.gui_get_focus_owner() != null, p + " can be used with keys")
		# down through all of it and back to where it began
		var seen := {}
		for i in 14:
			var o := root.gui_get_focus_owner()
			check(m.rows.is_ancestor_of(o), p + ": the keys stay in the menu")
			seen[o] = true
			await press(KEY_DOWN)
		var all: Array = m.rows.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.focus_mode == Control.FOCUS_ALL)
		check(seen.size() == all.size(), "%s: %d of %d reached" % [p, seen.size(), all.size()])
		await shot(p)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check(not paused, "Esc closes it")
	await press(KEY_ENTER)
	print("the menu is as it should be" if bad == 0 else "%d things are wrong" % bad)
	quit(int(bad > 0))
