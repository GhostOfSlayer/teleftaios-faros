extends SceneTree
## Turns the Blender export (meshes.bin + meshes.json) into Godot meshes.
## Run: godot --headless --path game --script ../tools/import_meshes.gd -- DIR

func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/meshes.json"))
	var bin := FileAccess.get_file_as_bytes(dir + "/meshes.bin")
	var origins := {}
	for m: Dictionary in info.meshes:
		var n := int(m.count)
		var o := int(m.offset)
		var pos := bin.slice(o, o + n * 12).to_vector3_array()
		var nor := bin.slice(o + n * 12, o + n * 24).to_vector3_array()
		var rgba := bin.slice(o + n * 24, o + n * 28)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in range(0, n, 3):
			for k: int in [0, 2, 1]:  # Godot's front faces are clockwise
				var i := t + k
				st.set_color(Color8(rgba[i * 4], rgba[i * 4 + 1], rgba[i * 4 + 2], rgba[i * 4 + 3]))
				st.set_normal(nor[i])
				st.add_vertex(pos[i])
		st.index()
		var mesh := st.commit(null, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		ResourceSaver.save(mesh, "res://models/%s.res" % m.name, ResourceSaver.FLAG_COMPRESS)
		origins[m.name] = m.origin
	var f := FileAccess.open("res://models/origins.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({origins = origins, lamp = info.lamp, station_a = info.station_a, station_b = info.station_b}, "  "))
	quit()
