shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// The water of the hot spring (scripts/spring.gd): clear, so that the bottom shows, and blue-green where it is deep.
// UV is which way it flows and how fast, COLOR.r how lively it is.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform float calm = 1.0;
uniform vec4 stir[10]; // where he wades (scripts/wade.gd): x, z, how long ago in seconds, how strong
uniform float stir_y[10]; // and in which pool: how high its water stands
varying vec3 wp;
varying vec2 flow;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; flow = UV; }

// How the skin of the water leans. noise_t (assets/made/ice_noise.bin) holds its own slope in g and b.
vec2 ripples(vec2 p, float t) {
	return texture(noise_t, p * 0.09 + vec2(0.010, 0.006) * t).gb * 0.0022 + texture(noise_t, p.yx * 0.23 - vec2(0.012, -0.015) * t).bg * 0.0015 + texture(noise_t, p * 0.61 + vec2(-0.02, 0.031) * t).gb * 0.0008;
}
// Flowing water: two copies that slide along and are begun again in turn, so that it never smears
vec2 running(vec2 p, vec2 way, float t) {
	vec2 s = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		float f = fract(t * 0.9 + float(i) * 0.5);
		vec2 q = p - way * (f - 0.5) * 0.7 + float(i) * 3.7;
		s += (texture(noise_t, q * 0.8).gb * 0.0052 + texture(noise_t, q * 2.3).gb * 0.0030) * (1.0 - abs(f * 2.0 - 1.0));
	}
	return s;
}
float far_at(vec2 uv, mat4 back) {
	vec4 q = back * vec4(uv * 2.0 - 1.0, texture(deep, uv).r, 1.0);
	return -q.z / q.w;
}
void fragment() {
	vec2 p = wp.xz;
	float live = COLOR.r;
	vec2 s = ripples(p, TIME) * calm;
	float focus = 0.0; // where the rings gather the light on the bottom, and where they spread it
	if (live > 0.01) s += running(p, flow, TIME) * live * calm;
	// rings that spread from where he steps
	for (int i = 0; i < 10; i++) {
		vec2 d = p - stir[i].xy;
		float r = length(d), age = stir[i].z;
		if (stir[i].w <= 0.0 || r < 0.001 || abs(wp.y - stir_y[i]) > 0.08) continue;
		float ring = r - age * 0.85;
		float much = exp(-ring * ring * 9.0) * stir[i].w * exp(-age * 0.8) * smoothstep(0.0, 0.25, age) / (1.0 + r * 0.6);
		s += d / r * cos(ring * 24.0) * much * 0.42;
		focus += sin(ring * 24.0) * much;
	}
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float here = -VERTEX.z;
	vec2 bend = (VIEW_MATRIX * vec4(n.x, 0.0, n.z, 0.0)).xy * 0.09 / max(here, 0.6);
	float under = far_at(SCREEN_UV + bend, INV_PROJECTION_MATRIX);
	vec2 uv = SCREEN_UV + bend * smoothstep(0.0, 0.25, under - here);
	under = far_at(uv, INV_PROJECTION_MATRIX);
	// what stands out of the water is not seen in it, nor its edge
	vec2 px = 2.5 / VIEWPORT_SIZE;
	float least = min(min(far_at(uv + px, INV_PROJECTION_MATRIX), far_at(uv - px, INV_PROJECTION_MATRIX)), min(far_at(uv + vec2(px.x, -px.y), INV_PROJECTION_MATRIX), far_at(uv + vec2(-px.x, px.y), INV_PROJECTION_MATRIX)));
	bool above = min(under, least) < here;
	if (above) { uv = SCREEN_UV; under = far_at(uv, INV_PROJECTION_MATRIX); }
	float way = max(under - here, 0.0) / max(here, 0.001) * length(VERTEX); // how much water the light came through
	vec3 left = exp(-way * vec3(1.15, 0.24, 0.30));
	float skin = 0.02 + 0.98 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	left = mix(left, exp(-way * vec3(1.35, 0.33, 0.20)), COLOR.b); // no two pools have quite the same blue
	float edge = smoothstep(0.0, 0.05, way);
	EMISSION = textureLod(screen, uv, above ? 0.0 : clamp(way * 0.7, 0.0, 1.6)).rgb * (1.0 + clamp(focus * 1.5, -0.45, 1.1) * smoothstep(0.02, 0.3, way)) * left * mix(1.0, 1.0 - skin, edge);
	ALBEDO = mix(vec3(0.028, 0.185, 0.180), vec3(0.035, 0.165, 0.225), COLOR.b) * (1.0 - left.g) * 1.3;
	// where water comes down into it there are bubbles
	float froth = COLOR.g * smoothstep(0.42, 0.66, texture(noise_t, p * 1.9 + vec2(0.05, 0.03) * TIME).r * 0.5 + texture(noise_t, p * 5.3 - vec2(0.09, 0.06) * TIME).r * 0.5 + COLOR.g * 0.12);
	ALBEDO = mix(ALBEDO, vec3(0.80, 0.86, 0.86), froth * 0.7);
	EMISSION *= 1.0 - froth * 0.7;
	ROUGHNESS = mix(0.06, 0.5, froth);
	SPECULAR = 0.5 * edge;
	METALLIC = 0.0;
}
