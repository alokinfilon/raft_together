extends SceneTree
## Draws the placeholder menu pictures from simple shapes, so they are our own work:
##   godot --headless --path . --script res://tools/make_menu_art.gd

const SKY := Color(0.55, 0.76, 0.9)
const BANK := Color(0.27, 0.5, 0.3)
const WATER := Color(0.13, 0.42, 0.56)
const RIPPLE := Color(0.36, 0.64, 0.74)
const WOOD := Color(0.62, 0.42, 0.22)
const SEAM := Color(0.38, 0.25, 0.13)
const SAIL := Color(0.96, 0.92, 0.82)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/ui")
	_save(_scene(960, 540, SKY.darkened(0.45), 0.35), "backdrop")
	_save(_scene(256, 144, SKY, 1.0), "thumbnail_greybox_01", 1)
	_save(_scene(256, 144, Color(0.96, 0.7, 0.5), 1.0), "thumbnail_greybox_02", 2)
	var empty := Image.create(256, 144, false, Image.FORMAT_RGBA8)
	empty.fill(Color(0.3, 0.36, 0.42))
	empty.fill_rect(Rect2i(0, 90, 256, 54), WATER.darkened(0.3))
	_save(empty, "thumbnail_placeholder")
	var tick := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for step in 20:
		tick.fill_rect(Rect2i(6 + step, 30 + step, 10, 10), Color.WHITE)
	for step in 30:
		tick.fill_rect(Rect2i(26 + step, 49 - step, 10, 10), Color.WHITE)
	_save(tick, "mark_done")
	var lock := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	lock.fill_rect(Rect2i(18, 6, 28, 8), Color.WHITE)
	lock.fill_rect(Rect2i(18, 6, 8, 28), Color.WHITE)
	lock.fill_rect(Rect2i(38, 6, 8, 28), Color.WHITE)
	lock.fill_rect(Rect2i(10, 30, 44, 30), Color.WHITE)
	_save(lock, "mark_locked")
	quit()


## A river between two banks with a raft on it. Brightness dims it behind menu text.
func _scene(width: int, height: int, sky: Color, brightness: float) -> Image:
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	var shade := func(colour: Color) -> Color: return colour.darkened(1.0 - brightness)
	image.fill(shade.call(sky))
	var horizon := height * 2 / 5
	for y in range(horizon, height):
		var far := float(y - horizon) / (height - horizon)
		var half := int(width * (0.12 + 0.36 * far))
		image.fill_rect(Rect2i(0, y, width, 1), shade.call(BANK))
		image.fill_rect(Rect2i(width / 2 - half, y, half * 2, 1), shade.call(WATER))
		if y % (height / 12) < height / 90 + 1:
			image.fill_rect(Rect2i(width / 2 - half / 2, y, half / 3, 1), shade.call(RIPPLE))
			image.fill_rect(Rect2i(width / 2 + half / 4, y, half / 4, 1), shade.call(RIPPLE))
	var deck := Rect2i(width * 38 / 100, height * 72 / 100, width * 24 / 100, height * 12 / 100)
	image.fill_rect(deck, shade.call(WOOD))
	for log_index in range(1, 5):
		image.fill_rect(Rect2i(deck.position.x + deck.size.x * log_index / 5, deck.position.y,
			maxi(width / 256, 1), deck.size.y), shade.call(SEAM))
	image.fill_rect(Rect2i(width / 2, height * 48 / 100, maxi(width / 160, 2), height * 24 / 100), shade.call(SEAM))
	image.fill_rect(Rect2i(width / 2 + width / 160, height * 50 / 100, width / 10, height * 14 / 100), shade.call(SAIL))
	return image


## stars: that many dots in the corner, to tell the practice levels apart without colour.
func _save(image: Image, name: String, dots: int = 0) -> void:
	for dot in dots:
		image.fill_rect(Rect2i(12 + dot * 24, 12, 16, 16), Color.WHITE)
	image.save_png("res://art/ui/%s.png" % name)
	print("art/ui/%s.png" % name)
