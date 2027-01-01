shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// The northern lights as what they are: tall thin curtains of light, about 100 km up, seen from below. Each is a long strip of two rows of points
// (scripts/aurora.gd), which is folded here. All is in kilometres from his eyes: x east, y up, z south. Drawn behind everything else.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec4 arcs[4]; // for each curtain: how far north it is, how bright, how strongly it folds, how excited it is
uniform float flow = 0.0; // how far the folds have moved
uniform float rush = 0.0; // and the rays along them
uniform float power = 0.175;
const float LEAN = 0.21; // the rays follow the earth's magnetic field, which leans south going up
const float TALL = 300.0;
varying float along;
varying float high; // km above its lower edge
varying float thin; // how nearly he looks along it, so how much light lies behind each other
varying flat vec4 arc;
varying flat float own;
varying float far;

vec2 wave(float s, float len, float size, float speed, float turn) {
	float a = 6.28318 * s / len - flow * speed + turn;
	return vec2(cos(a) * 0.9, sin(a)) * size; // points move along it as well as across, so that it can fold over itself
}
float calm(float s, float k) { return 0.45 + 0.55 * sin(s * 0.0041 * k + flow * 0.13 * k + own * 2.3 + k * 1.7); }
vec2 curve(float s, vec4 a) {
	vec2 p = vec2(s, -a.x + s * s * 0.00013);
	float f = a.z;
	p += wave(s, 1130.0, 75.0, 0.10, own * 1.9);
	p += wave(s, 430.0, 46.0 * f, 0.22, own * 4.1) * calm(s, 1.0);
	p += wave(s, 171.0, 36.0 * f * f, -0.35, own * 2.7) * calm(s, 1.9);
	p += wave(s, 67.0, 13.5 * f * f, 0.62, own * 5.3) * calm(s, 3.1);
	p += wave(s, 29.0, 5.0 * f * f * a.w, -1.0, own * 3.1) * calm(s, 5.3);
	return p;
}
void vertex() {
	own = UV2.x;
	arc = arcs[int(UV2.x + 0.5)];
	along = UV.x;
	vec2 a = curve(along, arc), b = curve(along + 0.6, arc);
	vec2 t = normalize(b - a + vec2(0.00001, 0.0)), n = vec2(-t.y, t.x);
	// some layers close together: it has a thickness
	a += n * UV2.y * (0.62 + 0.8 * (1.0 - arc.w));
	float low = 112.0 - 14.0 * arc.w + 5.0 * sin(along * 0.011 + flow * 0.2 + own);
	high = UV.y * (TALL + 14.0) - 14.0;
	float h = low + high;
	vec3 p = vec3(a.x, h - dot(a, a) / 12742.0, a.y + high * LEAN); // and the earth is round
	far = length(p);
	vec3 side = normalize(cross(vec3(t.x, 0.0, t.y), normalize(vec3(0.0, 1.0, LEAN))));
	thin = dot(side, p / far);
	vec4 c = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * p, 1.0);
	c.z = c.w * 0.0000001; // farther than all else
	POSITION = c;
}
float line(float x, float y) { return textureLod(noise_t, vec2(x, y), 0.0).r; }
void fragment() {
	float act = arc.w, lay = UV2.y * 0.006 + own * 0.271;
	// bright and dark parts, then bundles of rays, then single ones
	float big = line(along * 0.00052 + rush * 0.0011, 0.13 + lay * 0.1 + flow * 0.004);
	float mid = line(along * 0.0031 - rush * 0.0045, 0.37 + lay * 0.3 + flow * 0.011);
	float fine = line(along * 0.0128 + rush * 0.0120, 0.61 + lay + flow * 0.035);
	float hair = line(along * 0.047 - rush * 0.021, 0.83 + lay + flow * 0.06);
	float fade = smoothstep(0.02, 0.10, 20.0 / far);
	float part_ = smoothstep(0.16 + 0.16 * smoothstep(0.0, 0.4, act), 0.70, big);
	part_ *= 0.30 + 1.05 * part_; // some parts are much brighter than the rest
	float ray = mix(0.5, smoothstep(0.30, 0.74, mid * 0.45 + fine * 0.55), 0.16 + 0.74 * smoothstep(0.0, 0.6, act));
	ray *= mix(1.0, 0.45 + 1.1 * hair, (0.25 + 0.5 * act) * fade);
	// each ray reaches its own height
	float top = mix(22.0, 46.0, act) * (0.45 + 1.5 * ray * mid);
	float up = max(high, 0.0);
	float foot = smoothstep(-7.0 + 3.0 * act, 5.0, high + (fine - 0.5) * 5.0);
	float green = foot * exp(-up / top);
	float pink = act * act * smoothstep(-13.0, -6.0, high) * smoothstep(3.0, -5.0, high) * ray * ray * (0.35 + 1.1 * fine) * smoothstep(0.25, 0.75, part_);
	float red = smoothstep(25.0, 120.0, high) * exp(-max(high - 90.0, 0.0) / 62.0) * (0.3 + 0.7 * ray);
	float blue = foot * exp(-up / (top * 1.9)) * smoothstep(4.0, 60.0, high);
	vec3 c = vec3(0.045, 1.0, 0.30) * green * (0.35 + 1.25 * ray);
	c += vec3(1.0, 0.20, 0.52) * pink * 1.25;
	c += vec3(0.85, 0.07, 0.24) * red * 0.085 * (0.4 + act);
	c += vec3(0.20, 0.22, 1.0) * blue * 0.17 * (0.2 + act);
	float deep = (abs(thin) + 0.02) / (thin * thin + 0.055); // along it the light adds up, but an edge has no end that can be seen
	float dim = exp(-far / 1500.0) * smoothstep(1500.0, 900.0, abs(along)) * smoothstep(0.0, 9.0, TALL - high);
	ALBEDO = c * part_ * arc.y * deep * dim * power;
}
