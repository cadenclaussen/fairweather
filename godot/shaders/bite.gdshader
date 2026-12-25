shader_type canvas_item;
// Dark red that closes in from the edges when a wolf has bitten him
uniform float amount = 0.0;
void fragment() {
	float d = length((UV - 0.5) * vec2(1.15, 1.0)) * 1.5;
	COLOR = vec4(0.16, 0.004, 0.004, smoothstep(0.35, 1.15, d + amount * 0.25) * amount * 0.95);
}
