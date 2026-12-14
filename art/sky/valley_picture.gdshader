shader_type sky;
// The far country from a picture painted once by tools/bake_sky.gd out of valley.gdshader:
// one read per pixel instead of working the mountains and clouds out every frame.

uniform sampler2D picture : source_color, filter_linear, repeat_enable;
// the heights, as EYEDIR.y, that the picture's bottom and top rows hold
const float LOWEST = -0.15;
const float HIGHEST = 0.35;

void sky() {
	float across = atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5;
	float down = clamp((HIGHEST - EYEDIR.y) / (HIGHEST - LOWEST), 0.002, 0.998);
	// the sharpest copy always: the jump where atan wraps would otherwise pick a blurred one
	COLOR = textureLod(picture, vec2(across, down), 0.0).rgb;
}
