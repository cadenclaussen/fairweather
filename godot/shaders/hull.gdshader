shader_type spatial;
render_mode cull_disabled;
// The helicopter: its own painted textures, plus fine wear, soot, a white stripe, bare torn edges and snow on top.
// UV2 holds each point's place on the undamaged helicopter (x forward, z up), so the paint follows the dents.
uniform sampler2D base_c : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D base_orm : filter_linear_mipmap_anisotropic;
uniform sampler2D base_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D worn_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float snow = 0.0;
uniform float body = 1.0;
varying vec3 o;
varying vec3 on;
varying vec3 wn;
void vertex() { o = VERTEX; on = NORMAL; wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
float tri(vec3 w, float s) { return dot(w, vec3(texture(noise_t, o.zy * s).r, texture(noise_t, o.xz * s).r, texture(noise_t, o.xy * s).r)); }
void fragment() {
	vec3 w = pow(abs(normalize(on)), vec3(4.0)); w /= w.x + w.y + w.z;
	vec2 rest = vec2(UV2.x - 0.5, 0.5 - UV2.y) * 10.0;
	vec3 c = texture(base_c, UV).rgb;
	vec3 orm = texture(base_orm, UV).rgb;
	float grime = tri(w, 0.23), fine = tri(w, 1.9), tiny = tri(w, 7.0);
	vec3 worn = texture(worn_c, o.zy * 0.8).rgb * w.x + texture(worn_c, o.xz * 0.8).rgb * w.y + texture(worn_c, o.xy * 0.8).rgb * w.z;
	float paint = smoothstep(0.12, 0.3, c.r - c.b);
	float stripe = (step(abs(rest.y - 1.12), 0.075) + step(abs(rest.y - 0.99), 0.018)) * body * paint;
	c = mix(c, vec3(0.62, 0.61, 0.57) * (0.8 + 0.4 * fine), clamp(stripe, 0.0, 1.0) * smoothstep(0.30, 0.36, fine * 0.6 + tiny * 0.4));
	// chips and long scratches down to the metal
	float torn = (smoothstep(0.42, 0.05, abs(rest.x + 3.05) + (fine - 0.5) * 0.5) + smoothstep(2.75, 3.35, rest.x + (fine - 0.5) * 0.8) * 0.6) * body;
	float scr = smoothstep(0.66, 0.72, texture(noise_t, vec2(o.x * 0.35 + o.y * 0.3, o.y * 5.0 - o.x * 1.1)).r) * smoothstep(0.45, 0.6, grime);
	float bare = clamp(smoothstep(0.635, 0.675, fine * 0.5 + tiny * 0.25 + grime * 0.25 + torn * 0.22) + scr * 0.45, 0.0, 1.0) * mix(0.35, 1.0, body);
	vec3 metal = mix(vec3(0.40, 0.40, 0.39), worn * vec3(0.7, 0.62, 0.55), smoothstep(0.5, 0.75, grime) * 0.6) * (0.6 + 0.7 * tiny);
	c = mix(c, metal, bare);
	// dirt low down and in the folds, soot behind the exhaust
	float dirt = clamp(smoothstep(1.25, 0.45, rest.y + (grime - 0.5) * 0.9) * 0.6 + (0.55 - grime) * 0.7, 0.0, 0.75) * body;
	c = mix(c, c * vec3(0.34, 0.28, 0.21), dirt);
	float soot = smoothstep(-1.2, -2.4, rest.x + (fine - 0.5) * 0.6) * smoothstep(1.55, 1.95, rest.y + (grime - 0.5) * 0.7) * body;
	c = mix(c, vec3(0.018), soot * 0.8);
	float rough = mix(clamp(orm.g + (fine - 0.5) * 0.25 + dirt * 0.4, 0.2, 1.0), 0.55, bare);
	float met = mix(orm.b * 0.7, 0.35, bare) * (1.0 - soot) * (1.0 - dirt * 0.6);
	if (!FRONT_FACING) { c = vec3(0.10, 0.10, 0.075) * (0.5 + fine); rough = 0.7; met = 0.4; }
	float frost = smoothstep(0.35, 0.95, normalize(wn).y + (tiny - 0.5) * 0.8) * step(0.01, body) * 0.28;
	c = mix(c, vec3(0.62, 0.68, 0.74), frost * (FRONT_FACING ? 1.0 : 0.0));
	float cap = smoothstep(0.46, 0.60, normalize(wn).y * (FRONT_FACING ? 1.0 : -1.0) + (fine - 0.5) * 0.30 + (grime - 0.5) * 0.45) * snow;
	NORMAL_MAP = mix(texture(base_n, UV).rgb, vec3(0.5, 0.5, 1.0), cap);
	ALBEDO = mix(c, max(texture(snow_c, o.xz * 0.6).rgb, vec3(0.62, 0.66, 0.72)), cap);
	ROUGHNESS = mix(rough, 0.75, cap);
	METALLIC = met * (1.0 - cap);
	AO = mix(orm.r, 1.0, cap);
	AO_LIGHT_AFFECT = 0.3;
}
