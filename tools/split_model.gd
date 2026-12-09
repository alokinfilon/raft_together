extends SceneTree
## Keeps one half of a model that holds two figures side by side (a front and a back view),
## stands it on y = 0, centres it and scales it to height 1. Writes a mesh and a small scene:
##   godot --headless --path . --script res://tools/split_model.gd -- res://art/characters/sample.glb left bear_tripo
## side is left (x below 0) or right (x above 0). Add "flip" after the name to turn it half way round
## (glTF models face +Z; the game's forward is -Z). Output: art/characters/<name>_mesh.res and <name>.tscn.


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() < 3:
		push_error("usage: -- <model.glb> <left|right> <name>")
		quit(1)
		return
	var source := load(arguments[0]) as PackedScene
	var keep_left: bool = arguments[1] == "left"
	var holder := source.instantiate() as Node3D
	var found := holder.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		push_error("no mesh in " + arguments[0])
		quit(1)
		return
	var original := (found[0] as MeshInstance3D).mesh
	var result := ArrayMesh.new()
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	var pieces: Array = []
	for surface in original.get_surface_count():
		var arrays := original.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals := PackedVector3Array()
		if arrays[Mesh.ARRAY_NORMAL] != null:
			normals = arrays[Mesh.ARRAY_NORMAL]
		var uvs := PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			uvs = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var remap := {}
		var new_verts := PackedVector3Array()
		var new_normals := PackedVector3Array()
		var new_uvs := PackedVector2Array()
		var new_indices := PackedInt32Array()
		for triangle in indices.size() / 3:
			var a := indices[triangle * 3]
			var b := indices[triangle * 3 + 1]
			var c := indices[triangle * 3 + 2]
			var centre_x := (verts[a].x + verts[b].x + verts[c].x) / 3.0
			if (centre_x < 0.0) != keep_left:
				continue
			for old: int in [a, b, c]:
				if not remap.has(old):
					remap[old] = new_verts.size()
					new_verts.append(verts[old])
					if not normals.is_empty():
						new_normals.append(normals[old])
					if not uvs.is_empty():
						new_uvs.append(uvs[old])
					low = low.min(verts[old])
					high = high.max(verts[old])
				new_indices.append(remap[old])
		pieces.append([surface, new_verts, new_normals, new_uvs, new_indices])
	var size := high - low
	var scale := 1.0 / maxf(size.y, 0.0001)
	var middle := Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
	var flip := arguments.size() > 3 and arguments[3] == "flip"
	for piece: Array in pieces:
		var moved: PackedVector3Array = piece[1]
		for index in moved.size():
			moved[index] = (moved[index] - middle) * scale
			if flip:
				moved[index] = Vector3(-moved[index].x, moved[index].y, -moved[index].z)
		if flip:
			var turned: PackedVector3Array = piece[2]
			for index in turned.size():
				turned[index] = Vector3(-turned[index].x, turned[index].y, -turned[index].z)
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = moved
		if not (piece[2] as PackedVector3Array).is_empty():
			out[Mesh.ARRAY_NORMAL] = piece[2]
		if not (piece[3] as PackedVector2Array).is_empty():
			out[Mesh.ARRAY_TEX_UV] = piece[3]
		out[Mesh.ARRAY_INDEX] = piece[4]
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		result.surface_set_material(result.get_surface_count() - 1, original.surface_get_material(piece[0]))
	var name: String = arguments[2]
	ResourceSaver.save(result, "res://art/characters/%s_mesh.res" % name)
	var root := Node3D.new()
	root.name = name.to_pascal_case()
	var node := MeshInstance3D.new()
	node.name = "Model"
	node.mesh = load("res://art/characters/%s_mesh.res" % name)
	root.add_child(node)
	node.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, "res://art/characters/%s.tscn" % name)
	print("kept %d triangles, source size %s" % [result.surface_get_array_index_len(0) / 3, size])
	quit()
