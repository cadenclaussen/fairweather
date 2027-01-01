shader_type spatial;
render_mode cull_disabled;
// Eyes, claws, teeth, horns, beaks and the inside of the mouth (tools/animals/make.py). UV2.x is how rough it is. Where UV2.y is 1
// it is an eye: COLOR is the iris, and UV.x how far this is from where it looks (2: a blind one, clouded over). They shine only as much as wet things do.
uniform float night = 0.0;
uniform float lid = 0.0; // 1 is shut
uniform float slit = 0.0; // 1: a level pupil, as goats and deer have
uniform float almond = 0.0; // 1: seen from close by it lies between its lids, large and dark (the elk of Day 3)
void fragment() {
	vec3 c = COLOR.rgb;
	float rough = UV2.x;
	float wet = 0.5;
	if (UV2.y > 0.5) {
		float a = UV.y * TAU;
		vec2 d = UV.x * vec2(cos(a), sin(a));
		float pupil = length(d * mix(vec2(1.0), vec2(0.62, 1.7), slit));
		c = mix(vec3(0.004), c * mix(1.5, 0.7, smoothstep(0.3, 0.7, UV.x)), smoothstep(0.30, 0.38, pupil));
		if (UV2.y > 1.5) c = COLOR.rgb * mix(1.15, 0.45, smoothstep(0.0, 0.62, UV.x + 0.10 * sin(a * 3.0)));
		c = mix(c, vec3(0.008, 0.006, 0.005), smoothstep(0.60, 0.72, UV.x));
		if (almond > 0.0) {
			c = mix(c, c * vec3(0.45, 0.30, 0.20), almond);
			wet = 0.35;
			// the lids: an eye is longer than it is high, and dark skin lies round it
			float in_it = length(d / vec2(0.86, 0.60 * max(0.02, 1.0 - lid)));
			float skin = max(smoothstep(0.92, 1.04, in_it), smoothstep(0.66, 0.50, abs(dot(NORMAL, VIEW))));
			c = mix(c, mix(vec3(0.012, 0.007, 0.005), vec3(0.085, 0.040, 0.014), smoothstep(1.05, 1.45, in_it)), skin);
			rough = mix(rough, 0.9, skin);
			wet *= 1.0 - skin;
		} else if (abs(d.y) > 1.0 - lid * 1.05) {
			c = vec3(0.020, 0.015, 0.012);
			rough = 0.8;
		}
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = wet;
	EMISSION = c * 0.10 * night;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
