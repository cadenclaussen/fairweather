shader_type spatial;
// White birch bark: thin dark lines around the trunk, and rough dark bark near the ground. UV is metres around and up.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
#include "white.gdshaderinc"
void fragment() {
	float a = texture(noise_t, UV * vec2(0.55, 5.0)).r;
	float b = texture(noise_t, UV * vec2(0.9, 0.35) + 0.4).r;
	float d = texture(noise_t, UV * vec2(3.0, 1.2)).r;
	float line = smoothstep(0.60, 0.70, a + (b - 0.5) * 0.35);
	float scar = smoothstep(0.66, 0.72, b * 0.75 + d * 0.25);
	float foot = smoothstep(1.3, 0.0, UV.y + (d - 0.5) * 1.6);
	vec3 pale = mix(vec3(0.62, 0.58, 0.52), vec3(0.80, 0.77, 0.71), d);
	vec3 c = mix(pale, vec3(0.10, 0.085, 0.07), clamp(max(line * 0.8, scar) + foot, 0.0, 0.94));
	ALBEDO = mix(c, vec3(0.12, 0.08, 0.055), COLOR.r);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = mix(ALBEDO, SNOW, laid(n, d)); // along the tops of the branches
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
}
