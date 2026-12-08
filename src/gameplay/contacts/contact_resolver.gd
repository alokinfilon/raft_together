class_name ContactResolver
extends IContactSink
## Holds the contacts of a tick until its post step. Minimal until Phase 10, which adds
## de-duplication.

var _waiting: Array[ContactReport] = []


func report(contact: ContactReport) -> void:
	_waiting.append(contact)


func flush(referee: RunReferee) -> void:
	for contact in _waiting:
		referee.report(contact)
	_waiting.clear()
