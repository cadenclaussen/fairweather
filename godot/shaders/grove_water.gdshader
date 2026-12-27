shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// The poisoned water of the dead grove (scripts/grove.gd): brilliant blue and quite still, so that the dead trees stand in it upside down.
// COLOR.r is 1 where it runs, UV the way it runs, COLOR.b how far out it is.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror_t : filter_linear_mipmap, repeat_disable;
uniform vec4 rings[8]; // something touched it: x, z, how long ago, how hard
uniform bool stirred = false;
uniform float waves = 0.004;
uniform float blur = 0.011;
uniform float mirrored = 0.0; // 0 while he is too far off for the reflection to be drawn
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 wp;
varying vec2 flow;
varying vec3 up_n;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; flow = UV; up_n = NORMAL; }
float far_at(vec2 uv, mat4 back) {
	vec4 q = back * vec4(uv * 2.0 - 1.0, texture(deep, uv).r, 1.0);
	return -q.z / q.w;
}
void fragment() {
	vec2 p = wp.xz;
	float runs = COLOR.r;
	// hardly a breath of wind reaches it
	float breath = smoothstep(0.35, 0.75, texture(noise_t, p * 0.021 + vec2(0.006, 0.004) * TIME).r);
	vec2 s = (texture(noise_t, p * 0.10 + vec2(0.008, 0.005) * TIME).gb * 0.0011 + texture(noise_t, p.yx * 0.31 - vec2(0.010, -0.012) * TIME).bg * 0.0007) * mix(0.35, 1.3, breath);
	if (runs > 0.01) {
		for (int i = 0; i < 2; i++) {
			float f = fract(TIME * 0.8 + float(i) * 0.5);
			vec2 q = p - flow * (f - 0.5) * 0.6 + float(i) * 3.7;
			s += (texture(noise_t, q * 1.1).gb * 0.0050 + texture(noise_t, q * 2.9).gb * 0.0030) * (1.0 - abs(f * 2.0 - 1.0)) * runs;
		}
	}
	vec2 stir = vec2(0.0);
	if (stirred) {
		for (int i = 0; i < 8; i++) {
			if (rings[i].w <= 0.0) continue;
			vec2 o = p - rings[i].xy;
			float r = length(o) + 0.0001, front = rings[i].z * 0.42;
			stir += o / r * sin((r - front) * 62.0) * exp(-pow((r - front * 0.75) / (0.03 + front * 0.30), 2.0)) * exp(-rings[i].z * 1.1) * rings[i].w * 0.30;
		}
	}
	s += stir;
	vec3 n = normalize(up_n + vec3(-s.x, 0.0, -s.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float here = -VERTEX.z;
	vec2 bend = (VIEW_MATRIX * vec4(-s.x, 0.0, -s.y, 0.0)).xy * 0.12 / max(here, 0.6);
	vec2 uv = SCREEN_UV + bend;
	float under = far_at(uv, INV_PROJECTION_MATRIX);
	if (under < here) { uv = SCREEN_UV; under = far_at(uv, INV_PROJECTION_MATRIX); }
	float way = max(under - here, 0.0) / max(here, 0.001) * length(VERTEX);
	// red goes first, then green: pale turquoise over the shelf, and a blue that seems lit from within where it is deep
	vec3 left = exp(-way * vec3(4.2, 0.80, 0.40));
	float milk = 1.0 - exp(-way * 1.1);
	vec3 blue = mix(vec3(0.012, 0.33, 0.42), vec3(0.002, 0.120, 0.335), smoothstep(0.2, 3.6, way));
	float edge = smoothstep(0.0, 0.03, way);
	// as on real water: straight down hardly anything is mirrored, far out nearly everything, and what is mirrored takes its share from below
	float skin = (0.02 + 0.98 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0)) * edge;
	vec3 bottom = textureLod(screen, uv, clamp(way * 1.2, 0.0, 2.5)).rgb * left;
	ALBEDO = blue * milk * 1.15 * (1.0 - skin);
	EMISSION = bottom * (1.0 - milk * 0.65) * (1.0 - skin);
	float glass = mirrored * (1.0 - runs);
	if (glass > 0.0) {
		// small waves tip the mirror: they pull the picture up and down much more than sideways, and more the flatter he looks over them
		vec3 gaze = normalize(wp - CAMERA_POSITION_WORLD);
		vec2 ahead = normalize(gaze.xz + vec2(0.0001, 0.0));
		vec2 w = (texture(noise_t, p * vec2(0.55, 0.42) + vec2(0.030, 0.021) * TIME).gb + texture(noise_t, p.yx * 1.25 - vec2(0.041, 0.030) * TIME).bg * 0.55) * mix(0.25, 1.0, breath) * waves + stir * 0.35;
		vec2 tip = vec2(dot(w, vec2(-ahead.y, ahead.x)) * (0.25 + abs(gaze.y)), dot(w, ahead));
		vec2 m = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + tip;
		// and those too small to see blur it, most of all up and down
		float soft = blur * mix(0.6, 1.4, breath);
		vec3 seen = vec3(0.0);
		float all = 0.0;
		for (int i = -4; i <= 4; i++) {
			float k = float(i) / 4.0, much = 1.0 - k * k * 0.8;
			for (int j = -1; j <= 1; j += 2) {
				seen += min(textureLod(mirror_t, m + vec2(float(j) * soft * 0.10 * (1.0 - abs(k) * 0.4), k * soft), 0.0).rgb, vec3(2.5)) * much;
				all += much;
			}
		}
		EMISSION += seen / all * skin * glass;
	}
	float crest = clamp(1.0 + dot(stir, vec2(-1.0, -0.6)) * 2.6, 0.55, 1.9);
	ALBEDO *= crest;
	EMISSION *= crest;
	ROUGHNESS = 0.05;
	SPECULAR = 0.5 * edge * (1.0 - glass);
}
