class_name RunEvents
extends RefCounted
## Facts about one run. Disposed with the run.

## Payload PhaseChange. Publisher: RunStateMachine.
var phase_changed: EventSignal
## The rest are published by RunReferee.
## Payload EnergyChange, only when the whole number shown would change.
var energy_changed: EventSignal
## Payload HazardHitInfo.
var hazard_hit: EventSignal
## Payload CheckpointInfo.
var checkpoint_reached: EventSignal
## Payload PickupInfo.
var pickup_collected: EventSignal
## Payload RunResult, once per run.
var run_finished: EventSignal
## Payload int (tick) when the action boost fires.
var action_used: EventSignal


func _init(log: ILog) -> void:
	phase_changed = EventSignal.new("phase_changed", log)
	energy_changed = EventSignal.new("energy_changed", log)
	hazard_hit = EventSignal.new("hazard_hit", log)
	checkpoint_reached = EventSignal.new("checkpoint_reached", log)
	pickup_collected = EventSignal.new("pickup_collected", log)
	run_finished = EventSignal.new("run_finished", log)
	action_used = EventSignal.new("action_used", log)


func subscriber_count() -> int:
	var count := 0
	for one: EventSignal in [phase_changed, energy_changed, hazard_hit, checkpoint_reached,
			pickup_collected, run_finished, action_used]:
		count += one.subscriber_count()
	return count


func dispose() -> void:
	for one: EventSignal in [phase_changed, energy_changed, hazard_hit, checkpoint_reached,
			pickup_collected, run_finished, action_used]:
		one.dispose()
