extends SceneTree
## Turns what blender/film/compose.py wrote into the small form the game reads: the vertices as the graphics card keeps them, packed.
## Run: godot --headless --path game --script ../tools/pack_film.gd -- BAKE_DIR models/film/n1

func _init() -> void:
	var from := OS.get_cmdline_user_args()[0] + "/"
	var to := "res://" + OS.get_cmdline_user_args()[1] + "/"
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "film.json"))
	var bin := FileAccess.get_file_as_bytes(from + "film.raw")
	var out := PackedByteArray()
	var put := func(b: PackedByteArray) -> Array:
		var at := out.size()
		out.append_array(b)
		while out.size() % 4: out.append(0)
		return [at, b.size()]
	var t: Dictionary = info.pieces
	t.at = put.call(bin.slice(int(t.at), int(t.at) + int(t.w * t.h) * 16))[0]
	info.grass_at = put.call(bin.slice(int(info.grass_at), int(info.grass_at) + int(info.grass) * 32))[0]
	for m: Dictionary in info.meshes:
		var n := int(m.verts)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = bin.slice(int(m.pos), int(m.pos) + n * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = bin.slice(int(m.nor), int(m.nor) + n * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV2] = bin.slice(int(m.uv2), int(m.uv2) + n * 8).to_vector2_array()
		a[Mesh.ARRAY_INDEX] = bin.slice(int(m.index), int(m.index) + int(m.tris) * 12).to_int32_array()
		var format := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		if m.thin:
			var c := PackedColorArray()
			c.resize(n)
			for i in n: c[i] = Color8(bin[int(m.c0) + i * 4], bin[int(m.c0) + i * 4 + 1], bin[int(m.c0) + i * 4 + 2], bin[int(m.c0) + i * 4 + 3])
			a[Mesh.ARRAY_COLOR] = c
			a[Mesh.ARRAY_CUSTOM0] = bin.slice(int(m.c1), int(m.c1) + n * 4)
			format |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		else: a[Mesh.ARRAY_TEX_UV] = bin.slice(int(m.uv), int(m.uv) + n * 8).to_vector2_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, format)
		var s := RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
		for k in ["pos", "nor", "uv2", "uv", "index", "c0", "c1"]: m.erase(k)
		m.v = put.call(s.vertex_data)
		m.a = put.call(s.attribute_data)
		m.i = put.call(s.index_data)
		m.format = s.format
		var b: AABB = s.aabb
		var u: Vector4 = s.uv_scale
		m.box = [b.position.x, b.position.y, b.position.z, b.size.x, b.size.y, b.size.z]
		m.scale = [u.x, u.y, u.z, u.w]
	info.size = out.size()
	var small := out.compress(FileAccess.COMPRESSION_ZSTD)
	FileAccess.open(to + "film.bin", FileAccess.WRITE).store_buffer(small)
	FileAccess.open(to + "film.json", FileAccess.WRITE).store_string(JSON.stringify(info, "", true, true))
	print("packed ", to, " ", bin.size() / 1024, " KB, for the card ", out.size() / 1024, ", on disk ", small.size() / 1024)
	quit()
