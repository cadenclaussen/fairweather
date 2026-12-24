shader_type sky;
// Late golden afternoon: warm near the sun, clear blue overhead, thin high cloud
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	vec3 c = mix(vec3(0.62, 0.66, 0.68), vec3(0.10, 0.23, 0.50), pow(up, 0.5));
	c = mix(c, vec3(1.0, 0.70, 0.40), pow(s, 3.0) * 0.55 * (1.0 - up * 0.6));
	vec2 q = d.xz / (d.y + 0.18);
	float n = texture(noise_t, q * vec2(0.09, 0.21)).r * 0.6 + texture(noise_t, q * vec2(0.31, 0.62) + 0.3).r * 0.4;
	float cl = smoothstep(0.50, 0.85, n) * smoothstep(0.02, 0.22, d.y);
	c = mix(c, mix(vec3(0.86, 0.84, 0.84), vec3(1.25, 1.0, 0.76), pow(s, 2.0)), cl * 0.6);
	c += vec3(1.0, 0.72, 0.40) * (pow(s, 60.0) * 0.5 + pow(s, 700.0) * 2.0);
	if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.85, 0.6) * smoothstep(0.99985, 0.99993, s) * 25.0;
	COLOR = c;
}
