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
uniform float old = 0.0; // the old bear (scripts/old_bear.gd): grey hairs, a coat that has matted, and scars
uniform bool scarred = true;
#define CUTS 8 // a bear takes more than a wolf
#include "wounds.gdshaderinc"
// His scars, seen from the side: from (y, z) to (y, z) in units of tools/animals/bear.py. SIDES is 1 for his left and -1 for his right
const int SCARS = 10;
const vec4 SCAR[SCARS] = vec4[](vec4(50.5, 35.6, 37.5, 42.4), vec4(49.6, 33.6, 40.0, 38.2), vec4(43.0, 45.6, 40.6, 42.6), // over the blind eye, and on the muzzle
	vec4(48.0, 1.0, 34.0, 8.5), vec4(48.5, 4.6, 33.0, 12.4), vec4(47.5, 8.4, 33.5, 15.8), vec4(45.0, 12.4, 36.0, 17.6), // four claws on the right shoulder
	vec4(45.5, 9.0, 34.0, 13.5), vec4(47.0, -20.0, 33.0, -30.0), vec4(43.5, -33.5, 36.0, -28.0));
const float SIDES[SCARS] = float[](1.0, 1.0, -1.0, -1.0, -1.0, -1.0, -1.0, 1.0, 1.0, -1.0);
// How far this is from the nearest scar, in the same units (1.7 cm)
float scar(vec3 b) {
	vec3 u = b / 3.66;
	float least = 9.0;
	for (int i = 0; i < SCARS; i++) {
		if (u.x * SIDES[i] < 1.0) continue;
		vec2 a = SCAR[i].xy, d = SCAR[i].zw - a, q = u.yz - a;
		float t = clamp(dot(q, d) / dot(d, d), 0.0, 1.0);
		float bent = (soft(vec3(t * 5.0, float(i) * 7.0, 1.0)) - 0.5) * min(1.5, length(d) * 0.10);
		vec2 off = q - d * t + normalize(vec2(-d.y, d.x)) * bent;
		least = min(least, length(off) + 0.5 * smoothstep(0.75, 1.0, abs(t * 2.0 - 1.0)));
	}
	return least;
}
varying float longer;
#ifdef HIDE
varying float corner; // where the fold turns in both ways at once, and its outside would come through
#endif
// while he takes its fur (scripts/skinning.gd): which side lies up (0: he does not), how far along it is cut, how far round it is pulled
uniform float flap_side = 0.0;
uniform float flap_cut = 0.0;
uniform float flap_front = 0.0;
uniform vec4 flap_from = vec4(-0.40, 0.22, 95.0, -10.0); // these are measured by tools/bearskin/make.py
uniform float flap_mid = 0.60;
/// Where this is on the piece he takes: along the bear, and round it from the cut
vec2 flap_at(vec3 at) {
	return vec2((at.z - flap_from.x) / (flap_from.y - flap_from.x), (flap_from.z - degrees(atan(at.x * flap_side, at.y - flap_mid))) / (flap_from.z - flap_from.w));
}
float flap_edge(vec2 q) { return flap_front * smoothstep(0.02, 0.24, q.x) * smoothstep(0.98, 0.76, q.x); }
uniform float dull = 0.0; // in the fog, where light comes from all sides, its blood would shine pink
uniform vec4 press_from[2]; // his hands, from the wrist to the fingers, in the world: the hair lies flat under them. w is 0 for none
uniform vec3 press_to[2];
#ifdef HIDE
#include "hide.gdshaderinc"
#endif
void vertex() {
	base = CUSTOM0.xyz * 212.77;
	longer = COLOR.a;
	float reach = longest * longer * layer;
	if (old > 0.0) { // it lies in tufts, and hardly grows round the scars
		reach *= mix(1.0, 0.58 + 0.66 * soft(base * 0.085), old * smoothstep(0.15, 0.4, longer));
		if (scarred) reach *= mix(1.0, 0.30, smoothstep(2.0, 0.5, scar(base)) * old);
	}
	for (int i = 0; i < CUTS; i++) {
		if (cuts[i].w <= 0.0) continue;
		vec3 d = base - cuts[i].xyz;
		d -= ways[i].xyz * clamp(dot(d, ways[i].xyz), -ways[i].w, ways[i].w);
		reach *= mix(1.0, 0.34, smoothstep(13.0, 4.0, length(d)));
	}
#ifdef HIDE
	if (!whole) { // pressed flat in the fold, and at the ends of the cut, where it bends most
		float folds = smoothstep(0.02, 0.10, flap_front);
		float free = smoothstep(0.06, 0.34, flap_edge(UV) - UV.y) * smoothstep(0.02, 0.20, UV.x) * smoothstep(0.98, 0.80, UV.x);
		reach *= mix(1.0, mix(0.03, 0.75, free), folds);
	}
	corner = whole ? 0.0 : step(flap_edge(UV) - UV.y, 0.42 * smoothstep(0.30, 0.45, flap_front)) * step(0.17, abs(UV.x - 0.5)) * step(0.01, flap_front - 0.30);
	move_hide(UV, VERTEX, NORMAL, TANGENT);
#endif
	if (layer > 0.0 && press_from[0].w + press_from[1].w > 0.0) {
		vec3 here = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		for (int i = 0; i < 2; i++) {
			vec3 way = press_to[i] - press_from[i].xyz;
			vec3 d = here - press_from[i].xyz;
			d -= way * clamp(dot(d, way) / max(dot(way, way), 1e-5), 0.0, 1.0);
			reach *= mix(1.0, mix(0.20, 1.0, smoothstep(0.065, 0.135, length(d))), press_from[i].w);
		}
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
	bool peeled = false;
	float slit = 0.0;
	if (flap_side != 0.0) {
		vec2 q = flap_at(at);
		float ragged = (soft(at * 70.0) - 0.5) * 0.012;
		float edge = flap_edge(q);
		float done = flap_side > 0.0 ? 1.0 - q.x : q.x;
		bool on = q.x > 0.0 && q.x < 1.0;
#ifdef HIDE
		if (!on || q.y < ragged || q.y > edge + ragged) discard;
		slit = mix(0.6, 0.0, layer) * smoothstep(0.014, 0.003, q.y - ragged) * smoothstep(0.06, 0.14, q.x) * smoothstep(0.94, 0.86, q.x);
#else
		peeled = on && q.y > ragged && q.y < edge + ragged;
		if (layer > 0.16 && flap_front > 0.06 && q.y >= edge + ragged && q.y < edge + min(0.24, flap_front * 0.6) * smoothstep(-0.03, 0.03, q.x) * smoothstep(1.03, 0.97, q.x)) discard; // pressed flat under the flap
		if (on && done > 0.06 && done < min(flap_cut, 0.94)) {
			float open = 0.017 * smoothstep(0.06, 0.14, done) * smoothstep(0.0, 0.10, flap_cut - done) * smoothstep(0.94, 0.86, done);
			slit = smoothstep(open + 0.004, open, abs(q.y - ragged * 0.5));
			if (layer > 0.0 && abs(q.y - ragged * 0.5) < open * (0.5 + layer)) discard;
			if (peeled) slit *= 0.3;
		}
#endif
	}
#ifdef HIDE
	if (whole && ragged_out(UV, at)) discard;
	if (corner > 0.5 && layer > 0.0) discard;
#endif
	if (layer > 0.0) {
		float thick = length(fract(p) - 0.5);
		if (UV2.y > 0.5 || longer < 0.03 || r * 0.75 + 0.25 * (0.55 + 0.45 * tuft) < layer * 0.93 || thick > 0.88 - layer * 0.42) discard;
	}
	bool raw = skinned > 0.0 && at.z + (tuft - 0.5) * 0.10 < 0.50 && at.y + (tuft - 0.5) * 0.10 > 0.20 || peeled;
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
	float healed = 0.0;
	if (old > 0.0 && !plain) {
		// grey among the black, most of it over the shoulders, the neck and along the back
		float back = smoothstep(30.0, 52.0, base.y / 3.66) * smoothstep(-46.0, 22.0, base.z / 3.66);
		float grey = step(rand(cell + 3.0), (0.03 + 0.15 * back) * (0.3 + 1.4 * soft(at * 26.0))) * smoothstep(0.10, 0.30, longer);
		c = mix(c * mix(vec3(1.0), vec3(1.65, 1.40, 1.22), smoothstep(0.1, 0.4, longer)), vec3(0.046, 0.041, 0.038) * mix(0.30, 1.0, layer), grey * old * 0.85 * mix(0.30, 1.0, smoothstep(0.8, 2.4, length(VERTEX)))); // close by its hairs would come apart into dots
	} else if (old > 0.0) {
		c = mix(c, vec3(0.016, 0.0145, 0.0135), 0.35 * old * smoothstep(30.0, 52.0, base.y / 3.66));
	}
	if (old > 0.0 && scarred) {
		float d = scar(base);
		float wide = longer < 0.2 ? 0.22 : 0.36;
		healed = smoothstep(wide, wide * 0.55, d) * old * step(0.02, longer + bare);
		if (layer > 0.0 && healed > 0.5) discard;
		c = mix(c, vec3(0.075, 0.066, 0.060), smoothstep(wide * 2.6, wide, d) * 0.55 * old * step(0.02, longer)); // the hair beside it grew back white
		c = mix(c, mix(vec3(0.095, 0.050, 0.043), vec3(0.155, 0.092, 0.080), soft(at * 160.0)), healed);
	}
	c = mix(c, dye, bare);
	float blood = cut.z;
	if (raw) { // dark, dull and dry
		c = mix(vec3(0.026, 0.010, 0.008), vec3(0.050, 0.026, 0.021), soft(at * vec3(60.0, 60.0, 14.0)) * 0.5 + soft(at * 11.0) * 0.5);
		blood *= 0.4;
	}
	c = mix(c, vec3(0.044, 0.007, 0.005), slit);
	c = mix(c, mix(vec3(0.012, 0.0005, 0.0005), vec3(0.030, 0.0010, 0.0010), smoothstep(0.0, 0.8, layer) * mix(0.35, 1.3, r)), blood * mix(0.97, 0.80, layer * r));
	vec3 flesh = mix(vec3(0.12, 0.009, 0.008), vec3(0.028, 0.0012, 0.0010), smoothstep(0.1, 0.85, cut.y + (soft(base * 1.7) - 0.5) * 0.5));
	c = mix(c, flesh, cut.x);
	blood = max(blood, cut.x);
#ifdef HIDE
	if ((!FRONT_FACING || corner > 0.5) && layer < 0.01) { // the inside: dull, with thin veins of fat
		float veins = smoothstep(0.62, 0.80, soft(at * vec3(34.0, 34.0, 11.0)) * 0.6 + soft(at * 15.0) * 0.4);
		c = mix(vec3(0.088, 0.046, 0.036), vec3(0.135, 0.086, 0.066), soft(at * 8.0)) * mix(0.82, 1.08, soft(at * 90.0));
		c = mix(c, vec3(0.215, 0.165, 0.125), veins * 0.55);
		blood = 0.0;
	}
#endif
	ALBEDO = c;
	ROUGHNESS = mix(mix(mix(0.88, 0.55, gloss), rooted ? 0.66 : 0.42, max(bare, healed * 0.8)), mix(0.34, 0.20, cut.x), blood);
	SPECULAR = mix(mix(0.16, 0.40, gloss), rooted ? 0.28 : 0.45, max(bare, blood * mix(0.35, 1.0, cut.x)));
	SPECULAR *= 1.0 - dull * blood;
	ROUGHNESS = mix(ROUGHNESS, 0.6, dull * blood);
	BACKLIGHT = c * 0.35 * layer * (1.0 - bare) * (1.0 - blood);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (0.4 + 0.6 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + 0.4, 0.0, 1.0));
	EMISSION = vec3(0.30, 0.42, 0.62) * (0.10 * rim + 0.012 * c) * night * (1.0 - 0.6 * blood);
}
