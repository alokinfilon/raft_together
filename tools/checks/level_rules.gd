extends RefCounted
## Level validator v1. Works on a level that is not in the tree.

const PhysicsRules := preload("physics_rules.gd")

## How far from a hazard the start must be, about half a raft.
const START_CLEARANCE := 2.0


static func catalogue_problems(catalogue: GameCatalogue, tick_seconds: float) -> PackedStringArray:
	var found := catalogue.problems()
	var known := {}
	for definition: ContentDefinition in catalogue.hazards + catalogue.pickups:
		known[definition] = true
	for level in catalogue.levels:
		if level == null:
			continue
		for problem in level_problems(level, tick_seconds):
			found.append("%s: %s" % [level.id, problem])
		for definition in _used(level):
			if not known.has(definition):
				found.append("%s: %s is not in the catalogue" % [level.id, definition.id])
	return found


static func _used(level: LevelDefinition) -> Array[ContentDefinition]:
	var used: Array[ContentDefinition] = []
	var instance := level.prefab.instantiate() as LevelRoot if level.prefab != null else null
	if instance == null:
		return used
	var zones: Array = instance.hazards + instance.pickups
	var made: Array[Node] = []
	for spawner in instance.spawners:
		if spawner != null and spawner.actor != null:
			made.append(spawner.actor.instantiate())
			zones.append(ActorPool.zone_of(made[-1]))
	for zone: Node in zones:
		var definition: ContentDefinition = zone.get(&"definition") if zone != null else null
		if definition != null and not definition in used:
			used.append(definition)
	for node in made:
		node.free()
	instance.free()
	return used


static func level_problems(definition: LevelDefinition, tick_seconds: float) -> PackedStringArray:
	var found := definition.problems()
	if definition.prefab == null:
		return found
	var instance := definition.prefab.instantiate()
	var max_speed := definition.raft.max_speed if definition.raft != null else 0.0
	found.append_array(root_problems(instance, max_speed, tick_seconds))
	instance.free()
	return found


static func root_problems(instance: Node, max_speed: float, tick_seconds: float) -> PackedStringArray:
	var level := instance as LevelRoot
	if level == null:
		return PackedStringArray(["the root is not a LevelRoot"])
	var found := level.problems()
	var actual := {"finish": [], "checkpoints": [], "hazards": [], "pickups": [], "spawners": [], "movers": []}
	_gather(level, actual, found)
	if actual.finish.size() != 1 or actual.finish[0] != level.finish:
		found.append("there must be one finish zone, and the level must list it")
	var listed := {"checkpoints": level.checkpoints, "hazards": level.hazards,
		"pickups": level.pickups, "spawners": level.spawners, "movers": level.movers}
	for name: String in listed:
		var list: Array = listed[name]
		var matches := list.size() == (actual[name] as Array).size()
		for node: Node in actual[name]:
			matches = matches and list.has(node)
		if not matches:
			found.append("%s does not match the level's nodes: press Collect" % name)
	for index in level.checkpoints.size():
		if level.checkpoints[index] != null and level.checkpoints[index].index != index:
			found.append("checkpoint %d is numbered %d" % [index, level.checkpoints[index].index])

	var layers := [[actual.finish + actual.checkpoints, PhysicsLayers.RUN_TRIGGER],
		[actual.hazards, PhysicsLayers.HAZARD], [actual.pickups, PhysicsLayers.PICKUP]]
	for pair: Array in layers:
		for area: Area3D in pair[0]:
			if area.collision_layer != pair[1]:
				found.append("%s is on the wrong layer" % area.name)
			if not area.get_children().any(func(n: Node) -> bool: return n is CollisionShape3D):
				found.append("%s has no shape" % area.name)

	if level.start != null:
		var start := _relative(level.start, level).origin
		if not level.play_bounds.has_point(start):
			found.append("the start is outside the play bounds")
		for hazard: Area3D in actual.hazards:
			for child in hazard.get_children():
				var holder := child as CollisionShape3D
				if holder != null and holder.shape != null:
					var area := _relative(holder, level) * holder.shape.get_debug_mesh().get_aabb()
					if area.grow(START_CLEARANCE).has_point(start):
						found.append("%s covers the start" % hazard.name)
	if level.finish != null and not level.play_bounds.has_point(_relative(level.finish, level).origin):
		found.append("the finish is outside the play bounds")
	# a respawn outside the bounds would be sent back again every tick
	for checkpoint: Node3D in actual.checkpoints:
		if not level.play_bounds.has_point(_relative(checkpoint, level).origin):
			found.append("%s is outside the play bounds" % checkpoint.name)
	found.append_array(PhysicsRules.problems(level, max_speed, tick_seconds))
	for spawner: SpawnerComponent in actual.spawners:
		found.append_array(_spawner_problems(spawner, max_speed, tick_seconds))
	return found


static func _spawner_problems(spawner: SpawnerComponent, max_speed: float,
		tick_seconds: float) -> PackedStringArray:
	var found := PackedStringArray()
	if spawner.actor == null or spawner.every_seconds <= 0.0:
		return found  # the level itself names this
	if spawner.overflow == ActorPool.Overflow.GROW_AND_LOG:
		found.append("%s may not grow in a shipped level" % spawner.name)
	var needed := ceili(spawner.lifetime_seconds / spawner.every_seconds - 0.0001)
	if spawner.max_live < needed:
		found.append("%s: max_live %d is less than the %d alive at once" % [spawner.name, spawner.max_live, needed])
	var instance := spawner.actor.instantiate()
	var zone := ActorPool.zone_of(instance)
	if zone == null:
		found.append("%s: the prefab cannot be pooled" % spawner.name)
	elif (zone is HazardComponent and (zone as HazardComponent).definition == null) \
			or (zone is PickupComponent and (zone as PickupComponent).definition == null):
		found.append("%s: the prefab has no definition" % spawner.name)
	if zone is HazardComponent or zone is PickupComponent:
		var layer := PhysicsLayers.HAZARD if zone is HazardComponent else PhysicsLayers.PICKUP
		if zone.collision_layer != layer:
			found.append("%s: the prefab is on the wrong layer" % spawner.name)
		if not zone.get_children().any(func(n: Node) -> bool: return n is CollisionShape3D):
			found.append("%s: the prefab has no shape" % spawner.name)
	found.append_array(PhysicsRules.problems(instance, max_speed, tick_seconds))
	instance.free()
	return found


static func _gather(node: Node, into: Dictionary, found: PackedStringArray) -> void:
	for child in node.get_children():
		if child is FinishZone:
			into.finish.append(child)
		elif child is CheckpointMarker:
			into.checkpoints.append(child)
		elif child is HazardComponent:
			into.hazards.append(child)
		elif child is PickupComponent:
			into.pickups.append(child)
		elif child is SpawnerComponent:
			into.spawners.append(child)
		elif child is LinearMoverComponent:
			into.movers.append(child)
		if child is Camera3D or child is CanvasLayer or child is Control \
				or child is AudioListener3D or child is WorldEnvironment:
			found.append("%s does not belong in a level" % child.name)
		_gather(child, into, found)


static func _relative(node: Node, root: Node) -> Transform3D:
	var total := Transform3D.IDENTITY
	var current := node
	while current != null and current != root:
		if current is Node3D:
			total = (current as Node3D).transform * total
		current = current.get_parent()
	return total
