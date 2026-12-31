shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The lookouts' amber flare (scripts/signal_fires.gd): a hard point of light with a soft glow, never smaller on the screen than it can be seen
uniform float bright = 0.0;
uniform float least = 0.13; // its glow, as a share of how far off it is
uniform vec3 tint = vec3(1.0, 0.56, 0.14);
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	float far = distance(CAMERA_POSITION_WORLD, c);
	vec4 v = VIEW_MATRIX * vec4(c, 1.0);
	v.xy += VERTEX.xy * max(9.0, far * least);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.085, 0.045, r);
	float glow = pow(max(0.0, 1.0 - r), 3.5) * 0.55 + exp(-r * 22.0) * 1.2;
	ALBEDO = (vec3(1.0, 0.86, 0.55) * core * 5.0 + tint * glow) * bright;
	ALPHA = clamp((core + glow * 1.6) * bright, 0.0, 0.92); // against a bright sky it would only turn white
}
