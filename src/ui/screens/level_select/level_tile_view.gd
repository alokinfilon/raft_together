class_name LevelTileView
extends Button
## One level in the list: picture, name, and its state as a mark and words.

@export var placeholder: Texture2D
@export var done_mark: Texture2D
@export var locked_mark: Texture2D

var level_id := ""

@onready var picture: TextureRect = %Picture
@onready var name_label: Label = %NameLabel
@onready var mark: TextureRect = %Mark
@onready var status_label: Label = %StatusLabel


## thumbnail may be null.
func show_level(id: String, title: String, thumbnail: Texture2D, status: String,
		completed: bool, open: bool) -> void:
	level_id = id
	name_label.text = title
	picture.texture = thumbnail if thumbnail != null else placeholder
	status_label.text = status
	mark.texture = locked_mark if not open else done_mark
	mark.visible = completed or not open
	disabled = not open
