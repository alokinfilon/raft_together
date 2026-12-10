@tool
extends MultiMeshInstance3D
## Draws a roller, lying along the bank, at each of its hazard's shapes, in one draw call.
## Filled when it enters the tree: a headless tool cannot save a MultiMesh's places.

## The roller, with its axis upright.
@export var roller: Mesh
@export var size := 1.0


func _ready() -> void:
	var shapes: Array[CollisionShape3D] = []
	for child in get_parent().get_children():
		if child is CollisionShape3D:
			shapes.append(child)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = roller
	many.instance_count = shapes.size()
	# the quarter turn that keeps the painted side of the model upward
	var lay := Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * size)
	for index in shapes.size():
		var place := shapes[index].transform
		many.set_instance_transform(index, Transform3D(place.basis * lay, place.origin))
	multimesh = many
