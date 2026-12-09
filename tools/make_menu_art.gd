extends SceneTree
## Draws layered river, raft, and badge UI art for menus and level tiles:
##   godot --headless --path . --script res://tools/make_menu_art.gd

const SKY_TOP := Color(0.28, 0.56, 0.84)
const SKY_HORIZON := Color(0.74, 0.88, 0.96)
const SUNSET_TOP := Color(0.38, 0.34, 0.62)
const SUNSET_HORIZON := Color(0.98, 0.68, 0.44)
const MOUNTAIN := Color(0.24, 0.38, 0.48)
const BANK := Color(0.22, 0.48, 0.26)
const BANK_EDGE := Color(0.45, 0.60, 0.34)
const WATER_DEEP := Color(0.08, 0.34, 0.52)
const WATER_SHALLOW := Color(0.18, 0.54, 0.68)
const RIPPLE := Color(0.55, 0.84, 0.92, 0.75)
const WOOD := Color(0.64, 0.42, 0.20)
const SEAM := Color(0.36, 0.22, 0.10)
const SAIL := Color(0.98, 0.94, 0.84)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/ui")
	_save(_scene(960, 540, SKY_TOP.darkened(0.4), SKY_HORIZON.darkened(0.45), 0.45), "backdrop")
	_save(_scene(256, 144, SKY_TOP, SKY_HORIZON, 1.0), "thumbnail_greybox_01", 1)
	_save(_scene(256, 144, SUNSET_TOP, SUNSET_HORIZON, 1.0), "thumbnail_greybox_02", 2)
	_save(_scene(256, 144, Color(0.14, 0.28, 0.44), Color(0.46, 0.86, 0.72), 1.0), "thumbnail_greybox_03", 3)

	var empty := Image.create(256, 144, false, Image.FORMAT_RGBA8)
	for y in 144:
		var t := float(y) / 143.0
		empty.fill_rect(Rect2i(0, y, 256, 1), Color(0.24, 0.30, 0.38).lerp(WATER_DEEP, t))
	_save(empty, "thumbnail_placeholder")

	var tick := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	_draw_circle(tick, Vector2(32, 32), 28.0, Color(0.16, 0.72, 0.36))
	_draw_circle(tick, Vector2(32, 32), 24.0, Color(0.22, 0.82, 0.44))
	for step in 14:
		tick.fill_rect(Rect2i(14 + step, 32 + step, 7, 7), Color.WHITE)
	for step in 22:
		tick.fill_rect(Rect2i(28 + step, 45 - step, 7, 7), Color.WHITE)
	_save(tick, "mark_done")

	var lock := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	_draw_circle(lock, Vector2(32, 32), 28.0, Color(0.26, 0.28, 0.34))
	lock.fill_rect(Rect2i(21, 13, 22, 6), Color.WHITE)
	lock.fill_rect(Rect2i(21, 13, 6, 18), Color.WHITE)
	lock.fill_rect(Rect2i(37, 13, 6, 18), Color.WHITE)
	lock.fill_rect(Rect2i(16, 29, 32, 22), Color.WHITE)
	_save(lock, "mark_locked")
	quit()


func _scene(width: int, height: int, sky_top: Color, sky_bot: Color, brightness: float) -> Image:
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	var shade := func(c: Color) -> Color: return c.darkened(1.0 - brightness)
	var horizon := height * 2 / 5

	for y in horizon:
		var t := float(y) / maxi(1, horizon - 1)
		image.fill_rect(Rect2i(0, y, width, 1), shade.call(sky_top.lerp(sky_bot, t)))

	# Distant hills
	for x in width:
		var hill_h := int((sin(float(x) / float(width) * PI * 3.0) * 0.5 + 0.5) * float(horizon) * 0.28)
		if hill_h > 0:
			image.fill_rect(Rect2i(x, horizon - hill_h, 1, hill_h), shade.call(MOUNTAIN))

	# River and shaded banks
	for y in range(horizon, height):
		var far := float(y - horizon) / float(height - horizon)
		var half := int(width * (0.11 + 0.37 * far))
		image.fill_rect(Rect2i(0, y, width, 1), shade.call(BANK.lerp(BANK.darkened(0.2), far)))
		var edge := maxi(2, width / 96)
		image.fill_rect(Rect2i(width / 2 - half - edge, y, half * 2 + edge * 2, 1), shade.call(BANK_EDGE))
		image.fill_rect(Rect2i(width / 2 - half, y, half * 2, 1), shade.call(WATER_DEEP.lerp(WATER_SHALLOW, far)))
		if y % (height / 10) < maxi(1, height / 85):
			image.fill_rect(Rect2i(width / 2 - half / 2, y, half / 3, 1), shade.call(RIPPLE))
			image.fill_rect(Rect2i(width / 2 + half / 5, y, half / 4, 1), shade.call(RIPPLE))

	# Raft & sail
	var deck := Rect2i(width * 38 / 100, height * 70 / 100, width * 24 / 100, height * 13 / 100)
	image.fill_rect(deck, shade.call(WOOD))
	for log_index in range(1, 5):
		image.fill_rect(Rect2i(deck.position.x + deck.size.x * log_index / 5, deck.position.y,
			maxi(width / 240, 1), deck.size.y), shade.call(SEAM))
	image.fill_rect(Rect2i(width / 2, height * 45 / 100, maxi(width / 150, 2), height * 25 / 100), shade.call(SEAM))
	image.fill_rect(Rect2i(width / 2 + maxi(width / 150, 2), height * 47 / 100, width / 9, height * 15 / 100), shade.call(SAIL))
	return image


func _draw_circle(image: Image, center: Vector2, radius: float, color: Color) -> void:
	var r2 := radius * radius
	for y in image.get_height():
		for x in image.get_width():
			if Vector2(x + 0.5, y + 0.5).distance_squared_to(center) <= r2:
				image.set_pixel(x, y, color)


func _save(image: Image, name: String, badges: int = 0) -> void:
	for badge in badges:
		image.fill_rect(Rect2i(10 + badge * 22, 10, 14, 14), Color(1.0, 0.92, 0.45))
	image.save_png("res://art/ui/%s.png" % name)
	print("art/ui/%s.png" % name)
