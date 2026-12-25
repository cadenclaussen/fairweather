// Bare earth where a bear has dug: 1 in front of a den and on its walls, 0 elsewhere. Used by the ground and by all that grows on it.
uniform vec4 den_at[3]; // x and z of the mouth, and which way it goes in (scripts/den.gd)
float dug(vec2 p, float rough) {
	float most = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 d = p - den_at[i].xy;
		if (dot(d, d) > 100.0 || den_at[i].zw == vec2(0.0)) continue;
		float s = dot(d, den_at[i].zw), c = d.x * -den_at[i].w + d.y * den_at[i].z;
		float far = length(vec2(c / 2.3, (s + 2.8) / 4.6)) + (rough - 0.5) * 0.7;
		most = max(most, (1.0 - smoothstep(0.78, 1.02, far)) * (1.0 - smoothstep(0.30, 0.55, s)));
	}
	return most;
}
