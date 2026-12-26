shader_type spatial;
render_mode cull_disabled;
// A fir's needles turned larch gold
uniform sampler2D twig_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cut = 0.3;
#include "white.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 t = texture(twig_t, UV);
	float l = dot(t.rgb, vec3(0.35, 0.5, 0.15));
	ALBEDO = clamp(vec3(0.95, 0.56, 0.12) * l * 4.2, 0.0, 0.8);
	if (white > 0.0) {
		vec3 n = normalize(cross(dFdy(wp), dFdx(wp)) + vec3(0.0, 1e-6, 0.0));
		ALBEDO = mix(ALBEDO, SNOW, white * smoothstep(0.35, 0.8, abs(n.y)) * mix(0.10, 0.75, smoothstep(0.35, 0.75, clumps(wp * 2.0))));
	}
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.5;
}
