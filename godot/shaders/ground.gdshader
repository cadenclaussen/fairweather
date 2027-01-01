shader_type spatial;
// Earth, fallen leaves and rock, with snow only high on the peaks. World-space textures, so every size of terrain grid matches.
uniform sampler2D snow_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_h : filter_linear_mipmap, repeat_enable; // how high each scanned leaf lies
uniform sampler2D rock_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec3 fire_at = vec3(0.0);
uniform float fire_heat = 1.0; // 0 before it is lit: no soot yet
uniform float snow_line = 185.0; // metres above the lake; the Day 4 storm can bring it down
uniform float frost = 0.0;
uniform vec3 blood_at = vec3(0.0); // where the hare died on Day 2
uniform float blood = 0.0; // how much of its blood the ground has taken
uniform float hoar = 0.0; // the white frost of a clear morning
#include "trod.gdshaderinc" // without its folder, as the others: the copies of this shader add it (laid_snow(), spring.gd, grove.gd)
#include "last_light.gdshaderinc"
#include "den.gdshaderinc"
#include "white.gdshaderinc"
#include "tracks.gdshaderinc"
uniform float level = 0.0; // of the poisoned pool (scripts/grove.gd)
uniform sampler2D meadow_t : filter_linear, repeat_disable, hint_default_black; // where the meadow is, from scripts/meadow.gd
uniform vec2 meadow_at;
uniform float meadow_size = 260.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
// Rock and snow are projected onto each face from the side it points to, so steep ground does not smear them.
// So that no grid shows, the ground is split into uneven patches, and each patch shows a different piece of the scan.
// `at` is the patch number: between two whole numbers, one patch gives way to the next along the shapes in the scan.
// dx and dy are how fast the position changes across the screen: needed because these are called inside if-blocks.
vec2 piece(float i) { return fract(sin(vec2(i * 127.1 + 3.7, i * 269.5 + 1.9)) * 437.585); }
void face(sampler2D ct, sampler2D nt, vec2 u, vec2 ux, vec2 uy, float at, out vec3 c, out vec2 b) {
	float i = floor(at), f = at - i;
	vec2 ua = u + piece(i), ub = u + piece(i + 1.0);
	c = vec3(0.0); b = vec2(0.0);
	vec3 ca = vec3(0.0), cb = vec3(0.0);
	if (f < 0.75) ca = textureGrad(ct, ua, ux, uy).rgb;
	if (f > 0.25) cb = textureGrad(ct, ub, ux, uy).rgb;
	float m = f <= 0.25 ? 0.0 : (f >= 0.75 ? 1.0 : smoothstep(0.3, 0.7, f + (cb.g - ca.g) * 0.5 * (1.0 - abs(f - 0.5) * 4.0)));
	c = mix(ca, cb, m);
	if (m < 0.99) b += (textureGrad(nt, ua, ux, uy).xy * 2.0 - 1.0) * (1.0 - m);
	if (m > 0.01) b += (textureGrad(nt, ub, ux, uy).xy * 2.0 - 1.0) * m;
}
// Adds the colour, and the bumps as a push on the world normal. `k` is the scan's size, `much` how much of it shows.
void lay(sampler2D ct, sampler2D nt, vec3 w, float k, vec3 dx, vec3 dy, float at, float much, inout vec3 col, inout vec3 bump) {
	vec3 c; vec2 b;
	if (w.x > 0.0) { face(ct, nt, wp.zy * k, dx.zy * k, dy.zy * k, at, c, b); col += c * w.x * much; bump += vec3(0.0, -b.y, b.x) * w.x * much; }
	if (w.y > 0.0) { face(ct, nt, wp.xz * k, dx.xz * k, dy.xz * k, at + 17.0, c, b); col += c * w.y * much; bump += vec3(b.x, 0.0, -b.y) * w.y * much; }
	if (w.z > 0.0) { face(ct, nt, wp.xy * k, dx.xy * k, dy.xy * k, at + 41.0, c, b); col += c * w.z * much; bump += vec3(b.x, -b.y, 0.0) * w.z * much; }
}
// The leaf scan is laid twice, the second copy turned and shifted, so no patch is seen repeating
const mat2 TURN = mat2(vec2(0.545, 0.839), vec2(-0.839, 0.545));
// Wind-packed snow: drifts of several sizes, none of them lined up with another
float drifts(vec2 q) { return texture(noise_t, q * 0.0037).r * 30.0 + texture(noise_t, TURN * q * 0.0131).r * 9.0 + texture(noise_t, q.yx * 0.047).r * 2.2; }
// Which way the drifts lean, measured over e metres
vec2 lean(vec2 q, float e) { float d = drifts(q); return vec2(drifts(q + vec2(e, 0.0)) - d, drifts(q + vec2(0.0, e)) - d) / e; }
void fragment() {
	vec2 p = wp.xz;
#ifdef MIRROR // seen in the pool of the dead grove, from under the water
	if (wp.y < level) discard;
#endif
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec2 q = p + wp.y * vec2(0.83, 0.56); // shifts with height, so patches do not run down cliffs as streaks
	float n1 = texture(noise_t, q * 0.011).r, n2 = texture(noise_t, q * 0.083 + 0.3).r, n3 = texture(noise_t, q * 0.51).r;
	float lumps = n1 * 0.45 + n2 * 0.38 + n3 * 0.17;
	float slope = 1.0 - normalize(wn).y;
	float rock = smoothstep(0.26, 0.42, slope + (n2 - 0.5) * 0.18);
	// a den: COLOR is only set on its walls. r is the light that gets in, g is 0 where it was dug, b is 0 where it lies on leaves
	float bare = max(dug(p, n2), 1.0 - COLOR.g);
	rock = max(rock * (1.0 - bare), 1.0 - COLOR.a); // a is 0 under a roof of rock, where no snow falls (the hollow of the waterfall)
#ifdef LAID // snow lying on something made: all of it is snow, however steep (laid_snow() in wreck_night.gd)
	rock = 0.0;
	bare = 0.0;
#endif
#ifdef SPRING
	// where the snow ends it stands as a thick edge: snow all the way down, and never rock
	float melting = smoothstep(0.34, 0.50, COLOR.g + (n3 - 0.5) * 0.30 + (texture(noise_t, p * 2.7).r - 0.5) * 0.22);
	bool thick = COLOR.g > 0.02 && (COLOR.g < 0.999 || UV.x < 6.0);
	if (thick) rock = 0.0;
	bare = max(bare, 1.0 - melting);
#endif
	float melt = 1.0 - smoothstep(1.2, 3.1, length(p - fire_at.xz) + (n2 - 0.5) * 1.6);
	vec3 w = pow(abs(normalize(wn)), vec3(6.0)); w /= w.x + w.y + w.z;
	w = max(w - 0.04, 0.0); w /= w.x + w.y + w.z; // a side that hardly shows is not read
	// slow changes across a whole mountain
	float m1 = texture(noise_t, TURN * q * 0.0016 + 0.17).r, m2 = texture(noise_t, wp.zy * 0.0057 + 0.61).r * w.x + texture(noise_t, wp.zx * 0.0057 + 0.61).r * w.y + texture(noise_t, wp.xy * 0.0057 + 0.27).r * w.z;
	float snowy = min((wp.y - snow_line) / 110.0, 1.0) + (lumps * 0.12 + m1 * 0.33 + m2 * 0.25 - 0.35) * 1.3 - max(slope - 0.12, 0.0) * 1.9 + 0.12;
	// Far away a larger pattern fades in over the small one. Never change a pattern's size with distance: it bends as you walk.
	float far = smoothstep(25.0, 140.0, dist);
	vec3 dx = dFdx(wp), dy = dFdy(wp);
	vec3 rc = vec3(0.0), rn = vec3(0.0), sc = vec3(0.0), sn = vec3(0.0);
	float vast = smoothstep(180.0, 700.0, dist) * 0.65;
	if (rock > 0.001 && snowy < 0.45) {
		if (far < 0.999) lay(rock_c, rock_n, w, 0.22, dx, dy, textureLod(noise_t, q * 0.021, 3.0).r * 14.0, 1.0 - far, rc, rn);
		if (far > 0.001) lay(rock_c, rock_n, w, 0.03, dx, dy, textureLod(noise_t, TURN * q * 0.0031, 3.0).r * 14.0, far * (1.0 - vast), rc, rn);
		if (vast > 0.001) lay(rock_c, rock_n, w, 0.0067, dx, dy, textureLod(noise_t, q * 0.0011, 3.0).r * 10.0, vast, rc, rn);
		// snow lies in the dark cracks first and leaves the raised rock bare
		snowy += (0.30 - dot(rc, vec3(0.33))) * 0.9 * rock;
	}
	float blanket = 0.0;
	vec4 step_in = vec4(0.0); // a footprint: how deep, how high its rim, and which way it slopes
	if (white > 0.0) {
		// the storm's snow slides off what is steep
		blanket = 1.0 - smoothstep(0.24, 0.44, slope + (n2 - 0.5) * 0.22 + (n3 - 0.5) * 0.10);
		blanket *= COLOR.g * COLOR.a;
#ifdef LAID
		blanket = 1.0;
#endif
#ifdef SPRING
		if (thick) blanket = melting;
#endif
		snowy = max(snowy, mix(snowy, blanket * 1.1 - 0.30, white));
		if (dist < 40.0) step_in = trodden(p);
	}
#ifdef LAID
	snowy = 1.0; // before the storm too: what has blown in at the weather station
#endif
	float snow = smoothstep(-0.07, 0.07, snowy) * (1.0 - melt);
	vec2 u1 = p * 0.5, u2 = TURN * p * 0.5 + vec2(0.37, 0.71);
	vec2 gx = dFdx(p), gy = dFdy(p);
	float meadow = textureLod(meadow_t, (p - meadow_at) / (meadow_size + 1.0) + 0.5, 0.0).r;
	float cover = smoothstep(0.36, 0.60, n1 * 0.6 + n2 * 0.4) * (1.0 - smoothstep(0.1, 0.6, meadow));
	cover = max(cover * (1.0 - bare), (1.0 - COLOR.b) * 0.85);
	float second = 0.0, lh = 0.0;
	if (far < 0.999 && cover > 0.001 && rock < 0.999 && snow < 0.999) {
		// height of each leaf against the ground around it (the blurred copy), so single leaves stand out and not whole mounds
		vec2 lod = vec2(max(0.0, 0.5 * log2(max(dot(gx, gx), dot(gy, gy)) * 1048576.0)), 6.0);
		float h1 = (textureLod(leaf_h, u1, lod.x).r - textureLod(leaf_h, u1, lod.y).r) * 3.0, h2 = (textureLod(leaf_h, u2, lod.x).r - textureLod(leaf_h, u2, lod.y).r) * 3.0;
		// whichever copy's leaf lies higher is on top, so the two meet along the edges of leaves
		second = smoothstep(-0.06, 0.06, h2 - h1 + (n3 - 0.5) * 1.6 + (n2 - 0.5) * 0.8);
		lh = mix(h1, h2, second);
	}
	// thinning leaves end one leaf at a time, on top of the moss
	// Pictures of leaves are only used close by, at their true size. Further off the floor is plain colour: enlarged leaves look fake.
	float away = smoothstep(9.0, 32.0, dist);
	cover = mix(cover, 1.0, white * (1.0 - meadow) * (1.0 - bare) * 0.9); // what looks out of the snow is gold
	float leafy = mix(smoothstep(-0.08, 0.08, lh + (cover - 0.5) * 1.7), cover * 0.55, away); // from afar grass half hides the leaves
	vec3 lc = vec3(0.0), mc = vec3(0.0), bump = vec3(0.0);
	float thatch = 1.0; // light and dark of the soil scan
	bool shown = rock < 0.999 && snow < 0.999; // no leaves or earth under bare rock or full snow
	if (leafy > 0.001 && shown) {
		if (away < 0.999) {
			vec2 k1x = gx * 0.5, k1y = gy * 0.5, k2x = TURN * gx * 0.5, k2y = TURN * gy * 0.5, l = vec2(0.0);
			// only the copy that shows is read, except along the edges between the two
			if (second < 0.999) { lc += textureGrad(leaf_c, u1, k1x, k1y).rgb * (1.0 - second); l = textureGrad(leaf_n, u1, k1x, k1y).xy * 2.0 - 1.0; bump += vec3(l.x, 0.0, -l.y) * (1.0 - second); }
			if (second > 0.001) {
				lc += textureGrad(leaf_c, u2, k2x, k2y).rgb * second;
				l = textureGrad(leaf_n, u2, k2x, k2y).xy * 2.0 - 1.0;
				l = vec2(l.x, -l.y) * TURN; // turned back to match the ground (the green channel points the other way)
				bump += vec3(l.x, 0.0, l.y) * second;
			}
		}
		if (away > 0.001) lc = mix(lc, textureLod(leaf_c, vec2(0.5), 10.0).rgb, away); // the picture's average colour
	}
	// old damp leaves in the ground; the bright new ones are real leaves lying on top (floor_leaf.gdshader)
	float fresh = smoothstep(0.30, 0.66, n3 * 0.5 + n2 * 0.5 + lh * 0.25);
	lc = mix(lc, vec3(dot(lc, vec3(0.33))), 0.45) * mix(vec3(1.35, 1.02, 0.70), vec3(2.6, 1.85, 0.85), fresh);
	lc.r = min(lc.r, lc.g * 1.6); // amber at most: bright red belongs to the scarf
	if (leafy < 0.999 && shown) {
		// dark earth with moss close by; further off, the colour of the short grass that stands on it
		// the scan only gives crumbs and twigs: the colours are our own, to match the plants
		float crumb = 1.0, f1 = texture(noise_t, p * 0.31 + 0.5).r;
		if (away < 0.999) {
			vec3 sc1 = textureGrad(soil_c, p * 0.41, gx * 0.41, gy * 0.41).rgb;
			crumb = clamp(dot(sc1, vec3(0.3, 0.5, 0.2)) / dot(textureLod(soil_c, vec2(0.5), 10.0).rgb, vec3(0.3, 0.5, 0.2)), 0.25, 2.2);
		}
		thatch = crumb;
		vec3 earth = mix(vec3(0.088, 0.064, 0.038), vec3(0.090, 0.098, 0.030), smoothstep(0.38, 0.62, n3 * 0.5 + f1 * 0.5)) * crumb;
		vec3 turf = mix(vec3(0.135, 0.135, 0.040), vec3(0.225, 0.172, 0.068), smoothstep(0.25, 0.75, n1 * 0.4 + n2 * 0.45 + n3 * 0.15));
		mc = mix(earth, turf, away);
		if (away < 0.999) {
			vec2 l = textureGrad(soil_n, p * 0.41, gx * 0.41, gy * 0.41).xy * 2.0 - 1.0;
			bump = mix(vec3(l.x, 0.0, -l.y), bump, leafy);
		}
	}
	bump *= 1.0 - away;
	// under the meadow: dead thatch, dark near by where the grass stands over it, and the colour of the grass itself far off
	mc = mix(mc, mix(mix(vec3(0.105, 0.088, 0.034), vec3(0.075, 0.082, 0.024), smoothstep(0.4, 0.6, n3)) * mix(1.0, thatch, 0.7), mix(vec3(0.19, 0.17, 0.055), vec3(0.32, 0.225, 0.090), smoothstep(0.35, 0.6, n1 * 0.6 + n2 * 0.4)), far), meadow);
	if (bare > 0.001) {
		vec3 crumbs = vec3(0.0), push = vec3(0.0);
		lay(soil_c, soil_n, w, 0.55, dx, dy, textureLod(noise_t, q * 0.09, 2.0).r * 9.0, 1.0, crumbs, push);
		float grit = clamp(dot(crumbs, vec3(0.3, 0.5, 0.2)) / dot(textureLod(soil_c, vec2(0.5), 10.0).rgb, vec3(0.3, 0.5, 0.2)), 0.35, 1.8);
		float damp = textureLod(noise_t, wp.xz * 0.21 + wp.y * 0.37, 1.0).r;
		mc = mix(mc, mix(vec3(0.050, 0.034, 0.020), vec3(0.105, 0.075, 0.046), smoothstep(0.3, 0.7, damp)) * mix(1.0, grit, 0.8), bare);
		bump = mix(bump, push * 1.3 * (1.0 - away), bare * (1.0 - leafy));
	}
	vec3 dc = mix(mc, lc, leafy) * mix(mix(0.75, 1.15, n3), 0.95, away * 0.75);
	// frost sits on the open patches of moss
	dc = mix(dc, vec3(0.50, 0.55, 0.60), frost * (1.0 - leafy) * smoothstep(0.35, 0.7, n2) * smoothstep(0.35, 0.65, n3));
	vec2 walked = trod(wp.xz);
	dc *= 1.0 - 0.15 * walked.x; // wet and dark where the elk went
	dc = mix(dc, BLOOD, walked.y);
	// hoar whitens the edges of leaves and the tops of things, more in some places than others
	dc = mix(dc, vec3(0.56, 0.62, 0.69), hoar * (1.0 - white * 0.85) * (1.0 - walked.x) * clamp(0.18 + smoothstep(0.30, 0.70, n2 * 0.5 + n3 * 0.5) * 0.45 + dot(dc, vec3(0.5)), 0.0, 0.72) * smoothstep(1.6, 4.0, length(p - fire_at.xz)));
	if (snow > 0.001) {
		if (far < 0.999) lay(snow_c, snow_n, w, 0.45, dx, dy, textureLod(noise_t, q * 0.037, 3.0).r * 14.0, 1.0 - far, sc, sn);
		sc = max(sc, vec3(0.60, 0.64, 0.70) * (1.0 - far)); // hides the dark twigs in the scan, which would be seen repeating
		if (far > 0.001) {
			// from afar a scan of snow only looks like cracks, so distant snow is shaped by its drifts
			sc += mix(vec3(0.66, 0.71, 0.79), vec3(0.86, 0.87, 0.88), smoothstep(0.3, 0.7, m2 * 0.6 + n1 * 0.4)) * far;
			float e = max(0.8, dist * 0.0016);
			vec3 g = vec3(0.0);
			if (w.x > 0.0) { vec2 l = lean(wp.zy + 310.0, e); g += vec3(0.0, l.y, l.x) * w.x; }
			if (w.y > 0.0) { vec2 l = lean(wp.xz, e); g += vec3(l.x, 0.0, l.y) * w.y; }
			if (w.z > 0.0) { vec2 l = lean(wp.xy + 730.0, e); g += vec3(l.x, l.y, 0.0) * w.z; }
			sn -= g * 0.38 * far;
		}
	}
	rc = mix(rc, vec3(dot(rc, vec3(0.33))), 0.65);
	// bands of older and younger rock, and slow changes of colour across the mountain
	float band = texture(noise_t, vec2(dot(p, vec2(0.0006, 0.0008)), (wp.y + (m2 - 0.5) * 50.0) * 0.009)).r;
	rc *= mix(vec3(0.62, 0.64, 0.68), vec3(1.25, 1.17, 1.06), smoothstep(0.3, 0.7, band * 0.55 + m1 * 0.45));
	vec3 base = mix(dc, rc, rock);
	base = mix(base, base * 0.45, melt * 0.6);
	base = mix(base, vec3(0.022, 0.019, 0.017), fire_heat * smoothstep(0.62, 0.30, length(p - fire_at.xz) + (n3 - 0.5) * 0.25));
	// blood runs between the leaves first and over them later, and melts and stains the frost at its edge
	float pooled = 0.0, film = 0.0;
	vec2 to_blood = p - blood_at.xz;
	if (blood > 0.0 && dot(to_blood, to_blood) < 0.16) {
		float b1 = texture(noise_t, p * 3.1 + 0.2).r, b2 = texture(noise_t, p * 9.7 + 0.6).r, b3 = texture(noise_t, p * 31.0).r;
		float r = length(to_blood) / 0.135;
		float in_it = blood - r - (b1 - 0.5) * 0.95 - (b2 - 0.5) * 0.36 - (b3 - 0.5) * 0.12 - clamp(lh, -0.4, 0.6) * 0.26;
		// a few drops that fell beside it
		vec2 cell = floor(p * 42.0), in_cell = fract(p * 42.0) - 0.5;
		float pick = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float drop = step(0.955 + 0.02 * r, pick) * smoothstep(0.0, 0.08, 0.10 + 0.30 * fract(pick * 57.0) - length(in_cell + (vec2(fract(pick * 91.0), fract(pick * 37.0)) - 0.5) * 0.4)) * step(r, 1.9) * step(fract(pick * 71.0) * 0.5, blood);
		film = max(smoothstep(-0.04, 0.12, in_it), drop);
		pooled = max(smoothstep(0.10, 0.42, in_it), drop * 0.5);
		float melted = smoothstep(-0.22, 0.02, in_it);
		base = mix(base, base * vec3(0.80, 0.50, 0.47), melted * 0.6);
		base = mix(base, base * vec3(0.20, 0.020, 0.011) + vec3(0.008, 0.0, 0.0), film);
		base = mix(base, vec3(0.040, 0.0022, 0.0014), pooled * 0.88);
	}
	float soaked = 0.0;
#ifdef SPRING // the terraces of the hot spring (scripts/spring.gd): UV.x is how far from the water, UV.y how high it stands, UV2.x where the water has left stone, UV2.y how much runs over it
	{
		float up = wp.y - UV.y, away_ = UV.x;
		// on a wall the patterns are laid from the side
		float mottle = 0.0, fine = 0.0;
		if (w.x > 0.0) { mottle += texture(noise_t, wp.zy * 1.3).r * w.x; fine += texture(noise_t, wp.zy * 3.3).r * w.x; }
		if (w.y > 0.0) { mottle += texture(noise_t, p * 1.3).r * w.y; fine += texture(noise_t, p * 3.3 + 0.4).r * w.y; }
		if (w.z > 0.0) { mottle += texture(noise_t, wp.xy * 1.3 + 0.6).r * w.z; fine += texture(noise_t, wp.xy * 3.3 + 0.2).r * w.z; }
		mottle = mix(mottle, texture(noise_t, p * 0.31).r, 0.4);
		float mossy = smoothstep(0.40, 0.58, n2 * 0.45 + mottle * 0.40 + fine * 0.15 + 0.12);
		vec3 green = mix(vec3(0.050, 0.075, 0.012), vec3(0.150, 0.190, 0.030), smoothstep(0.25, 0.75, fine)) * mix(0.75, 1.2, thatch * 0.5);
#ifndef GROVE
		base = mix(base, green, mossy * (1.0 - melting) * 0.92);
#else
		// nothing grows here: black mud, and dead grass in it
		base = mix(base, mix(vec3(0.030, 0.026, 0.022), vec3(0.105, 0.090, 0.066), smoothstep(0.3, 0.75, fine * 0.6 + mottle * 0.4)), (1.0 - melting) * 0.9);
#endif
		// the stone grows in layers, a little different every year
		float lay_ = wp.y * 9.0 + (mottle - 0.5) * 1.6 + n2 * 2.0;
		float band = texture(noise_t, vec2(lay_ * 0.031, 0.37)).r * 0.6 + texture(noise_t, vec2(lay_ * 0.11, 0.81)).r * 0.4;
		vec3 pale = mix(vec3(0.46, 0.36, 0.235), vec3(0.74, 0.69, 0.59), smoothstep(0.34, 0.62, band + (fine - 0.5) * 0.25));
		vec3 ochre = mix(vec3(0.36, 0.17, 0.045), vec3(0.60, 0.38, 0.15), smoothstep(0.3, 0.7, mottle));
		float flows = clamp(UV2.y, 0.0, 1.0);
		// warm colours live where it is wet but not hot: along the rims and beside the running water
		float warmth = smoothstep(0.55, 0.05, abs(away_ - 0.18) + (mottle - 0.5) * 0.7) * 0.65 + flows * (1.0 - flows) * 2.2;
		pale = mix(pale, ochre, clamp(warmth, 0.0, 0.85) * smoothstep(-0.30, 0.0, up + 0.1));
		pale = mix(pale, vec3(0.80, 0.77, 0.70), smoothstep(0.5, 0.95, flows) * 0.7);
		float under = smoothstep(0.0, -0.10, up) * step(away_, 0.02);
		pale = mix(pale, mix(vec3(0.62, 0.60, 0.52), vec3(0.80, 0.80, 0.74), fine), under);
#ifdef GROVE
		// salt: white where it is dry, blue-green where the water still reaches, with a line for every time it stood higher
		float grit_ = texture(noise_t, p * 11.0).r, soft_ = texture(noise_t, TURN * p * 0.67 + 0.2).r;
		vec3 salt = mix(vec3(0.66, 0.685, 0.665), vec3(0.87, 0.885, 0.87), clamp(soft_ * 0.8 + (grit_ - 0.5) * 0.5 + (fine - 0.5) * 0.25, 0.0, 1.0));
		float rows = away_ + (soft_ - 0.5) * 0.30 + (n2 - 0.5) * 0.10;
		float line_ = smoothstep(0.34, 0.5, abs(fract(rows / 0.30) - 0.5));
		vec3 copper = mix(vec3(0.20, 0.57, 0.59), vec3(0.42, 0.74, 0.72), clamp(soft_ * 0.7 + grit_ * 0.3, 0.0, 1.0));
		salt = mix(salt, copper, clamp(smoothstep(0.62, -0.02, rows) * 0.88 + line_ * smoothstep(1.5, 0.3, rows) * 0.34, 0.0, 0.92));
		salt = mix(salt, vec3(0.50, 0.40, 0.26), smoothstep(0.60, 0.74, n2 * 0.6 + mottle * 0.4) * smoothstep(0.5, 1.2, rows) * 0.45); // rust from the mine
		flows = 0.0;
		fine = mix(fine, 0.5, 0.45);
		under = smoothstep(0.0, -0.10, up) * step(away_, 0.02);
		pale = mix(salt, mix(vec3(0.62, 0.76, 0.74), vec3(0.84, 0.89, 0.86), soft_), under);
#endif
		float is_stone = smoothstep(0.38, 0.56, UV2.x + (mottle - 0.5) * 0.35 + (fine - 0.5) * 0.12) * (1.0 - melting);
		base = mix(base, pale, is_stone);
		soaked = is_stone * max(max(flows, under), smoothstep(0.30, 0.02, away_ + (mottle - 0.5) * 0.25) * 0.8);
#ifdef GROVE
		soaked *= 0.35 * (1.0 - under); // or the sun glitters on the bottom
#endif
		base *= mix(1.0, 0.80, soaked * (1.0 - under) * (1.0 - flows));
		// small ripples of stone, and no leaves or earth in its bumps
		vec2 grain = (texture(noise_t, p * 0.9).gb * 0.005 + texture(noise_t, p * 2.3 + 0.3).gb * 0.0025) * smoothstep(0.35, 0.85, w.y);
		bump = mix(bump, vec3(-grain.x, 0.0, -grain.y), is_stone);
	}
#endif
#ifdef GROVE
	// the snow soaks it up at its edge
	sc = mix(sc, sc * vec3(0.42, 0.80, 0.90), smoothstep(0.75, 0.15, melting + (n3 - 0.5) * 0.3 + (COLOR.g - 0.72) * 1.2) * 0.75);
#endif
	ALBEDO = mix(base, sc * vec3(0.93, 0.96, 1.0), snow) * COLOR.r;
	ROUGHNESS = mix(mix(0.9, 0.62, snow), 0.20, max(film * 0.55, pooled));
	ROUGHNESS = mix(ROUGHNESS, 0.28, soaked);
	SPECULAR = mix(0.25, 0.5, max(max(snow, pooled), soaked));
	bump *= 1.0 - pooled * 0.6;
	bump *= 1.0 - far;
	bump = mix(mix(bump, rn * 1.5, rock), sn, snow);
	if (step_in.x + step_in.y > 0.0) {
		float seen = 1.0 - smoothstep(18.0, 40.0, dist);
		ALBEDO *= mix(vec3(1.0), vec3(0.40, 0.48, 0.63), step_in.x * snow * seen);
		bump += vec3(step_in.z, 0.0, step_in.w) * snow * seen;
	}
	vec3 lean_n = normalize(normalize(wn) + bump);
	NORMAL = normalize((VIEW_MATRIX * vec4(lean_n, 0.0)).xyz);
	EMISSION = last_light(ALBEDO, lean_n, wp.y);
	// a few snow crystals catch the light close to the eye
	float g = fract(sin(dot(floor(p * 260.0), vec2(12.9898, 78.233))) * 43758.5453);
	ROUGHNESS = mix(ROUGHNESS, 0.12, step(0.9965, g) * snow * (1.0 - smoothstep(3.0, 9.0, dist)));
}
