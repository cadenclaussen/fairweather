shader_type spatial;
render_mode cull_disabled;
// Eyes, claws, teeth, horns, beaks and the inside of the mouth (tools/animals/make.py). UV2.x is how rough it is. Where UV2.y is 1
// it is an eye: COLOR is the iris, and UV.x how far this is from where it looks (2: a blind one, clouded over). They shine only as much as wet things do.
uniform float night = 0.0;
uniform float lid = 0.0; // 1 is shut
uniform float slit = 0.0; // 1: a level pupil, as goats and deer have
void fragment() {
	vec3 c = COLOR.rgb;
	float rough = UV2.x;
	if (UV2.y > 0.5) {
		float a = UV.y * TAU;
		vec2 d = UV.x * vec2(cos(a), sin(a));
		float pupil = length(d * mix(vec2(1.0), vec2(0.62, 1.7), slit));
		c = mix(vec3(0.004), c * mix(1.5, 0.7, smoothstep(0.3, 0.7, UV.x)), smoothstep(0.30, 0.38, pupil));
		if (UV2.y > 1.5) c = COLOR.rgb * mix(1.15, 0.45, smoothstep(0.0, 0.62, UV.x + 0.10 * sin(a * 3.0)));
		c = mix(c, vec3(0.008, 0.006, 0.005), smoothstep(0.60, 0.72, UV.x));
		if (abs(d.y) > 1.0 - lid * 1.05) {
			c = vec3(0.020, 0.015, 0.012);
			rough = 0.8;
		}
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = c * 0.10 * night;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
