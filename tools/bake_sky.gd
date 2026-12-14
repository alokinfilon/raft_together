extends SceneTree
## Paints art/sky/valley.gdshader into the picture the game shows. Run it with a window:
##   godot --path . --script res://tools/bake_sky.gd

const SOURCE := "res://art/sky/valley.gdshader"
const PICTURE := "res://art/environment/valley_sky.png"
const SIZE := Vector2i(2048, 256)


func _initialize() -> void:
	_bake()


func _bake() -> void:
	# the same code, run over a flat rectangle: each pixel stands for one direction
	var code := (load(SOURCE) as Shader).code
	code = code.replace("shader_type sky;", "shader_type canvas_item;")
	code = code.replace("void sky() {", """void fragment() {
	float turn = (UV.x - 0.5) * TAU;
	float rise = mix(0.35, -0.15, UV.y);
	float level = sqrt(1.0 - rise * rise);
	vec3 EYEDIR = vec3(sin(turn) * level, rise, -cos(turn) * level);""")
	code = code.replace("COLOR = colour;", "COLOR = vec4(colour, 1.0);")
	var shader := Shader.new()
	shader.code = code
	var material := ShaderMaterial.new()
	material.shader = shader
	var view := SubViewport.new()
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sheet := ColorRect.new()
	sheet.size = Vector2(SIZE)
	sheet.material = material
	view.add_child(sheet)
	for frame in 4:
		await process_frame
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	if image.save_png(PICTURE) != OK:
		push_error("could not save " + PICTURE)
		quit(1)
		return
	print("saved ", PICTURE)
	quit()
