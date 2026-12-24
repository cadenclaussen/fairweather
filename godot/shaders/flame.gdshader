shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Plays a simulated flame (assets/effects/flame.webp) on a quad that turns to the camera. Neighbouring frames are blended.
uniform sampler2D sheet : source_color, filter_linear_mipmap;
const vec2 GRID = vec2(15.0, 4.0);
const float FRAMES = 60.0;
uniform float start = 0.0; // which frame it begins at, so that no two flames move alike
uniform float speed = 26.0;
uniform float flip = 1.0;
uniform float heat : hint_range(0.0, 1.0) = 1.0;
uniform float power = 1.0;
uniform float clock = 0.0;
varying flat float frame;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 d = CAMERA_POSITION_WORLD - c;
	vec3 r = normalize(vec3(d.z, 0.0, -d.x));
	// leans back a little when seen from above, or it would look flat
	float above = clamp(d.y / max(length(d), 0.01), -1.0, 1.0);
	vec3 u = normalize(vec3(0.0, 1.0, 0.0) - normalize(vec3(d.x, 0.0, d.z)) * max(above, 0.0) * 0.55);
	float s = length(MODEL_MATRIX[0].xyz), h = length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(c + r * VERTEX.x * s + u * VERTEX.y * h, 1.0);
	frame = mod(start + clock * speed, FRAMES);
}

vec3 look(vec2 uv, float n) {
	n = mod(n, FRAMES);
	vec2 cell = vec2(mod(n, GRID.x), floor(n / GRID.x));
	return textureLod(sheet, (cell + uv) / GRID, 0.0).rgb;
}

void fragment() {
	vec2 uv = vec2(flip > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
	uv = clamp(uv, 0.01, 0.99);
	float n = floor(frame);
	vec3 c = mix(look(uv, n), look(uv, n + 1.0), frame - n);
	// a real flame is clearest just above the wood and thins out to orange wisps
	float y = 1.0 - UV.y;
	c *= mix(1.0, 0.72, smoothstep(0.35, 0.95, y));
	c = pow(c, vec3(1.15, 1.45, 1.7)) * smoothstep(0.02, 0.16, y);
	vec2 edge = smoothstep(vec2(0.0), vec2(0.05), UV) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - UV);
	ALBEDO = c * power * heat * edge.x * edge.y;
}
