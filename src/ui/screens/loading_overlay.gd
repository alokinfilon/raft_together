class_name LoadingOverlay
extends Control
## Covers the screen while loading and blocks touches. Back cancels the load (AppRoot).

@onready var progress_bar: ProgressBar = %ProgressBar
@onready var _label: Label = %LoadingLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func bind(texts: ITextSource) -> void:
	_label.text = texts.text_for("common.loading")


## 0 to 1.
func set_progress(fraction: float) -> void:
	progress_bar.value = fraction


func show_cover() -> void:
	visible = true


func hide_cover() -> void:
	visible = false
