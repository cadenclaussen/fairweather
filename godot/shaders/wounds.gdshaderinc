// Hair and the wounds in it, shared by the wolf (wolf_fur.gdshader) and the other animals (beast_fur.gdshader).
// Places are on the standing animal, in units of 4.7 mm.
#ifndef CUTS
#define CUTS 3
#endif
uniform vec4 cuts[CUTS]; // where it has been cut, and how much blood has run from it, from 0 to 1
uniform vec4 ways[CUTS]; // which way the blade went, and half as long as the cut
uniform vec3 outs[CUTS]; // which way the skin faces there
varying vec3 base;
float rand(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float soft(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(rand(i), rand(i + vec3(1, 0, 0)), f.x), mix(rand(i + vec3(0, 1, 0)), rand(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(rand(i + vec3(0, 0, 1)), rand(i + vec3(1, 0, 1)), f.x), mix(rand(i + vec3(0, 1, 1)), rand(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// Where this is in the wounds: x how open the skin is, y how deep in the opening, z how much blood is in the hair
vec3 wounds(float r) {
	vec3 all = vec3(0.0);
	for (int i = 0; i < CUTS; i++) {
		float flow = cuts[i].w;
		vec3 d = base - cuts[i].xyz;
		if (flow <= 0.0 || dot(d, d) > 6400.0) continue;
		vec3 out_n = outs[i], way = ways[i].xyz;
		float half_long = ways[i].w;
		float depth = dot(d, out_n);
		float along = dot(d, way);
		float across = dot(d, cross(out_n, way));
		float same = smoothstep(-24.0, -14.0, depth); // not through to its other side
		float bent = (soft(vec3(along * 0.16, float(i) * 7.0, 1.0)) - 0.5) * 3.4;
		float t = clamp(along / half_long, -1.0, 1.0);
		float w = 2.6 * sqrt(max(0.0, 1.0 - t * t)) * (0.75 + 0.5 * soft(vec3(along * 0.5, 3.0, float(i))));
		float edge = abs(across + bent);
		float open = smoothstep(w + 0.35, w - 0.35, edge) * same * step(abs(along), half_long);
		all.x = max(all.x, open);
		all.y = max(all.y, open * smoothstep(w, w * 0.25, edge));
		// soaked round the cut, ragged along the hair
		float ragged = (soft(base * vec3(0.34, 0.34, 0.12) + float(i) * 5.0) - 0.5) * 9.0 + (soft(base * vec3(1.3, 1.3, 0.30)) - 0.5) * 6.0 + (r - 0.5) * 5.0;
		float round_it = length(vec2(max(0.0, abs(along) - half_long * 0.9), across + bent));
		float wet = smoothstep(3.5, -2.5, round_it - (2.8 + 5.6 * flow) + ragged);
		// and it runs down from there in streaks of different lengths
		vec3 level = normalize(cross(out_n, vec3(0.0, 1.0, 0.001)));
		float h = dot(d, level);
		float way_h = dot(way, level);
		float from = abs(way_h) > 0.25 ? clamp(h / way_h, -half_long, half_long) * way.y : -abs(way.y) * half_long * 0.5;
		float spread = max(abs(way_h) * half_long, 4.0);
		float wander = h + (soft(vec3(d.y * 0.09, h * 0.1, float(i) * 3.0)) - 0.5) * 6.0;
		float lane = soft(vec3(wander * 0.40, float(i) * 11.0, 2.0));
		float falls = (16.0 + 105.0 * lane * lane) * flow;
		float down = from - d.y;
		float run = smoothstep(0.38, 0.62, lane + (r - 0.5) * 0.30 - 0.10 * clamp(down / 40.0, 0.0, 1.0)) * smoothstep(-3.0, 1.0, down) * smoothstep(falls, falls * 0.7, down) * smoothstep(spread + 3.0, spread - 2.0, abs(h));
		all.z = max(all.z, max(wet, run * 0.92) * same);
	}
	return all;
}
