@tool
class_name LevelRoot
extends Node3D
## What a run may know about a level. Runtime code reads these lists and never searches.
## In the editor, the Collect button fills them from the level's own nodes.

@export var start: Marker3D
@export var finish: FinishZone
## In course order.
@export var checkpoints: Array[CheckpointMarker] = []
@export var hazards: Array[HazardComponent] = []
@export var pickups: Array[PickupComponent] = []
@export var spawners: Array[SpawnerComponent] = []
@export var movers: Array[LinearMoverComponent] = []
## The middle of the course, for guidance.
@export var waypoints: Array[Marker3D] = []
## Outside this the raft has left the level. In the level's own coordinates.
@export var play_bounds := AABB(Vector3(-20, -2, -200), Vector3(40, 4, 230))
@export_tool_button("Collect") var collect_button := collect


## Empty when a run can use the level.
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	if start == null:
		found.append("no start")
	if finish == null:
		found.append("no finish")
	var lists := {"checkpoints": checkpoints, "hazards": hazards, "pickups": pickups,
		"spawners": spawners, "movers": movers, "waypoints": waypoints}
	for name: String in lists:
		if (lists[name] as Array).has(null):
			found.append("%s has a hole" % name)
	for hazard in hazards:
		if hazard != null and hazard.definition == null:
			found.append("%s has no definition" % hazard.name)
	for pickup in pickups:
		if pickup != null and pickup.definition == null:
			found.append("%s has no definition" % pickup.name)
	for spawner in spawners:
		if spawner != null and (spawner.actor == null or spawner.max_live < 1
				or spawner.every_seconds <= 0.0 or spawner.lifetime_seconds <= 0.0):
			found.append("%s needs a prefab, a maximum and times above zero" % spawner.name)
	for mover in movers:
		if mover != null and mover.period_seconds <= 0.0:
			found.append("%s needs a period above zero" % mover.name)
	return found


## Fills every list from the nodes below, in tree order. Start is the node named Start, and
## waypoints are the children of Waypoints. Checkpoints are numbered as they are found.
func collect() -> void:
	start = get_node_or_null(^"Start") as Marker3D
	finish = null
	checkpoints.clear()
	hazards.clear()
	pickups.clear()
	spawners.clear()
	movers.clear()
	waypoints.clear()
	_collect_below(self)
	var line := get_node_or_null(^"Waypoints")
	if line != null:
		for child in line.get_children():
			if child is Marker3D:
				waypoints.append(child)
	notify_property_list_changed()


func _collect_below(node: Node) -> void:
	for child in node.get_children():
		if child is FinishZone:
			finish = child
		elif child is CheckpointMarker:
			(child as CheckpointMarker).index = checkpoints.size()
			checkpoints.append(child)
		elif child is HazardComponent:
			hazards.append(child)
		elif child is PickupComponent:
			pickups.append(child)
		elif child is SpawnerComponent:
			spawners.append(child)
		elif child is LinearMoverComponent:
			movers.append(child)
		_collect_below(child)
