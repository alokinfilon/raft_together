class_name SafeArea
extends Node
## Keeps its parent, a full-screen Control, clear of cut-outs and system bars. Put
## backgrounds outside that parent. Only phones report an area that means anything here.


func _ready() -> void:
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var control := get_parent() as Control
	if control == null or not OS.has_feature("mobile"):
		return
	var margins := margins_for(DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(), control.get_viewport_rect().size)
	control.offset_left = margins.x
	control.offset_top = margins.y
	control.offset_right = -margins.z
	control.offset_bottom = -margins.w


## Left, top, right and bottom margins in the view's units. Zero for an area that makes no sense.
static func margins_for(safe: Rect2i, window: Vector2i, view: Vector2) -> Vector4:
	if window.x <= 0 or window.y <= 0 or not safe.has_area():
		return Vector4.ZERO
	var scale := view / Vector2(window)
	return Vector4(
		clampi(safe.position.x, 0, window.x / 4) * scale.x,
		clampi(safe.position.y, 0, window.y / 4) * scale.y,
		clampi(window.x - safe.end.x, 0, window.x / 4) * scale.x,
		clampi(window.y - safe.end.y, 0, window.y / 4) * scale.y)
