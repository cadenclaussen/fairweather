shader_type spatial;
// The frozen lake: cloudy white ice that holds, and clear blue ice that is thin. scripts/lake.gd makes thin_t and decides
// with the same numbers whether the ice holds, so keep WHITE and CLEAR here as they are there.
uniform sampler2D noise_t : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D thin_t : filter_linear, repeat_disable;
uniform vec2 thin_from;
uniform vec2 thin_size = vec2(1.0);
uniform vec3 crack_at = vec3(0.0); // x, z and how far the cracks round his feet have grown, 0 to 1
uniform vec3 hole_at = vec3(0.0); // x, z and 1 once he has fallen through
const float WHITE = 0.30;
const float CLEAR = 0.80;
varying vec3 wp;
#include "white.gdshaderinc"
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
// which cell of a broken pattern this is (z), and how far it is to its edge (x)
vec3 shard(vec2 p) {
	vec2 c = floor(p), f = fract(p), near = vec2(8.0), at = vec2(0.0);
	float d = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)), r = g + h2(c + g) - f; if (dot(r, r) < d) { d = dot(r, r); near = r; at = g; } }
	float e = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { vec2 g = at + vec2(float(i), float(j)), r = g + h2(c + g) - f; if (dot(near - r, near - r) > 0.0001) e = min(e, dot(0.5 * (near + r), normalize(r - near))); }
	return vec3(e, 0.0, h2(c + at).x);
}
// long cracks that run out from one point, never quite straight, and pieces broken off between them close by
float star(vec2 to, float grown) {
	float r = length(to), reach = 0.3 + grown * 2.8;
	float a = atan(to.y, to.x) + (texture(noise_t, to * 0.05 + 0.3).r - 0.5) * 0.9 * smoothstep(0.0, 1.5, r) + 0.05 * sin(r * 9.0) / (1.0 + r * 2.0);
	float n = 9.0, arm = a / 6.28318 * n, id = mod(floor(arm), n);
	float own = fract(sin(id * 91.7 + 3.1) * 437.5), side = abs(fract(arm) - 0.5 - (own - 0.5) * 0.6) * 6.28318 / n * r;
	float line = smoothstep(0.013, 0.002, side) * step(r, reach * (0.4 + 0.6 * own));
	float between = smoothstep(0.045, 0.012, shard(to * 2.1 + 5.0).x) * step(r, reach * 0.42) * smoothstep(0.25, 0.6, grown);
	return max(line, between);
}
void fragment() {
	vec2 p = wp.xz;
	float big = texture(noise_t, p * 0.0021).r, mid = texture(noise_t, p * 0.013 + 0.2).r, fine = texture(noise_t, p * 0.19).r;
	float from_up = smoothstep(28.0, 95.0, CAMERA_POSITION_WORLD.y - wp.y); // from the mountains one looks into the ice, from the shore one sees the sky in it
	fine = mix(fine, 0.5, smoothstep(90.0, 260.0, length(CAMERA_POSITION_WORLD - wp))); // or its grain comes back as a grid far away
	vec2 on = (p - thin_from) / thin_size;
	float known = smoothstep(0.0, 0.03, min(min(on.x, on.y), min(1.0 - on.x, 1.0 - on.y)));
	float thin = mix(0.6 - (big * 0.6 + mid * 0.4 - 0.5) * 3.0, texture(thin_t, on).r, known);
	// the edge is torn into tongues and islands, but never by more than the safe side allows
	float weak = smoothstep(WHITE - 0.05, WHITE + 0.17, thin + (fine - 0.5) * 0.10 + (mid - 0.5) * 0.06);
	float cloudy = 1.0 - weak;
	float deep = smoothstep(WHITE, CLEAR, thin);
	vec2 q = p + (vec2(mid, big) - 0.5) * vec2(9.0, 14.0) + (fine - 0.5) * 0.25;
	float cr = max(crack(q / 34.0, 0.0022), crack(q / 9.0, 0.0035) * 0.55);
	vec3 clear = mix(vec3(0.050, 0.27, 0.35), vec3(0.004, 0.070, 0.135), deep) * mix(0.7, 1.3, mid);
	// bubbles frozen in layers under the surface, seen through clear ice near by
	float dist = length(CAMERA_POSITION_WORLD - wp);
	if (weak > 0.01 && dist < 26.0) {
		vec3 v = (wp - CAMERA_POSITION_WORLD) / max(CAMERA_POSITION_WORLD.y - wp.y, 0.05);
		for (int i = 1; i <= 2; i++) {
			vec2 u = (p + v.xz * 0.07 * float(i)) * 5.0 + float(i) * 7.3, c = floor(u);
			vec2 h = h2(c);
			float here = step(0.72, texture(noise_t, c * 0.013).r + h.x * 0.35) * smoothstep(0.03 + 0.15 * h.y * h.y, 0.01, length(fract(u) - 0.5 - (h - 0.5) * 0.4));
			clear = mix(clear, vec3(0.50, 0.66, 0.70), here * 0.5 / float(i) * (1.0 - smoothstep(9.0, 26.0, dist)));
		}
	}
	vec3 milky = mix(vec3(0.34, 0.44, 0.51), vec3(0.55, 0.62, 0.67), fine);
	// thin snow blown into streaks lies only on the rough white ice
	float streak = smoothstep(0.50, 0.68, texture(noise_t, vec2(p.x * 0.021 + p.y * 0.006, p.y * 0.075)).r * 0.7 + fine * 0.3);
	milky = mix(milky, vec3(0.74, 0.79, 0.84), streak * 0.75);
	// the storm left snow on the rough ice, and the wind swept the clear ice bare: it can still be read
	float drift = white * smoothstep(0.30, 0.52, texture(noise_t, p * 0.017 + 0.6).r * 0.6 + mid * 0.25 + fine * 0.15);
	milky = mix(milky, SNOW * mix(0.94, 1.02, fine), drift);
	vec3 col = mix(mix(clear, milky, cloudy), vec3(0.80, 0.86, 0.88), cr * mix(0.55, 1.0, cloudy));
	float rough = mix(0.07, 0.62, max(cloudy, cr)) + fine * 0.08;
	float water = 0.0;
	vec2 to_crack = p - crack_at.xy, to_hole = p - hole_at.xy;
	if (crack_at.z > 0.0 && dot(to_crack, to_crack) < 12.0) {
		float s = star(to_crack, crack_at.z);
		col = mix(col, vec3(0.88, 0.94, 0.96), s * 0.9);
		rough = mix(rough, 0.6, s);
	}
	if (hole_at.z > 0.0 && dot(to_hole, to_hole) < 12.0) {
		float s = star(to_hole, 1.0);
		col = mix(col, vec3(0.88, 0.94, 0.96), s * 0.9);
		// broken off along the edges of the pieces, some of which still float in it
		vec3 piece = shard(to_hole * 2.1 + 5.0);
		float inside = smoothstep(0.98, 0.94, length(to_hole) + (piece.z - 0.5) * 0.42);
		float floats = step(0.70, piece.z) * smoothstep(0.07, 0.085, piece.x);
		water = inside * (1.0 - floats);
		col = mix(col, vec3(0.42, 0.60, 0.66), inside * floats * 0.75);
		col = mix(col, vec3(0.004, 0.018, 0.026), water);
		rough = mix(rough, 0.03, water);
	}
	float shine = 0.5;
	if (from_up > 0.0) { // the poison under it: it comes in with the river, and has reached nearly all of the lake. It is always there.
		vec2 to = p - vec2(-345.0, -548.0);
		float run = length(to * vec2(1.0, 1.15)) + (big - 0.5) * 260.0 + (mid - 0.5) * 90.0;
		float strong = mix(1.0, 0.34, smoothstep(40.0, 720.0, run));
		float wisps = texture(noise_t, vec2(atan(to.y, to.x) * 0.55 + big * 0.25, length(to) * 0.0011)).r; // drawn out away from the mouth
		strong *= mix(0.62, 1.18, smoothstep(0.30, 0.68, wisps * 0.65 + mid * 0.35));
		vec3 blue = mix(vec3(0.035, 0.155, 0.36), vec3(0.030, 0.47, 0.70), clamp(strong, 0.0, 1.0));
		blue = mix(blue, blue * 0.50, weak * 0.75); // dark where the ice is clear, pale where it is white
		blue = mix(blue, vec3(0.62, 0.76, 0.84), cloudy * (streak * 0.20 + cr * 0.35) + drift * 0.8);
		col = mix(col, blue, from_up * 0.92);
		rough = mix(rough, 0.55, from_up * 0.85);
		shine = mix(0.5, 0.16, from_up);
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = shine;
}
