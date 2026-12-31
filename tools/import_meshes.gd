extends SceneTree
## Turns a Blender export (meshes.bin + meshes.json) into Godot meshes.
## Run: godot --headless --path game --script ../tools/import_meshes.gd -- DIR NAME   (saves to game/models/NAME)

func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var out: String = "res://models/" + OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/meshes.json"))
	var bin := FileAccess.get_file_as_bytes(dir + "/meshes.bin")
	var origins := {}
	for m: Dictionary in info.meshes:
		var n := int(m.count)
		var o := int(m.offset)
		var pos := bin.slice(o, o + n * 12).to_vector3_array()
		var nor := bin.slice(o + n * 12, o + n * 24).to_vector3_array()
		var rgba := bin.slice(o + n * 24, o + n * 28)
		var air := bin.slice(o + n * 28, o + n * 36).to_float32_array()      # how much it moves in the wind, height above its root if it sprouts
		var rise := bin.slice(o + n * 36, o + n * 44).to_float32_array()     # when its piece gets up, and how high the piece reaches
		var past: bool = m.name.begins_with("past")
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in range(0, n, 3):
			for k: int in [0, 2, 1]:  # Godot's front faces are clockwise
				var i := t + k
				st.set_color(Color8(rgba[i * 4], rgba[i * 4 + 1], rgba[i * 4 + 2], rgba[i * 4 + 3]))
				st.set_normal(nor[i])
				st.set_uv(Vector2(air[i * 2], air[i * 2 + 1]))
				if past: st.set_uv2(Vector2(rise[i * 2], rise[i * 2 + 1]))
				st.add_vertex(pos[i])
		st.index()
		var mesh := st.commit(null, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		ResourceSaver.save(mesh, "%s/%s.res" % [out, m.name], ResourceSaver.FLAG_COMPRESS)
		origins[m.name] = m.origin
	info.erase("meshes")
	info.origins = origins
	var f := FileAccess.open(out + "/origins.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "  "))
	quit()
