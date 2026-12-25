shader_type canvas_item;
// Under the ice: black water, with the light of the hole above
void fragment() {
	vec2 p = UV - vec2(0.5, 0.30) + vec2(sin(TIME * 1.9 + UV.y * 7.0), cos(TIME * 1.4 + UV.x * 6.0)) * 0.018;
	float light = smoothstep(0.55, 0.0, length(p * vec2(1.5, 1.0)));
	COLOR = vec4(mix(vec3(0.0, 0.010, 0.018), vec3(0.07, 0.30, 0.36), light * light), 0.97 * COLOR.a);
}
