class_name ConsentService
extends IConsentService
## Everything denied. Kept in memory until Phase 13 saves the answers.

var _granted := {}


func is_allowed(category: ConsentCategory.Value) -> bool:
	return _granted.get(category, false)


func set_allowed(category: ConsentCategory.Value, allowed: bool) -> void:
	if is_allowed(category) == allowed:
		return
	_granted[category] = allowed
	changed.publish(category)
