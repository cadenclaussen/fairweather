shader_type spatial;
render_mode cull_disabled;
// Wren's clothes when he has been in the water (scripts/wade.gd): dark and shiny up to where it reached.
uniform vec4 colour : source_color = vec4(1.0);
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float bumpy = 1.0;
uniform float rough = 0.95;
uniform vec3 laid = vec3(1.0); // how often the picture is repeated
uniform float soaked = 0.0; // how wet it is, from 0 to 1
uniform float line = -1000.0; // up to this height (in the world) ...
uniform float cuff = 0.0; // ... or, on a sleeve, this far up from the hand, from 0 to 1
uniform float water = -1000.0; // how high it stands now: cloth under it drifts
uniform float hem = 0.0; // how far
uniform float sides = 0.0; // above 0 the picture is laid on from three sides, this many times a metre
uniform float thick = 0.0; // a glove is this much thicker than the hand
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying vec3 wn;
float rand(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(p), rand(p + vec2(1, 0)), f.x), mix(rand(p + vec2(0, 1)), rand(p + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	UV *= laid.xy;
	VERTEX += NORMAL * thick;
	op = VERTEX * sides;
	on = pow(abs(NORMAL), vec3(4.0));
	on /= on.x + on.y + on.z;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (hem > 0.0) {
		// the lower edge of the coat floats out a little and moves with the water
		float loose = smoothstep(-0.50, -0.90, VERTEX.y) * smoothstep(0.0, 0.25, water - wp.y);
		float a = atan(VERTEX.z - 0.115, VERTEX.x);
		VERTEX.xz += normalize(NORMAL.xz + vec2(1e-5)) * hem * loose * (0.65 + 0.35 * sin(a * 3.0 + TIME * 1.3) + 0.25 * sin(a * 5.0 - TIME * 1.9));
		VERTEX.y += hem * loose * 0.8;
	}
}
void fragment() {
	vec3 c = colour.rgb, skin = vec3(0.5, 0.5, 1.0);
	if (sides > 0.0) {
		c *= texture(picture, op.zy).rgb * on.x + texture(picture, op.xz).rgb * on.y + texture(picture, op.xy).rgb * on.z;
		skin = texture(bumps, op.zy).rgb * on.x + texture(bumps, op.xz).rgb * on.y + texture(bumps, op.xy).rgb * on.z;
	} else {
		c *= texture(picture, UV).rgb;
		skin = texture(bumps, UV).rgb;
	}
	float uneven = soft(sides > 0.0 ? op.xy * 4.0 + op.z * 3.0 : UV / laid.xy * vec2(26.0, 9.0)) - 0.5;
	float wet = max(smoothstep(0.045, -0.035, wp.y - line + uneven * 0.07) * step(-999.0, line), cuff > 0.0 ? smoothstep(0.05, -0.04, UV.y / laid.y - cuff + uneven * 0.09) : 0.0) * soaked;
	if (thick > 0.0) wet = soaked;
	ALBEDO = c * mix(1.0, thick > 0.0 ? 0.66 : 0.45, wet);
	// the water is full of fine chalk: what is in it takes on its colour within a hand's breadth
	float under = water - wp.y;
	ALBEDO = mix(ALBEDO, vec3(0.115, 0.300, 0.300), 0.36 * (1.0 - exp(-max(under, 0.0) * 9.0)));
	ROUGHNESS = mix(rough, thick > 0.0 ? 0.52 : 0.60, wet);
	SPECULAR = 0.5;
	NORMAL_MAP = skin;
	NORMAL_MAP_DEPTH = bumpy * mix(1.0, 0.6, wet);
	// a thin bright line where the water's skin touches him
	float lean = max(sqrt(max(0.0, 1.0 - wn.y * wn.y)), 0.12); // as wide on an arm that lies flat as on a leg that stands
	ALBEDO = mix(ALBEDO, vec3(0.45, 0.58, 0.58), 0.42 * smoothstep(0.0030, 0.0008, abs(under / lean + 0.002)));
}
