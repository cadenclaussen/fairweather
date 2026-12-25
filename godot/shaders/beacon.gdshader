shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A lamp far away across the lake: a small bright point in a soft glow. It always faces the eye.
uniform float power = 1.0;
uniform vec3 colour : source_color = vec3(1.0, 0.62, 0.28);
void vertex() {
	// drawn a little nearer than it is, and as much smaller, so that the trees beside it do not cover it
	vec3 to_eye = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	VERTEX *= 0.9;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(MODEL_MATRIX[3].xyz + to_eye * 0.1, 1.0));
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float point = smoothstep(0.26, 0.10, d);
	float glow = pow(max(0.0, 1.0 - d), 3.5);
	ALBEDO = (colour * glow * 2.2 + mix(colour, vec3(1.0), 0.5) * point * 16.0) * power;
}
