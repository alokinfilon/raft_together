shader_type spatial;
// River water for the phone renderer: one surface, no lights, four texture reads.
// Two rippled normal maps drift downstream at different speeds and reflect the sky and sun;
// long soft streaks along the current show which way it runs.
render_mode unshaded, fog_disabled;

#include "res://art/environment/haze.gdshaderinc"

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
// true: UV holds metres across and along the stream, so the current follows the bends
uniform bool along_uv = false;
uniform float current = 0.9;
uniform vec3 deep : source_color = vec3(0.03, 0.27, 0.68);
uniform vec3 shallow : source_color = vec3(0.1, 0.5, 0.9);
uniform vec3 sky : source_color = vec3(0.62, 0.82, 0.96);
uniform vec3 foam : source_color = vec3(0.72, 0.92, 1.0);

varying vec2 stream;

void vertex() {
	vec2 ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	stream = along_uv ? UV : vec2(ground.x, -ground.y);
}

void fragment() {
	vec2 flow = stream - vec2(0.0, TIME * current);
	vec3 one = texture(ripples, flow * vec2(0.11, 0.08)).xyz * 2.0 - 1.0;
	vec3 two = texture(ripples, (stream - vec2(TIME * 0.15, TIME * current * 1.6)) * vec2(0.23, 0.18)).xyz * 2.0 - 1.0;
	vec2 slope = (one.xy + two.xy * 0.7) * 0.22;
	vec3 surface = normalize((VIEW_MATRIX * vec4(slope.x, 1.0, -slope.y, 0.0)).xyz);
	// broad patches of deeper and shallower colour, carried along slowly
	float depth = texture(noise, (stream - vec2(0.0, TIME * current * 0.5)) * vec2(0.035, 0.018)).r;
	vec3 colour = mix(deep, shallow, smoothstep(0.3, 0.7, depth));
	float fresnel = pow(1.0 - clamp(dot(surface, VIEW), 0.0, 1.0), 4.0);
	colour = mix(colour, sky, clamp(0.04 + fresnel * 0.6, 0.0, 0.5));
	// streaks drawn out along the current
	float line = texture(noise, flow * vec2(0.21, 0.028) + slope * 0.12).r;
	colour = mix(colour, foam, smoothstep(0.64, 0.74, line) * 0.35);
	vec3 sun = normalize((VIEW_MATRIX * vec4(0.15, 0.55, -0.82, 0.0)).xyz);
	float glint = pow(max(dot(reflect(-VIEW, surface), sun), 0.0), 90.0);
	ALBEDO = mix(colour + vec3(glint * 0.3), haze, haze_at(length(VERTEX)));
}
