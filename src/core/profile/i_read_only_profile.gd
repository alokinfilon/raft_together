@abstract
class_name IReadOnlyProfile
extends RefCounted
## What screens may know about progress.

## Null when the level has never been finished, won or lost.
@abstract func find_level(level_id: String) -> LevelRecord

@abstract func has_milestone(id: String) -> bool

## Empty when nothing is selected for the slot.
@abstract func selected_cosmetic(slot_id: String) -> String
