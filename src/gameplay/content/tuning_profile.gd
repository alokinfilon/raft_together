class_name TuningProfile
extends Resource
## The rule values of a run, as data. Read only: a run works on its own copy.
## Minimal until Phases 9 and 14.

@export var id := ""
@export_group("Timers in seconds")
@export var countdown_seconds := 3.0
@export var recovery_seconds := 1.5
@export_group("Winning and losing")
@export var attempt_limit := 0
@export var win_beats_fail := true
@export_group("Energy")
@export var energy_max := 100.0
@export var energy_start := 100.0
@export var thrust_drain_per_second := 12.0
@export var passive_regen_per_second := 8.0
@export var regen_delay_seconds := 0.75
@export var min_energy_to_thrust := 10.0
@export var empty_energy_ends_run := false


func to_rules() -> RunRules:
	var rules := RunRules.new()
	rules.countdown_seconds = countdown_seconds
	rules.recovery_seconds = recovery_seconds
	rules.attempt_limit = attempt_limit
	rules.win_beats_fail = win_beats_fail
	rules.energy_max = energy_max
	rules.energy_start = energy_start
	rules.thrust_drain_per_second = thrust_drain_per_second
	rules.passive_regen_per_second = passive_regen_per_second
	rules.regen_delay_seconds = regen_delay_seconds
	rules.min_energy_to_thrust = min_energy_to_thrust
	rules.empty_energy_ends_run = empty_energy_ends_run
	return rules


## Empty when a run can use it.
func problems() -> PackedStringArray:
	var found := to_rules().problems()
	if id.is_empty():
		found.append("tuning has no id")
	return found
