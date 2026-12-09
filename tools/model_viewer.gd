extends Node3D
## Look at the raft and the bear from every side. Open it from the editor (F6) or run:
##   godot --path . res://tools/model_viewer.tscn
## Drag to turn (left button, or one finger), wheel or two fingers to zoom, right drag to tilt.
## Space or R: spin on and off.  1: raft with bear   2: bear only   3: raft only.
## "-- --game": shows the game's own raft scene, so the rider's walk round the tube can be watched.
## "-- --shots": saves four pictures to user://model_shots and quits.
## "-- --model=res://art/characters/bear_tripo.glb": shows that rider instead of the built one,
## scaled to the same height and standing on the same seat. Add "--flip" if it faces the wrong way
## (glTF models usually face +Z; the game's forward is -Z).

const RAFT := preload("res://art/models/raft_detailed.tscn")
const BEAR := preload("res://art/characters/bear_rider_v2.tscn")
const GAME_RAFT := preload("res://scenes/rafts/raft_grey_box.tscn")
const SEAT := Vector3(0, 0.58, 0.95)
const BEAR_SCALE := 1.4
## The built bear is about 2.1 tall at that scale; a supplied model is fitted to this.
const RIDER_HEIGHT := 2.1

var _pivot := Node3D.new()
var _camera := Camera3D.new()
var _raft: Node3D
var _bear: Node3D
var _spin := true
var _yaw := 0.6
var _pitch := -0.35
var _distance := 6.2
var _touches := {}
var _pinch := 0.0
var _label := Label.new()
var _shots := false
var _game := false
var _frames := 0


func _ready() -> void:
	_shots = OS.get_cmdline_user_args().has("--shots")
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.55, 0.78, 0.92)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(0.75, 0.8, 0.9)
	sky.ambient_light_energy = 0.7
	var world := WorldEnvironment.new()
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 150, 0)
	fill.light_energy = 0.35
	add_child(fill)
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 7.0
	disc.bottom_radius = 7.0
	disc.height = 0.1
	water.mesh = disc
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color(0.15, 0.5, 0.65)
	blue.roughness = 0.85
	water.material_override = blue
	water.position.y = -0.06
	add_child(water)
	add_child(_pivot)
	_game = OS.get_cmdline_user_args().has("--game")
	if _game:
		var body := GAME_RAFT.instantiate() as RigidBody3D
		body.freeze = true
		body.gravity_scale = 0.0
		_raft = body
		_bear = body.get_node(^"Visual/BearRider")
		_pivot.add_child(_raft)
	else:
		_raft = _make_raft()
		_pivot.add_child(_raft)
		_bear = _make_rider()
		_pivot.add_child(_bear)
	_pivot.position.y = 0.0 if _game else 0.9
	if _game:
		_distance = 5.0
	add_child(_camera)
	var layer := CanvasLayer.new()
	_label.text = "drag: turn   wheel: zoom   right drag: tilt   space: spin   1 both  2 bear  3 raft"
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.position = Vector2(16, 12)
	layer.add_child(_label)
	add_child(layer)
	_place_camera()
	if _shots:
		_label.visible = false
		_spin = false


