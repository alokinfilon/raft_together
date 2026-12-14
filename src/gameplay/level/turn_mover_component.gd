@tool
class_name TurnMoverComponent
extends LinearMoverComponent
## Turns what it holds round its upright axis, once every period_seconds. Like the mover it
## extends, it is posed from run time alone, so a pause holds it and a retry repeats it.

## Metres from the axis to the tip of what turns.
@export var reach := 1.0
## What turns, when part of the hazard stays still. Everything turns when this is empty.
@export var turns: Node3D


func pose_at(run_time: float) -> void:
	var turned: Node3D = turns if turns != null else self
	turned.rotation.y = TAU * fposmod(run_time / period_seconds + phase, 1.0)


## Metres a second at the tip.
func speed() -> float:
	return TAU * reach / period_seconds if period_seconds > 0.0 else 0.0
