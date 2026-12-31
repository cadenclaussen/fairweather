shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
// The column of smoke over a signal fire (scripts/pyre.gd). Each puff is lit as if it were round and lumpy, so that the sun gives the column a bright
// side and a dark one: from far off that is what makes it a column and not a haze.
uniform sampler2D sheet : filter_linear_mipmap;
uniform float amount = 1.0;
uniform float clock = 0.0;
uniform vec3 foot;
const vec2 GRID = vec2(8.0);
varying flat vec2 cell;
varying flat vec2 cell2;
varying flat float part;
varying flat vec2 turn;
varying vec3 up_;

void vertex() {
	mat4 to_eye = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	// it winds as it climbs
	float high = max(to_eye[3].y - foot.y - 3.0, 0.0);
	to_eye[3].xz += vec2(sin(high * 0.085 - clock * 0.23), cos(high * 0.063 - clock * 0.17)) * min(high * 0.045, 3.2);
	turn = vec2(cos(INSTANCE_CUSTOM.x), sin(INSTANCE_CUSTOM.x));
	float s = length(MODEL_MATRIX[0].xyz);
	vec2 q = vec2(turn.x * VERTEX.x - turn.y * VERTEX.y, turn.y * VERTEX.x + turn.x * VERTEX.y) * s;
	VERTEX = (inverse(MODEL_MATRIX) * (to_eye * vec4(q, 0.0, 1.0))).xyz;
	up_ = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float n = INSTANCE_CUSTOM.y * 55.0 + INSTANCE_CUSTOM.z * 64.0;
	part = fract(n);
	n = floor(n);
	cell = vec2(mod(n, 8.0), mod(floor(n / 8.0), 8.0));
	cell2 = vec2(mod(n + 1.0, 8.0), mod(floor((n + 1.0) / 8.0), 8.0));
}

vec2 look(vec2 uv) {
	uv = clamp(uv, 0.01, 0.99);
	return mix(texture(sheet, (cell + uv) / GRID).ra, texture(sheet, (cell2 + uv) / GRID).ra, part);
}

void fragment() {
	vec2 a = look(UV);
	float e = 0.045;
	vec2 slope = vec2(look(UV + vec2(e, 0.0)).x - look(UV - vec2(e, 0.0)).x, look(UV - vec2(0.0, e)).x - look(UV + vec2(0.0, e)).x);
	vec2 d = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	vec2 side = d * 0.95 - slope * 2.6;
	side = vec2(turn.x * side.x - turn.y * side.y, turn.y * side.x + turn.x * side.y);
	NORMAL = normalize(vec3(side, 0.62));
	ALBEDO = COLOR.rgb * mix(0.55, 1.22, smoothstep(0.12, 0.62, a.x));
	AO = mix(0.55, 1.0, dot(NORMAL, up_) * 0.5 + 0.5);
	AO_LIGHT_AFFECT = 0.0;
	ALPHA = clamp(a.y * smoothstep(1.0, 0.62, length(d)) * COLOR.a * amount, 0.0, 1.0) * smoothstep(0.7, 3.0, -VERTEX.z);
	ROUGHNESS = 1.0;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) { // some of it goes through
		float w = clamp(dot(NORMAL, LIGHT) * 0.62 + 0.38, 0.0, 1.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * w * w / PI;
	} else { // right above the flames the light is far stronger than smoke this thin can show
		vec3 l = LIGHT_COLOR * ATTENUATION * 0.32;
		DIFFUSE_LIGHT += l / (1.0 + max(l.r, max(l.g, l.b)) * 2.6);
	}
}
