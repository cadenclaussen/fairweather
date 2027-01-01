shader_type canvas_item;
// His eyes fall shut (scripts/night.gd): two curved lids that meet a little below the middle, soft at the edge. `shut` runs from 0 to 1
uniform float shut = 0.0;
void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float bow = 0.16 * (1.0 - x * x) * (1.0 - shut * 0.8);
	float top = mix(-0.35, 0.60, shut) + 0.0 - bow, low = mix(1.28, 0.52, shut) + bow * 0.7;
	float soft = mix(0.22, 0.06, shut);
	float dark = max(smoothstep(top + soft, top - 0.02, UV.y), smoothstep(low - soft, low + 0.02, UV.y));
	COLOR = vec4(0.0, 0.0, 0.0, max(dark, smoothstep(0.93, 1.0, shut)));
}
