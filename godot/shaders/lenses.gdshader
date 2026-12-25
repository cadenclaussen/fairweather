shader_type canvas_item;
// What binoculars leave of the view: two circles run together, soft at the edge
void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float d = min(length(p - vec2(0.26, 0.0)), length(p + vec2(0.26, 0.0)));
	COLOR = vec4(0.0, 0.0, 0.0, max(smoothstep(0.425, 0.45, d), smoothstep(0.28, 0.45, d) * 0.45));
}
