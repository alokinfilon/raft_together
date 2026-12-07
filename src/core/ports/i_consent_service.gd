@abstract
class_name IConsentService
extends RefCounted
## What the player has allowed. Everything is denied until granted.

## Payload ConsentCategory.Value, when its answer changes.
var changed := EventSignal.new("consent_changed")

@abstract func is_allowed(category: ConsentCategory.Value) -> bool
