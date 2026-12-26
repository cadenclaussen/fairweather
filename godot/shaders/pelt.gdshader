shader_type spatial;
render_mode cull_disabled;
// The bear's fur on Wren's sleeves (scripts/pelt.gd): the sleeve drawn several times, each a little further out, with only the
// hairs left of it.
uniform float layer = 0.0; // 0 is the skin, 1 the tips
uniform float longest = 0.024; // metres
uniform float out_of = 1.0; // -1 if the mesh faces inwards
uniform vec2 strands = vec2(230.0, 250.0); // round the arm, and along it
// in the hot spring (scripts/wade.gd), as in wet_cloth.gdshader: how wet, up to which height or how far up the sleeve, and the water
uniform float soaked = 0.0;
uniform float line = -1000.0;
uniform float cuff = 0.0;
uniform float water = -1000.0;
varying float wet;
varying float under;
float rand(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(p), rand(p + vec2(1, 0)), f.x), mix(rand(p + vec2(0, 1)), rand(p + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	// it hangs down, and lies towards the hand
	float high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	float uneven = soft(UV * strands * 0.06) - 0.5;
	wet = max(smoothstep(0.045, -0.035, high - line + uneven * 0.07) * step(-999.0, line), cuff > 0.0 ? smoothstep(0.05, -0.04, UV.y - cuff + uneven * 0.09) : 0.0) * soaked;
	under = max(0.0, water - high);
	float drift = smoothstep(0.0, 0.06, under); // in the water it stands up again and sways, out of it it lies flat
	VERTEX += mix(1.0, 0.70, wet * (1.0 - drift)) * (1.0 + 0.10 * drift * sin(TIME * 1.4 + high * 9.0 + UV.x * 7.0)) * (NORMAL * out_of * 0.75 - BINORMAL * 0.25 * layer) * longest * layer * (0.65 + 0.6 * soft(UV * vec2(9.0, 14.0)));
}
void fragment() {
	vec2 p = UV * strands;
	float r = rand(p);
	float tuft = soft(UV * strands * 0.08);
	r = mix(r, soft(UV * strands * 0.16), wet * 0.55); // wet hairs stick together in points
	if (layer > 0.0 && (r * 0.65 + 0.35 * tuft < layer * 0.90 || length(fract(p) - 0.5) > 0.85 - layer * 0.42)) discard;
	vec3 c = mix(vec3(0.010, 0.0082, 0.0072), vec3(0.024, 0.0185, 0.0155), tuft) * mix(0.75, 1.25, rand(p + 7.0));
	ALBEDO = c * mix(0.35, 1.0, smoothstep(0.0, 0.7, layer));
	ALBEDO = mix(ALBEDO * mix(1.0, 0.5, wet), vec3(0.115, 0.300, 0.300), 0.36 * (1.0 - exp(-under * 9.0)));
	ROUGHNESS = mix(0.85, 0.62, wet);
	SPECULAR = mix(0.2, 0.32, wet);
	BACKLIGHT = c * 0.3 * layer * (1.0 - wet);
	// each point of wet hair shines for itself
	NORMAL = normalize(NORMAL + wet * 0.9 * (TANGENT * (soft(UV * strands * vec2(0.20, 0.05)) - 0.5) + BINORMAL * (soft(UV * strands * vec2(0.16, 0.05) + 31.0) - 0.5)));
}
