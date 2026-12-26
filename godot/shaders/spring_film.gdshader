shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Water that runs in a thin sheet over the stone of the terraces (scripts/spring.gd).
// UV is how far to the side and how far down it is, in metres, COLOR.r how much water there is.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
varying vec3 wn;
void vertex() { wn = NORMAL; }
void fragment() {
	float steep = smoothstep(0.10, 0.75, 1.0 - normalize(wn).y);
	float t = TIME * mix(0.35, 1.1, 0.6);
	vec2 u = vec2(UV.x, UV.y * 0.30);
	vec4 a = texture(noise_t, u * vec2(0.9, 0.55) - vec2(0.0, t * 0.16));
	vec4 b = texture(noise_t, u * vec2(2.3, 1.0) + vec2(0.37, -t * 0.33));
	vec4 c = texture(noise_t, u * vec2(5.1, 1.6) + vec2(0.71, -t * 0.60));
	float strand = a.r * 0.40 + b.r * 0.36 + c.r * 0.24;
	float much = COLOR.r * smoothstep(0.18, 0.55, COLOR.r + (strand - 0.5) * 0.9);
	much *= smoothstep(0.03, 0.25, COLOR.r);
	float white_ = smoothstep(0.46, 0.68, strand) * steep;
	vec3 side = normalize(cross(wn, vec3(0.0, 0.0, 1.0)) + 0.0001);
	vec3 n = normalize(wn - vec3(0.0, 0.0, 1.0) * (b.g * 0.010 + c.g * 0.008) - side * (b.b * 0.004 + c.b * 0.003));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(vec3(0.36, 0.47, 0.46), vec3(0.88, 0.93, 0.94), white_);
	ALPHA = much * mix(0.34, 0.85, white_);
	ROUGHNESS = mix(0.07, 0.30, white_);
	SPECULAR = 0.6;
}
