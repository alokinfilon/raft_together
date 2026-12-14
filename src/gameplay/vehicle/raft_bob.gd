class_name RaftBob
extends Node3D
## Floats the raft's looks: it rides the swell, lifts its front when it gets going, rocks when it
## is shoved or stopped and dips under the rider. It moves no collider, so no rule or physics
## result can depend on it.

## Metres up and down on still water.
@export var height := 0.09
## Degrees the swell tips it, each way.
@export var swell_degrees := 3.0
## Degrees it swings round and back as it drifts.
@export var drift_degrees := 4.0
@export var squash := 0.015
@export var speed := 1.0
## The speed, in metres a second, at which the front is lifted all the way and the water is roughest.
@export var full_speed := 9.0
@export var speed_degrees := 4.0
## Degrees for each metre a second gained or lost in a second.
@export var shove_degrees := 0.45
## Degrees the rider's weight pulls their side down.
@export var rider_degrees := 2.5
## How quickly a tilt is taken up, and how soon the rocking dies away. Low damping rocks longer.
@export var stiffness := 28.0
@export var damping := 3.5

const MAX_LEAN_DEGREES := 8.0

## Which way is raised and by how much, in radians: x to the right, y to the back.
var lean := Vector2.ZERO

var _time := 0.0
var _lean_speed := Vector2.ZERO
var _was_moving := Vector2.ZERO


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
	var motor := get_parent() as RaftMotor
	if motor == null:
		step(delta, Vector2.ZERO, 0.0)
		return
	var local := motor.global_basis.inverse() * motor.linear_velocity
	step(delta, Vector2(local.x, local.z), motor.rider_angle)
	# the tube alone: the rider is already carried round by the motor's rider_angle
	var tube := get_node_or_null(^"RaftModel") as Node3D
	if tube != null:
		tube.rotation.y = lerp_angle(tube.rotation.y, motor.spin_angle, 1.0 - exp(-20.0 * delta))


## One frame. moving is the raft's own velocity across the water (x right, y back).
func step(delta: float, moving: Vector2, rider_angle: float) -> void:
	if delta <= 0.0:
		return
	# a broken velocity must not stay in the spring for good
	if not moving.is_finite():
		moving = Vector2.ZERO
	var rough := clampf(moving.length() / full_speed, 0.0, 1.0)
	# the water comes quicker under a moving raft
	_time += delta * speed * (1.0 + rough)

	# the front rises with speed and with a push, and the rider's side sits lower
	var gained := (moving - _was_moving) / delta
	_was_moving = moving
	var wanted := moving.limit_length(full_speed) / full_speed * deg_to_rad(speed_degrees)
	wanted += gained * deg_to_rad(shove_degrees)
	wanted -= Vector2(sin(rider_angle), cos(rider_angle)) * deg_to_rad(rider_degrees)
	wanted = wanted.limit_length(deg_to_rad(MAX_LEAN_DEGREES))
	# a spring, so it overshoots and settles as a floating thing does; small steps keep it steady
	var left := minf(delta, 0.1)
	while left > 0.0:
		var part := minf(left, 1.0 / 120.0)
		_lean_speed += ((wanted - lean) * stiffness - _lean_speed * damping) * part
		lean += _lean_speed * part
		left -= part

	# waves of unrelated lengths, so the rocking does not visibly repeat
	var heave := sin(_time * 2.1) * 0.65 + sin(_time * 3.4 + 1.3) * 0.35
	var swell := deg_to_rad(swell_degrees) * (1.0 + rough * 0.6)
	var pitch := (sin(_time * 1.7 + 0.7) * 0.7 + sin(_time * 3.1) * 0.3) * swell
	var roll := (sin(_time * 1.3) * 0.7 + sin(_time * 2.6 + 2.0) * 0.3) * swell
	position.y = heave * height * (1.0 + rough * 0.5)
	rotation = Vector3(pitch - lean.y, sin(_time * 0.45) * deg_to_rad(drift_degrees), roll + lean.x)
	scale = Vector3(1.0 + heave * squash * 0.5, 1.0 - heave * squash, 1.0 + heave * squash * 0.5)
