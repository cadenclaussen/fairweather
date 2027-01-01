shader_type spatial;
// The painted case of the hand radio (field_radio.gd): the paint has gone from its edges, and there is dirt in it.
uniform sampler2D noise_t : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 paint : source_color = vec3(0.235, 0.245, 0.165);
uniform vec3 half_ = vec3(0.031, 0.075, 0.018);
varying vec3 q;
varying vec3 nq;
void vertex() { q = VERTEX; nq = NORMAL; }
void fragment() {
	vec3 a = abs(nq);
	vec2 uv = a.z > a.x && a.z > a.y ? q.xy : (a.x > a.y ? q.zy : q.xz);
	float big = texture(noise_t, uv * 7.0).r;
	float fine = texture(noise_t, uv * 41.0 + 0.3).r;
	vec3 r = half_ - abs(q - vec3(0.0, half_.y, 0.0)); // how far from each face: on an edge two of them are small
	float edge = min(max(r.x, r.z), min(max(r.x, r.y), max(r.y, r.z)));
	float worn = smoothstep(0.0030, 0.0008, edge + (big - 0.42) * 0.0120 + (fine - 0.5) * 0.0020);
	float dent = smoothstep(0.80, 0.86, fine) * smoothstep(0.52, 0.66, big);
	worn = max(worn, dent * 0.8);
	vec3 c = paint * (0.80 + 0.42 * big);
	c = mix(c, vec3(0.105, 0.085, 0.060), smoothstep(0.55, 0.85, 1.0 - big) * 0.45);
	ALBEDO = mix(c, vec3(0.42, 0.42, 0.40), worn * 0.85);
	METALLIC = worn * 0.75;
	ROUGHNESS = mix(0.58 + 0.2 * fine, 0.42, worn);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(grain_n, uv * 16.0).rgb, 0.28);
	SPECULAR = 0.4;
}
