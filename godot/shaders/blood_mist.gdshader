shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// A puff of drops too fine to be seen one by one, where the knife has gone through (scripts/spill.gd).
// INSTANCE_CUSTOM: how much of it is left, and a number to make each one different.
varying float left;
varying float seed;
void vertex() {
	left = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y;
	float wide = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * wide, INV_VIEW_MATRIX[1] * wide, INV_VIEW_MATRIX[2] * wide, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
float rand(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(i), rand(i + vec2(1, 0)), f.x), mix(rand(i + vec2(0, 1)), rand(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 6.0 + seed * 19.0;
	float n = soft(p) * 0.6 + soft(p * 3.3) * 0.4;
	float grain = soft(UV * 70.0 + seed * 31.0);
	float near = 1.0 - length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.085, 0.0045, 0.0038);
	ROUGHNESS = 0.5;
	ALPHA = clamp((near + n - 0.75) * 1.6, 0.0, 1.0) * mix(0.35, 1.0, step(0.55, grain)) * left * 0.55;
}
