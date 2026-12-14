class_name LevelAvailability
extends RefCounted
## Whether a level may be played: first level is open; each following level opens after the previous is completed,
## unless its definition says it is always open.

var _catalogue: GameCatalogue
var _profile: ProfileRepository


func configure(catalogue: GameCatalogue, profile: ProfileRepository) -> void:
	_catalogue = catalogue
	_profile = profile


func is_open(level_id: String) -> bool:
	if _catalogue == null or _profile == null or _profile.current == null:
		return true
	for index in _catalogue.levels.size():
		var level := _catalogue.levels[index]
		if level == null or level.id != level_id:
			continue
		if index == 0 or level.always_open:
			return true
		var previous := _catalogue.levels[index - 1]
		if previous == null:
			return true
		var record := _profile.current.find_level(previous.id)
		return record != null and record.completed
	return false
