class_name PlayerProfile
extends IReadOnlyProfile
## The progress record, kept as the tree that is saved, so fields this version does not know
## survive being written again. Only the repository changes it.

## How many run ids are remembered, so one result is never counted twice.
const APPLIED_KEPT := 32

var _data: Dictionary


## content is already at the current schema; anything missing or of the wrong type gets its
## default.
func _init(content: Dictionary = {}) -> void:
	_data = content.duplicate(true)
	_need(_data, "levels", {})
	_need(_data, "cosmetics", {})
	_need(_data.cosmetics, "unlocked", [])
	_need(_data.cosmetics, "selected", {})
	_need(_data, "milestones", [])
	_need(_data, "appliedRunIds", [])


func snapshot() -> Dictionary:
	return _data.duplicate(true)


func find_level(level_id: String) -> LevelRecord:
	var stored: Variant = _data.levels.get(level_id)
	if not stored is Dictionary:
		return null
	return LevelRecord.new(level_id, _yes(stored, "completed"),
		_whole(stored, "bestTimeMs", -1), _whole(stored, "attempts", 0))


func has_milestone(id: String) -> bool:
	return id in _data.milestones


func selected_cosmetic(slot_id: String) -> String:
	var chosen: Variant = _data.cosmetics.selected.get(slot_id)
	return chosen if chosen is String else ""


## False when this run was already counted.
func apply_run(result: RunResult) -> bool:
	var run := result.run_id.text()
	var applied: Array = _data.appliedRunIds
	if run in applied:
		return false
	applied.append(run)
	while applied.size() > APPLIED_KEPT:
		applied.pop_front()
	_need(_data.levels, result.level_id, {})
	var record: Dictionary = _data.levels[result.level_id]
	record["attempts"] = _whole(record, "attempts", 0) + 1
	var won := result.outcome == RunOutcome.Value.WON
	record["completed"] = _yes(record, "completed") or won
	if won:
		var time := roundi(result.seconds * 1000.0)
		var best := _whole(record, "bestTimeMs", -1)
		record["bestTimeMs"] = time if best < 0 else mini(best, time)
	mark_milestone(Milestones.FTUE_SEEN)
	return true


func select_cosmetic(slot_id: String, cosmetic_id: String) -> bool:
	if selected_cosmetic(slot_id) == cosmetic_id:
		return false
	_data.cosmetics.selected[slot_id] = cosmetic_id
	return true


func mark_milestone(id: String) -> bool:
	if has_milestone(id):
		return false
	_data.milestones.append(id)
	return true


static func _need(into: Dictionary, key: String, fallback: Variant) -> void:
	if typeof(into.get(key)) != typeof(fallback):
		into[key] = fallback


static func _yes(record: Dictionary, key: String) -> bool:
	var value: Variant = record.get(key)
	return value is bool and value


static func _whole(record: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = record.get(key)
	return int(value) if value is int or value is float else fallback
