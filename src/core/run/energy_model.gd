class_name EnergyModel
extends RefCounted
## The raft's energy. It decides whether thrust is possible, never whether the run is over.

const EPSILON := 0.0001

var value: float
var maximum: float

var _rules: RunRules
var _rested := 0.0
var _exhausted := false


func _init(rules: RunRules) -> void:
	_rules = rules
	maximum = rules.energy_max
	value = rules.energy_start
	_exhausted = value < rules.min_energy_to_thrust or value <= 0.0
	_rested = rules.regen_delay_seconds


func can_thrust() -> bool:
	return not _exhausted and value > 0.0


## One tick: thrust drains; rest refills after a delay.
func consume(delta_seconds: float, thrusting: bool) -> void:
	if thrusting:
		_rested = 0.0
		set_value(value - _rules.thrust_drain_per_second * delta_seconds)
		return
	_rested += delta_seconds
	if _rested + EPSILON >= _rules.regen_delay_seconds:
		set_value(value + _rules.passive_regen_per_second * delta_seconds)


## What a pickup gives or a hit takes.
func add(amount: float) -> void:
	set_value(value + amount)


## Clamped. Publishes nothing; the referee announces changes.
func set_value(next: float) -> void:
	if not is_finite(next):
		return
	value = clampf(next, 0.0, maximum)
	if value <= EPSILON:
		value = 0.0
		_exhausted = true
	elif value + EPSILON >= _rules.min_energy_to_thrust:
		_exhausted = false
