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
	if Save.mid.is_empty() or int(Save.mid.night) != Save.night:
		Save.mid = {}
		Save.rewind(Save.night)
	RenderingServer.global_shader_parameter_set("beam_on", 0.0)
	RenderingServer.global_shader_parameter_set("beam_aim", 0.0)
	RenderingServer.global_shader_parameter_set("dawn", 0.0)
	var rock: bool = Save.night == 4 and not Save.crank
	await Film.bring(Film.OF_NIGHT[5 if rock else Save.night], self)
	add_child(ROCK.new() if rock else NIGHTS[Save.night - 1].new())
	if Shell.web():                                # the next one comes while this one is played
		get_tree().create_timer(25.0).timeout.connect(func() -> void: Film.bring(Film.OF_NIGHT[[2, 3, 5, 4][Save.night - 1] if not rock else 4], self, false))
	if not Shell.web():
		add_child(preload("desktop_menu.gd").new())
		# a moment of running game shows that a downloaded update works
		get_tree().create_timer(1.0).timeout.connect(preload("updates.gd").confirm)

