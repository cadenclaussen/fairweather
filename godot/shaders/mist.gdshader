shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// The morning fog of Day 3 (scripts/mist.gd): a layer over the lake that rolls in over the meadow. It is worked out along each
// line of sight, so it is the same fog from the slope above and from inside. mist.gd knows the same top, without the noise.
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float front = -330.0; // how far south it has come
uniform float thick = 0.072; // how much of the view one metre takes
uniform float clears = 0.0; // 1 when the sun has burned it away
uniform vec3 sun_dir = vec3(0.6, 0.16, -0.77);
uniform vec3 gold = vec3(1.0, 0.50, 0.115); // the sun in it
uniform vec3 shade = vec3(0.80, 0.46, 0.165); // and the sky
uniform float bright = 1.0;
const int STEPS = 44;
const float CEILING = 58.0;

float cloud(vec3 p, float far) { // three sizes of drifting billows
	float t = TIME;
	float soft = log2(max(far / 60.0, 1.0)); // further off only the big ones, or it would shimmer
	vec2 q = p.xz + vec2(p.y * 0.55, -p.y * 0.40);
	float a = textureLod(noise_t, q * 0.0042 + vec2(0.0016, 0.0034) * t, 0.0).r;
	float b = textureLod(noise_t, q * 0.0125 + vec2(0.0060, 0.0042) * t + 0.37, soft + 0.5).r;
	float c = textureLod(noise_t, (p.xz + vec2(-p.y, p.y) * 0.8) * 0.041 + vec2(0.0090, 0.0170) * t + 0.71, soft * 1.6 + 1.0).r;
	return a * 0.48 + b * 0.34 + c * 0.18;
}
float top_at(vec2 p, float n) {
	float full = mix(46.0, 31.0, smoothstep(-175.0, -70.0, p.y)) - 20.0 * clears;
	float here = smoothstep(front + 55.0, front - 55.0, p.y + (n - 0.5) * 110.0);
	return mix(-9.0, full, here) + (n - 0.5) * 44.0 * mix(0.35, 1.0, here);
}
float ring(float c, float g) { return (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * c, 1.5) * 0.25; }

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}
void fragment() {
	float d = texture(deep, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(d, 0.0000001), 1.0);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 to = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz - eye;
	float far = d <= 0.0 ? 5000.0 : length(to);
	vec3 way = normalize(to);
	// only the part of the line that is under the ceiling
	float a = 0.0, b = far;
	if (eye.y > CEILING) { a = way.y < -0.0001 ? (CEILING - eye.y) / way.y : 1e6; }
	else if (way.y > 0.0001) { b = min(b, (CEILING - eye.y) / way.y); }
	if (b <= a) discard;
	b = min(b, a + 900.0);
	// inside it nothing is seen after a while: the steps are better used nearby
	float in_it = smoothstep(-2.0, 9.0, top_at(eye.xz, 0.5) - eye.y);
	b = min(b, a + mix(900.0, 130.0, in_it));
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float c = dot(way, sun_dir);
	float glow = ring(c, 0.35) * 0.62 + ring(c, 0.72) * 0.16 + ring(c, 0.93) * 0.012;
	vec3 sum = vec3(0.0);
	float left = 1.0;
	float t = a, since = 0.0, before = 0.0;
	float first = 1.0 + jitter;
	for (int i = 0; i < STEPS && t < b && left > 0.006; i++) {
		vec3 p = eye + way * t;
		float n = cloud(p, t);
		float under = top_at(p.xz, n) - p.y;
		// long steps through clear air, and short ones once it is near
		float stride = under < -4.0 ? max(-under * 0.9, 3.0 + t * 0.012) : 1.6 + since * 0.10 + t * 0.010;
		if (first > 0.0) { stride *= 0.2 + jitter * 0.8; first = 0.0; }
		stride = min(stride, b - t);
		float much = smoothstep(0.0, 9.0 + 0.02 * t, under) * mix(0.15, 1.85, smoothstep(0.32, 0.68, n)) * thick * (1.0 - 0.75 * clears);
		float through = exp(-0.5 * (much + before) * stride);
		before = much;
		if (much > 0.0) {
			since += stride;
			// the sun reaches the top of it, and less of it comes down to the ground. The thick places keep it out
			float sun = exp(-max(under, 0.0) * 0.030) * mix(1.25, 0.72, n);
			if (in_it < 0.9 && left > 0.25) { // from outside: each billow has a lit side and a shaded one
				vec3 q = p + sun_dir * 9.0 + vec3(0.0, 3.0, 0.0);
				float over = top_at(q.xz, cloud(q, t)) - q.y;
				sun *= mix(mix(1.75, 0.30, smoothstep(-5.0, 9.0, over)), 1.0, in_it);
			}
			vec3 lit = (gold * (glow * 2.6 + 0.22) * sun + shade * mix(0.50, 0.34, clamp(under / 40.0, 0.0, 1.0))) * bright;
			sum += lit * left * (1.0 - through);
			left *= through;
		}
		t += stride;
	}
	ALBEDO = sum;
	ALPHA = 1.0 - max(0.0, left - 0.012) / 0.988; // or the sun on the ice would still burn through it
}
