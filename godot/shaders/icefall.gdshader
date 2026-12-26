shader_type spatial;
// The frozen waterfall. COLOR.r: how open each place is to the sky, COLOR.g: how thick the ice is behind it, COLOR.b: 0 deep in the cleft (tools/icefall/make.py)
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable; // not anisotropic: that doubled what the ice costs
uniform sampler2D snow_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float day = 1.0; // how bright the sky is behind it
varying vec3 wp;
varying vec3 wn;
#include "white.gdshaderinc"
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
// The same noise on all sides, stretched along the way the water ran: its slope in xyz, and its height in w (tools/icefall/slopes.py).
// `w` is 0 for a side that hardly shows, and such a side is not read. dx and dy: how fast the place changes across the screen.
vec4 ran(vec3 p, vec3 w, float wide, float tall, vec3 dx, vec3 dy) {
	vec4 v = vec4(0.0);
	vec3 t;
	if (w.x > 0.0) { t = textureGrad(noise_t, vec2(p.z * wide + 0.37, p.y * tall), vec2(dx.z * wide, dx.y * tall), vec2(dy.z * wide, dy.y * tall)).rgb; v += vec4(0.0, t.b * tall, t.g * wide, t.r) * w.x; }
	if (w.y > 0.0) { t = textureGrad(noise_t, p.xz * wide * 0.6, dx.xz * wide * 0.6, dy.xz * wide * 0.6).rgb; v += vec4(t.g * wide * 0.6, 0.0, t.b * wide * 0.6, t.r) * w.y; }
	if (w.z > 0.0) { t = textureGrad(noise_t, vec2(p.x * wide, p.y * tall + 0.21), vec2(dx.x * wide, dx.y * tall), vec2(dy.x * wide, dy.y * tall)).rgb; v += vec4(t.g * wide, t.b * tall, 0.0, t.r) * w.z; }
	return v;
}
vec3 skin(vec3 p, vec3 w, float near, float close, vec3 dx, vec3 dy) {
	vec3 d = ran(p, w, 0.42, 0.045, dx, dy).xyz * 0.055 + ran(p, w, 1.7, 0.22, dx, dy).xyz * 0.018;
	if (near > 0.01) d += near * ran(p, w, 5.3, 1.9, dx, dy).xyz * mix(0.0050, 0.0016, close);
	if (near > 0.01 && close < 0.99) d += near * (1.0 - close) * ran(p, w, 1.3, 11.0, dx, dy).xyz * 0.0022; // the fine rings round every icicle. Right before his eyes they would look woven
	return d;
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z;
	w = max(w - 0.10, 0.0); w /= w.x + w.y + w.z;
	vec3 dx = dFdx(wp), dy = dFdy(wp);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float near = 1.0 - smoothstep(6.0, 22.0, dist);
	float close = 1.0 - smoothstep(1.2, 3.5, dist); // right before his eyes
	vec3 bump = skin(wp, w, near, close, dx, dy);
	bump -= n * dot(n, bump);
	bump *= mix(1.0, 0.30, smoothstep(0.5, 0.95, n.y)); // water that stood still froze smooth
	float open = COLOR.r, thick = COLOR.g;
	float veins = ran(wp, w, 0.31, 0.030, dx, dy).w, fine = ran(wp, w, 1.9, 0.16, dx, dy).w, cloud = ran(wp + 7.0, w, 0.09, 0.05, dx, dy).w;
	// white where it froze full of air, blue where it is thick and clear, darker where rock shows through
	float air = smoothstep(0.44, 0.74, veins * 0.60 + fine * 0.28 + cloud * 0.24 + (open - 0.5) * 0.16);
	// right before his eyes: small bubbles and clouds in it
	if (close > 0.0) {
		float small = ran(wp + 3.0, w, 7.0, 2.6, dx, dy).w, dots = ran(wp + 5.0, w, 15.0, 9.0, dx, dy).w;
		air = clamp(air + close * ((small - 0.5) * 0.75 + smoothstep(0.66, 0.80, dots) * 0.30), 0.0, 1.0);
	}
	vec3 blue = mix(vec3(0.20, 0.42, 0.52), vec3(0.055, 0.22, 0.33), thick * smoothstep(0.75, 0.30, open));
	vec3 col = mix(blue, vec3(0.50, 0.61, 0.68), air);
	col = mix(col, vec3(0.44, 0.43, 0.33), smoothstep(0.60, 0.75, ran(wp + 31.0, w, 0.13, 0.02, dx, dy).w) * 0.30); // minerals from the rock
	// snow on whatever looks up
	float lies = smoothstep(0.42, 0.72, n.y + (fine - 0.5) * 0.5 + (veins - 0.5) * 0.35) * smoothstep(0.25, 0.55, open);
	col = mix(col, SNOW, lies);
	vec3 sn = texture(snow_n, wp.xz * 0.45).xyz * 2.0 - 1.0;
	vec3 lean_n = normalize(n - mix(bump * 1.15, -vec3(sn.x, 0.0, -sn.y) * 0.7, lies));
	NORMAL = normalize((VIEW_MATRIX * vec4(lean_n, 0.0)).xyz);
	ALBEDO = col * mix(0.42, 1.0, smoothstep(0.0, 0.65, open)) * COLOR.b;
	ROUGHNESS = mix(mix(0.13, 0.36, air) + fine * 0.08, 0.7, lies);
	SPECULAR = mix(0.55, 0.35, lies) * COLOR.b;
	AO = mix(0.30, 1.0, open);
	AO_LIGHT_AFFECT = 0.3;
	// daylight that comes through from the other side: strongest where the ice is thin
	float through = (1.0 - thick * 0.8) * (1.0 - lies) * smoothstep(0.75, 0.15, open) * COLOR.b * (1.0 - smoothstep(153.0, 155.0, wp.y));
	EMISSION = vec3(0.10, 0.34, 0.46) * through * day * mix(0.55, 1.25, air) * 0.55;
	BACKLIGHT = vec3(0.12, 0.26, 0.32) * (1.0 - thick * 0.6) * (1.0 - lies);
}
