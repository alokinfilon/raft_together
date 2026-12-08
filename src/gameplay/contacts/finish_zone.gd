@tool
class_name FinishZone
extends ContactZone
## The end of the course.


func make_report() -> ContactReport:
	return ContactReport.new(ContactKind.Value.FINISH, entity_id)
