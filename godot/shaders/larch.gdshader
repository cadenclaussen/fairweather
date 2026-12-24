shader_type spatial;
render_mode cull_disabled;
// A fir's needles turned larch gold
uniform sampler2D twig_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cut = 0.3;
void fragment() {
	vec4 t = texture(twig_t, UV);
	float l = dot(t.rgb, vec3(0.35, 0.5, 0.15));
	ALBEDO = clamp(vec3(0.95, 0.56, 0.12) * l * 4.2, 0.0, 0.8);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.5;
}
