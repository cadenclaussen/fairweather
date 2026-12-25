shader_type spatial;
render_mode cull_disabled;
// The feathers of the wild birds (scripts/bird.gd, tools/animals/birds.py). On the body small feathers lie over each other like
// tiles: UV is where a place is on it, in metres. On an open wing (`open`) every feather is there, and UV is where on that feather.
// COLOR.a is how much feathers show, UV2.x how dark their edges are (below 0: pale), or on a wing how strong its bars are, UV2.y bare skin.
uniform bool open = false;
uniform float size = 0.012; // of a feather on the body, in metres
uniform float gloss = 0.0;
uniform float fluffy = 0.5;
uniform vec4 bars = vec4(0.0); // their colour, and how many
uniform float mottled = 0.0;
uniform float night = 0.0;
uniform float differs = 0.0;
float rand(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5);
}
void fragment() {
	vec3 c = COLOR.rgb * (1.0 + 0.12 * differs);
	float bare = smoothstep(0.35, 0.65, UV2.y);
	float edge = 0.0;
	float high = 0.0;
	if (open) {
		float barb = sin((UV.x * 60.0 + abs(UV.y - 0.5) * 34.0) * 3.0);
		c *= 0.94 + 0.06 * barb;
		c *= mix(1.0, 0.72, smoothstep(0.32, 0.5, abs(UV.y - 0.5)));
		if (UV2.x > 0.0) c = mix(c, bars.rgb, UV2.x * smoothstep(0.1, 0.55, sin(UV.x * bars.w * TAU + abs(UV.y - 0.5) * 2.5)) * smoothstep(0.05, 0.2, UV.x));
	} else {
		float far = length(fwidth(UV)) / size;
		float clear = COLOR.a * (1.0 - bare) * smoothstep(0.7, 0.2, far);
		// the tile that lies on top here
		vec2 uneven = vec2(sin(UV.y / size * 1.7 + sin(UV.x / size)), sin(UV.x / size * 1.3)) * 0.22;
		vec2 p = UV / size * vec2(-1.15, 2.1) + uneven;
		float d = 9.0;
		vec2 id = vec2(0.0);
		float r = 0.0;
		for (int i = 0; i < 3; i++) {
			float row = floor(p.x) - float(i) + 1.0;
			float x = p.y + 0.5 * mod(row, 2.0);
			vec2 q = vec2(p.x - row, fract(x) - 0.5);
			float l = length(vec2(max(q.x - 0.65, 0.0) * 1.15, q.y));
			if (q.x >= 0.0 && l < 0.56) {
				d = q.x;
				r = l / 0.56;
				id = vec2(row, floor(x));
			}
		}
		edge = smoothstep(0.45, 1.0, r) * mix(0.35, 1.0, rand(id + 5.0));
		c *= mix(1.0, mix(0.84, 1.14, rand(id)) * mix(0.82, 1.06, smoothstep(0.0, 1.2, d)), clear);
		if (mottled > 0.0) c = mix(c, mix(c * 0.30, c * 1.7, rand(id + 3.0)), mottled * clear * smoothstep(0.25, 0.65, rand(id + 9.0) * 0.7 + 0.3 * sin(d * 9.0)));
		vec3 to = UV2.x >= 0.0 ? c * 0.35 : mix(c, vec3(0.42, 0.36, 0.29), 0.6);
		c = mix(c, to, edge * abs(UV2.x) * clear * 0.75);
		float barb = rand(floor(vec2(p.y * 14.0, p.x * 1.5)) + id); // each feather is made of fine threads
		c *= 1.0 + (barb - 0.5) * 0.34 * clear;
		high = clear * (1.0 - edge);
		NORMAL = normalize(NORMAL - (TANGENT * (0.06 - 0.16 * edge)) * clear);
	}
	ALBEDO = mix(c, COLOR.rgb, bare);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ROUGHNESS = mix(mix(0.92, 0.42, gloss), 0.38, bare);
	SPECULAR = mix(mix(0.18, 0.55, gloss), 0.4, bare);
	ALBEDO += vec3(0.004, 0.006, 0.016) * gloss * rim * (1.0 - bare);
	BACKLIGHT = open ? c * 0.55 : c * 0.3 * fluffy;
	EMISSION = vec3(0.30, 0.42, 0.62) * (0.06 * rim * fluffy + 0.012 * c) * night;
}