## The built raft, or the model named by --raft=, scaled so its widest side is --raft-size=<m> (default 3.2).
func _make_raft() -> Node3D:
	var chosen := ""
	var width := 3.2
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--raft="):
			chosen = argument.trim_prefix("--raft=")
		elif argument.begins_with("--raft-size="):
			width = float(argument.trim_prefix("--raft-size="))
	if chosen.is_empty() or not ResourceLoader.exists(chosen):
		return RAFT.instantiate() as Node3D
	var holder := Node3D.new()
	var model := (load(chosen) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var box := _box_of(model)
	var fit := width / maxf(maxf(box.size.x, box.size.z), 0.001)
	model.scale = Vector3.ONE * fit
	model.position = Vector3(-box.get_center().x * fit, -box.position.y * fit, -box.get_center().z * fit)
	print("raft %s: %d triangles, %.2f m wide, %.2f m tall" % [chosen, _triangles(model), width, box.size.y * fit])
	return holder


## The built bear, or the model named on the command line, fitted to the seat.
func _make_rider() -> Node3D:
	var chosen := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--model="):
			chosen = argument.trim_prefix("--model=")
	if chosen.is_empty() or not ResourceLoader.exists(chosen):
		var built := BEAR.instantiate() as Node3D
		built.position = SEAT
		built.scale = Vector3.ONE * BEAR_SCALE
		return built
	var holder := Node3D.new()
	holder.position = SEAT
	var model := (load(chosen) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var box := _box_of(model)
	var height := maxf(box.size.y, 0.001)
	var fit := RIDER_HEIGHT / height
	model.scale = Vector3.ONE * fit
	# feet on the seat, centred over it
	model.position = Vector3(-box.get_center().x * fit, -box.position.y * fit, -box.get_center().z * fit)
	if OS.get_cmdline_user_args().has("--flip"):
		holder.rotation.y = PI
	print("model %s: %d triangles, height %.2f scaled by %.2f" % [chosen, _triangles(model), height, fit])
	return holder


func _box_of(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var local := _relative(mesh, node) * mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box


## The mesh's transform inside the model, which works before the model is in the tree.
func _relative(mesh: Node3D, top: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var step: Node = mesh
	while step != null and step != top:
		result = (step as Node3D).transform * result
		step = step.get_parent()
	return result


func _triangles(node: Node3D) -> int:
	var total := 0
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := (child as MeshInstance3D).mesh
		if mesh != null:
			for surface in mesh.get_surface_count():
				total += mesh.surface_get_array_index_len(surface) / 3 if mesh.surface_get_array_index_len(surface) > 0 else mesh.surface_get_array_len(surface) / 3
	return total


func _process(delta: float) -> void:
	if _spin:
		_yaw += delta * 0.6
	_place_camera()
	if _shots:
		_frames += 1
		var gap := 90 if _game else 5
		if _frames >= 3 and (_frames - 3) % gap == 0 and (_frames - 3) / gap < 4:
			_save_shot((_frames - 3) / gap)
		if _frames > 3 + gap * 4:
			get_tree().quit()


func _save_shot(index: int) -> void:
	DirAccess.make_dir_recursive_absolute("user://model_shots")
	get_viewport().get_texture().get_image().save_png("user://model_shots/shot%d.png" % index)
	if not _game:
		_yaw += PI / 2.0
	if index == 3:
		_pitch = -0.12


func _place_camera() -> void:
	var offset := Vector3(0, 0, _distance).rotated(Vector3.RIGHT, _pitch).rotated(Vector3.UP, _yaw)
	_camera.position = _pivot.position + offset
	_camera.look_at(_pivot.position + Vector3(0, 0.6, 0))


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_yaw -= motion.relative.x * 0.01
			_pitch = clampf(_pitch - motion.relative.y * 0.01, -1.4, 0.3)
			_spin = false
		elif motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_pitch = clampf(_pitch - motion.relative.y * 0.01, -1.4, 0.3)
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = clampf(_distance - 0.6, 2.5, 18.0)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = clampf(_distance + 0.6, 2.5, 18.0)
		return
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			_touches[touch.index] = touch.position
		else:
			_touches.erase(touch.index)
		_pinch = 0.0
		return
	var drag := event as InputEventScreenDrag
	if drag != null:
		_touches[drag.index] = drag.position
		if _touches.size() >= 2:
			var points: Array = _touches.values()
			var gap: float = (points[0] as Vector2).distance_to(points[1])
			if _pinch > 0.0:
				_distance = clampf(_distance - (gap - _pinch) * 0.02, 2.5, 18.0)
			_pinch = gap
		else:
			_yaw -= drag.relative.x * 0.01
			_pitch = clampf(_pitch - drag.relative.y * 0.01, -1.4, 0.3)
			_spin = false
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.keycode:
			KEY_SPACE, KEY_R:
				_spin = not _spin
			KEY_1:
				_raft.visible = true
				_bear.visible = true
			KEY_2:
				_raft.visible = false
				_bear.visible = true
			KEY_3:
				_raft.visible = true
				_bear.visible = false
