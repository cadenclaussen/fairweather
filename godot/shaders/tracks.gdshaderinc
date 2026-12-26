// Footprints in the snow, drawn by scripts/tracks.gd: squares of ground, each a layer of one picture, used again as he walks on.
// 0.5 is untouched snow, less is pressed in, more is pushed up round the edge.
uniform sampler2DArray tracks_t : filter_linear_mipmap, repeat_disable;
uniform vec2 tracks_at = vec2(1e6); // the square he is in
const float SQUARE = 5.0; // metres
const float ROUND = 16.0; // squares each way
const float PIXELS = 256.0;
vec4 trodden(vec2 p) {
	vec2 q = floor(p / SQUARE), far = abs(q - tracks_at);
	if (max(far.x, far.y) > ROUND * 0.5 - 1.0) return vec4(0.0);
	vec2 at = mod(q, ROUND);
	float layer = at.x + at.y * ROUND, e = 1.6 / PIXELS;
	vec2 uv = (fract(p / SQUARE) * (PIXELS - 4.0) + 2.0) / PIXELS;
	float h = texture(tracks_t, vec3(uv, layer)).r;
	float x = texture(tracks_t, vec3(uv + vec2(e, 0.0), layer)).r - texture(tracks_t, vec3(uv - vec2(e, 0.0), layer)).r;
	float z = texture(tracks_t, vec3(uv + vec2(0.0, e), layer)).r - texture(tracks_t, vec3(uv - vec2(0.0, e), layer)).r;
	return vec4(clamp((0.49 - h) * 2.4, 0.0, 1.0), clamp((h - 0.51) * 4.0, 0.0, 1.0), -x * 4.2, -z * 4.2);
}
