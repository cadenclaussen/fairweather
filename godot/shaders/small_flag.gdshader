shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// A lookouts' flag (scripts/flags.gd): thin yellow cloth, tied to its pole along u = 0, stiff with frost and hardly moving in the fog.
uniform vec3 cloth : source_color = vec3(0.90, 0.80, 0.03);
uniform sampler2D weave : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float when = 0.0;
instance uniform float hangs = 0.5;

vec3 place(vec2 q) {
	float far = q.x;
	float t = TIME * 1.3 + when;
	// it droops from the top corner, in folds that wander outwards
	float wave = sin(far * 7.0 - t * 1.7) * 0.5 + sin(far * 12.0 - t * 2.3 + q.y * 2.0 + when) * 0.25;
	return vec3(q.x * 0.46 * (1.0 - 0.22 * hangs), -q.y * 0.31 - far * far * 0.18 * hangs, wave * 0.045 * far * (1.3 - 0.4 * hangs));
}
void vertex() {
	vec2 q = UV;
	vec3 p = place(q);
	vec3 a = place(q + vec2(0.02, 0.0)) - p;
	vec3 b = place(q + vec2(0.0, 0.02)) - p;
	VERTEX = p;
	NORMAL = normalize(cross(b, a));
	TANGENT = normalize(a);
	BINORMAL = normalize(b);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float hem = smoothstep(0.03, 0.0, min(min(UV.y, 1.0 - UV.y), 1.0 - UV.x));
	float frost = smoothstep(0.75, 1.0, UV.y) * 0.25 + hem * 0.10;
	ALBEDO = mix(cloth * (1.0 - 0.18 * hem), vec3(0.86, 0.88, 0.90), frost);
	NORMAL_MAP = texture(weave, UV * vec2(3.0, 2.0)).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = 0.9;
	BACKLIGHT = cloth * 0.16;
}
