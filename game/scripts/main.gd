extends Node
## Opens the night that is to be played.

const NIGHTS: Array[GDScript] = [preload("night1.gd"), preload("night2.gd"), preload("night3.gd"), preload("night4.gd")]

const ROCK := preload("night4_rock.gd")      # the last night begins here, until the crank is found


func _ready() -> void:
	if OS.has_feature("web"):
		var h := str(JavaScriptBridge.eval("location.hash"))
		if h.begins_with("#test") and not Save.loaded:
			Save.keep = false
			Save.start()
			if h == "#test-4b":                    # the last night with the crank already in hand
				Save.unlocked = 4
				Save.night = 4
				Save.crank = true
			elif h.length() == 7 and h[5] == "-" and h[6].is_valid_int():
				Save.unlocked = int(h[6])
				Save.night = Save.unlocked
		elif h.length() == 2 and h[1] in "234" and not Save.loaded:      # .../#2 opens the second night at once
			Save.start()
			Save.unlocked = maxi(Save.unlocked, int(h[1]))
			Save.night = int(h[1])
			Save.store()
	Save.start()
	Shell.start(get_tree())
	Save.rewind(Save.night)
	RenderingServer.global_shader_parameter_set("beam_on", 0.0)
	RenderingServer.global_shader_parameter_set("beam_aim", 0.0)
	RenderingServer.global_shader_parameter_set("dawn", 0.0)
	add_child(ROCK.new() if Save.night == 4 and not Save.crank else NIGHTS[Save.night - 1].new())
	if not Shell.web():
		add_child(preload("update.gd").new())


## The computer version has no web menu around it, so two keys stand in for it.
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if Shell.web() or not k.pressed or k.echo:
		return
	if k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif k.keycode == KEY_L or k.physical_keycode == KEY_L:
		Save.set_lang("en" if Texts.lang == "el" else "el")
		get_tree().call_group("faros_ui", "restyle")
