// How the rope bridge hangs (scripts/bridge.gd, whose `line()`, `spot()` and `sway()` are the same curves).
// Its mesh is made flat: x across, y over the line of the ropes, z = -s along it. UV2.y is the s a point belongs to.
// COLOR.b is 0.5 for the hand rope and net that still hold: they stay upright. Parts of the loose rail have COLOR.b = 1 and UV2.x, how far they are from the loose foot rope along the net.
uniform float mend = 0.0; // 0: both ropes of the west side have parted at the near end, and the deck hangs from the east side. 1: it is level. It turns at his end first
uniform float railed = 0.0; // the same for the west hand rope: it hangs below the deck until he ties it
uniform float len = 63.7;
uniform float rise = -3.4;
uniform float sag = 3.2;
uniform float shiver = 0.0; // how much the planks swing after a pull
uniform float beat = 0.0; // and where they are in that
uniform vec4 him = vec4(30.0, 0.0, 0.0, 0.0); // where he walks: s, how deep it gives under him, how far it swings aside, and how much it rolls
const float HALF = 0.48;
const float WAVE = 1.3;
float snow(float s) { // the slope under his end, as far as the cliff
	return -0.085 - 0.665 * s - 6.0 * max(0.0, s - 4.0);
}
vec2 sway(float f, float x) {
	float h = him.x / len, a = f / h, b = (1.0 - f) / (1.0 - h);
	float dip = max(0.0, (a + b - sqrt((a - b) * (a - b) + 0.006)) * 0.5);
	float free = smoothstep(0.022, 0.085, f) * smoothstep(0.022, 0.085, 1.0 - f);
	return vec2(him.z * sin(3.14159 * f), him.w * x * dip - him.y * dip) * free;
}
void hang(inout vec3 p, inout vec3 n, inout vec3 t, inout vec3 b, vec2 at, float rail) {
	float s = at.y, f = s / len;
	float hung = 1.0 - smoothstep(len - 9.0, len - 0.5, s);
	float free = hung * (1.0 - smoothstep(0.0, 1.0, mend * (1.0 + WAVE) - WAVE * f));
	float stir = shiver * sin(s * 0.42 - beat) * hung * exp(-s * 0.03);
	float a = 1.46 + 0.10 * sin(s * 0.83) + 0.07 * sin(s * 2.1 + 1.0);
	vec2 line = vec2(HALF, rise * f - 4.0 * (sag + 0.5 * (1.0 - mend)) * f * (1.0 - f));
	// near his end it lies on the snow
	float over = (line.y - snow(s)) / (2.0 * HALF);
	if (over < 1.0) a = min(a, asin(max(over, 0.0)));
	a = a * free + stir * mix(0.35, 1.0, free);
	float r = hung * (1.0 - railed) * (3.05 + 0.16 * sin(s * 0.61 + 2.0) + 0.10 * sin(s * 1.7)) + stir * 0.8;
	float above = (line.y - sin(a) * 2.0 * HALF - snow(s)) / 1.11;
	if (above < 1.0 && railed < 0.5) r = min(r, acos(-max(above, 0.0)));
	vec2 across = vec2(-cos(a), -sin(a)), up = vec2(-sin(a), cos(a)), net = vec2(-sin(r), cos(r));
	p.z -= 0.17 * hung * (1.0 - clamp(mend / 0.75 - 0.3333, 0.0, 1.0)) * clamp((HALF - p.x) / (2.0 * HALF), 0.0, 1.0) * (rail > 0.25 && rail < 0.75 ? 0.0 : 1.0); // with nothing to pull it straight the loose side lies further out
	if (rail > 0.25 && rail < 0.75) {
		p.xy = line + vec2(p.x - HALF, p.y);
	} else {
		p.xy = line + across * (HALF - p.x) + up * p.y + net * at.x;
		float w = rail > 0.5 ? r : a;
		mat2 turn = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w)));
		n.xy = turn * n.xy; t.xy = turn * t.xy; b.xy = turn * b.xy;
	}
	p.xy += sway(f, p.x);
}
