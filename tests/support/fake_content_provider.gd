extends IContentProvider
## Content that can fail, be late or never come, and counts what was not given back.

signal released

enum Mode { WORKS, FAILS, HANGS }


class Lease extends ContentLease:
	var _content: Resource
	var disposed := false

	func _init(held: Resource) -> void:
		_content = held

	func content() -> Resource:
		return _content

	func dispose() -> void:
		disposed = true
		_content = null


var mode := Mode.WORKS
var catalogue: GameCatalogue
var leases: Array[Lease] = []
## Called just before a lease is handed over.
var before_handing_over := Callable()


func load_async(id: String, _cancel: CancelFlag) -> ContentLease:
	if mode == Mode.FAILS:
		return null
	if mode == Mode.HANGS:
		await released
	var lease := Lease.new(catalogue.level(id).prefab)
	leases.append(lease)
	if before_handing_over.is_valid():
		before_handing_over.call()
	return lease


func open_leases() -> int:
	return leases.filter(func(lease: Lease) -> bool: return not lease.disposed).size()
