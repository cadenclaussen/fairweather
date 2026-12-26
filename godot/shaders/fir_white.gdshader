shader_type spatial;
render_mode cull_disabled;
// Fir needles after the storm: snow lies along the top of every branch, thickest in its middle, and the green hangs out below
#include "white.gdshaderinc"
uniform sampler2D twig_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float cut = 0.38;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec4 t = texture(twig_t, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	vec3 flat_n = normalize(cross(dFdy(wp), dFdx(wp)) + vec3(0.0, 1e-6, 0.0));
	float lumps = texture(noise_t, wp.xz * 0.62 + wp.y * 0.21).r, fine = textureLod(noise_t, wp.xz * 1.9 + wp.y * 0.7, 1.0).r;
	float close = 1.0 - smoothstep(2.0, 9.0, distance(CAMERA_POSITION_WORLD, wp)); // near by it lies in separate lumps
	float on_top = smoothstep(0.18, 0.60, abs(flat_n.y) + (fine - 0.5) * 0.5) * smoothstep(mix(0.36, 0.50, close), mix(0.60, 0.66, close), lumps * 0.65 + fine * 0.35);
	// seen from below the needles stay dark, with only the edge of the snow over them
	float under = smoothstep(-0.10, 0.25, dot(normalize(CAMERA_POSITION_WORLD - wp), vec3(0.0, 1.0, 0.0)) + 0.12);
	float snow = white * on_top * mix(0.30, 0.92, under);
	ALBEDO = mix(t.rgb * 0.86, SNOW, snow);
	ROUGHNESS = mix(0.86, 0.6, snow);
	SPECULAR = 0.25;
	BACKLIGHT = mix(t.rgb * 0.3, SNOW * 0.25, snow);
}
