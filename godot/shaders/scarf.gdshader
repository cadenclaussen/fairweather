shader_type spatial;
render_mode cull_disabled;
// Ines's scarf: knitted wool in a red that nothing else in the valley has
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 u = UV * vec2(46.0, 15.0);
	// rows of stitches, each a small V
	vec2 c = fract(u) - 0.5;
	float v = abs(c.x) * 0.9 + c.y * 0.6;
	float stitch = smoothstep(0.0, 0.5, abs(fract(v * 1.4) - 0.5) + 0.12);
	float near = 1.0 - smoothstep(0.15, 0.6, fwidth(u.x) + fwidth(u.y));
	float wool = texture(noise_t, UV * vec2(9.0, 3.0)).r;
	ALBEDO = vec3(0.62, 0.018, 0.022) * mix(0.85, mix(0.55, 1.15, stitch), near) * (0.8 + 0.4 * wool) * COLOR.r;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	NORMAL_MAP = vec3(0.5 + c.x * 0.5 * near, 0.5 - c.y * 0.4 * near, 1.0);
	NORMAL_MAP_DEPTH = 0.6;
	BACKLIGHT = vec3(0.10, 0.004, 0.004);
}
