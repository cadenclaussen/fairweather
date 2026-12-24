shader_type canvas_item;
// Heat closing in from the edges while Wren stands in the fire. Amber, never red: only Ines's scarf is red (docs/look.md).
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float edge = smoothstep(0.35, 1.25, length(p) + sin(TIME * 13.0 + p.x * 3.0) * 0.04 + sin(TIME * 19.0 + p.y * 4.0) * 0.03);
	COLOR = vec4(mix(vec3(1.0, 0.62, 0.20), vec3(0.95, 0.42, 0.08), edge), edge * amount * 0.55);
}
