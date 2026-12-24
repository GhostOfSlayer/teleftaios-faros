extends Node
## Opens the night that is to be played.

const NIGHTS: Array[GDScript] = [preload("night1.gd"), preload("night2.gd"), preload("night3.gd"), preload("night4.gd")]


func _ready() -> void:
	if OS.has_feature("web"):
		var h := str(JavaScriptBridge.eval("location.hash"))
		if h.begins_with("#test") and not Save.loaded:
			Save.keep = false
			Save.start()
			if h.length() == 7 and h[5] == "-" and h[6].is_valid_int():
				Save.unlocked = int(h[6])
				Save.night = Save.unlocked
		elif h.length() == 2 and h[1] in "234" and not Save.loaded:      # .../#2 opens the second night at once
			Save.start()
			Save.unlocked = maxi(Save.unlocked, int(h[1]))
			Save.night = int(h[1])
			Save.store()
	Save.start()
	Save.rewind(Save.night)
	RenderingServer.global_shader_parameter_set("beam_on", 0.0)
	RenderingServer.global_shader_parameter_set("beam_aim", 0.0)
	RenderingServer.global_shader_parameter_set("dawn", 0.0)
	add_child(NIGHTS[Save.night - 1].new())
