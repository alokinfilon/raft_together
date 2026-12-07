extends IIntentSource
## Intents by tick, neutral outside the table. Counts how it is used.

var table := {}
var ticks: Array[int] = []
var resets := 0


func sample(tick: int) -> RaftIntent:
	ticks.append(tick)
	return table.get(tick, RaftIntent.new())


func reset() -> void:
	resets += 1
