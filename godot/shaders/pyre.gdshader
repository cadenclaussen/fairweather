shader_type spatial;
// The wood and stones of a signal fire (scripts/pyre.gd). The fire spreads from `seat`, where he lights it: snow melts ahead of it out to `melt`
// metres, and wood is black inside `burnt` metres. `heat` lets the cracks glow, and `ash` turns what looks up grey.
#include "white.gdshaderinc"
uniform sampler2D colour_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_t : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 colour : source_color = vec3(1.0);
uniform vec3 seat;
uniform float melt = 0.0;
uniform float burnt = 0.0;
uniform float heat = 0.0;
uniform float ash = 0.0;
uniform float clock = 0.0;
uniform float wood = 1.0; // 0 for stone, which only gets sooty
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(colour_t, UV).rgb * colour;
	vec3 map = texture(normal_t, UV).rgb;
	vec3 bent = vec3(map.xy * 2.0 - 1.0, 0.0);
	bent.z = sqrt(max(0.0, 1.0 - dot(bent.xy, bent.xy)));
	vec3 n = normalize(TANGENT * bent.x + BINORMAL * bent.y + NORMAL * bent.z);
	vec3 flat_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(mix(NORMAL, n, 0.22), 0.0)).xyz);
	float lumps = texture(noise_t, wp.xz * 0.9 + wp.y * 0.4).r, fine = texture(noise_t, wp.xz * 6.0 + wp.y * 2.0).r;
	float b = texture(noise_t, wp.zy * 4.6 + wp.x * vec2(0.9, 0.7)).r;
	// fire climbs faster than it creeps sideways
	vec3 way = wp - seat;
	way.y *= way.y > 0.0 ? 0.62 : 1.0;
	float far = length(way) + (lumps - 0.5) * 0.55 + (b - 0.5) * 0.25;
	float black = smoothstep(burnt, burnt - 0.30, far) * step(0.001, burnt);
	float thaw = smoothstep(melt, melt - 0.35, far) * step(0.001, melt);
	float snow = white * smoothstep(0.40, 0.52, world_n.y + (lumps - 0.5) * 0.42 + (fine - 0.5) * 0.14 - thaw * 1.4);
	// behind the lid it has stayed dry
	vec3 in_ = (wp - seat) * vec3(1.0, 0.62, 1.0);
	snow *= smoothstep(0.36, 0.50, length(in_) + (lumps - 0.5) * 0.10);
	vec2 q = texture(snow_n, wp.xz * 0.7).xy * 2.0 - 1.0;
	vec3 snow_nw = normalize(mix(flat_n, vec3(0.0, 1.0, 0.0), 0.35) + vec3(q.x, 0.0, -q.y) * 0.45);
	float wet = thaw * (1.0 - black);
	c *= mix(1.0, 0.55, wet);
	float grey = ash * smoothstep(0.35, 0.65, b) * smoothstep(0.1, 0.8, world_n.y);
	vec3 coal = mix(mix(vec3(0.010, 0.008, 0.007), vec3(0.030, 0.027, 0.025), smoothstep(0.4, 0.7, fine)), vec3(0.24, 0.23, 0.22), grey);
	c = mix(c, mix(c * 0.22, coal, wood), black);
	ALBEDO = mix(c, SNOW * mix(0.92, 1.03, fine), snow);
	ROUGHNESS = mix(mix(0.93, 0.45, wet), 0.6, snow);
	SPECULAR = 0.35;
	NORMAL = normalize(mix(n, (VIEW_MATRIX * vec4(snow_nw, 0.0)).xyz, snow));
	// a bright rim where it has just caught, and cracks that breathe behind it
	float own = fract(sin(dot(floor(wp.xz * 2.0), vec2(127.1, 311.7))) * 43758.5);
	float breath = 0.74 + 0.26 * sin(clock * 1.7 + own * 40.0 + lumps * 9.0) * sin(clock * 0.9 + own * 17.0);
	float crack = 1.0 - smoothstep(0.0, 0.11, abs(b - 0.5));
	float rim = smoothstep(burnt - 0.42, burnt - 0.16, far) * black;
	// deepest underneath and in the middle, where the heat stays; the outside is black
	float inside = black * smoothstep(0.35, -0.75, world_n.y) * smoothstep(1.25, 0.45, length((wp - seat).xz));
	float patch_ = smoothstep(0.40, 0.66, lumps + (fine - 0.5) * 0.2);
	float g = wood * heat * breath * max(rim * 0.8, max(inside * (0.45 + 0.55 * crack), black * crack * patch_ * 0.62));
	EMISSION = mix(vec3(1.0, 0.05, 0.002), vec3(1.0, 0.24, 0.02), g) * g * g * 3.6;
}
