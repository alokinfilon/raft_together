extends SceneTree
## Makes the swinging traps: a spiked roller out of art/obsticle/swing.glb and, on the same
## frame, a spiked ball (art/obsticle/spike_ball.glb) on a chain. Also the ball loose in the water:
##   godot --headless --path . --script res://tools/add_swing.gd
## The model, as tools/fix_swing_model.py leaves it, holds "Frame" and "Swing", the arms and roller.

const FOLDER := "res://art/obsticle/"
const SCENE := "res://scenes/hazards/hazard_swing.tscn"
const BALL_SCENE := "res://scenes/hazards/hazard_swing_ball.tscn"
## The ball model is 1 tall with its rings; the ball itself is about 0.7 across.
const BALL_SIZE := 6.0
const FLOAT_SCENE := "res://scenes/hazards/hazard_float_ball.tscn"
## The ball afloat is smaller, and sits this high so that about half of it shows.
const FLOAT_SIZE := 4.0
const FLOAT_HEIGHT := 0.5
## Degrees each pendulum rises to either side.
const SWING_ANGLE := 80.0
## How high the ball's middle hangs, metres above the water, and how far it swings.
const BALL_HEIGHT := 1.1
const DEFINITION := "res://data/hazards/hazard_river_roller.tres"

## Metres for each unit of the model: the legs then stand too wide apart to slip round.
const SIZE := 14.0
## The pulley on the top beam, in model units, where the arms swing from.
const PIVOT := Vector3(0.04, 0.244, -0.08)
## How high the roller's axis hangs, and the foot of the legs, in model units.
const ROLLER_Y := -0.31
const LOWEST := -0.37
## One solid colour for each part: the model's picture has patchy shadows in it.
const BODY := Color(0.82, 0.3, 0.86)
const SPIKE := Color(0.96, 0.95, 0.93)
const GREEN := Color(0.66, 0.8, 0.2)
const BRASS := Color(0.74, 0.57, 0.3)
const STEEL := Color(0.52, 0.5, 0.48)
const SUN := Vector3(0.35, 0.78, 0.52)


func _initialize() -> void:
	var model := (load(FOLDER + "swing.glb") as PackedScene).instantiate()
	var any := model.find_child("Frame") as MeshInstance3D
	var picture := (any.get_active_material(0) as BaseMaterial3D).albedo_texture.get_image()
	if picture.is_compressed():
		picture.decompress()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	# the cut left small gaps, which would show if only outer faces were drawn
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	# across the river is x here and z in the model
	var stand := Transform3D(Basis(Vector3.UP, PI / 2.0).scaled(Vector3.ONE * SIZE), Vector3.ZERO)
	stand.origin = -(stand.basis * Vector3(PIVOT.x, LOWEST, PIVOT.z))
	var pivot := stand * PIVOT
	var frame := _mesh(model.find_child("Frame") as MeshInstance3D, stand, "swing_frame", 12000, paint, picture,
		func(p: Vector3, seen: Color) -> Color:
			if _is_green(seen):
				return GREEN
			# brass only on the pulley, so rust on the legs does not speckle them
			return BRASS if absf(p.x) < 1.8 and p.y > pivot.y - 1.2 and _is_brass(seen) else STEEL)
	var axis := (ROLLER_Y - PIVOT.y) * SIZE
	var roller := _mesh(model.find_child("Swing") as MeshInstance3D, stand.translated(-pivot),
		"swing_roller", 15000, paint, picture,
		func(p: Vector3, seen: Color) -> Color:
			var out := Vector2(p.y - axis, p.z).length()
			var near := out < 1.4
			# whatever stands out of the roller is a spike
			if near and absf(p.x) < 3.7:
				return SPIKE if out > 0.82 or (seen.s < 0.3 and seen.v > 0.55) else BODY
			if near and _is_green(seen):
				return GREEN
			return BRASS if _is_brass(seen) else STEEL)

	var mover := SwingMoverComponent.new()
	mover.name = "SpikedSwing"
	mover.period_seconds = 7.5
	mover.amplitude = SWING_ANGLE
	var posts := _zone("Posts")
	_own(mover, mover, posts)
	var swinging := _zone("Hazard")
	swinging.position = pivot
	_own(mover, mover, swinging)
	mover.carries = swinging
	mover.swings = swinging
	_shown(mover, posts, "Frame", frame, Vector3.ZERO)
	_shown(mover, swinging, "Roller", roller, Vector3.ZERO)
	# the roller's box, where the roller is when it hangs straight
	var middle := (ROLLER_Y - PIVOT.y) * SIZE
	mover.reach = absf(middle)
	_shape(mover, swinging, Vector3(0.6 * SIZE, 1.4, 1.4), Vector3(0.0, middle, 0.0))
	var leg := 0.43 * SIZE
	for side: float in [-1.0, 1.0]:
		_shape(mover, posts, Vector3(1.3, 3.0, 2.0), Vector3(side * leg, 1.0, 0.0))
	var packed := PackedScene.new()
	var ok := packed.pack(mover) == OK and ResourceSaver.save(packed, SCENE) == OK
	print("saved %s, pivot %s, roller %.1f m below it" % [ok, pivot, mover.reach])
	mover.free()
	model.free()
	var ball := _ball_mesh()
	_ball(frame, pivot, ball)
	_float(ball)
	quit()


