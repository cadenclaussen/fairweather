shader_type spatial;
// The climbing rope: a woven sheath, faded, with a fleck in it. UV.x runs round it, UV.y along it in metres.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec3 colour = vec3(0.34, 0.285, 0.195);
uniform vec3 fleck = vec3(0.030, 0.075, 0.150);
uniform float frost = 0.22;
varying vec3 wn;
// when he lifts it the loose end hangs down. UV2.x: how far along that end, `root` where it begins, `down` which way that is for the rope
uniform float hang = 0.0;
uniform vec3 root = vec3(0.0);
uniform vec3 down = vec3(0.0, -1.0, 0.0);
void vertex() {
	if (hang > 0.0 && UV2.x > 0.0) {
		vec3 s = normalize(cross(down, vec3(0.3, 0.5, 0.8))), o = cross(down, s);
		vec3 to = root + down * UV2.x + vec3(0.0, -0.050, 0.0) * smoothstep(0.0, 0.05, UV2.x) + s * 0.018 * sin(UV2.x * 14.0);
		vec3 middle = mix(VERTEX - NORMAL * 0.0055, to, hang);
		NORMAL = normalize(mix(NORMAL, s * cos(UV.x * TAU) + o * sin(UV.x * TAU), hang));
		VERTEX = middle + NORMAL * 0.0055;
	}
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	// two sets of threads that cross, one over the other in turn
	vec2 t = vec2(UV.x * 8.0 + UV.y * 145.0, UV.x * 8.0 - UV.y * 145.0);
	vec2 c = floor(t), f = fract(t) - 0.5;
	float over = mod(c.x + c.y, 2.0);
	float round_ = over > 0.5 ? f.x : f.y;
	float sharp = 1.0 - smoothstep(0.15, 0.55, max(fwidth(t.x), fwidth(t.y)));
	float gap = 1.0 - smoothstep(0.30, 0.50, abs(round_)) * 0.65 * sharp;
	float worn = texture(noise_t, vec2(UV.y * 1.3, UV.x * 0.5)).r;
	float marked = over > 0.5 ? step(mod(c.x, 8.0), 1.5) : step(mod(c.y + 3.0, 8.0), 0.5);
	vec3 col = mix(colour, fleck, mix(0.19, marked, sharp)) * mix(0.75, 1.35, worn) * gap;
	float white_ = frost * smoothstep(0.15, 0.85, normalize(wn).y + (worn - 0.5) * 1.1) * mix(1.0, gap, 0.5);
	ALBEDO = mix(col, vec3(0.62, 0.69, 0.75), white_ * 0.75);
	ROUGHNESS = 0.86;
	SPECULAR = 0.25;
	NORMAL = normalize(NORMAL + (TANGENT * 1.0 + BINORMAL * (over > 0.5 ? 0.4 : -0.4)) * round_ * 0.55 * sharp);
}
