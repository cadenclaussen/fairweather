shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Autumn leaves on flat cards. Light shines through them, and they stir in the wind.
uniform sampler2D leaf_t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.05;
#include "white.gdshaderinc"
varying vec3 wp;
varying float tint;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = fract(sin(dot(floor(MODEL_MATRIX[3].xz * 3.0), vec2(12.99, 78.23))) * 437.58);
	wp = w;
	float t = TIME * 1.3 + w.x * 0.35 + w.z * 0.27;
	VERTEX += vec3(sin(t), sin(t * 2.7 + w.y * 2.0) * 0.5, cos(t * 0.8)) * sway * (0.4 + UV.y * -0.4 + 0.4);
}
void fragment() {
	vec4 t = texture(leaf_t, UV);
	// from pale gold to deep amber, tree by tree; never red
	vec3 c = mix(t.rgb, vec3(dot(t.rgb, vec3(0.33))), 0.18) * mix(vec3(0.92, 0.80, 0.55), vec3(0.88, 0.60, 0.42), tint) * COLOR.rgb;
	if (white > 0.0) { // the gold shows through: only the leaves that lie flat hold any snow
		vec3 n = normalize(cross(dFdy(wp), dFdx(wp)) + vec3(0.0, 1e-6, 0.0));
		c = mix(c, SNOW * (0.70 + t.g * 0.45), white * smoothstep(0.35, 0.8, abs(n.y)) * smoothstep(0.52, 0.80, clumps(wp * 2.2) + (t.g - 0.45) * 0.9) * 0.55);
	}
	// The imported mip chain preserves leaf coverage at this cutoff.
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = c;
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
	BACKLIGHT = c * vec3(0.50, 0.42, 0.22);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
