@tool
class_name SwingMoverComponent
extends LinearMoverComponent
## Swings what hangs from a pivot to and fro. Like the mover it
## extends, it is posed from run time alone, so a pause holds it and a retry repeats it.

## What hangs: its origin is the pivot.
@export var swings: Node3D
## Degrees to each side of straight down.
@export var amplitude := 60.0
## Metres from the pivot to the far end.
@export var reach := 1.0


func pose_at(run_time: float) -> void:
	swings.rotation.x = deg_to_rad(amplitude) * sin(TAU * (run_time / period_seconds + phase))


## Metres a second at the far end, at the bottom of the swing.
func speed() -> float:
	return deg_to_rad(amplitude) * TAU * reach / period_seconds if period_seconds > 0.0 else 0.0
