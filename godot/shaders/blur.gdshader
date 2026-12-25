shader_type canvas_item;
// Puts whatever is on the screen out of focus, for the Esc screen
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount = 0.0; // 0 to 1

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y; // the same distance both ways
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 28; i++) {
		float a = float(i) * 2.399963;
		float r = sqrt((float(i) + 0.5) / 28.0) * 0.020 * amount;
		sum += textureLod(screen, SCREEN_UV + vec2(cos(a) * wide, sin(a)) * r, 3.4 * amount).rgb;
	}
	COLOR = vec4(sum / 28.0 * mix(1.0, 0.6, amount), 1.0);
}
