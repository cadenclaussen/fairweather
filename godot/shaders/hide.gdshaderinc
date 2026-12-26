// How the hide moves: a grid of places for every moment, one picture each. UV is where a corner is on that grid.
uniform sampler2DArray frames : filter_nearest, repeat_disable;
uniform float now = 0.0; // which picture, and between
uniform float mirror = 1.0;
uniform bool whole = false; // the whole hide, which has no shape but the grid's. Its fur is on the under side at first
uniform vec3 lag = vec3(0.0);
vec3 grid(ivec2 c, int f) {
	return texelFetch(frames, ivec3(clamp(c, ivec2(0), textureSize(frames, 0).xy - 1), f), 0).xyz;
}
vec3 spot(vec2 uv, int f) {
	vec2 p = uv * vec2(textureSize(frames, 0).xy - 1);
	ivec2 c = clamp(ivec2(floor(p)), ivec2(0), textureSize(frames, 0).xy - 2); // beyond the edge it goes on straight
	vec2 t = p - vec2(c);
	return mix(mix(grid(c, f), grid(c + ivec2(1, 0), f), t.x), mix(grid(c + ivec2(0, 1), f), grid(c + ivec2(1, 1), f), t.x), t.y);
}
vec3 spot_now(vec2 uv, float f) {
	int last = textureSize(frames, 0).z - 1;
	int i = clamp(int(floor(f)), 0, last);
	vec3 p = mix(spot(uv, i), spot(uv, min(i + 1, last)), clamp(f - float(i), 0.0, 1.0));
	p.x *= mirror;
	return p;
}
mat3 lies(vec2 uv, float f) {
	vec2 e = 1.0 / vec2(textureSize(frames, 0).xy - 1);
	vec2 a = clamp(uv - e, 0.0, 1.0);
	vec2 b = clamp(uv + e, 0.0, 1.0);
	vec3 u = normalize(spot_now(vec2(b.x, uv.y), f) - spot_now(vec2(a.x, uv.y), f));
	vec3 v = spot_now(vec2(uv.x, b.y), f) - spot_now(vec2(uv.x, a.y), f);
	vec3 n = normalize(cross(u, v));
	return mat3(u, cross(n, u), n);
}
void move_hide(vec2 uv, inout vec3 at, inout vec3 normal, inout vec3 hair) {
	mat3 to = lies(uv, now);
	if (whole) {
		at = spot_now(uv, now) + lag;
		normal = -to[2] * mirror;
		hair = normalize(to[0] * -0.35 + to[1]);
		return;
	}
	mat3 turn = to * transpose(lies(uv, 0.0));
	at = spot_now(uv, now) + turn * (at - spot_now(uv, 0.0)) * smoothstep(0.30, 0.04, flap_edge(uv) - uv.y); // no two bears lie quite alike
	normal = normalize(turn * normal);
	hair = turn * hair;
}
// The outline of the whole hide: uneven, wider where the legs were
bool ragged_out(vec2 uv, vec3 at) {
	float side = min(uv.x, 1.0 - uv.x);
	float legs = exp(-pow((uv.y - 0.16) / 0.10, 2.0)) + exp(-pow((uv.y - 0.84) / 0.11, 2.0));
	float end = min(uv.y + 0.02, 1.0 - uv.y);
	float n = (soft(at * 14.0) - 0.5) * 0.05 + (soft(at * 60.0) - 0.5) * 0.015;
	return side + n < 0.075 * (1.0 - legs) || end + n * 0.6 < 0.006 + 0.035 * step(0.5, uv.y) + 0.04 * smoothstep(0.16, 0.0, side) * step(0.5, uv.y);
}
