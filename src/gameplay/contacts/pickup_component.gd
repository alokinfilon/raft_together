@tool
class_name PickupComponent
extends ContactZone
## Something worth collecting. It never removes itself: the run does, once the referee has
## granted it.

@export var definition: PickupDefinition


func make_report() -> ContactReport:
	return ContactReport.new(ContactKind.Value.PICKUP, entity_id, definition.energy_delta)


func reset_for_reuse() -> void:
	super()
	visible = true
	set_deferred(&"monitoring", true)  # after any switching off still queued


func consume() -> void:
	visible = false
	set_deferred(&"monitoring", false)
