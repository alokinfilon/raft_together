class_name PauseService
extends IPauseService
## The only writer of the tree's pause flag and of the audio mute.

const MASTER_BUS := 0

var _tree: SceneTree
var _events: AppEvents
var _log: ILog
var _holds: Array[PauseHold] = []
var _user_muted := false


func _init(tree: SceneTree, events: AppEvents, log: ILog) -> void:
	_tree = tree
	_events = events
	_log = log


func set_user_mute(muted: bool) -> void:
	if _user_muted == muted:
		return
	_user_muted = muted
	AudioServer.set_bus_mute(MASTER_BUS, is_paused() or _user_muted)


func acquire(reason: PauseReason.Value) -> PauseHold:
	var hold := PauseHold.new(reason, _release)
	_holds.append(hold)
	_log.write(ILog.Category.FLOW, ILog.Level.INFO, "Hold %s taken" % PauseReason.Value.keys()[reason])
	if _holds.size() == 1:
		_apply(true)
	return hold


func is_paused() -> bool:
	return not _holds.is_empty()


func reasons() -> Array[int]:
	var held: Array[int] = []
	for hold in _holds:
		held.append(hold.reason)
	return held


## Releases every hold, so quitting never leaves the tree paused.
func dispose() -> void:
	while not _holds.is_empty():
		_holds.back().dispose()


func _release(hold: PauseHold) -> void:
	_holds.erase(hold)
	_log.write(ILog.Category.FLOW, ILog.Level.INFO, "Hold %s released" % PauseReason.Value.keys()[hold.reason])
	if _holds.is_empty():
		_apply(false)


func _apply(paused: bool) -> void:
	_tree.paused = paused
	AudioServer.set_bus_mute(MASTER_BUS, paused or _user_muted)
	_events.pause_changed.publish(paused)
