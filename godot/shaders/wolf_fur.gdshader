shader_type spatial;
render_mode cull_disabled;
// The wolf's coat (scripts/wolf.gd): the same mesh drawn many times, each a little further out, with only the hairs left of it.
// Everything about a place on it is set there: COLOR is the colour of the hair and how long it is, UV2.x how dark the tips
// are, UV2.y bare skin (nose, lips, the inside of the mouth), CUSTOM0 where it is on the standing wolf, and TANGENT which way
// the hair lies.
uniform float layer = 0.0; // 0 is the skin, 1 the tips
uniform float longest = 12.0; // in the model's own units, of about half a centimetre
uniform float raised = 0.0; // the hackles, from 0 to 1
uniform float grey = 0.0; // each wolf is a little different
uniform float night = 0.0; // the moon on its outline, so that it can be made out in the dark
uniform vec4 cuts[3]; // where it has been cut, and how much it bleeds there
varying vec3 base;
varying float longer;
void vertex() {
	base = CUSTOM0.xyz;
	longer = COLOR.a;
	// on the neck and along the back the hair stands up when it growls
	float hackles = raised * smoothstep(165.0, 190.0, base.y) * smoothstep(-90.0, 20.0, base.z) * smoothstep(150.0, 120.0, base.z);
	float reach = longest * longer * layer;
	vec3 lie = TANGENT * mix(0.95, 0.35, hackles) * layer;
	VERTEX += (NORMAL * mix(0.62, 1.15, hackles) + lie) * reach;
}
float rand(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float soft(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(rand(i), rand(i + vec3(1, 0, 0)), f.x), mix(rand(i + vec3(0, 1, 0)), rand(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(rand(i + vec3(0, 0, 1)), rand(i + vec3(1, 0, 1)), f.x), mix(rand(i + vec3(0, 1, 1)), rand(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float fine = mix(2.6, 1.05, smoothstep(0.08, 0.5, longer)); // short hair is thin, long hair hangs together
	vec3 p = base * fine;
	vec3 cell = floor(p);
	float r = rand(cell);
	float tuft = soft(base * 0.23);
	if (layer > 0.0) {
		float thick = length(fract(p) - 0.5);
		float ends = 0.55 + 0.45 * tuft; // tufts of different lengths
		if (UV2.y > 0.5 || r * 0.75 + 0.25 * ends < layer * 0.93 || thick > 0.86 - layer * 0.42) discard;
	}
	vec3 c = COLOR.rgb * mix(1.0, mix(0.72, 1.22, rand(cell + 7.0)), mix(0.35, 1.0, smoothstep(0.1, 0.4, longer))) * mix(0.82, 1.14, soft(base * vec3(0.5, 0.5, 0.16)));
	c *= mix(mix(0.80, 0.42, smoothstep(0.05, 0.4, longer)), 1.0, smoothstep(0.0, 0.7, layer)); // dark between the hairs
	c = mix(c, vec3(0.016, 0.014, 0.013), UV2.x * smoothstep(0.45, 0.95, layer + (r - 0.5) * 0.5) * 0.9);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * 0.8, grey);
	float bare = smoothstep(0.35, 0.65, UV2.y);
	c = mix(c, COLOR.rgb, bare);
	float blood = 0.0;
	for (int i = 0; i < 3; i++) {
		if (cuts[i].w <= 0.0) continue;
		vec3 d = base - cuts[i].xyz;
		// a slash runs back and up, and the blood runs down from it
		float across = abs(d.y - d.z * 0.35 + (tuft - 0.5) * 5.0);
		float slash = smoothstep(2.6, 0.8, across) * smoothstep(17.0, 11.0, abs(d.z));
		float run = smoothstep(0.0, -4.0, d.y - d.z * 0.35) * smoothstep(-34.0 * cuts[i].w, -10.0 * cuts[i].w, d.y) * smoothstep(13.0, 6.0, abs(d.z) + (soft(vec3(d.z * 0.5, 1.0, float(i))) - 0.3) * 9.0);
		blood = max(blood, max(slash, run * 0.85) * step(d.x * cuts[i].x, 400.0) * smoothstep(26.0, 14.0, abs(d.x)));
	}
	c = mix(c, vec3(0.055, 0.004, 0.004) * mix(0.7, 1.3, r), blood);
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.88, 0.45, bare), 0.35, blood);
	SPECULAR = mix(0.16, 0.45, max(bare, blood));
	BACKLIGHT = c * 0.35 * layer * (1.0 - bare);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (0.4 + 0.6 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + 0.4, 0.0, 1.0));
	EMISSION = vec3(0.30, 0.42, 0.62) * (0.10 * rim + 0.012 * c) * night * smoothstep(0.2, 1.0, layer + bare * 0.5);
}
