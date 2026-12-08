class_name RunRules
extends RefCounted
## The values of one run. Filled once by whoever builds the run, then only read.
## The numbers here are first targets, not tuned.

var countdown_seconds := 3.0
var recovery_seconds := 1.5
## Hits that lose the run. 0 means unlimited.
var attempt_limit := 0
var win_beats_fail := true
var energy_max := 100.0
var energy_start := 100.0
var thrust_drain_per_second := 12.0
var passive_regen_per_second := 8.0
var regen_delay_seconds := 0.75
## After running empty, thrust stays off until energy is back to this.
var min_energy_to_thrust := 10.0
var empty_energy_ends_run := false


## Empty when the values make sense.
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	_not_negative(found, "countdown_seconds", countdown_seconds)
	_not_negative(found, "recovery_seconds", recovery_seconds)
	_not_negative(found, "thrust_drain_per_second", thrust_drain_per_second)
	_not_negative(found, "passive_regen_per_second", passive_regen_per_second)
	_not_negative(found, "regen_delay_seconds", regen_delay_seconds)
	if attempt_limit < 0:
		found.append("attempt_limit is negative")
	if not (is_finite(energy_max) and energy_max > 0.0):
		found.append("energy_max is not above zero")
	if not (energy_start >= 0.0 and energy_start <= energy_max):
		found.append("energy_start is outside 0 to energy_max")
	if not (min_energy_to_thrust >= 0.0 and min_energy_to_thrust <= energy_max):
		found.append("min_energy_to_thrust is outside 0 to energy_max")
	return found


func _not_negative(found: PackedStringArray, what: String, value: float) -> void:
	if not (is_finite(value) and value >= 0.0):
		found.append(what + " is negative or not a number")
