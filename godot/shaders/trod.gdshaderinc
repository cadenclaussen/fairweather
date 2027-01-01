// Where the elk has walked through the frost on Day 3 (scripts/elk_trail.gd): r how much the plants are pressed down and the frost
// knocked off them, g its blood. Without the trail it is black, and nothing changes.
uniform sampler2D trod_t : filter_linear, repeat_disable, hint_default_black;
uniform vec4 trod_at = vec4(0.0, 0.0, 1.0, 1.0); // the corner of the picture, and its size in metres
vec2 trod(vec2 p) {
	vec2 q = (p - trod_at.xy) / trod_at.zw;
	if (q.x <= 0.0 || q.y <= 0.0 || q.x >= 1.0 || q.y >= 1.0) return vec2(0.0);
	vec2 t = textureLod(trod_t, q, 0.0).rg;
	if (t.r + t.g < 0.004) return vec2(0.0);
	// ragged: tufts that it stepped over stand with their frost on, and the blood fell in drops
	float a = textureLod(noise_t, p * 0.9, 0.0).r, b = textureLod(noise_t, p * 3.1 + 0.4, 0.0).r, c = textureLod(noise_t, p * 5.3 + 0.8, 0.0).r;
	float r = smoothstep(0.30, 0.62, t.r * 0.72 + (a - 0.5) * 0.9 + (b - 0.5) * 0.55);
	float g = smoothstep(0.62, 0.70, t.g * 0.62 + (c - 0.5) * 0.45 + (b - 0.5) * 0.9 + 0.06) * smoothstep(0.05, 0.3, t.g);
	return vec2(r * 0.9, g * 0.92);
}
const vec3 BLOOD = vec3(0.075, 0.006, 0.005);
