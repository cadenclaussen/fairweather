shader_type spatial;
render_mode cull_disabled;
// A folded page (scripts/note.gd, where place() is the same). VERTEX is on the flat page: x across, y up from the fold.
uniform sampler2D front_t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D back_t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float fold = 0.0; // how far the lower part is folded over the front, to PI
uniform float curl = 0.0; // how the page bends about its height
uniform float sag = 0.0; // how the lower part bends when it is moved
uniform float over = 0.0; // how it bends the other way, round the leg it lies on
uniform float lift = 0.0; // how much less it does that on the side of the fold
const float RIDGE = 0.065;
vec3 place(vec2 p) {
	vec3 o = vec3(p.x, p.y, 0.0);
	if (p.y < 0.0) {
		float d = -p.y, a = fold + sag * d;
		o.y = -d * cos(a);
		o.z = d * sin(a) + 0.0005 * (1.0 - cos(fold)) * smoothstep(0.0, 0.004, d);
	}
	o.z -= curl * p.x * p.x;
	float b = o.y - RIDGE;
	o.z -= (over - (b < 0.0 ? lift : 0.0)) * b * b;
	return o;
}
void vertex() {
	vec2 p = VERTEX.xy;
	vec3 at = place(p);
	float s = p.y < 0.0 ? -0.001 : 0.001;
	NORMAL = normalize(cross(place(p + vec2(0.001, 0.0)) - at, (place(p + vec2(0.0, s)) - at) * sign(s)));
	VERTEX = at;
}
void fragment() {
	// the light comes through a little
	ALBEDO = FRONT_FACING ? texture(front_t, UV).rgb : texture(back_t, vec2(1.0 - UV.x, UV.y)).rgb;
	ALBEDO *= ALBEDO * 0.72; // full daylight on snow would burn it out
	BACKLIGHT = vec3(0.08, 0.07, 0.05);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
