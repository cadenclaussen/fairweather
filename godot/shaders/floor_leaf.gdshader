shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Loose curled leaves lying on the ground, thick where the ground is leafy and few in the open
#include "res://shaders/meadow.gdshaderinc"
uniform sampler2D leaf_t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float hoar = 0.0; // the white frost of a clear morning
varying vec3 tint;
varying vec2 worn_off;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float r = hash(at.xz), r2 = hash(at.xz + 3.3), r3 = hash(at.xz + 9.1);
	vec3 lie;
	float h = ground(at.xz, lie);
	vec4 m = growth(at.xz, h, lie);
	float in_meadow = textureLod(meadow_t, on_map(at.xz), 0.0).r;
	float grow = step(r, (m.a * 0.85 + 0.12 * step(0.02, m.r)) * (1.0 - in_meadow * 0.9)) * (1.0 - smoothstep(fade_from, fade_to, distance(CAMERA_POSITION_WORLD, at) + r2 * 5.0));
	vec3 off = (VERTEX - vec3(at.x, 0.0, at.z)) * mix(0.65, 1.15, r3) * grow;
	off.y -= dot(off.xz, lie.xz) / lie.y; // lies along the slope
	VERTEX = vec3(at.x, h + 0.006 + r2 * 0.02, at.z) + off;
	// old brown leaves and new gold ones; never red
	worn_off = trod(at.xz);
	tint = mix(vec3(0.27, 0.21, 0.17), vec3(0.88, 0.76, 0.50), pow(r3, 1.6)) * COLOR.rgb;
}
void fragment() {
	vec4 t = texture(leaf_t, UV);
	ALPHA = clamp(t.a * (1.0 + max(textureQueryLod(leaf_t, UV).x, 0.0) * 0.3), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = mix(t.rgb, vec3(dot(t.rgb, vec3(0.33))), 0.25) * tint;
	float rim = 1.0 - smoothstep(0.42, 1.0, textureLod(leaf_t, UV, 3.0).a); // frost grows along the edge of a leaf
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.68, 0.74), hoar * (1.0 - worn_off.r) * (1.0 - white * 0.8) * mix(0.28, 0.85, rim));
	ALBEDO = mix(ALBEDO, BLOOD, worn_off.g);
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
	BACKLIGHT = ALBEDO * 0.3;
}
