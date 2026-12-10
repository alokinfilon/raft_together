shader_type sky;
// The far country, painted on the sky: clouds, two ranges of mountains, wooded hills and the
// ground beyond the modelled land. No geometry, and it never moves, as the camera never turns.

uniform vec3 sky_high : source_color = vec3(0.33, 0.62, 0.93);
uniform vec3 sky_low : source_color = vec3(0.75, 0.88, 0.97);
uniform vec3 far_rock : source_color = vec3(0.52, 0.65, 0.76);
uniform vec3 near_rock : source_color = vec3(0.45, 0.57, 0.6);
uniform vec3 hill : source_color = vec3(0.37, 0.57, 0.36);
uniform vec3 woods : source_color = vec3(0.22, 0.43, 0.2);
uniform vec3 ground : source_color = vec3(0.34, 0.54, 0.21);

float hash(float n) {
	return fract(sin(n * 91.17) * 43758.55);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.55);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
			mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

// straight-sided peaks: x is the height, y the slope, which picks the lit face
vec2 peaks(float around, float spacing, float seed) {
	float x = around / spacing + seed;
	float a = hash(floor(x));
	float b = hash(floor(x) + 1.0);
	return vec2(mix(a, b, fract(x)), b - a);
}

void sky() {
	float around = atan(EYEDIR.x, -EYEDIR.z);
	float up = EYEDIR.y;
	vec3 colour = mix(sky_low, sky_high, smoothstep(0.02, 0.35, up));
	vec2 cloud_at = vec2(around * 4.0, up * 16.0);
	float cloud = soft(cloud_at) * 0.55 + soft(cloud_at * 2.3 + 7.0) * 0.3 + soft(cloud_at * 5.1) * 0.15;
	colour = mix(colour, vec3(1.0), smoothstep(0.55, 0.72, cloud) * smoothstep(0.07, 0.12, up) * 0.9);

	vec2 far = peaks(around, 0.17, 3.0);
	vec2 jag = peaks(around, 0.05, 11.0);
	if (up < 0.035 + far.x * 0.085 + jag.x * 0.012) {
		colour = mix(far_rock * (far.y > 0.0 ? 1.12 : 0.94), sky_low, 0.3);
	}
	vec2 near = peaks(around, 0.23, 40.0);
	if (up < 0.015 + near.x * near.x * 0.085 + jag.x * 0.006) {
		colour = mix(near_rock * (near.y > 0.0 ? 1.14 : 0.9), sky_low, 0.14);
	}
	float roll = 0.018 + 0.012 * sin(around * 7.0) + 0.008 * sin(around * 17.0 + 2.0);
	if (up < roll) {
		colour = mix(hill, sky_low, 0.18);
	}
	// a line of round tree tops
	float tree = around * 90.0;
	float crown = sqrt(max(0.25 - pow(fract(tree) - 0.5, 2.0), 0.0));
	if (up < roll * 0.4 + crown * 0.012 * step(0.35, hash(floor(tree)))) {
		colour = mix(woods, sky_low, 0.15);
	}
	if (up < 0.0) {
		colour = mix(mix(hill, sky_low, 0.18), ground, smoothstep(0.0, 0.12, -up));
	}
	COLOR = colour;
}
