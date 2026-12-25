shader_type spatial;
// Amber, with a dark rim and a small pupil. They do not glow: that was too creepy (the user, 2026-12-24). `shine` only keeps them from going black at night.
uniform vec3 middle;
uniform float wide = 2.6;
uniform float shine = 0.0;
varying vec3 at;
void vertex() { at = CUSTOM0.xyz; }
void fragment() {
	float d = length((at - middle).xy) / wide;
	vec3 iris = mix(vec3(0.62, 0.36, 0.06), vec3(0.30, 0.13, 0.02), smoothstep(0.35, 0.85, d));
	vec3 c = mix(vec3(0.004), iris, smoothstep(0.32, 0.42, d));
	c = mix(c, vec3(0.010, 0.007, 0.005), smoothstep(0.78, 0.95, d));
	ALBEDO = c;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	float facing = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = c * 0.12 * shine * facing;
}
