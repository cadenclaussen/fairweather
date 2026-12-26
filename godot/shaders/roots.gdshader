shader_type spatial;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
#include "white.gdshaderinc"
void fragment() {
	float grain = texture(noise_t, world.xz * 2.4 + world.y * 0.26).r;
	float moss = smoothstep(0.50, 0.76, texture(noise_t, world.xz * 0.52).r + grain * 0.15);
	vec3 bark = mix(vec3(0.042, 0.025, 0.016), vec3(0.19, 0.125, 0.078), grain);
	ALBEDO = mix(bark, vec3(0.088, 0.092, 0.033), moss * (1.0 - COLOR.g)) * COLOR.r * (0.48 + COLOR.g * 0.52);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = mix(ALBEDO, SNOW, laid(n, grain));
	ROUGHNESS = 0.95;
	SPECULAR = 0.16;
}
