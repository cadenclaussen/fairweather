shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Columns are species/variants, rows are 45 degree views of the same mesh.
// See tools/tree_views.gd. The rear four directions mirror the front four.
uniform sampler2D views : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 detail_center;
uniform float block_size;
uniform float detail_radius;
#include "last_light.gdshaderinc"
#include "white.gdshaderinc"
varying vec3 shade;
varying vec3 lit_n;
varying float high;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec2 block = (floor(base.xz / block_size) + 0.5) * block_size;
	if (distance(block, detail_center) < detail_radius) {
		VERTEX = base;
	} else {
		vec3 eye = CAMERA_POSITION_WORLD - base;
		vec3 right = normalize(vec3(eye.z, 0.0, -eye.x) + vec3(0.00001, 0.0, 0.0));
		vec3 x = MODEL_MATRIX[0].xyz;
		vec3 z = MODEL_MATRIX[2].xyz;
		float angle = atan(dot(eye, x), dot(eye, z));
		float view = mod(floor(angle * (4.0 / PI) + 0.5), 8.0);
		float kind = INSTANCE_CUSTOM.x;
		if (kind > 7.5) kind -= 7.0;
		float screen_u = UV.x;
		float u = view < 4.0 ? UV.x : 1.0 - UV.x;
		// Crop transparent margins around shorter trees to reduce overdraw.
		vec2 size = vec2(1.0, 0.95);
		if (kind == 1.0 || kind == 2.0) size = vec2(0.66, 0.51);
		vec2 st = vec2(0.5, 1.0) + (vec2(u, UV.y) - vec2(0.5, 1.0)) * size;
		UV = (vec2(kind, mod(view, 4.0)) + st) / vec2(8.0, 4.0);
		VERTEX = base + right * (screen_u - 0.5) * size.x * 10.0 * length(x);
		VERTEX.y += (0.95 - st.y) * 20.0 * length(MODEL_MATRIX[1].xyz);
		NORMAL = normalize(right * ((u - 0.5) * 0.85) + vec3(0.0, 0.85, 0.0) + normalize(eye) * 0.45);
	}
	lit_n = NORMAL;
	high = VERTEX.y;
	shade = vec3(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.x);
}

void fragment() {
	// With fewer than eight texels across a tile whole saplings vanish.
	float lod = clamp(textureQueryLod(views, UV).x, 0.0, 5.0);
	vec4 tree = textureLod(views, UV, lod);
	ALPHA = tree.a;
	ALPHA_SCISSOR_THRESHOLD = 0.36;
	if (shade.z > 7.5 && tree.g > tree.r) {
		tree.rgb = vec3(0.95, 0.56, 0.12) * dot(tree.rgb, vec3(0.35, 0.5, 0.15)) * 4.2;
	}
	ALBEDO = mix(tree.rgb * shade.x, vec3(0.51,0.56,0.60), shade.y * smoothstep(0.035,0.17,tree.g));
	if (white > 0.0) {
		// what was light in the picture is what looks up
		bool gold = shade.z > 2.5;
		float lum = dot(tree.rgb, vec3(0.3, 0.6, 0.1));
		ALBEDO = mix(ALBEDO, SNOW * 0.72, white * (gold ? 0.28 : 0.56) * (gold ? smoothstep(0.10, 0.45, lum) : smoothstep(0.03, 0.16, lum)));
	}
	ROUGHNESS = 0.86;
	SPECULAR = 0.16;
	BACKLIGHT = ALBEDO * 0.35;
	EMISSION = last_light(ALBEDO, normalize(lit_n), high);
}
