shader_type spatial;
render_mode cull_disabled;
// Dead trees (scripts/dead_tree.gd): wood without bark, bleached by years of sun and salt. UV is metres round and up.
uniform sampler2D wood_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float level = -1000.0; // the poisoned water
uniform vec3 pool = vec3(0.0); // its middle, x and z, and how far round
uniform float mirror = 0.0; // 1 in the picture of the reflection: nothing under the water is seen
uniform int clawed = 0; // how many places on the trunk a bear has clawed (scripts/old_lair.gd)
uniform vec4 claws[8]; // each: how high, which way round, how it leans, how long
uniform sampler2D claw_t : filter_linear_mipmap, repeat_disable; // 0.5 is whole wood, below it is cut in
varying vec3 lp;
#include "last_light.gdshaderinc"
#include "white.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
varying flat float own; // no two trees have quite the same wood
float cut_at(vec2 q) { // q: metres round and up from the middle of one mark
	return texture(claw_t, vec2(q.x / 0.30 + 0.5, 0.5 - q.y)).r * 2.0 - 1.0;
}
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	own = fract(sin(dot(floor(MODEL_MATRIX[3].xz * 10.0), vec2(12.9898, 78.233))) * 43758.5453);
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(0.0001, 0.0, 0.0));
	BINORMAL = cross(NORMAL, TANGENT);
}
void fragment() {
	if (mirror > 0.5 && wp.y < level) discard;
	float trunk = 1.0 - smoothstep(0.0, 0.2, COLOR.r);
	vec2 u = vec2(UV.x * 0.75 + own * 7.0 + UV.y * 0.03, -UV.y * 0.42 + own * 3.0);
	vec3 scan = texture(wood_c, u).rgb;
	float lum = dot(scan, vec3(0.3, 0.6, 0.1));
	float n1 = texture(noise_t, UV * vec2(0.5, 0.11) + own).r, n2 = texture(noise_t, UV * vec2(2.3, 0.5) + own * 5.0).r, n3 = texture(noise_t, wp.xz * 1.7 + wp.y * 0.9).r;
	// bone white, with grey where the rain runs down, and dark only in the cracks
	vec3 bone = mix(vec3(0.70, 0.675, 0.63), vec3(0.90, 0.88, 0.84), smoothstep(0.25, 0.7, n1 * 0.6 + n2 * 0.4));
	bone = mix(bone, vec3(0.56, 0.55, 0.54), smoothstep(0.50, 0.75, n2) * 0.45 * trunk);
	vec3 c = bone * mix(0.16, 1.0, smoothstep(0.02, 0.13, lum)) * mix(0.70, 1.10, smoothstep(0.07, 0.30, lum));
	c = mix(c, scan * 1.9, 0.18);
	c = mix(c, bone * 0.88, COLOR.r * 0.7);
	vec3 bumps = texture(wood_n, u).xyz;
	// here and there a piece of bark still holds on
	float left = smoothstep(0.62, 0.66, n1 * 0.75 + n2 * 0.25 + (own - 0.5) * 0.16 - UV.y * 0.012) * trunk;
	vec2 v = vec2(UV.x * 1.3, UV.y * 1.3) + own;
	c = mix(c, texture(bark_c, v).rgb * vec3(0.62, 0.60, 0.60), left);
	bumps = mix(bumps, texture(bark_n, v).xyz, left);
	// broken wood: no bark and no sun on it for so long, brown between the splinters and grey at their tips
	float raw = smoothstep(0.05, 0.15, COLOR.g);
	float fibre = texture(noise_t, vec2(UV.x * 9.0, UV.y * 0.7) + own).r;
	c = mix(c, mix(vec3(0.17, 0.105, 0.06), vec3(0.58, 0.49, 0.38), smoothstep(0.25, 0.85, COLOR.g)) * mix(0.55, 1.2, smoothstep(0.3, 0.7, fibre)), raw);
	// earth between the roots, with stones and dry fibres in it
	vec3 soil = mix(vec3(0.055, 0.038, 0.026), vec3(0.20, 0.145, 0.10), smoothstep(0.3, 0.75, n2 * 0.5 + n3 * 0.5));
	soil = mix(soil, vec3(0.30, 0.28, 0.25), smoothstep(0.70, 0.76, texture(noise_t, UV * 3.1).r));
	c = mix(c, soil, COLOR.b);
	// the salt climbs up inside the wood and dries on it, blue below and white above
	float wet = 1.0 - smoothstep(pool.z, pool.z + 4.0, distance(wp.xz, pool.xy));
	float up = wp.y - level + (n3 - 0.5) * 0.30 + (n2 - 0.5) * 0.22;
	c = mix(c, vec3(0.80, 0.84, 0.82), wet * smoothstep(1.05, 0.55, up) * 0.75);
	c = mix(c, mix(vec3(0.10, 0.44, 0.50), vec3(0.34, 0.66, 0.68), n2), wet * smoothstep(0.42, 0.16, up) * 0.85);
	// claws: five furrows at a time, down to the brown wood, with splinters standing up beside them
	float furrow = 0.0;
	for (int i = 0; i < clawed; i++) {
		float r = length(lp.xz);
		float round_ = atan(lp.x, lp.z) - claws[i].y;
		round_ -= 6.2831853 * floor(round_ / 6.2831853 + 0.5);
		vec2 q = vec2(round_ * r, lp.y - claws[i].x);
		q.x += q.y * claws[i].z;
		q.y /= claws[i].w;
		if (abs(q.x) > 0.15 || abs(q.y) > 0.5) continue;
		float d = cut_at(q);
		vec2 e = vec2(cut_at(q + vec2(0.004, 0.0)) - cut_at(q - vec2(0.004, 0.0)), cut_at(q + vec2(0.0, 0.02)) - cut_at(q - vec2(0.0, 0.02)));
		bumps.xy = clamp(bumps.xy - vec2(e.x, -e.y) * 0.55, 0.0, 1.0);
		furrow = max(furrow, smoothstep(0.0, 0.25, -d));
		c = mix(c, vec3(0.50, 0.35, 0.21) * mix(0.7, 1.2, fibre), smoothstep(0.03, 0.25, d) * 0.85);
		c = mix(c, mix(vec3(0.36, 0.215, 0.115), vec3(0.075, 0.042, 0.025), smoothstep(0.15, 0.9, -d)) * mix(0.75, 1.2, fibre), smoothstep(0.0, 0.25, -d));
	}
	NORMAL_MAP = bumps;
	NORMAL_MAP_DEPTH = 1.9 * (1.0 - COLOR.r * 0.6);
	vec3 n = normalize(wn);
	if (!FRONT_FACING) n = -n;
	// snow along the tops of the branches, and blown against the trunks from the north-west
	float lies = laid(n, n3);
	lies = max(lies, white * trunk * smoothstep(0.62, 0.80, dot(n, normalize(vec3(-0.6, 0.1, -0.75))) + (n2 - 0.5) * 0.9 + (n1 - 0.5) * 0.5) * 0.92);
	lies *= 1.0 - furrow * 0.85;
	c = mix(c, SNOW, lies);
	// the second world has no shade and no light from the ground: without this its trunks would glow
	if (mirror > 0.5) c *= mix(0.42, 0.62, COLOR.r);
	ALBEDO = c;
	ROUGHNESS = mix(0.86, 0.65, lies);
	SPECULAR = 0.25;
	BACKLIGHT = c * (mirror > 0.5 ? 0.08 : 0.22) * smoothstep(0.1, 0.6, COLOR.r);
	EMISSION = last_light(c, n, wp.y);
}
