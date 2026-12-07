class_name SystemClock
extends IClock

var _started := Time.get_ticks_usec()


func utc_now() -> float:
	return Time.get_unix_time_from_system()


func since_start() -> float:
	return (Time.get_ticks_usec() - _started) / 1000000.0
