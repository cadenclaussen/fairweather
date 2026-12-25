shader_type spatial;
render_mode blend_mix;
// Dark blood on a glove (scripts/blood.gd), laid over its leather. `at` is in the space of the hand's own mesh.
uniform vec3 at;
uniform float wide = 0.05;
uniform float much = 0.0;
varying vec3 p;
void vertex() { p = VERTEX; }
float rand(vec3 q) { return fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 q) {
	vec3 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(rand(i), rand(i + vec3(1, 0, 0)), f.x), mix(rand(i + vec3(0, 1, 0)), rand(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(rand(i + vec3(0, 0, 1)), rand(i + vec3(1, 0, 1)), f.x), mix(rand(i + vec3(0, 1, 1)), rand(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float n = noise(p * 90.0) * 0.6 + noise(p * 240.0) * 0.4;
	float near = 1.0 - length(p - at) / wide;
	ALBEDO = vec3(0.045, 0.003, 0.003);
	ROUGHNESS = 0.32;
	ALPHA = smoothstep(0.42, 0.62, near * 0.75 + n * 0.55) * 0.9 * much;
}
