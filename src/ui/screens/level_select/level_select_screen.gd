class_name LevelSelectScreen
extends ScreenView
## The list of levels. It builds tiles and reports presses.

signal level_pressed(level_id: String)
signal back_pressed

@export var tile_scene: PackedScene

var tiles: Array[LevelTileView] = []
## Levels already reported as having no picture.
var reported_missing := {}

@onready var title_label: Label = %Title
@onready var back_button: Button = %BackButton
@onready var message_label: Label = %MessageLabel
@onready var grid: GridContainer = %Grid


func _ready() -> void:
	back_button.pressed.connect(back_pressed.emit)


func clear() -> void:
	for tile in tiles:
		grid.remove_child(tile)
		tile.queue_free()
	tiles.clear()
	message_label.visible = false


func add_tile() -> LevelTileView:
	var tile := tile_scene.instantiate() as LevelTileView
	grid.add_child(tile)
	tile.pressed.connect(func() -> void: level_pressed.emit(tile.level_id))
	tiles.append(tile)
	return tile


func show_message(text: String) -> void:
	message_label.text = text
	message_label.visible = true
