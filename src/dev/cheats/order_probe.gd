extends Area3D
## G-12 by hand, for a phone: a see-through gate across the course. Driving into it logs
## whether the contact arrived before the post step of its tick, as the rules need.

var _ticker: RunTicker
var _log: ILog


func construct(ticker: RunTicker, log: ILog) -> void:
	_ticker = ticker
	_log = log
	collision_layer = PhysicsLayers.RUN_TRIGGER
	collision_mask = PhysicsLayers.MASKS[PhysicsLayers.RUN_TRIGGER]
	var size := Vector3(8.0, 2.0, 0.5)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	var mesh := MeshInstance3D.new()
	var looks := BoxMesh.new()
	looks.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(1.0, 0.2, 0.9, 0.35)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	looks.material = paint
	mesh.mesh = looks
	add_child(mesh)
	body_entered.connect(_on_entered)


func _on_entered(_body: Node3D) -> void:
	var in_order := _ticker.stepped_tick == _ticker.tick - 1
	_log.write(ILog.Category.PHYSICS, ILog.Level.INFO if in_order else ILog.Level.WARNING,
		"Order probe %s at tick %d (post steps done: %d)"
		% ["PASS" if in_order else "FAIL", _ticker.tick, _ticker.stepped_tick])
