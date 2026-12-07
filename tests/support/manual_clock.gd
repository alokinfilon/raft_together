extends IClock
## Advances only when told.

var _utc := 1000.0
var _elapsed := 0.0


func advance(seconds: float) -> void:
	_utc += seconds
	_elapsed += seconds


func utc_now() -> float:
	return _utc


func since_start() -> float:
	return _elapsed
