shader_type spatial;
// Old hemp rope, three strands laid round each other. UV.x runs round it, UV.y along it in metres. COLOR.g: a tenth of its thickness in cm, COLOR.r: snow
#include "white.gdshaderinc"
#include "bridge.gdshaderinc"
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float hangs = 0.0;
uniform vec3 colour = vec3(0.235, 0.195, 0.140);
varying vec3 wn;
varying vec3 wp;
void vertex() {
	if (hangs > 0.5) hang(VERTEX, NORMAL, TANGENT, BINORMAL, UV2, COLOR.b);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float thick = max(COLOR.g * 0.1, 0.004);
	float turn = UV.x * 3.0 + UV.y / (thick * 2.3);
	float f = fract(turn) - 0.5;
	float seen = 1.0 - smoothstep(0.2, 0.7, fwidth(turn));
	float yarn = fract(UV.x * 18.0 - UV.y / (thick * 0.55)) - 0.5;
	float fine = 1.0 - smoothstep(0.2, 0.6, fwidth(UV.x * 18.0 - UV.y / (thick * 0.55)));
	float gap = mix(0.72, 1.0 - 0.70 * smoothstep(0.28, 0.50, abs(f)), seen) * (1.0 - 0.28 * smoothstep(0.2, 0.5, abs(yarn)) * fine);
	float worn = texture(noise_t, vec2(UV.y * 0.55, UV.x * 0.3) + wp.xz * 0.05).r;
	vec3 c = mix(colour, vec3(0.30, 0.285, 0.255), smoothstep(0.35, 0.75, worn)) * gap * mix(0.8, 1.15, worn);
	float lie = white * COLOR.r * 0.72 * smoothstep(0.62, 0.95, normalize(wn).y + (worn - 0.5) * 1.3);
	ALBEDO = mix(c, SNOW, lie * mix(0.75, 1.0, gap));
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	NORMAL = normalize(NORMAL + (TANGENT * 0.9 + BINORMAL * 0.35) * f * 1.1 * seen * (1.0 - lie * 0.6) + TANGENT * yarn * 0.35 * fine);
}
