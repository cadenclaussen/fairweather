shader_type spatial;
// Grey ash with a little red still under it
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = texture(noise_t, wp.xz * 1.7).r, b = texture(noise_t, wp.xz * 7.3 + 0.4).r;
	ALBEDO = mix(vec3(0.05, 0.046, 0.044), vec3(0.42, 0.40, 0.38), smoothstep(0.35, 0.65, a * 0.5 + b * 0.5));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	float glow = smoothstep(0.62, 0.74, texture(noise_t, wp.xz * 3.1 + 0.7).r * 0.6 + b * 0.4);
	EMISSION = vec3(1.0, 0.20, 0.03) * glow * (0.7 + 0.5 * sin(TIME * 1.1 + a * 20.0));
}
