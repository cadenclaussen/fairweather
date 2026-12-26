shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
// The steam of the hot spring: smoke.gdshader, but it fades out where it meets the water, the ground and the rocks.
uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform float amount = 1.0;
uniform float water_y = 0.0; // where the water stands
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
varying float up;
uniform float clear_of_eyes = 0.0; // metres: nearer than this it fades away
const vec2 GRID = vec2(8.0);
varying flat vec2 cell;
varying flat vec2 cell2;
varying flat float part;

void vertex() {
	mat4 to_eye = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float spin = INSTANCE_CUSTOM.x;
	to_eye = to_eye * mat4(vec4(cos(spin), sin(spin), 0.0, 0.0), vec4(-sin(spin), cos(spin), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	to_eye = to_eye * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * to_eye;
	up = (to_eye * vec4(VERTEX, 1.0)).y;
	float n = INSTANCE_CUSTOM.y * 40.0 + INSTANCE_CUSTOM.z * 60.0;
	part = fract(n);
	n = floor(n);
	cell = vec2(mod(n, 8.0), mod(floor(n / 8.0), 8.0));
	cell2 = vec2(mod(n + 1.0, 8.0), mod(floor((n + 1.0) / 8.0), 8.0));
}

void fragment() {
	vec4 a = mix(texture(sheet, (cell + UV) / GRID), texture(sheet, (cell2 + UV) / GRID), part);
	ALBEDO = COLOR.rgb * mix(0.7, 1.15, a.r);
	ALPHA = clamp(a.a * COLOR.a * amount, 0.0, 1.0);
	if (clear_of_eyes > 0.0) ALPHA *= smoothstep(clear_of_eyes * 0.5, clear_of_eyes * 1.6, -VERTEX.z);
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(deep, SCREEN_UV).r, 1.0);
	ALPHA *= smoothstep(-0.05, 0.75, up - water_y) * smoothstep(0.0, 0.7, -q.z / q.w + VERTEX.z);
	ROUGHNESS = 1.0;
}

void light() {
	// right above the flames the light is far stronger than smoke this thin can show
	vec3 l = LIGHT_COLOR * ATTENUATION * 0.48;
	DIFFUSE_LIGHT += l / (1.0 + max(l.r, max(l.g, l.b)) * 2.6);
}
