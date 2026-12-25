shader_type spatial;
render_mode cull_disabled;
// Short fur: the same mesh drawn several times, each a little further out, with only the hairs left of it (scripts/hare.gd).
uniform sampler2D skin_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
const float HALF = 1.8; // half as long as the cut
uniform float layer = 0.0; // 0 is the skin, 1 the tips of the hairs
uniform float deep = 0.35; // how long the hairs are, in the model's own units
uniform float strands = 420.0;
uniform float cut = 0.0; // how far the knife has been drawn, from 0 to 1
uniform float wet = 0.0; // how much blood is in the fur
// the colour of each corner is set in hare.gd: red on the tips of the ears, which are black on a hare, green on the ears, blue on the whiskers, and alpha on the side with the cut
void vertex() {
	VERTEX += (NORMAL + vec3(0.0, -0.35, -0.55) * layer) * deep * layer * (1.0 - 0.75 * COLOR.g);
}
float rand(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float smooth_rand(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(i), rand(i + vec2(1, 0)), f.x), mix(rand(i + vec2(0, 1)), rand(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 cell = floor(UV * strands);
	// a thin red streak across the neck, and dark wet fur below it. UV2 is measured from the middle of the cut.
	float streak = 0.0, soaked = 0.0;
	if (cut > 0.0 && COLOR.a > 0.02 && COLOR.g < 0.4) {
		float n = smooth_rand(UV2 * 3.1 + 4.0);
		float t = (UV2.y + HALF) / (2.0 * HALF); // the knife starts at the throat
		float w = 0.17 * sqrt(max(0.0001, 4.0 * t * (1.0 - t)));
		float d = abs(UV2.x - UV2.y * 0.16 + (n - 0.5) * 0.22);
		streak = (1.0 - smoothstep(w * 0.55, w, d)) * step(t, cut) * step(0.0, t);
		// it wells out along the cut, more in some places, and runs down over the back of the neck to the ground
		float x = UV2.x - UV2.y * 0.16;
		float beads = smooth_rand(vec2(UV2.y * 2.6, 3.0));
		float half_wide = cut * (0.10 + wet * (0.20 + 0.45 * beads + 0.16 * max(0.0, UV2.y + 0.4)));
		float along = smoothstep(-HALF - 0.25, -HALF + 0.5, UV2.y) * (1.0 - smoothstep(HALF + 4.2 * wet * wet - 0.5, HALF + 4.2 * wet * wet + 0.3, UV2.y + (smooth_rand(vec2(x * 3.7, 9.0)) - 0.5) * 2.4 * wet));
		float ragged = (smooth_rand(UV2 * vec2(6.0, 2.0) + 11.0) - 0.5) * 0.32 + (rand(cell) - 0.5) * 0.16;
		soaked = smoothstep(0.10, -0.10, abs(x + 0.10) - half_wide + ragged * (0.4 + wet)) * along * step(UV2.y, HALF * (2.0 * cut - 1.0) + 9.0 * wet) * smoothstep(0.4, 0.1, COLOR.g) * smoothstep(0.02, 0.3, COLOR.a);
	}
	vec3 c = texture(skin_t, UV).rgb;
	float light = dot(c, vec3(0.3, 0.55, 0.15));
	float r = rand(cell);
	if (layer > 0.0 && ((streak > 0.4 && layer > 0.25) || COLOR.b > 0.5 || light < 0.035 || r < layer * 0.92 || length(fract(UV * strands) - 0.5) > 0.62 - layer * 0.25)) discard; // no hair on the eyes
	// a hare is greyer than the rabbit in the picture, with dark and pale hairs mixed
	c = mix(vec3(light), c, 0.34) * vec3(0.92, 0.90, 0.84);
	c *= mix(0.62, 1.0, layer) * mix(0.72, 1.25, rand(cell + 7.0));
	c = mix(c, vec3(0.012), COLOR.r);
	c = mix(c, vec3(0.042, 0.003, 0.003) * mix(0.7, 1.3, rand(cell + 3.0)), soaked * 0.93);
	c = mix(c, vec3(0.135, 0.004, 0.004), streak);
	ALBEDO = c;
	ROUGHNESS = light < 0.035 ? 0.12 : mix(0.95, 0.35, max(streak, soaked));
	SPECULAR = light < 0.035 ? 0.5 : 0.12;
}
