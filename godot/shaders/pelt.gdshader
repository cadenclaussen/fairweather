shader_type spatial;
render_mode cull_disabled;
// The bear's fur on Wren's sleeves (scripts/pelt.gd): the sleeve drawn several times, each a little further out, with only the
// hairs left of it.
uniform float layer = 0.0; // 0 is the skin, 1 the tips
uniform float longest = 0.024; // metres
uniform float out_of = 1.0; // -1 if the mesh faces inwards
uniform vec2 strands = vec2(230.0, 250.0); // round the arm, and along it
float rand(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(p), rand(p + vec2(1, 0)), f.x), mix(rand(p + vec2(0, 1)), rand(p + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	// it hangs down, and lies towards the hand
	VERTEX += (NORMAL * out_of * 0.75 - BINORMAL * 0.25 * layer) * longest * layer * (0.65 + 0.6 * soft(UV * vec2(9.0, 14.0)));
}
void fragment() {
	vec2 p = UV * strands;
	float r = rand(p);
	float tuft = soft(UV * strands * 0.08);
	if (layer > 0.0 && (r * 0.65 + 0.35 * tuft < layer * 0.90 || length(fract(p) - 0.5) > 0.85 - layer * 0.42)) discard;
	vec3 c = mix(vec3(0.032, 0.020, 0.012), vec3(0.076, 0.046, 0.026), tuft) * mix(0.75, 1.25, rand(p + 7.0));
	ALBEDO = c * mix(0.35, 1.0, smoothstep(0.0, 0.7, layer));
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = c * 0.3 * layer;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
