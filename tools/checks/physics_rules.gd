extends RefCounted
## What every collision object in a scene must be: one layer with its mask, no scale, simple
## shapes, and triggers thick enough that a raft at full speed cannot step over them.

## A trigger must be this many ticks of travel deep.
const DEPTH_IN_TICKS := 2.0
const TRIGGER_LAYERS := [PhysicsLayers.PICKUP, PhysicsLayers.RUN_TRIGGER]
const DEEP_LAYERS := [PhysicsLayers.HAZARD, PhysicsLayers.RUN_TRIGGER]


static func minimum_depth(max_speed: float, tick_seconds: float) -> float:
	return DEPTH_IN_TICKS * max_speed * tick_seconds


## max_speed is the fastest closing speed in the game: for now, the fastest raft.
static func problems(root: Node, max_speed: float, tick_seconds: float) -> PackedStringArray:
	var found := PackedStringArray()
	_visit(root, Transform3D.IDENTITY, found, minimum_depth(max_speed, tick_seconds), tick_seconds)
	return found


static func _visit(node: Node, above: Transform3D, found: PackedStringArray, depth: float,
		tick_seconds: float) -> void:
	var here := above
	if node is Node3D:
		here = above * (node as Node3D).transform
	if node is LinearMoverComponent:
		# a moving thing closes on the raft faster
		depth += minimum_depth((node as LinearMoverComponent).speed(), tick_seconds)
	if node is CollisionObject3D:
		_object(node as CollisionObject3D, here, found, depth)
	for child in node.get_children():
		_visit(child, here, found, depth, tick_seconds)


static func _object(object: CollisionObject3D, at: Transform3D, found: PackedStringArray, depth: float) -> void:
	var name := String(object.name)
	var layer := object.collision_layer
	if not PhysicsLayers.MASKS.has(layer):
		found.append("%s: collision_layer %d is not exactly one named layer" % [name, layer])
		return
	if object.collision_mask != PhysicsLayers.MASKS[layer]:
		found.append("%s: collision_mask must be %d" % [name, PhysicsLayers.MASKS[layer]])
	if layer in TRIGGER_LAYERS and not object is Area3D:
		found.append("%s: pickups and run triggers are areas" % name)
	if layer == PhysicsLayers.ENVIRONMENT and not object is PhysicsBody3D:
		found.append("%s: the environment is solid" % name)
	if not at.basis.get_scale().is_equal_approx(Vector3.ONE):
		found.append("%s: a collision object is not scaled" % name)
	for child in object.get_children():
		var holder := child as CollisionShape3D
		if holder == null:
			continue
		if holder.shape == null or holder.shape is ConcavePolygonShape3D:
			found.append("%s/%s: needs a primitive or convex shape" % [name, holder.name])
			continue
		if layer in DEEP_LAYERS:
			var thick := _thickness(holder.shape, at * holder.transform)
			if thick + 0.0001 < depth:
				found.append("%s/%s: %.2f m thick, needs %.2f" % [name, holder.name, thick, depth])


## The thinnest way across the shape, measured on its own horizontal axes.
static func _thickness(shape: Shape3D, at: Transform3D) -> float:
	var size := shape.get_debug_mesh().get_aabb().size
	var thinnest := INF
	for axis in 3:
		if absf(at.basis[axis].normalized().y) < 0.7:
			thinnest = minf(thinnest, size[axis])
	return thinnest
