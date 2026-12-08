@tool
class_name HazardComponent
extends ContactZone
## Something that must not be touched.

@export var definition: HazardDefinition


func make_report() -> ContactReport:
	var kind := ContactKind.Value.OUT_OF_BOUNDS if definition.out_of_bounds else ContactKind.Value.HAZARD
	return ContactReport.new(kind, entity_id, definition.energy_delta)
