@abstract
class_name IProfileMigration
extends RefCounted
## Upgrades a saved tree by one schema version. Pure: no files, clock, random or catalogue.

@abstract func from_version() -> int

## Returns the new tree, or null when the input cannot be upgraded.
@abstract func apply(input: Dictionary) -> Variant
