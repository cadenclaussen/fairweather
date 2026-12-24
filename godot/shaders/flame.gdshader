shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float seed = 0.0;
uniform float power = 1.7;
void vertex() {
	// turns with the camera around the upright axis only
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 d = CAMERA_POSITION_WORLD - c; d.y = 0.0; d = normalize(d);
	vec3 r = vec3(d.z, 0.0, -d.x);
	float s = length(MODEL_MATRIX[0].xyz), h = length(MODEL_MATRIX[1].xyz);
	vec3 w = c + r * VERTEX.x * s + vec3(0.0, VERTEX.y * h, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float y = 1.0 - UV.y, x = UV.x * 2.0 - 1.0, t = TIME;
	float a = texture(noise_t, vec2(UV.x * 0.32 + seed, y * 0.30 - t * 0.55 + seed)).r;
	float b = texture(noise_t, vec2(UV.x * 0.85 - seed, y * 0.55 - t * 1.05)).r;
	x += (a - 0.5) * 1.3 * y;
	float body = 1.0 - abs(x) / mix(0.62, 0.10, pow(y, 0.8));
	float f = body * 1.1 - y * 0.75 + (a - 0.5) * 1.1 + (b - 0.5) * 0.9 * (0.3 + y);
	f = smoothstep(0.0, 0.75, f) * smoothstep(0.0, 0.07, y) * smoothstep(1.0, 0.7, y);
	vec3 c = mix(vec3(1.0, 0.13, 0.01), vec3(1.0, 0.52, 0.13), smoothstep(0.1, 0.6, f));
	c = mix(c, vec3(1.0, 0.86, 0.55), smoothstep(0.6, 1.0, f));
	ALBEDO = c * f * power;
}
