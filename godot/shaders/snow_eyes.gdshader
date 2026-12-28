shader_type canvas_item;
// Snow in Wren's eyes (scripts/old_bear.gd): everything is white at first, then it breaks up into clumps that melt and slide down.
uniform float much = 0.0;
uniform vec2 where = vec2(0.0);
uniform vec4 snow : source_color = vec4(0.9, 0.94, 1.0, 1.0);
float rand(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(p), rand(p + vec2(1, 0)), f.x), mix(rand(p + vec2(0, 1)), rand(p + vec2(1, 1)), f.x), f.y);
}
float lies(vec2 p) {
	return soft(p * 4.0) * 0.50 + soft(p * 9.0 + 7.0) * 0.30 + soft(p * 23.0 + 3.0) * 0.14 + soft(p * 61.0) * 0.06;
}
void fragment() {
	vec2 p = vec2(UV.x * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, UV.y);
	float gone = 1.0 - much;
	p += where * 40.0 + vec2(0.0, -gone * gone * 0.16);
	float h = lies(p) + 0.16 * length(UV - 0.5); // the middle clears first
	float edge = mix(-0.05, 0.86, pow(gone, 0.62));
	float a = smoothstep(edge, edge + mix(0.30, 0.07, gone), h);
	float thick = smoothstep(edge, edge + 0.35, h);
	float light = lies(p + vec2(0.012, 0.016)) - lies(p - vec2(0.012, 0.016)); // light from above
	vec3 c = snow.rgb * (mix(0.70, 0.95, thick) - light * 1.1);
	COLOR = vec4(c, a * mix(0.55, 0.97, thick) * smoothstep(0.0, 0.12, much));
}
