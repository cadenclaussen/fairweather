shader_type canvas_item;
// The paper map (scripts/map.gd): worn and torn a little at its edges, and lit unevenly where it was folded
uniform vec2 big = vec2(970.0, 850.0); // pixels
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * big;
	float edge = min(min(p.x, big.x - p.x), min(p.y, big.y - p.y));
	float rough = noise(p * 0.035) * 3.2 + noise(p * 0.16) * 1.8 + noise(p * 0.6) * 1.1;
	float in_ = edge - rough + 0.6;
	// each fold lifts one side towards the light and leaves the other in the shade
	vec2 cell = fract(UV * vec2(4.0, 2.0)) - 0.5;
	float bend = sin(cell.x * 3.14159) * (mod(floor(UV.x * 4.0), 2.0) < 0.5 ? 1.0 : -1.0) * 0.030 + sin(cell.y * 3.14159) * (UV.y < 0.5 ? 0.022 : -0.022);
	vec2 near = abs(vec2(fract(UV.x * 4.0 + 0.5) - 0.5, fract(UV.y * 2.0 + 0.5) - 0.5)) * big / vec2(4.0, 2.0);
	float worn = exp(-length(near) / 7.0) * noise(p * 0.5) * 0.55; // rubbed white where the folds cross
	vec4 c = texture(TEXTURE, UV);
	c.rgb *= 1.0 + bend;
	c.rgb = mix(c.rgb, vec3(0.93, 0.89, 0.79), worn);
	c.rgb *= mix(0.66, 1.0, smoothstep(0.0, 7.0, in_));
	c.a *= smoothstep(0.0, 1.2, in_);
	COLOR = c * vec4(1.0, 1.0, 1.0, COLOR.a);
}
