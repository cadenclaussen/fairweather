shader_type sky;
// One sky for the whole evening: golden afternoon, sunset, dusk, then thousands of stars and the Milky Way.
// scripts/evening.gd sets the uniforms.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.72, 0.40, -0.50);
uniform float light = 1.0; // how much of the day's sky is left
uniform float sunset = 0.0; // how red and pink it is
uniform float night = 0.0; // how much of the night sky shows
uniform float aurora = 0.0; // the glow round the northern lights, which are drawn by aurora.gdshader
uniform vec3 moon_dir = vec3(-0.65, 0.56, 0.51);
const float MOON = 0.019; // its radius: about twice the real size, like the sun
float h(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
vec3 stars(vec3 d, float n, float keep, float size) {
	vec3 q = d * n, c = floor(q);
	float r = h(c);
	if (r > keep) return vec3(0.0);
	vec3 o = vec3(h(c + 7.1), h(c + 13.7), h(c + 23.3)) * 0.6 + 0.2;
	float s = smoothstep(size, 0.0, length(q - c - o));
	float b = pow(h(c + 41.0), 5.0) * 5.0 + 0.25;
	return mix(vec3(1.0, 0.80, 0.62), vec3(0.70, 0.83, 1.0), h(c + 61.0)) * s * b;
}
float cloud(vec3 d, float s) {
	vec3 w = abs(d); w /= w.x + w.y + w.z;
	return texture(noise_t, d.zy * s).r * w.x + texture(noise_t, d.xz * s).r * w.y + texture(noise_t, d.xy * s).r * w.z;
}
vec3 day_sky(vec3 d, float cl, bool cube) {
	float up = clamp(d.y, 0.0, 1.0);
	float s = max(dot(d, sun_dir), 0.0);
	vec3 c = mix(vec3(0.62, 0.66, 0.68), vec3(0.10, 0.23, 0.50), pow(up, 0.5));
	c = mix(c, vec3(1.0, 0.70, 0.40), pow(s, 3.0) * 0.55 * (1.0 - up * 0.6));
	vec3 lit = mix(vec3(0.86, 0.84, 0.84), vec3(1.25, 1.0, 0.76), pow(s, 2.0));
	if (sunset > 0.0) {
		// orange over the sun, pink all round, and a pink belt over the blue shadow of the earth on the far side
		float side = clamp(dot(normalize(d.xz + vec2(0.0001)), normalize(sun_dir.xz)) * 0.5 + 0.5, 0.0, 1.0); // below 0, pow() breaks and turns the land black
		vec3 low = mix(vec3(0.60, 0.40, 0.50), vec3(1.15, 0.46, 0.16), pow(side, 2.5));
		vec3 e = mix(low, vec3(0.66, 0.36, 0.42), smoothstep(0.05, 0.32, up));
		e = mix(e, vec3(0.13, 0.17, 0.40), smoothstep(0.18, 0.75, up));
		e = mix(e, vec3(0.30, 0.34, 0.50), (1.0 - smoothstep(0.02, 0.15, up)) * (1.0 - side) * 0.7);
		c = mix(c, e, sunset);
		lit = mix(lit, mix(vec3(0.95, 0.42, 0.42), vec3(1.7, 0.62, 0.24), pow(side, 2.0)), sunset);
	}
	c = mix(c, lit, cl * 0.6);
	c += mix(vec3(1.0, 0.72, 0.40), vec3(1.0, 0.45, 0.18), sunset) * (pow(s, 60.0) * 0.5 + pow(s, 700.0) * 2.0);
	if (!cube) c += mix(vec3(1.0, 0.85, 0.6), vec3(1.0, 0.55, 0.25), sunset) * smoothstep(0.99985, 0.99993, s) * 25.0;
	return c;
}
vec3 night_sky(vec3 d, bool cube) {
	float up = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.020, 0.036, 0.078), vec3(0.0035, 0.0075, 0.022), pow(up, 0.55));
	vec3 pole = normalize(vec3(-0.80, 0.30, -0.42));
	float band = exp(-pow(dot(d, pole) * 3.6, 2.0));
	float n1 = cloud(d, 0.55), n2 = cloud(d + 3.0, 1.7);
	float milk = band * smoothstep(0.25, 0.8, n1 * 0.65 + n2 * 0.35);
	float dust = exp(-pow(dot(d, pole) * 10.0 + (n1 - 0.5) * 3.0, 2.0)) * smoothstep(0.35, 0.65, n2);
	c += mix(vec3(0.030, 0.036, 0.056), vec3(0.062, 0.048, 0.042), n2) * milk * (1.0 - dust * 0.75) * 1.5;
	if (aurora > 0.0) {
		// a soft veil over the north. What only the land sees has the light of the curtains in it too
		float north = clamp(-d.z * 0.75 + d.y * 0.55, 0.0, 1.0);
		float veil = smoothstep(0.0, 0.22, d.y) * north * mix(1.0, 0.45, up) * (0.6 + 0.8 * n1);
		c += vec3(0.010, 0.085, 0.040) * veil * aurora * (cube ? 1.2 : 0.42);
	}
	float low = smoothstep(0.0, 0.25, d.y);
	if (!cube) {
		c += stars(d, 130.0, 0.055, 0.13) * low * 0.9;
		c += stars(d, 260.0, 0.05 + band * 0.22, 0.19) * low * 0.28;
	}
	float near = max(dot(d, moon_dir), 0.0);
	c += vec3(0.42, 0.52, 0.75) * (pow(near, 900.0) * 0.10 + pow(near, 40.0) * 0.012);
	if (!cube && near > 0.99) {
		// a ball lit by the sun below the horizon, which gives the right phase
		vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), moon_dir)), y = cross(moon_dir, x);
		vec2 p = vec2(dot(d, x), dot(d, y)) / MOON;
		float r = length(p);
		vec3 n = normalize(x * p.x + y * p.y - moon_dir * sqrt(max(0.0, 1.0 - r * r)));
		float seas = smoothstep(0.40, 0.62, textureLod(noise_t, p * 0.055 + 0.37, 0.0).r * 0.7 + textureLod(noise_t, p * 0.21 + 0.1, 0.0).r * 0.3);
		vec3 face = vec3(1.0, 0.96, 0.88) * mix(1.5, 0.75, seas) * smoothstep(-0.04, 0.30, dot(n, sun_dir)) + vec3(0.010, 0.014, 0.024);
		c = mix(c, face, 1.0 - smoothstep(0.96, 1.02, r));
	}
	return c;
}
void sky() {
	vec3 d = EYEDIR;
	// read outside the ifs, because a texture's sharpness cannot be worked out inside one
	vec2 q = d.xz / (max(d.y, 0.0) + 0.18);
	float n = texture(noise_t, q * vec2(0.09, 0.21)).r * 0.6 + texture(noise_t, q * vec2(0.31, 0.62) + 0.3).r * 0.4;
	float cl = smoothstep(0.50, 0.85, n) * smoothstep(0.02, 0.22, d.y);
	vec3 c = vec3(0.0);
	if (light > 0.0) c += day_sky(d, cl, AT_CUBEMAP_PASS) * light;
	if (night > 0.0) c += night_sky(d, AT_CUBEMAP_PASS) * night;
	COLOR = c;
}
