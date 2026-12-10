shader_type spatial;
// River water for the phone renderer: one flat quad, no lights, three texture reads.
// Two drifting noise patterns make the swell; where they nearly meet a bright net shows.
render_mode unshaded;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.03, 0.31, 0.72);
uniform vec3 shallow : source_color = vec3(0.12, 0.55, 0.93);
uniform vec3 light : source_color = vec3(0.62, 0.9, 1.0);
uniform vec3 sky : source_color = vec3(0.55, 0.8, 0.98);

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float swell = texture(noise, ground * 0.055 + TIME * vec2(0.008, 0.035)).r;
	float chop = texture(noise, ground * 0.13 + TIME * vec2(-0.03, 0.05)).r;
	float fine = texture(noise, ground * 0.29 + TIME * vec2(0.045, 0.07)).r;
	vec3 colour = mix(deep, shallow, smoothstep(0.3, 0.72, swell * 0.6 + chop * 0.4));
	float net = 1.0 - smoothstep(0.0, 0.055, abs(chop - swell));
	colour = mix(colour, light, net * 0.3);
	colour = mix(colour, light, smoothstep(0.66, 0.8, fine) * 0.55);
	colour = mix(colour, vec3(1.0), smoothstep(0.76, 0.84, fine * 0.7 + chop * 0.3));
	// the far water takes on the sky
	float glance = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(colour, sky, glance * glance * glance * 0.55);
}
