shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// The clear wall of the sample bottle (scripts/bottle.gd): seen best at its edges, where one looks along it
uniform float pool = -1000.0; // the water he dips it into
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float under = smoothstep(0.004, -0.004, wp.y - pool);
	ALBEDO = mix(mix(vec3(0.84, 0.90, 0.92), vec3(0.50, 0.58, 0.62), smoothstep(0.75, 1.0, edge)), vec3(0.10, 0.45, 0.58), under);
	ALPHA = (0.06 + 0.85 * pow(edge, 2.2)) * mix(1.0, 0.55 * exp(min(wp.y - pool, 0.0) * 9.0), under);
	METALLIC = 0.0;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6 * (1.0 - under);
}
