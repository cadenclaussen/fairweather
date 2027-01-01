shader_type spatial;
// A page of Ines's pad (scripts/pad.gd): the writing on one side and bare paper on the other, with holes for the wire, and torn where it is torn.
render_mode cull_disabled;
uniform sampler2D page_t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec4 c = texture(page_t, UV);
	vec3 behind = mix(vec3(0.70, 0.68, 0.62), c.rgb, 0.16); // the ink shows through a little
	ALBEDO = (FRONT_FACING ? c.rgb : behind) * 0.80;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.10);
}
