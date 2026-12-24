shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Window glass: nearly clear, dusty and frosted, with cracks where cracks is 1
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float cracks = 0.0;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
float line(vec2 p) {
	vec2 g = floor(p), best = vec2(9.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 q = g + vec2(float(i), float(j)); float d = length(q + h2(q) - p);
		if (d < best.x) best = vec2(d, best.x); else if (d < best.y) best.y = d;
	}
	return best.y - best.x;
}
void fragment() {
	float n = texture(noise_t, UV * 0.8).r, f = texture(noise_t, UV * 5.0).r;
	vec2 hit = UV - vec2(0.55, 0.62); float r = length(hit);
	vec2 q = vec2(atan(hit.y, hit.x) * 2.2, log(r + 0.05) * 1.7) + (n - 0.5) * 0.12;
	float e = line(q), aa = fwidth(e) + 0.004;
	float k = (1.0 - smoothstep(aa * 0.6, aa * 1.8, e)) * cracks;
	float frost = smoothstep(0.48, 0.75, n * 0.7 + f * 0.3 + smoothstep(0.35, 0.0, UV.y) * 0.12);
	ALBEDO = mix(vec3(0.20, 0.24, 0.26), vec3(0.75, 0.8, 0.85), max(k, frost * 0.6));
	ALPHA = clamp(0.13 + frost * 0.32 + k * 0.38, 0.0, 0.9);
	ROUGHNESS = mix(0.08, 0.6, max(frost, k));
	SPECULAR = 0.6;
}
