shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_prepass_alpha;
// Ines's hair, brows and lashes: tufts on flat strips, as in hair.gdshader, but with soft edges, because she is seen up close.
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rough = 0.6;
uniform float shine = 0.2;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool plain = false; // one colour, for the lashes

void fragment() {
	vec4 t = texture(strands, UV);
	ALBEDO = plain ? tint.rgb : COLOR.rgb * t.rgb * 1.5;
	// keep thin hairs from vanishing in the smaller mip levels
	float lod = textureQueryLod(strands, UV).x;
	ALPHA = clamp(t.a * (1.0 + max(lod, 0.0) * 0.28), 0.0, 1.0);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = rough;
	SPECULAR = shine;
	BACKLIGHT = ALBEDO * 0.35;
}
