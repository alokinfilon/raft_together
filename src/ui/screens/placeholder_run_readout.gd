class_name PlaceholderRunReadout
extends Control
## Countdown, energy and hits while a run exists. Temporary, replaced in Phase 17.
## It only reads; its subscriptions end with the run.

var _texts: ITextSource
var _run: RunScope

@onready var energy_bar: ProgressBar = %EnergyBar
@onready var energy_label: Label = %EnergyLabel
@onready var hits_label: Label = %HitsLabel
@onready var countdown_label: Label = %CountdownLabel


func _ready() -> void:
	visible = false
	set_process(false)


func bind(texts: ITextSource) -> void:
	_texts = texts


## Null hides it.
func show_run(run: RunScope) -> void:
	_run = run
	visible = run != null
	set_process(run != null)
	if run == null:
		return
	# current values first, then the changes
	_set_energy(run.energy.value, run.energy.maximum)
	_set_hits(run.referee.hit_count)
	_set_countdown()
	run.bag.add(run.events.energy_changed.subscribe(func(change: EnergyChange) -> void:
		_set_energy(change.value, change.maximum)))
	run.bag.add(run.events.hazard_hit.subscribe(func(hit: HazardHitInfo) -> void:
		_set_hits(hit.hit_count)))


func _process(_delta: float) -> void:
	if _run != null and not _run.is_disposed():
		_set_countdown()


func _set_energy(value: float, maximum: float) -> void:
	energy_bar.max_value = maximum
	energy_bar.value = value
	energy_label.text = "%s %d" % [_texts.text_for("hud.energy"), ceili(value - 0.0001)]


func _set_hits(hits: int) -> void:
	hits_label.text = "%s %d" % [_texts.text_for("hud.hits"), hits]


func _set_countdown() -> void:
	var counting := _run.phase == RunPhase.Value.COUNTDOWN or _run.phase == RunPhase.Value.PREPARING
	countdown_label.visible = counting
	if counting:
		countdown_label.text = str(ceili(_run.referee.countdown_left_seconds() - 0.0001))
