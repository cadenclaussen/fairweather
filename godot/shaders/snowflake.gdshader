shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A falling flake: a small soft dot, blue-grey in the night and warm where the fire lights it. It melts over the flames.
uniform vec3 fire_at;
uniform float fire_heat = 1.0;
varying float seen;
varying vec3 tint;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float dist = distance(CAMERA_POSITION_WORLD, at);
	size = max(size, dist * 0.0034); // never thinner than a dot on the screen: it would flicker
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	float age = INSTANCE_CUSTOM.y;
	float to_fire = distance(at, fire_at + vec3(0.0, 0.4, 0.0));
	float melted = 1.0 - smoothstep(0.5, 1.1, length(at.xz - fire_at.xz));
	seen = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.85, 1.0, age)) * smoothstep(0.5, 1.1, dist) * (1.0 - smoothstep(9.0, 14.0, dist)) * (1.0 - melted * fire_heat);
	tint = vec3(0.42, 0.48, 0.60) + vec3(1.0, 0.55, 0.24) * fire_heat * 2.2 / (1.0 + to_fire * to_fire * 0.6);
}
void fragment() {
	ALBEDO = tint;
	ALPHA = smoothstep(1.0, 0.25, length(UV * 2.0 - 1.0)) * seen * 0.9;
}
