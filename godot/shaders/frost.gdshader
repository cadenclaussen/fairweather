shader_type canvas_item;
// Rime growing in from the edges of the view, and the colours fading, as Wren gets colder (scripts/cold.gd).
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D grown : filter_linear_mipmap, repeat_disable; // tools/frost.gd: the ice, and when each place freezes
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float pale : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 g = texture(grown, UV).rg;
	// how long ago it froze here: scattered crystals first, which close up into white rime at the edge
	float age = amount * 0.95 - g.g;
	float needles = g.r * smoothstep(-0.04, 0.12, age);
	float film = smoothstep(0.0, 0.7, age);
	vec3 behind = textureLod(screen, SCREEN_UV, film * 2.2).rgb;
	float grey = dot(behind, vec3(0.3, 0.59, 0.11));
	behind = mix(behind, mix(vec3(grey), vec3(0.68, 0.84, 1.08) * grey, 0.7) * 1.25, pale * 0.8);
	// ice shows by the light in the whole view, so it is dim at night. It only ever brightens what is behind it.
	vec3 all = textureLod(screen, vec2(0.5, 0.4), 9.0).rgb;
	float lit = clamp(dot(all, vec3(0.33)) * 1.5 + 0.10, 0.0, 0.9);
	vec3 white = mix(vec3(0.88, 0.95, 1.0), vec3(0.62, 0.80, 1.15), smoothstep(0.35, 0.12, lit)) * lit;
	float cover = clamp(needles * mix(0.55, 0.42, film) + film * 0.62, 0.0, 1.0);
	COLOR = vec4(max(mix(behind, white, cover), behind + white * cover * 0.22), 1.0);
}
