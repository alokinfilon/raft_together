class_name DirectContentProvider
extends IContentProvider
## Content that is already in memory, handed to it by boot as id and resource.


class Lease extends ContentLease:
	var _content: Resource

	func _init(held: Resource) -> void:
		_content = held

	func content() -> Resource:
		return _content

	func dispose() -> void:
		_content = null


var _by_id := {}
var _frame: Signal
var _log: ILog


func _init(frame: Signal, log: ILog) -> void:
	_frame = frame
	_log = log


func register(id: String, held: Resource) -> void:
	if held == null:
		return
	if _by_id.has(id):
		_log.failure(ILog.Category.CONTENT, id, "registered twice, the first is kept")
		return
	_by_id[id] = held


func load_async(id: String, cancel: CancelFlag) -> ContentLease:
	await _frame
	if cancel.cancelled:
		return null
	if not _by_id.has(id):
		_log.failure(ILog.Category.CONTENT, id, "no content has this id")
		return null
	return Lease.new(_by_id[id])
