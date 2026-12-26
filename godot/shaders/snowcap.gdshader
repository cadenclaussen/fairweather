shader_type spatial;
// Any scanned thing out in the open, with its own pictures, and snow on whatever looks up (`whiten()` in wreck_night.gd)
#include "white.gdshaderinc"
uniform sampler2D colour_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_t : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_t : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 colour : source_color = vec4(1.0);
uniform float amount = 1.0;
uniform float masked = 0.0; // 1: the red of COLOR says where snow may lie (scripts/timber.gd)
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(colour_t, UV).rgb * colour.rgb;
	vec3 orm = texture(orm_t, UV).rgb;
	vec3 map = texture(normal_t, UV).rgb;
	vec3 bent = vec3(map.xy * 2.0 - 1.0, 0.0);
	bent.z = sqrt(max(0.0, 1.0 - dot(bent.xy, bent.xy)));
	vec3 n = normalize(TANGENT * bent.x + BINORMAL * bent.y + NORMAL * bent.z);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(mix(NORMAL, n, 0.22), 0.0)).xyz);
	float lumps = texture(noise_t, wp.xz * 0.9 + wp.y * 0.4).r, fine = texture(noise_t, wp.xz * 6.0 + wp.y * 2.0).r;
	// a thick cap with a clear edge, ragged only along it
	float snow = white * amount * mix(1.0, COLOR.r, masked) * smoothstep(0.40, 0.52, world_n.y + (lumps - 0.5) * 0.42 + (fine - 0.5) * 0.14);
	vec2 b = texture(snow_n, wp.xz * 0.7).xy * 2.0 - 1.0;
	vec3 snow_nw = normalize(mix((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, vec3(0.0, 1.0, 0.0), 0.35) + vec3(b.x, 0.0, -b.y) * 0.45);
	ALBEDO = mix(c, SNOW * mix(0.92, 1.03, fine), snow);
	AO = mix(orm.r, 1.0, snow);
	ROUGHNESS = mix(orm.g, 0.6, snow);
	METALLIC = orm.b * (1.0 - snow);
	SPECULAR = 0.35;
	NORMAL = normalize(mix(n, (VIEW_MATRIX * vec4(snow_nw, 0.0)).xyz, snow));
}
