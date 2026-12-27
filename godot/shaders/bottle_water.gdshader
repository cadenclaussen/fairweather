shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// The water in the sample bottle (scripts/bottle.gd). It ends at a level plane, and bends what is seen through it as a round lens does.
uniform vec3 top = vec3(0.0); // a place on its surface, in the world
uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform float pool = -1000.0;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float over = dot(wp - top, up);
	if (over > 0.0) discard;
	vec3 n = normalize(NORMAL);
	vec3 seen = textureLod(screen, SCREEN_UV - n.xy * vec2(0.055, 0.03), 2.5).rgb;
	vec3 blue = vec3(0.002, 0.17, 0.58);
	float edge = 1.0 - abs(dot(n, VIEW));
	float rim = smoothstep(-0.0022, -0.0004, over); // the water climbs a little up the wall
	vec3 through = min(seen, vec3(1.0)) * vec3(0.0, 0.050, 0.245) + blue * 0.03;
	if (!FRONT_FACING) { // from above one sees its surface, which is the far wall cut off by the plane
		through = min(seen, vec3(1.0)) * vec3(0.003, 0.11, 0.35) + blue * 0.05;
	}
	float under = smoothstep(0.004, -0.004, wp.y - pool);
	ALBEDO = blue * mix(0.10, 0.20, edge);
	EMISSION = through * mix(1.0, 0.72, edge) + vec3(0.25, 0.5, 0.6) * rim * 0.25 * length(seen);
	ALPHA = mix(0.97, 0.35, under);
	ROUGHNESS = 0.12;
	SPECULAR = 0.15;
}
