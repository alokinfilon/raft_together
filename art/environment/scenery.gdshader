shader_type spatial;
// Everything standing on the banks. The sun never moves, so its light is added once per
// corner and the engine's lighting, which the phone cannot afford, is not used.
render_mode unshaded, fog_disabled;

#include "res://art/environment/haze.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0);
// towards the sun of scenes/play.tscn
uniform vec3 to_sun = vec3(0.4015, 0.714, 0.5734);
uniform float shade_light = 0.32;

varying vec3 lit;
varying float far;

void vertex() {
	vec3 facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// this renderer takes colour as seen on screen, so the light is brought to that scale
	float light = shade_light + max(dot(facing, to_sun), 0.0);
	lit = COLOR.rgb * tint * pow(light, 1.0 / 2.2);
	far = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	ALBEDO = mix(lit, haze, far);
}
