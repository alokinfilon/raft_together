class_name RaftBob
extends Node3D
## Rocks and squashes the raft's looks. It moves no collider, so no rule or physics result
## can depend on it.

@export var height := 0.04
@export var roll_degrees := 1.5
@export var squash := 0.015
@export var speed := 2.2

var _time := 0.0


func _ready() -> void:
	# moved every frame, so it follows the raft's interpolated pose and adds none of its own
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_start_rider_animations()


func _start_rider_animations() -> void:
	var stack: Array[Node] = get_children()
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is AnimationPlayer:
			var player := node as AnimationPlayer
			for anim_name in player.get_animation_list():
				var anim := player.get_animation(anim_name)
				if anim != null:
					anim.loop_mode = Animation.LOOP_LINEAR
				player.play(anim_name)
				break
		stack.append_array(node.get_children())


func _process(delta: float) -> void:
	_time += delta * speed
	var wave := sin(_time)
	position.y = wave * height
	rotation.z = deg_to_rad(sin(_time * 0.7) * roll_degrees)
	scale = Vector3(1.0 + wave * squash * 0.5, 1.0 - wave * squash, 1.0 + wave * squash * 0.5)
