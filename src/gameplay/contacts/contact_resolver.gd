class_name ContactResolver
extends IContactSink
## Holds the contacts of a tick until its post step, one per thing and kind. The referee
## judges them in its own fixed order, so the order they arrive in does not matter.

const CAPACITY := 32
## Kinds that can end a run, kept when there is no room.
const DECISIVE := [ContactKind.Value.HAZARD, ContactKind.Value.OUT_OF_BOUNDS,
	ContactKind.Value.BLAST, ContactKind.Value.FINISH]

## Set by the run composer.
var log: ILog

var _waiting: Array[ContactReport] = []
var _seen := {}
var _overflowed := false


func report(contact: ContactReport) -> void:
	var key := Vector2i(contact.kind, contact.entity_id)
	if _seen.has(key):
		return
	if _waiting.size() >= CAPACITY and not _make_room(contact):
		return
	_seen[key] = true
	_waiting.append(contact)


func flush(referee: RunReferee) -> void:
	for contact in _waiting:
		referee.report(contact)
	_waiting.clear()
	_seen.clear()


func _make_room(contact: ContactReport) -> bool:
	if not _overflowed and log != null:
		log.failure(ILog.Category.PHYSICS, "contacts", "more than %d in one tick" % CAPACITY)
	_overflowed = true
	if not contact.kind in DECISIVE:
		return false
	for index in _waiting.size():
		if not _waiting[index].kind in DECISIVE:
			_waiting.remove_at(index)
			return true
	return false
