shader_type spatial;
// The solar panel at the lookouts' relay mast (radio_spots.gd): dark blue cells with thin silver lines, and frost at the edges.
uniform sampler2D noise_t : repeat_enable, filter_linear_mipmap;
varying vec2 q;
void vertex() { q = VERTEX.xz; }
void fragment() {
	vec2 cell = q / vec2(0.1025, 0.0935);
	vec2 f = abs(fract(cell) - 0.5);
	vec2 w = fwidth(cell);
	float gap = max(smoothstep(0.482 - w.x, 0.490, f.x), smoothstep(0.480 - w.y, 0.489, f.y));
	float bar = smoothstep(0.012 + w.x, 0.006, abs(fract(cell.x + 0.25) - 0.5));
	float r = texture(noise_t, floor(cell) * 0.173 + q * 0.4).r;
	vec3 c = mix(vec3(0.008, 0.014, 0.045), vec3(0.016, 0.030, 0.085), r);
	c = mix(c, vec3(0.30, 0.31, 0.32), max(gap * 0.55, bar * 0.6));
	float frost = smoothstep(0.42, 0.75, texture(noise_t, q * 5.0).r + smoothstep(0.10, 0.30, abs(q.y)) * 0.35 - 0.1);
	ALBEDO = mix(c, vec3(0.62, 0.68, 0.74), frost * 0.5);
	ROUGHNESS = mix(0.10, 0.7, frost);
	SPECULAR = 0.6;
}
