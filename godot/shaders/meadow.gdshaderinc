// What everything growing or lying on the ground shares. scripts/meadow.gd fills in the pictures.
uniform sampler2D valley_t : filter_nearest, repeat_disable; // heights of the valley, every 4 m
uniform sampler2D wreck_t : filter_nearest, repeat_disable; // heights round the wreck, every half metre
uniform sampler2D meadow_t : filter_linear, repeat_disable, hint_default_black; // r how much meadow, g how tall, b how damp
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
#include "res://shaders/den.gdshaderinc"
#include "res://shaders/white.gdshaderinc"
#include "res://shaders/trod.gdshaderinc"
uniform vec2 meadow_at;
uniform float meadow_size = 260.0;
uniform vec3 player_at = vec3(0.0, -999.0, 0.0);
uniform float fade_from = 16.0;
uniform float fade_to = 26.0;
uniform vec4 bed = vec4(0.0); // the blanket by the fire: x, z, how it is turned, and 1 once it lies there

float hash(vec2 p) { return fract(sin(dot(floor(p * 50.0), vec2(12.9898, 78.233))) * 43758.5453); }
vec2 on_map(vec2 p) { return (p - meadow_at) / (meadow_size + 1.0) + 0.5; }
// Height of the ground, on the very triangles _terrain() draws. `lie` is which way the ground faces.
float ground(vec2 p, out vec3 lie) {
	bool near = max(abs(p.x), abs(p.y)) < 79.0;
	float cell = near ? 0.5 : 4.0;
	vec2 g = near ? (p + 80.0) * 2.0 : (p - vec2(-1200.0, -1640.0)) * 0.25;
	g = clamp(g, vec2(0.0), near ? vec2(319.99) : vec2(599.99, 519.99));
	ivec2 i = ivec2(g);
	vec2 f = g - vec2(i);
	float b, c, o;
	if (near) { b = texelFetch(wreck_t, i + ivec2(1, 0), 0).r; c = texelFetch(wreck_t, i + ivec2(0, 1), 0).r; o = texelFetch(wreck_t, f.x + f.y < 1.0 ? i : i + 1, 0).r; }
	else { b = texelFetch(valley_t, i + ivec2(1, 0), 0).r; c = texelFetch(valley_t, i + ivec2(0, 1), 0).r; o = texelFetch(valley_t, f.x + f.y < 1.0 ? i : i + 1, 0).r; }
	vec2 rise = f.x + f.y < 1.0 ? vec2(b - o, c - o) : vec2(o - c, o - b);
	lie = normalize(vec3(-rise.x, cell, -rise.y));
	return f.x + f.y < 1.0 ? o + dot(f, rise) : o - dot(1.0 - f, rise);
}
// How deep the snow lies over the roots
float deep(vec2 p) {
	if (white == 0.0) return 0.0;
	bool near = max(abs(p.x), abs(p.y)) < 79.0;
	return near ? texelFetch(wreck_t, ivec2((p + 80.0) * 2.0 + 0.5), 0).g : texelFetch(valley_t, ivec2((p - vec2(-1200.0, -1640.0)) * 0.25 + 0.5), 0).g;
}
// What grows here: r how much, g how tall, b how damp, a how much fallen leaf (the patches of `cover` in ground.gdshader)
vec4 growth(vec2 p, float h, vec3 lie) {
	vec4 m = textureLod(meadow_t, on_map(p), 0.0);
	vec2 q = p + h * vec2(0.83, 0.56);
	float n1 = textureLod(noise_t, q * 0.011, 0.0).r, n2 = textureLod(noise_t, q * 0.083 + 0.3, 0.0).r;
	float leaf = smoothstep(0.36, 0.60, n1 * 0.6 + n2 * 0.4) * (1.0 - smoothstep(0.1, 0.6, m.r));
	float open = (1.0 - smoothstep(0.18, 0.34, 1.0 - lie.y)) * smoothstep(0.25, 0.9, h) * (1.0 - smoothstep(130.0, 170.0, h));
	float worn = smoothstep(2.6, 5.5, length(p - vec2(-1.2, -2.8))) * smoothstep(0.9, 3.4, length(p - vec2(4.0, -0.2))); // the wreck and the fire
	vec2 on_bed = mat2(vec2(cos(bed.z), -sin(bed.z)), vec2(sin(bed.z), cos(bed.z))) * (p - bed.xy);
	worn *= 1.0 - dug(p, n2);
	worn *= 1.0 - white * (1.0 - smoothstep(13.0, 17.0, length(p - vec2(-794.0, -302.0)))); // the frozen waterfall
	worn *= 1.0 - white * max(max(1.0 - smoothstep(7.4, 9.0, length(p - vec2(-672.6, -386.8))), 1.0 - smoothstep(3.0, 4.2, length(p - vec2(-667.6, -380.4)))), max(1.0 - smoothstep(10.2, 11.8, length(p - vec2(-682.0, -387.0))), 1.0 - smoothstep(7.6, 9.0, length(p - vec2(-692.0, -388.0))))); // the hot spring
	worn *= 1.0 - white * (1.0 - smoothstep(19.0, 32.0, length(p - vec2(-599.0, -608.0)))); // nothing grows in the dead grove
	worn *= 1.0 - bed.w * step(abs(on_bed.x), 1.02) * step(abs(on_bed.y), 0.52);
	float n3 = textureLod(noise_t, p * 0.045 + 0.7, 0.0).r;
	float low = mix(1.0, 0.34, leaf) * smoothstep(0.28, 0.55, n3) + 0.08;
	// under the snow only the taller tufts look out, and a few leaves have come down on top of it
	low *= mix(1.0, 0.30, white);
	leaf *= mix(1.0, 0.24, white);
	return vec4(max(m.r * mix(1.0, 0.10 + 0.62 * smoothstep(0.42, 0.62, textureLod(noise_t, p * 0.021 + 0.35, 0.0).r * 0.6 + n2 * 0.4), white), low * (1.0 - m.r)) * open * worn, mix(0.20 * smoothstep(0.35, 0.68, n3), m.g * mix(1.0, 0.72, white), m.r), mix(0.6, m.b, m.r), leaf * open * worn);
}
// Gusts roll across the meadow as waves. `f` is how far up the plant, `give` how easily it bends.
vec3 wind(vec2 p, float f, float give, float r) {
	float gust = smoothstep(0.35, 0.68, textureLod(noise_t, p * 0.007 - vec2(0.030, 0.017) * TIME, 0.0).r);
	float push = 0.05 + gust * 0.24 + sin(TIME * (2.1 + r) + r * 40.0 + p.x * 0.6) * (0.015 + gust * 0.03);
	return vec3(0.87, -0.35 * push, 0.49) * push * f * f * give;
}
// Plants lean away from the player's legs
vec3 brush(vec3 root, float f) {
	vec2 d = root.xz - player_at.xz;
	float near = (1.0 - smoothstep(0.25, 1.0, length(d))) * step(abs(root.y - player_at.y), 1.5);
	return vec3(normalize(d + 0.001).x, -0.7, normalize(d + 0.001).y) * near * f * 0.6;
}
