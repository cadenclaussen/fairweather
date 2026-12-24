shader_type sky;
// A clear mountain night: deep blue, thousands of stars and the Milky Way
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
float h(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
vec3 stars(vec3 d, float n, float keep, float size) {
	vec3 q = d * n, c = floor(q);
	float r = h(c);
	if (r > keep) return vec3(0.0);
	vec3 o = vec3(h(c + 7.1), h(c + 13.7), h(c + 23.3)) * 0.6 + 0.2;
	float s = smoothstep(size, 0.0, length(q - c - o));
	float b = pow(h(c + 41.0), 5.0) * 5.0 + 0.25;
	return mix(vec3(1.0, 0.80, 0.62), vec3(0.70, 0.83, 1.0), h(c + 61.0)) * s * b;
}
float cloud(vec3 d, float s) {
	vec3 w = abs(d); w /= w.x + w.y + w.z;
	return texture(noise_t, d.zy * s).r * w.x + texture(noise_t, d.xz * s).r * w.y + texture(noise_t, d.xy * s).r * w.z;
}
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.020, 0.036, 0.078), vec3(0.0035, 0.0075, 0.022), pow(up, 0.55));
	vec3 pole = normalize(vec3(-0.80, 0.30, -0.42));
	float band = exp(-pow(dot(d, pole) * 3.6, 2.0));
	float n1 = cloud(d, 0.55), n2 = cloud(d + 3.0, 1.7);
	float milk = band * smoothstep(0.25, 0.8, n1 * 0.65 + n2 * 0.35);
	float dust = exp(-pow(dot(d, pole) * 10.0 + (n1 - 0.5) * 3.0, 2.0)) * smoothstep(0.35, 0.65, n2);
	c += mix(vec3(0.030, 0.036, 0.056), vec3(0.062, 0.048, 0.042), n2) * milk * (1.0 - dust * 0.75) * 1.5;
	float low = smoothstep(0.0, 0.25, d.y);
	if (!AT_CUBEMAP_PASS) {
		c += stars(d, 130.0, 0.055, 0.13) * low * 0.9;
		c += stars(d, 260.0, 0.05 + band * 0.22, 0.19) * low * 0.28;
	}
	COLOR = c;
}
