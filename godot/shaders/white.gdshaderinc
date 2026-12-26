// The fresh snow of the Day 4 storm, the same on everything. `white` is 0 on Days 1 to 3 and 1 afterwards (wreck_night.gd).
global uniform float white;
const vec3 SNOW = vec3(0.80, 0.84, 0.90);
// Soft lumps about a metre wide, from 0 to 1, for things without a noise picture
float clumps(vec3 p) { return 0.5 + 0.25 * (sin(p.x * 1.9 + sin(p.z * 1.5 + p.y) * 1.4) + sin(p.y * 2.3 + sin(p.x * 1.2 + p.z * 1.7) * 1.3)); }
// How much snow lies on a face that looks this way: `n` is its normal in the world, `rough` a noise from 0 to 1
float laid(vec3 n, float rough) { return white * smoothstep(0.30, 0.62, n.y + (rough - 0.5) * 0.55); }
