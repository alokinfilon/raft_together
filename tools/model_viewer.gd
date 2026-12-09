extends Node3D
## Look at the raft and the bear from every side. Open it from the editor (F6) or run:
##   godot --path . res://tools/model_viewer.tscn
## Drag to turn (left button, or one finger), wheel or two fingers to zoom, right drag to tilt.
## Space or R: spin on and off.  1: raft with bear   2: bear only   3: raft only.
## "-- --shots": saves four pictures to user://model_shots and quits.

const RAFT := preload("res://art/models/raft_detailed.tscn")
const BEAR := preload("res://art/characters/bear_rider_v2.tscn")
const SEAT := Vector3(0, 0.58, 0.95)
const BEAR_SCALE := 1.4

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
	_raft = RAFT.instantiate()
	_pivot.add_child(_raft)
	_bear = BEAR.instantiate()
	_bear.position = SEAT
	_bear.scale = Vector3.ONE * BEAR_SCALE
	_pivot.add_child(_bear)
	_pivot.position.y = 0.9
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


func _process(delta: float) -> void:
	if _spin:
		_yaw += delta * 0.6
	_place_camera()
	if _shots:
		_frames += 1
		if _frames == 3 or _frames == 8 or _frames == 13 or _frames == 18:
			_save_shot((_frames - 3) / 5)
		_yaw += 0.0
		if _frames > 20:
			get_tree().quit()


func _save_shot(index: int) -> void:
	DirAccess.make_dir_recursive_absolute("user://model_shots")
	get_viewport().get_texture().get_image().save_png("user://model_shots/shot%d.png" % index)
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
