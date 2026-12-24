shader_type canvas_item;
// The dark of his own coat as he tucks his head in: it crosses the screen the same way as the picture slides.
uniform float at = -1.0; // -1 before it comes, 0 when it covers everything, 1 when it has gone
uniform vec2 way = vec2(0.0, 1.0); // up the screen is +y

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float along = dot(p, way) / max(abs(way.x) + abs(way.y), 0.001); // -1 where it comes in, 1 where it leaves
	float bow = 0.25 * (1.0 - pow(dot(p, vec2(-way.y, way.x)), 2.0)); // rounded, like a shoulder
	float front = at * 2.6 + 1.3 + bow; // the leading edge
	float tail = at * 2.6 - 1.3 - bow;
	float a = at <= 0.0 ? 1.0 - smoothstep(front - 0.45, front + 0.15, along) : smoothstep(tail - 0.15, tail + 0.45, along);
	COLOR = vec4(0.012, 0.012, 0.014, a);
}
