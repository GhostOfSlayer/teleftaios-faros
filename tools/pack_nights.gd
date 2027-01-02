extends SceneTree
## For the browser: the picture of each night in a file of its own, fetched when that night is about to begin. See Film.bring.
## Run: godot --headless --path game --script ../tools/pack_nights.gd -- /abs/web

func _init() -> void:
	var to := OS.get_cmdline_user_args()[0]
	for n: String in Film.LATER:
		var from := Film.DIR + n + "/"
		if not DirAccess.dir_exists_absolute(from): continue
		var p := PCKPacker.new()
		p.pck_start(to + "/film_%s.pck" % n)
		for f in DirAccess.get_files_at(from):
			if f.get_extension() in ["pic", "bin", "json"]: p.add_file(from + f, from + f)
		p.flush()
		print("film_", n, ".pck ", FileAccess.open(to + "/film_%s.pck" % n, FileAccess.READ).get_length() / 1024, " KB")
	quit()
