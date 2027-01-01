shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Grass, tall in the meadow and short in the woods. Each blade is a real strip. The mesh holds only its middle line, and the width is added here,
// growing with distance, so far grass covers the ground instead of flickering.
#include "res://shaders/meadow.gdshaderinc"
uniform float width = 0.0035;
uniform float hoar = 0.0; // the white frost of a clear morning
varying vec3 col;
varying float tip;
varying vec2 worn_off; // by the elk: how much frost is gone, and how much blood
varying vec3 up;
void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
	vec2 c = MODEL_MATRIX[3].xz;
	float r = hash(c), r2 = hash(c + 7.7), f = UV.y;
	vec3 lie;
	root.y = ground(root.xz, lie);
	vec4 m = growth(root.xz, root.y, lie);
	worn_off = trod(root.xz);
	m.g *= 1.0 - 0.80 * worn_off.r; // trodden flat
	root.y -= 0.02 + deep(root.xz);
	float dist = distance(CAMERA_POSITION_WORLD, root);
	float grow = step(r, m.r * 1.05 - 0.02) * (1.0 - smoothstep(fade_from, fade_to, dist + r2 * (fade_to - fade_from) * 0.5));
	float n1 = textureLod(noise_t, root.xz * 0.013, 0.0).r, n2 = textureLod(noise_t, root.xz * 0.071 + 0.4, 0.0).r;
	float tall = mix(0.30, 1.25, m.g) * mix(0.75, 1.25, n2) * grow * smoothstep(0.0, 0.5, m.r + 0.15);
	vec3 off = (VERTEX - vec3(root.x, 0.0, root.z)) * tall;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
	off += wind(root.xz, f, tall, r) + brush(root, f) * tall;
	off += side * (UV.x * 2.0 - 1.0) * width * (1.0 - f * f * 0.92) * (1.0 + dist * 0.11) * (0.7 + COLOR.g * 0.6) * grow * mix(0.62, 1.0, smoothstep(0.15, 0.4, m.g + dist * 0.008));
	off.xz += (off.xz - side.xz * dot(off.xz, side.xz)) * f * (1.0 - smoothstep(0.1, 0.4, m.g)) * 0.9; // short grass flops over
	VERTEX = root + off;
	// straw, bleached and russet blades in drifts, green where it is damp or low
	float dry = clamp(smoothstep(0.32, 0.62, n1 * 0.6 + n2 * 0.4) * 0.75 + (COLOR.r - 0.5) * 0.7 - m.b * 0.35, 0.0, 1.0);
	vec3 straw = mix(vec3(0.36, 0.245, 0.092), vec3(0.50, 0.40, 0.225), COLOR.g);
	straw = mix(straw, vec3(0.27, 0.150, 0.058), smoothstep(0.52, 0.72, n2) * 0.7);
	vec3 green = mix(vec3(0.125, 0.150, 0.036), vec3(0.215, 0.205, 0.060), COLOR.g);
	col = mix(green, straw, clamp(dry + f * 0.35, 0.0, 1.0));
	// little light reaches the roots; far off only the tops are seen
	col *= mix(mix(0.22, 0.75, smoothstep(20.0, 120.0, dist)), 1.08, smoothstep(0.0, 0.75, f));
	col *= 1.0 - 0.25 * worn_off.r; // wet, now that the frost is off
	tip = smoothstep(0.1, 0.8, f);
	up = normalize(vec3(0.0, 1.0, 0.0) + NORMAL * 0.35 + off * 0.3);
}
void fragment() {
	vec3 c = mix(col, vec3(0.60, 0.66, 0.72), max(hoar * (1.0 - worn_off.r), white * 0.45) * mix(0.25, 0.8, tip));
	c = mix(c, BLOOD, worn_off.g);
	ALBEDO = c;
	ROUGHNESS = 0.75;
	SPECULAR = 0.18;
	BACKLIGHT = c * 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
}