## The ball trap: the same frame and legs, with a chain and ball under the pulley.
func _ball(frame: ArrayMesh, pivot: Vector3, mesh: ArrayMesh) -> void:
	var mover := SwingMoverComponent.new()
	mover.name = "SpikedBall"
	mover.period_seconds = 7.0
	mover.amplitude = SWING_ANGLE
	var posts := _zone("Posts")
	_own(mover, mover, posts)
	var swinging := _zone("Hazard")
	swinging.position = pivot
	_own(mover, mover, swinging)
	mover.carries = swinging
	mover.swings = swinging
	_shown(mover, posts, "Frame", frame, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_shape(mover, posts, Vector3(1.3, 3.0, 2.0), Vector3(side * 0.43 * SIZE, 1.0, 0.0))
	var drop := BALL_HEIGHT - pivot.y
	mover.reach = -drop
	var ball := SphereShape3D.new()
	ball.radius = 0.33 * BALL_SIZE
	var holder := CollisionShape3D.new()
	holder.name = "Shape0"
	holder.shape = ball
	holder.position.y = drop
	_own(mover, swinging, holder)
	_shown(mover, swinging, "Ball", mesh, Vector3(0.0, drop, 0.0))
	_shown(mover, swinging, "Chain", _chain(-drop - 0.47 * BALL_SIZE), Vector3.ZERO)
	var packed := PackedScene.new()
	var ok := packed.pack(mover) == OK and ResourceSaver.save(packed, BALL_SCENE) == OK
	print("saved %s, ball %.1f m below the pivot" % [ok, mover.reach])
	mover.free()


## The ball on its own, half under water: it stays where it is put.
func _float(mesh: ArrayMesh) -> void:
	var zone := _zone("SpikedFloat")
	var sphere := SphereShape3D.new()
	sphere.radius = 0.33 * FLOAT_SIZE
	var holder := CollisionShape3D.new()
	holder.name = "Shape0"
	holder.shape = sphere
	holder.position.y = FLOAT_HEIGHT
	_own(zone, zone, holder)
	_shown(zone, zone, "Ball", mesh, Vector3(0.0, FLOAT_HEIGHT, 0.0))
	(zone.get_node(^"Ball") as Node3D).scale = Vector3.ONE * (FLOAT_SIZE / BALL_SIZE)
	var packed := PackedScene.new()
	print("saved %s, floating ball" % (packed.pack(zone) == OK and ResourceSaver.save(packed, FLOAT_SCENE) == OK))
	zone.free()


func _ball_mesh() -> ArrayMesh:
	var model := (load(FOLDER + "spike_ball.glb") as PackedScene).instantiate()
	var found := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var arrays := found.mesh.surface_get_arrays(0)
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	importer.generate_lods(60.0, 25.0, [])
	var chosen: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for level in importer.get_surface_lod_count(0):
		if chosen.size() <= 14000:
			break
		chosen = importer.get_surface_lod_indices(0, level)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var built := SurfaceTool.new()
	built.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in chosen:
		built.set_uv(uvs[index])
		built.add_vertex(points[index] * BALL_SIZE)
	built.index()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = (found.get_active_material(0) as BaseMaterial3D).albedo_texture
	paint.albedo_color = Color(1.4, 1.4, 1.4)
	var mesh := built.commit()
	mesh.surface_set_material(0, paint)
	print("spike_ball_light triangles ", chosen.size() / 3)
	var path := FOLDER + "spike_ball_light.res"
	ResourceSaver.save(mesh, path)
	mesh.take_over_path(path)
	model.free()
	return mesh


## Links hanging from the pivot, each turned a quarter from the one above.
func _chain(length: float) -> ArrayMesh:
	var link := TorusMesh.new()
	link.inner_radius = 0.17
	link.outer_radius = 0.3
	link.rings = 10
	link.ring_segments = 5
	var built := SurfaceTool.new()
	var apart := 0.4
	var count := ceili(length / apart)
	for index in count:
		var turn := Basis(Vector3.UP, PI / 2.0 * (index % 2)) * Basis(Vector3.RIGHT, PI / 2.0)
		var at := Vector3(0.0, -(index + 0.5) * length / count, 0.0)
		built.append_from(link, 0, Transform3D(turn.scaled_local(Vector3(1.0, 1.0, 1.35)), at))
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = STEEL
	var mesh := built.commit()
	mesh.surface_set_material(0, paint)
	var path := FOLDER + "swing_chain.res"
	ResourceSaver.save(mesh, path)
	mesh.take_over_path(path)
	return mesh


## The part's mesh placed by place, lighter, saved as its own file.
func _mesh(found: MeshInstance3D, place: Transform3D, target: String, most: int, paint: Material,
		picture: Image, colour_of: Callable) -> ArrayMesh:
	var arrays := found.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var kept: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var within := Transform3D.IDENTITY
	var node: Node = found
	while node is Node3D:
		within = (node as Node3D).transform * within
		node = node.get_parent()
	for index in points.size():
		points[index] = within * points[index]
	arrays[Mesh.ARRAY_VERTEX] = points
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	importer.generate_lods(60.0, 25.0, [])
	var chosen := kept
	for level in importer.get_surface_lod_count(0):
		if chosen.size() <= most:
			break
		chosen = importer.get_surface_lod_indices(0, level)
	var normals := {}
	for first in range(0, chosen.size(), 3):
		var a := place * points[chosen[first]]
		var face := (place * points[chosen[first + 2]] - a).cross(place * points[chosen[first + 1]] - a)
		for corner in 3:
			var key := Vector3i((place * points[chosen[first + corner]] * 100.0).round())
			normals[key] = (normals.get(key, Vector3.ZERO) as Vector3) + face
	var built := SurfaceTool.new()
	built.begin(Mesh.PRIMITIVE_TRIANGLES)
	for first in range(0, chosen.size(), 3):
		var middle := Vector3.ZERO
		var uv := Vector2.ZERO
		for corner in 3:
			middle += place * points[chosen[first + corner]] / 3.0
			uv += uvs[chosen[first + corner]] / 3.0
		var seen := picture.get_pixel(clampi(int(uv.x * picture.get_width()), 0, picture.get_width() - 1),
			clampi(int(uv.y * picture.get_height()), 0, picture.get_height() - 1))
		var colour: Color = colour_of.call(middle, seen)
		for corner in 3:
			var point := place * points[chosen[first + corner]]
			# light from above and behind the raft, either way round as both sides are drawn
			var facing := absf((normals[Vector3i((point * 100.0).round())] as Vector3).normalized().dot(SUN))
			var light := 0.68 + 0.42 * facing
			built.set_color(Color(colour.r * light, colour.g * light, colour.b * light))
			built.add_vertex(point)
	built.index()
	var mesh := built.commit()
	mesh.surface_set_material(0, paint)
	print(target, " triangles ", chosen.size() / 3)
	var path := FOLDER + target + ".res"
	ResourceSaver.save(mesh, path)
	mesh.take_over_path(path)
	return mesh


func _is_green(seen: Color) -> bool:
	return seen.s > 0.4 and seen.h > 0.17 and seen.h < 0.4


func _is_brass(seen: Color) -> bool:
	return seen.s > 0.35 and seen.h > 0.05 and seen.h <= 0.17


func _zone(title: String) -> HazardComponent:
	var zone := HazardComponent.new()
	zone.name = title
	zone.collision_layer = PhysicsLayers.HAZARD
	zone.definition = load(DEFINITION) as HazardDefinition
	return zone


func _shape(top: Node, zone: Node, size: Vector3, at: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var holder := CollisionShape3D.new()
	holder.name = "Shape%d" % zone.get_child_count()
	holder.shape = box
	holder.position = at
	_own(top, zone, holder)


func _shown(top: Node, parent: Node, title: String, mesh: Mesh, at: Vector3) -> void:
	var shown := MeshInstance3D.new()
	shown.name = title
	shown.mesh = mesh
	shown.position = at
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 150.0
	_own(top, parent, shown)


func _own(top: Node, parent: Node, node: Node) -> void:
	parent.add_child(node)
	node.owner = top
