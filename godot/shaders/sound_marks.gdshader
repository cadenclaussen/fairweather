shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// The marks that show where a sound comes from (scripts/sound_marks.gd): strokes of light on a ring nobody sees, each full in the
// middle and drawn out to a fine point at both ends. Everything is measured in pixels, so the edges are clean on any screen.
const int MANY = 8;
uniform vec4 marks[MANY]; // direction (0 is ahead, to the right), half its length (both in radians), half its thickness (pixels), strength
uniform vec4 more[MANY]; // its radius, how fresh it is, how near, and whether it goes all the way round
uniform vec3 tints[MANY] : source_color;
uniform float side = 600.0; // of this square, in pixels
uniform float unit = 1.0; // one pixel of a screen 900 high

float line(float off, float half_wide) {
	return smoothstep(half_wide + 0.75, half_wide - 0.75, off) * clamp(half_wide / 0.75, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * side;
	float r = length(p);
	float a = atan(p.x, -p.y);
	float dark = 0.0;
	vec3 light = vec3(0.0);
	float there = 0.0;
	for (int i = 0; i < MANY; i++) {
		vec4 m = marks[i];
		if (m.w < 0.003) {
			continue;
		}
		vec4 o = more[i];
		float turn = a - m.x;
		turn = abs(turn - TAU * round(turn / TAU));
		float u = mix(turn / m.y, 0.0, o.w); // 0 in the middle of the stroke, 1 at its points
		float body = max(1.0 - u * u, 0.0);
		float taper = pow(body, 0.85);
		float off = abs(r - o.x);
		// a soft shade under it and a fine dark edge, so that it can be read on snow and in bright fog. Both end with the stroke
		float ends = smoothstep(0.0, 0.55, body);
		float out_of = max(off - m.z * taper, 0.0);
		dark = max(dark, m.w * ends * max(0.46 * exp(-pow(out_of / (7.0 * unit), 1.2)), 0.62 * line(off, m.z * taper + 1.1 * unit)));
		float stroke = line(off, m.z * taper) * step(0.0001, body);
		// a breath of light round it, strongest when the sound has just been heard
		float glow = exp(-max(off - m.z * taper, 0.0) / (6.0 * unit)) * taper * taper * (0.10 + 0.26 * o.y) * step(0.0001, body);
		// a hair-thin second line that runs outwards from a sound that is near
		float run = o.x + (7.0 + 15.0 * (1.0 - o.y)) * unit;
		float thin = pow(max(1.0 - pow(u / 0.72, 2.0), 0.0), 1.2);
		float hair = line(abs(r - run), 0.62 * unit) * thin * o.z * o.y * 0.62;
		// nearly white in its heart, its own colour towards the points
		float heart = pow(body, 3.0) * (1.0 - smoothstep(0.0, max(m.z * taper, 0.5), off) * 0.65);
		vec3 tone = mix(tints[i], vec3(1.0), heart * (0.30 + 0.32 * o.y));
		float s = m.w * max(stroke, max(glow, hair));
		light += tone * s * (1.0 - there);
		there += s * (1.0 - there);
	}
	float under = dark * (1.0 - there);
	COLOR = vec4(light + vec3(0.018, 0.024, 0.035) * under, there + under);
}
