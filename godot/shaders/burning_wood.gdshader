shader_type spatial;
// A branch or a lump of charcoal in the fire. `burnt` turns it to char from the middle of the fire outwards, and `heat` makes the cracks glow.
uniform sampler2D colour_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_t : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec3 middle; // the middle of the fire, on the ground
uniform float reach = 0.42; // how far from the middle the wood is burnt
uniform float burnt : hint_range(0.0, 1.0) = 0.0;
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float coal = 0.0; // 1 for charcoal, which has no bark
uniform float clock = 0.0;
varying vec3 wp;
varying float own;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(127.1, 311.7))) * 43758.5);
}

void fragment() {
	float a = texture(noise_t, (wp.xz + wp.y * vec2(0.7, 0.4)) * 1.7).r, b = texture(noise_t, (wp.zy + wp.x * vec2(0.3, 0.8)) * 6.0 + own).r;
	float far = length(vec3(wp.x, wp.y * 0.6 + middle.y * 0.4, wp.z) - middle) + (a - 0.5) * 0.18;
	float black = smoothstep(reach, reach * 0.72, far) * burnt;
	vec3 bark = texture(colour_t, UV).rgb;
	float ash = smoothstep(0.55, 0.75, b) * smoothstep(0.4, 1.0, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y) * burnt;
	vec3 charred = mix(vec3(0.007, 0.006, 0.006), vec3(0.16, 0.155, 0.15), ash * mix(0.6, 0.25, coal));
	if (coal > 0.5) NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX))); // flat, broken faces
	ALBEDO = mix(bark * (1.0 - coal), charred, max(black, coal));
	NORMAL_MAP = texture(normal_t, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 - coal;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	// the glow breathes, as draughts pass through the fire
	float breath = 0.72 + 0.28 * sin(clock * 1.7 + own * 40.0 + a * 9.0) * sin(clock * 0.9 + own * 17.0);
	float crack = 1.0 - smoothstep(0.0, 0.10, abs(b - 0.5));
	float inside = smoothstep(reach * 0.95, reach * 0.25, far);
	float g = heat * inside * breath * mix(crack * 0.9 + smoothstep(0.5, 0.2, b) * 0.35, smoothstep(0.85, 0.25, b), coal);
	EMISSION = mix(vec3(1.0, 0.05, 0.002), vec3(1.0, 0.24, 0.02), g) * g * g * 3.2;
}
