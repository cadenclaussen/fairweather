shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://shaders/meadow.gdshaderinc"
uniform float snowed = 1.0; // 0 where the ground is warm
uniform sampler2D colour_t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D shape_t : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 tint;
varying float shade;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float age = hash(root.xz);
	float height = VERTEX.y - root.y;
	// Low fronds follow the hillside. Upright tips grow toward the light.
	vec3 lie;
	float surface = ground(VERTEX.xz, lie);
	float delta = surface - root.y - 0.009;
	VERTEX.y += mix(delta, max(delta * 0.38, delta - height * 0.65), smoothstep(0.025, 0.23, height));
	float tip = smoothstep(0.02, 0.4, height);
	VERTEX.xz += vec2(0.012, 0.006) * tip * sin(TIME * 1.35 + dot(root.xz, vec2(0.35, 0.7)) + height * 3.0);
	tint = mix(vec3(1.04, 1.19, 0.66), vec3(1.95, 1.07, 0.45), age);
	shade = mix(0.55, 1.0, smoothstep(0.0, 0.17, height));
}

void fragment() {
	vec3 t = texture(colour_t, UV).rgb;
	vec3 c = mix(t, vec3(dot(t, vec3(0.3, 0.6, 0.1))), 0.28) * tint * shade;
	float lod = max(textureQueryLod(shape_t, UV).x, 0.0);
	ALPHA = min(texture(shape_t, UV).r * (1.0 + 0.12 * min(lod, 3.0)), 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	c = mix(c, SNOW, white * snowed * smoothstep(0.46, 0.60, textureLod(noise_t, UV * 1.7 + tint.xy, 0.0).r) * shade * 0.75);
	ALBEDO = c;
	ROUGHNESS = 0.82;
	SPECULAR = 0.18;
	BACKLIGHT = c * 0.32;
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, VIEW_MATRIX[1].xyz, 0.35));
}
