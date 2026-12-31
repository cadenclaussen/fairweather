shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// flame.gdshader for a big fire in daylight: it also hides a little of what is behind it, or it would vanish against snow and sky
uniform sampler2D sheet : source_color, filter_linear_mipmap;
const vec2 GRID = vec2(15.0, 4.0);
const float FRAMES = 60.0;
uniform float start = 0.0;
uniform float speed = 26.0;
uniform float flip = 1.0;
uniform float heat : hint_range(0.0, 1.0) = 1.0;
uniform float power = 1.0;
uniform float body = 0.75; // how much it hides
uniform float clock = 0.0;
uniform vec2 wind = vec2(0.0); // its top leans this many metres for each metre of height
varying flat float frame;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 d = CAMERA_POSITION_WORLD - c;
	vec3 r = normalize(vec3(d.z, 0.0, -d.x));
	float above = clamp(d.y / max(length(d), 0.01), -1.0, 1.0);
	vec3 u = normalize(vec3(0.0, 1.0, 0.0) - normalize(vec3(d.x, 0.0, d.z)) * max(above, 0.0) * 0.55);
	float s = length(MODEL_MATRIX[0].xyz), h = length(MODEL_MATRIX[1].xyz);
	vec3 at = c + r * VERTEX.x * s + u * VERTEX.y * h;
	at.xz += wind * VERTEX.y * h * (0.5 + 0.5 * VERTEX.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	frame = mod(start + clock * speed, FRAMES);
}

vec3 look(vec2 uv, float n) {
	n = mod(n, FRAMES);
	vec2 cell = vec2(mod(n, GRID.x), floor(n / GRID.x));
	return textureLod(sheet, (cell + uv) / GRID, 0.0).rgb;
}

void fragment() {
	vec2 uv = clamp(vec2(flip > 0.0 ? UV.x : 1.0 - UV.x, UV.y), 0.01, 0.99);
	float n = floor(frame);
	vec3 c = mix(look(uv, n), look(uv, n + 1.0), frame - n);
	float y = 1.0 - UV.y;
	c *= mix(1.0, 0.72, smoothstep(0.35, 0.95, y));
	c = pow(c, vec3(1.15, 1.45, 1.7)) * smoothstep(0.02, 0.16, y);
	vec2 edge = smoothstep(vec2(0.0), vec2(0.05), UV) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - UV);
	float k = heat * edge.x * edge.y;
	ALBEDO = c * power * k;
	ALPHA = clamp(max(c.r, c.g) * 1.3, 0.0, 1.0) * body * k;
}
