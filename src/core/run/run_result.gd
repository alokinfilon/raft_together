class_name RunResult
extends RefCounted
## How one run ended. Built once.

var run_id: RunId
var level_id: String
var outcome: RunOutcome.Value
## Ticks and seconds of play, not counting the countdown or time paused.
var ticks: int
var seconds: float
var hit_count: int
var pickup_count: int
## -1 when no checkpoint was reached.
var checkpoint_index: int
