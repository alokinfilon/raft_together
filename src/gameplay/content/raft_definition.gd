class_name RaftDefinition
extends ContentDefinition
## How one raft handles. Read at composition, never written. All numbers are first targets
## that need checking on a phone.

@export var prefab: PackedScene
## Kilograms.
@export var mass := 10.0
## Newtons while thrusting.
@export var thrust_force := 80.0
## Newtons per metre per second against forward motion. With thrust_force it sets top speed.
@export var drag := 10.0
## The same while not thrusting. Lower glides further once the push stops.
@export var coast_drag := 3.0
## The same, against sideways slip. Higher drifts less.
@export var lateral_drag := 40.0
## Turning force at full steer.
@export var steering_torque := 96.0
## Resistance to turning. With steering_torque it sets the turn rate in radians per second.
@export var angular_drag := 60.0
## The most it may ever move, in metres per second.
@export var max_speed := 12.0


func kind() -> String:
	return "raft"


## Empty when usable.
func problems() -> PackedStringArray:
	var found := id_problems()
	if prefab == null:
		found.append("no prefab")
	for property: StringName in [&"mass", &"thrust_force", &"drag", &"coast_drag", &"lateral_drag",
			&"steering_torque", &"angular_drag", &"max_speed"]:
		var value: float = get(property)
		if not (value > 0.0 and is_finite(value)):
			found.append("%s must be above zero" % property)
	return found
