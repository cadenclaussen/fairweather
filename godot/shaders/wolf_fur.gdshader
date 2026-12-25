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
uniform float mouth = 0.0; // his blood round its mouth
#include "wounds.gdshaderinc"
varying float longer;
void vertex() {
	base = CUSTOM0.xyz;
	longer = COLOR.a;
	// on the neck and along the back the hair stands up when it growls
	float hackles = raised * smoothstep(165.0, 190.0, base.y) * smoothstep(-90.0, 20.0, base.z) * smoothstep(150.0, 120.0, base.z);
	float reach = longest * longer * layer;
	// wet hair lies flat round a wound
	for (int i = 0; i < 3; i++) {
		if (cuts[i].w <= 0.0) continue;
		vec3 d = base - cuts[i].xyz;
		d -= ways[i].xyz * clamp(dot(d, ways[i].xyz), -ways[i].w, ways[i].w);
		reach *= mix(1.0, 0.34, smoothstep(13.0, 4.0, length(d)));
	}
	vec3 lie = TANGENT * mix(0.95, 0.35, hackles) * layer;
	VERTEX += (NORMAL * mix(0.62, 1.15, hackles) + lie) * reach;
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
	vec3 cut = wounds(r); // only for the hairs that are left: it is slow
	if (mouth > 0.0) {
		float ragged = (soft(base * 0.4) - 0.5) * 14.0 + (r - 0.5) * 3.0;
		cut.z = max(cut.z, mouth * smoothstep(154.0, 162.0, base.z + ragged) * smoothstep(207.0, 200.0, base.y + ragged * 0.4) * 0.9);
	}
	if (layer > 0.0 && cut.x > 0.5) discard; // no hair grows in it
	vec3 c = COLOR.rgb * mix(1.0, mix(0.72, 1.22, rand(cell + 7.0)), mix(0.35, 1.0, smoothstep(0.1, 0.4, longer))) * mix(0.82, 1.14, soft(base * vec3(0.5, 0.5, 0.16)));
	c *= mix(mix(0.80, 0.42, smoothstep(0.05, 0.4, longer)), 1.0, smoothstep(0.0, 0.7, layer)); // dark between the hairs
	c = mix(c, vec3(0.016, 0.014, 0.013), UV2.x * smoothstep(0.45, 0.95, layer + (r - 0.5) * 0.5) * 0.9);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * 0.8, grey);
	float bare = smoothstep(0.35, 0.65, UV2.y);
	c = mix(c, COLOR.rgb, bare);
	float blood = cut.z;
	// thin on the tips of the hair, thick and dark between them
	c = mix(c, mix(vec3(0.012, 0.0005, 0.0005), vec3(0.050, 0.0016, 0.0016), smoothstep(0.0, 0.8, layer) * mix(0.35, 1.3, r)), blood * mix(0.97, 0.80, layer * r));
	// raw at the edge of the cut, and darker the deeper it goes
	vec3 flesh = mix(vec3(0.12, 0.009, 0.008), vec3(0.028, 0.0012, 0.0010), smoothstep(0.1, 0.85, cut.y + (soft(base * 1.7) - 0.5) * 0.5));
	c = mix(c, flesh, cut.x);
	blood = max(blood, cut.x);
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.88, 0.45, bare), mix(0.34, 0.20, cut.x), blood);
	SPECULAR = mix(0.16, 0.45, max(bare, blood * mix(0.35, 1.0, cut.x)));
	BACKLIGHT = c * 0.35 * layer * (1.0 - bare) * (1.0 - blood);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (0.4 + 0.6 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + 0.4, 0.0, 1.0));
	EMISSION = vec3(0.30, 0.42, 0.62) * (0.10 * rim + 0.012 * c) * night * smoothstep(0.2, 1.0, layer + bare * 0.5) * (1.0 - 0.6 * blood);
	EMISSION += c * vec3(1.0, 0.25, 0.45) * blood * night * 0.13;
}
