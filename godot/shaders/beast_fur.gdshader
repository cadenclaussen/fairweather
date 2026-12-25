shader_type spatial;
render_mode cull_disabled;
// The coat of the wild animals (scripts/beast.gd, bird.gd): the same mesh drawn many times, each a little further out, with only
// the hairs left of it. tools/animals/make.py paints it: COLOR is the colour of the hair and how long it is, UV2.x how dark the
// tips are, UV2.y bare skin, CUSTOM0 where it is on the standing animal, TANGENT which way the hair lies.
uniform float layer = 0.0; // 0 is the skin, 1 the tips
uniform float longest = 0.05; // metres
uniform float fine = 500.0; // strands in a metre, where the hair is long
uniform float raised = 0.0;
uniform float night = 0.0;
uniform float differs = 0.0; // each animal is a little darker or paler, from -1 to 1
uniform bool plain = false; // far away: one smooth skin, without hairs
uniform float gloss = 0.0;
uniform bool rooted = false; // COLOR holds the square root: a black coat needs finer steps than 8 bits give
uniform float skinned = 0.0; // 1 once Wren has taken its fur: only the head and the paws still have hair
uniform float mouth = 0.0; // blood round it
uniform vec3 lips = vec3(0.0); // where that is, and how wide
#define CUTS 8 // a bear takes more than a wolf
#include "wounds.gdshaderinc"
varying float longer;
void vertex() {
	base = CUSTOM0.xyz * 212.77;
	longer = COLOR.a;
	float reach = longest * longer * layer;
	for (int i = 0; i < CUTS; i++) {
		if (cuts[i].w <= 0.0) continue;
		vec3 d = base - cuts[i].xyz;
		d -= ways[i].xyz * clamp(dot(d, ways[i].xyz), -ways[i].w, ways[i].w);
		reach *= mix(1.0, 0.34, smoothstep(13.0, 4.0, length(d)));
	}
	VERTEX += (NORMAL * mix(0.60, 1.1, raised) + TANGENT * mix(0.95, 0.40, raised) * layer) * reach;
}
void fragment() {
	vec3 at = base / 212.77;
	float thin = mix(2.1, 1.0, smoothstep(0.08, 0.5, longer)); // short hair is thinner than long hair
	vec3 p = at * fine * thin;
	vec3 cell = floor(p);
	float r = rand(cell);
	float bare = smoothstep(0.35, 0.65, UV2.y);
	float tuft = soft(at * fine * 0.16);
	if (layer > 0.0) {
		float thick = length(fract(p) - 0.5);
		if (UV2.y > 0.5 || longer < 0.03 || r * 0.75 + 0.25 * (0.55 + 0.45 * tuft) < layer * 0.93 || thick > 0.88 - layer * 0.42) discard;
	}
	bool raw = skinned > 0.0 && at.z + (tuft - 0.5) * 0.10 < 0.50 && at.y + (tuft - 0.5) * 0.10 > 0.20;
	if (raw && layer > 0.0) discard;
	vec3 cut = wounds(r);
	if (mouth > 0.0) {
		float ragged = (soft(base * 0.4) - 0.5) * 14.0 + (r - 0.5) * 3.0;
		cut.z = max(cut.z, mouth * smoothstep(lips.z, 0.0, distance(base, lips * vec3(0.0, 1.0, 0.0) + vec3(0.0, 0.0, lips.x)) + ragged) * 0.9);
	}
	if (layer > 0.0 && cut.x > 0.5) discard;
	vec3 dye = rooted ? COLOR.rgb * COLOR.rgb : COLOR.rgb;
	vec3 c = dye * (1.0 + 0.14 * differs);
	float strand = rand(cell + 7.0);
	if (plain) {
		c *= 0.86 + 0.16 * soft(at * fine * vec3(0.30, 0.30, 0.10));
		c = mix(c, vec3(0.016, 0.014, 0.013), UV2.x * 0.42);
	} else {
		c *= mix(1.0, mix(0.72, 1.22, strand), mix(0.35, 1.0, smoothstep(0.1, 0.4, longer))) * mix(0.84, 1.12, soft(at * fine * vec3(0.32, 0.32, 0.10)));
		c *= mix(mix(0.80, 0.42, smoothstep(0.05, 0.4, longer)), 1.0, smoothstep(0.0, 0.7, layer)); // dark between the hairs
		c = mix(c, vec3(0.016, 0.014, 0.013), UV2.x * smoothstep(0.45, 0.95, layer + (r - 0.5) * 0.5) * 0.9);
	}
	c = mix(c, dye, bare);
	float blood = cut.z;
	if (raw) { // dark, dull and dry
		c = mix(vec3(0.052, 0.015, 0.011), vec3(0.085, 0.036, 0.028), soft(at * vec3(60.0, 60.0, 14.0)) * 0.6 + soft(at * 9.0) * 0.4);
		blood *= 0.4;
	}
	c = mix(c, mix(vec3(0.012, 0.0005, 0.0005), vec3(0.030, 0.0010, 0.0010), smoothstep(0.0, 0.8, layer) * mix(0.35, 1.3, r)), blood * mix(0.97, 0.80, layer * r));
	vec3 flesh = mix(vec3(0.12, 0.009, 0.008), vec3(0.028, 0.0012, 0.0010), smoothstep(0.1, 0.85, cut.y + (soft(base * 1.7) - 0.5) * 0.5));
	c = mix(c, flesh, cut.x);
	blood = max(blood, cut.x);
	ALBEDO = c;
	ROUGHNESS = mix(mix(mix(0.88, 0.55, gloss), rooted ? 0.66 : 0.42, bare), mix(0.34, 0.20, cut.x), blood);
	SPECULAR = mix(mix(0.16, 0.40, gloss), rooted ? 0.28 : 0.45, max(bare, blood * mix(0.35, 1.0, cut.x)));
	BACKLIGHT = c * 0.35 * layer * (1.0 - bare) * (1.0 - blood);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (0.4 + 0.6 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + 0.4, 0.0, 1.0));
	EMISSION = vec3(0.30, 0.42, 0.62) * (0.10 * rim + 0.012 * c) * night * (1.0 - 0.6 * blood);
}
