shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Seed heads, dried stalks and late flowers, coloured corner by corner. NORMAL holds the way each piece is widened far off.
#include "res://shaders/meadow.gdshaderinc"
uniform float woods = 0.0; // 1 for the low plants of the forest floor, which keep out of the meadow
uniform float hoar = 0.0; // the white frost of a clear morning
varying vec3 col;
varying float worn_off;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float r = hash(root.xz), r2 = hash(root.xz + 3.3);
	vec3 lie;
	root.y = ground(root.xz, lie);
	vec4 m = growth(root.xz, root.y, lie);
	root.y -= 0.02 + deep(root.xz);
	float dist = distance(CAMERA_POSITION_WORLD, root);
	float here = textureLod(meadow_t, on_map(root.xz), 0.0).r;
	here = mix(1.0, (1.0 - here) * smoothstep(0.42, 0.60, textureLod(noise_t, root.xz * 0.031 + 0.2, 0.0).r) * step(r, m.r * 1.6), woods);
	float grow = here * (1.0 - smoothstep(fade_from, fade_to, dist + r2 * (fade_to - fade_from) * 0.5));
	worn_off = trod(root.xz).r;
	grow *= 1.0 - 0.85 * worn_off;
	vec3 off = VERTEX - vec3(root.x, 0.0, root.z);
	float f = clamp(off.y, 0.0, 1.2);
	off += NORMAL * dist * 0.00045;
	off *= mix(mix(0.8, 1.1, m.g), 0.7 + r2 * 0.6, woods) * grow;
	off += (wind(root.xz, f, 0.9, r) + brush(root, f)) * grow;
	VERTEX = root + off;
	col = COLOR.rgb * mix(0.35, 1.0, smoothstep(0.02, mix(0.5, 0.14, woods), f)) * mix(0.8, 1.15, r2);
	col = mix(col, vec3(0.42, 0.31, 0.17) * (0.25 + dot(col, vec3(0.4, 0.45, 0.4))), white * 0.95); // the frost has killed the flowers: only dry stalks look out
}
void fragment() {
	vec3 c = mix(col, vec3(0.60, 0.66, 0.72), max(hoar * 0.6 * (1.0 - worn_off), white * 0.4));
	ALBEDO = c;
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	BACKLIGHT = c * 0.6;
	// lit mostly from above, and a little by the way each petal really faces
	vec3 sky = (VIEW_MATRIX * vec4(0.15, 1.0, 0.1, 0.0)).xyz;
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + vec3(0.0, 0.0, 1e-9));
	NORMAL = normalize(sky + face * (dot(face, sky) < 0.0 ? -0.9 : 0.9));
}
