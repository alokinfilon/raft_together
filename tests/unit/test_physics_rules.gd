extends "res://tests/test_case.gd"
## The physics settings, the layer pairs, and every shipped scene against the collider rules.

const PhysicsRules := preload("res://tools/checks/physics_rules.gd")

## Which pairs of layers may touch. Anything not listed never does.
const PAIRS := [
	[PhysicsLayers.RAFT, PhysicsLayers.HAZARD],
	[PhysicsLayers.RAFT, PhysicsLayers.PICKUP],
	[PhysicsLayers.RAFT, PhysicsLayers.RUN_TRIGGER],
	[PhysicsLayers.RAFT, PhysicsLayers.ENVIRONMENT],
]


func _tick_seconds() -> float:
	return 1.0 / Engine.physics_ticks_per_second


func _fastest_raft() -> float:
	var fastest := 0.0
	for file in DirAccess.get_files_at("res://data/rafts"):
		if file.ends_with(".tres"):
			fastest = maxf(fastest, (load("res://data/rafts/" + file) as RaftDefinition).max_speed)
	return fastest


func _scenes(folder: String) -> PackedStringArray:
	var paths := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			paths.append(folder.path_join(file))
	for child in DirAccess.get_directories_at(folder):
		paths.append_array(_scenes(folder.path_join(child)))
	return paths


func test_the_clock_and_engine_are_as_decided() -> void:
	equal(Engine.physics_ticks_per_second, 50, "ticks a second")
	equal(Engine.max_physics_steps_per_frame, 5, "catch-up cap, 0.1 s")
	equal(ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics", "engine")
	equal(ProjectSettings.get_setting("physics/common/physics_interpolation"), true, "interpolation")


func test_only_the_listed_layer_pairs_touch() -> void:
	var layers: Array = PhysicsLayers.MASKS.keys()
	equal(layers.size(), 6, "six layers")
	for a: int in layers:
		for b: int in layers:
			var touches: bool = (PhysicsLayers.MASKS[a] & b) != 0 or (PhysicsLayers.MASKS[b] & a) != 0
			var listed := PAIRS.has([a, b]) or PAIRS.has([b, a])
			equal(touches, listed, "layers %d and %d" % [a, b])


func test_every_scene_follows_the_collider_rules() -> void:
	var checked := 0
	for path in _scenes("res://scenes") + _scenes("res://tests/fixtures"):
		var instance := (load(path) as PackedScene).instantiate()
		equal(PhysicsRules.problems(instance, _fastest_raft(), _tick_seconds()), PackedStringArray(), path)
		instance.free()
		checked += 1
	check(checked >= 3, "found the scenes")


func _trigger(depth: float, layer: int = PhysicsLayers.RUN_TRIGGER) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = layer
	area.collision_mask = PhysicsLayers.MASKS[layer]
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 1, depth)
	holder.shape = box
	area.add_child(holder)
	return area


func test_a_thin_trigger_fails() -> void:
	var needed := PhysicsRules.minimum_depth(_fastest_raft(), _tick_seconds())
	for depth: float in [needed - 0.05, needed]:
		var area := _trigger(depth)
		equal(PhysicsRules.problems(area, _fastest_raft(), _tick_seconds()).size(),
			1 if depth < needed else 0, "%.2f m" % depth)
		area.free()


func test_turning_a_thin_trigger_does_not_hide_it() -> void:
	for degrees: float in [0.0, 19.0, 45.0, 90.0]:
		var area := _trigger(0.01)
		area.rotation.y = deg_to_rad(degrees)
		equal(PhysicsRules.problems(area, _fastest_raft(), _tick_seconds()).size(), 1, "%s degrees" % degrees)
		area.free()


func test_wrong_layers_masks_kinds_and_scale_are_named() -> void:
	var area := _trigger(1.0)
	area.collision_mask = 255
	area.scale = Vector3(2, 2, 2)
	equal(PhysicsRules.problems(area, 12.0, 0.02).size(), 2, "mask and scale")
	area.collision_layer = 3
	equal(PhysicsRules.problems(area, 12.0, 0.02).size(), 1, "two layers at once")
	area.free()
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.PICKUP
	body.collision_mask = PhysicsLayers.MASKS[PhysicsLayers.PICKUP]
	equal(PhysicsRules.problems(body, 12.0, 0.02).size(), 1, "a pickup is an area")
	body.free()
