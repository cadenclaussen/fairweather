shader_type spatial;
// The frozen lake: cloudy white ice that holds, clear blue ice that is thin, and white cracks. Only the look; no strain rules yet.
uniform sampler2D noise_t : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float crack(vec2 p, float w) {
	vec2 c = floor(p), f = fract(p), near = vec2(8.0), at = vec2(0.0);
	float d = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)), r = g + h2(c + g) - f; if (dot(r, r) < d) { d = dot(r, r); near = r; at = g; } }
	d = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { vec2 g = at + vec2(float(i), float(j)), r = g + h2(c + g) - f; if (dot(near - r, near - r) > 0.0001) d = min(d, dot(0.5 * (near + r), normalize(r - near))); }
	float aa = fwidth(p.x) + fwidth(p.y);
	return smoothstep(w + aa, 0.0, d) * w / (w + aa);
}
void fragment() {
	vec2 p = wp.xz;
	float big = texture(noise_t, p * 0.0021).r, mid = texture(noise_t, p * 0.013 + 0.2).r, fine = texture(noise_t, p * 0.19).r;
	float cloudy = smoothstep(0.40, 0.60, big * 0.6 + mid * 0.4);
	vec2 q = p + (vec2(mid, fine) - 0.5) * vec2(14.0, 3.0);
	float cr = max(crack(q / 34.0, 0.010), crack(q / 9.0, 0.012) * 0.6);
	vec3 clear = mix(vec3(0.015, 0.10, 0.17), vec3(0.03, 0.20, 0.28), mid);
	vec3 white = mix(vec3(0.42, 0.52, 0.58), vec3(0.66, 0.72, 0.75), fine);
	ALBEDO = mix(mix(clear, white, cloudy * (0.65 + 0.35 * fine)), vec3(0.80, 0.86, 0.88), cr);
	ROUGHNESS = mix(0.10, 0.50, max(cloudy, cr)) + fine * 0.08;
	SPECULAR = 0.5;
}
