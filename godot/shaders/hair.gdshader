shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Tufts of hair on flat strips. Both sides are lit as if they were the surface they grow from.
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rough = 0.6;
void fragment() {
	vec4 t = texture(strands, UV);
	ALBEDO = COLOR.rgb * t.rgb * 1.5;
	// keep thin hairs from vanishing in the smaller mip levels
	float lod = textureQueryLod(strands, UV).x;
	ALPHA = t.a * (1.0 + max(lod, 0.0) * 0.28);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(strands, 0));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	BACKLIGHT = COLOR.rgb * 0.35;
}
