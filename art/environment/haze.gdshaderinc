// The far haze, worked out by the shaders that fill the screen. The engine's own fog costs
// too much on a weak phone, so the play scene has it switched off.
uniform vec3 haze : source_color = vec3(0.7, 0.83, 0.92);

float haze_at(float distance_to_eye) {
	return clamp((distance_to_eye - 55.0) / 95.0, 0.0, 1.0) * 0.8;
}
