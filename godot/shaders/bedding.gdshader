shader_type spatial;
render_mode cull_disabled;
// Wren's blanket, and the bear's fur over it (scripts/bed.gd). tools/bed/make.py worked out how it lies: a grid of places for every moment.
// UV is where a corner is on that grid. The wool is drawn once, the fur many times, each a little further out with only the hairs left of it.
uniform sampler2DArray frames : filter_nearest, repeat_disable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0; // which picture, and between
uniform float breath = 0.0; // breathed in, over him only
uniform float layer = -1.0; // -1 is the wool, 0 the skin of the fur, 1 the tips of its hairs
varying vec2 on; // metres on the cloth
const vec2 SIZE = vec2(1.50, 1.98);
vec3 grid(ivec2 c, int f) { return texelFetch(frames, ivec3(clamp(c, ivec2(0), textureSize(frames, 0).xy - 1), f), 0).xyz; }
vec3 spot(vec2 uv, int f) {
	vec2 p = uv * vec2(textureSize(frames, 0).xy - 1);
	ivec2 c = clamp(ivec2(floor(p)), ivec2(0), textureSize(frames, 0).xy - 2);
	vec2 t = p - vec2(c);
	return mix(mix(grid(c, f), grid(c + ivec2(1, 0), f), t.x), mix(grid(c + ivec2(0, 1), f), grid(c + ivec2(1, 1), f), t.x), t.y);
}
vec3 place(vec2 uv) {
	int i = int(floor(now)), last = textureSize(frames, 0).z - 1;
	vec3 p = mix(spot(uv, clamp(i, 0, last)), spot(uv, clamp(i + 1, 0, last)), now - float(i));
	return breath > 0.0 ? p + (spot(uv, 2) - spot(uv, 1)) * breath : p;
}
float rand(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(p), rand(p + vec2(1, 0)), f.x), mix(rand(p + vec2(0, 1)), rand(p + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec2 uv = layer < 0.0 ? UV : mix(vec2(0.10, 0.13), vec2(0.90, 0.93), UV); // the fur is smaller, and leaves the wool at his chin free
	on = uv * SIZE;
	vec2 e = vec2(0.012);
	vec3 u = normalize(place(uv + vec2(e.x, 0.0)) - place(uv - vec2(e.x, 0.0)));
	vec3 v = normalize(place(uv + vec2(0.0, e.y)) - place(uv - vec2(0.0, e.y)));
	NORMAL = normalize(cross(u, v));
	TANGENT = u;
	BINORMAL = v;
	VERTEX = place(uv);
	if (layer >= 0.0) VERTEX += NORMAL * 0.009 + (NORMAL * 0.72 + v * 0.62 * layer) * 0.036 * layer * (0.55 + 0.8 * soft(on * 9.0));
}
void fragment() {
	if (layer < 0.0) {
		float s = on.y;
		float band = smoothstep(0.100, 0.104, s) * smoothstep(0.146, 0.142, s) + smoothstep(0.164, 0.168, s) * smoothstep(0.186, 0.182, s);
		s = SIZE.y - on.y;
		band += smoothstep(0.100, 0.104, s) * smoothstep(0.146, 0.142, s) + smoothstep(0.164, 0.168, s) * smoothstep(0.186, 0.182, s);
		float wool = texture(noise_t, on * 1.7).r, felt = texture(noise_t, on * 9.0).r;
		vec3 c = mix(vec3(0.090, 0.114, 0.095), vec3(0.39, 0.32, 0.195), band);
		ALBEDO = c * (0.72 + 0.34 * wool + 0.26 * felt) * (FRONT_FACING ? 1.0 : 0.7);
		NORMAL_MAP = texture(weave_n, on * 5.5).rgb;
		NORMAL_MAP_DEPTH = 0.85;
		ROUGHNESS = 1.0;
		SPECULAR = 0.1;
		// fine fluff catches the light from behind
		float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
		ALBEDO += c * rim * 0.8;
		if (!FRONT_FACING) NORMAL = -NORMAL;
	} else {
		// its outline: uneven, and wider where the legs were
		float side = min(UV.x, 1.0 - UV.x);
		float legs = exp(-pow((UV.y - 0.17) / 0.11, 2.0)) + exp(-pow((UV.y - 0.84) / 0.12, 2.0));
		float rough = (soft(on * 16.0) - 0.5) * 0.05 + (soft(on * 70.0) - 0.5) * 0.016;
		if (side + rough < 0.085 * (1.0 - legs) || min(UV.y, 1.0 - UV.y) + rough * 0.7 < 0.018 + 0.05 * smoothstep(0.20, 0.0, side)) discard;
		vec2 p = on * vec2(430.0, 360.0);
		float r = rand(p), tuft = soft(on * 46.0), lock = soft(on * vec2(95.0, 60.0));
		if (layer > 0.0 && (r * 0.60 + 0.22 * tuft + 0.18 * lock < layer * 0.90 || length(fract(p) - 0.5) > 0.86 - layer * 0.42)) discard;
		vec3 c = mix(vec3(0.018, 0.0140, 0.0118), vec3(0.046, 0.0345, 0.0275), tuft) * mix(0.7, 1.3, rand(p + 7.0));
		ALBEDO = c * mix(0.30, 1.0, smoothstep(0.0, 0.7, layer));
		ROUGHNESS = 1.0;
		SPECULAR = 0.04 + 0.22 * layer;
		BACKLIGHT = c * 0.3 * layer;
		if (!FRONT_FACING) NORMAL = -NORMAL;
	}
}
