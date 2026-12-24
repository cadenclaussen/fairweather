// The last sun on the peaks, after the valley below has fallen into shade. Set by scripts/evening.gd.
uniform vec3 last_sun = vec3(0.0); // colour and strength
uniform vec3 last_dir = vec3(0.0, 1.0, 0.0); // towards the sun
uniform float shade_line = 0.0; // metres above the lake: lower ground is in shade
vec3 last_light(vec3 albedo, vec3 n, float y) {
	return albedo * last_sun * max(dot(n, last_dir), 0.0) * smoothstep(shade_line - 25.0, shade_line + 25.0, y);
}
