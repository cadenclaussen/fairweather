/* Fairweather: Day 1 prototype. Plain script, so index.html opens with a double-click. */
(() => {
'use strict';
const $ = id => document.getElementById(id);
const V3 = THREE.Vector3;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };

/* ---------- tuning: change these to rebalance the game ---------- */
const CFG = {
  secondsPerHour: 60,      // real seconds per in-game hour
  startHour: 16.5, dawn: 30.5,
  walk: 3.7, run: 6.6, jump: 4.6, gravity: 14,
  fireCost: 5, fireStart: 3, logHours: 1.25, fireMax: 10, maxWood: 14,
  slideSlope: 1.25,        // rise/run where you lose your footing
  snowline: 122, bounds: 860,
};

/* ---------- seeded random and noise ---------- */
let seed = 7;
const rnd = () => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const hash = (x, y) => { let h = Math.imul(x, 374761393) + Math.imul(y, 668265263) | 0; h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; };
const noise = (x, y) => {
  const xi = Math.floor(x), yi = Math.floor(y), a = x - xi, b = y - yi;
  const u = a * a * (3 - 2 * a), v = b * b * (3 - 2 * b);
  return lerp(lerp(hash(xi, yi), hash(xi + 1, yi), u), lerp(hash(xi, yi + 1), hash(xi + 1, yi + 1), u), v) * 2 - 1;
};
const fbm = (x, y, o = 4) => { let s = 0, a = .5; for (let i = 0; i < o; i++) { s += a * noise(x, y); x = x * 2.03 + 17; y = y * 2.03 - 9; a *= .5; } return s; };

/* ---------- terrain ---------- */
const PEAKS = [0, 1, 2, 3, 4].map(i => {
  const a = i * Math.PI * 2 / 5 + [0, .1, 0, -.08, .06][i], r = [540, 560, 540, 580, 550][i];
  return { x: Math.cos(a) * r, z: Math.sin(a) * r, h: [235, 285, 245, 265, 225][i], s: [185, 200, 185, 195, 180][i] };
});
const onRay = (i, r) => { const l = Math.hypot(PEAKS[i].x, PEAKS[i].z); return { x: PEAKS[i].x / l * r, z: PEAKS[i].z / l * r }; };
const CRASH = onRay(0, 290), CAMP = onRay(2, 312);
function rawHeight(x, z) {
  const r = Math.hypot(x, z);
  let h = 5 + smooth(120, 420, r) * 16 + fbm(x * .012, z * .012) * 9;
  let m = 0;
  for (const p of PEAKS) { const d = Math.hypot(x - p.x, z - p.z); const g = Math.exp(-(d * d) / (p.s * p.s)); m += p.h * g; }
  const ridge = 1 - Math.abs(fbm(x * .006 + 40, z * .006)) * 2;
  h += m * (.8 + ridge * .22) + fbm(x * .03, z * .03, 3) * m * .09;
  const lake = smooth(88, 140, r + fbm(x * .015 + 9, z * .015) * 34);
  return lerp(-8, h, lake);
}
for (const s of [CRASH, CAMP]) s.y = rawHeight(s.x, s.z);
function shaped(x, z) {
  let h = rawHeight(x, z);
  for (const s of [CRASH, CAMP]) h = lerp(s.y, h, smooth(8, 52, Math.hypot(x - s.x, z - s.z)));
  return h;
}
const SIZE = 2400, SEG = 360, CELL = SIZE / SEG, N = SEG + 1;
const H = new Float32Array(N * N);
for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) H[j * N + i] = shaped(i * CELL - SIZE / 2, j * CELL - SIZE / 2);
// Matches the triangles the mesh draws, so feet never float or sink.
function terrain(x, z) {
  const gx = clamp((x + SIZE / 2) / CELL, 0, SEG - .001), gz = clamp((z + SIZE / 2) / CELL, 0, SEG - .001);
  const i = gx | 0, j = gz | 0, u = gx - i, v = gz - j, k = j * N + i;
  const a = H[k], d = H[k + 1], b = H[k + N], c = H[k + N + 1];
  return u + v <= 1 ? a + u * (d - a) + v * (b - a) : c + (1 - u) * (b - c) + (1 - v) * (d - c);
}
const ground = (x, z) => Math.max(terrain(x, z), 0);           // the frozen lake is at 0
const grad = (x, z) => ({ x: (ground(x + 2, z) - ground(x - 2, z)) / 4, z: (ground(x, z + 2) - ground(x, z - 2)) / 4 });

/* ---------- renderer and helpers ---------- */
const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(Math.min(devicePixelRatio, 1.75));
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
document.body.prepend(renderer.domElement);
const scene = new THREE.Scene();
scene.fog = new THREE.FogExp2(0xffffff, .00115);
const camera = new THREE.PerspectiveCamera(72, 1, .08, 4200);
camera.rotation.order = 'YXZ';
scene.add(camera);
const resize = () => { renderer.setSize(innerWidth, innerHeight); camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix(); };
addEventListener('resize', resize); resize();

const MAT = new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true });
const C = c => new THREE.Color(c);
// Joins coloured primitives into one geometry: [geometry, colour, position, rotation, scale]
function build(parts) {
  const pos = [], nor = [], col = [];
  for (const [g, color, p = [0, 0, 0], r = [0, 0, 0], s = [1, 1, 1]] of parts) {
    const q = g.index ? g.toNonIndexed() : g.clone();
    q.applyMatrix4(new THREE.Matrix4().compose(new V3(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r)), new V3(...s)));
    const c = C(color);
    pos.push(...q.attributes.position.array); nor.push(...q.attributes.normal.array);
    for (let i = 0; i < q.attributes.position.count; i++) col.push(c.r, c.g, c.b);
  }
  const out = new THREE.BufferGeometry();
  out.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  out.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  out.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  return out;
}
const box = (x, y, z) => new THREE.BoxGeometry(x, y, z);
const cyl = (a, b, h, n = 7) => new THREE.CylinderGeometry(a, b, h, n);
const cone = (r, h, n = 7) => new THREE.ConeGeometry(r, h, n);
const ball = (r, d = 0) => new THREE.IcosahedronGeometry(r, d);
function put(parts, x, z, ry = 0, dy = 0) {
  const m = new THREE.Mesh(build(parts), MAT);
  m.position.set(x, ground(x, z) + dy, z); m.rotation.y = ry; m.castShadow = m.receiveShadow = true; scene.add(m); return m;
}

{ // ground mesh, coloured by height and slope
  const g = new THREE.PlaneGeometry(SIZE, SIZE, SEG, SEG); g.rotateX(-Math.PI / 2);
  const p = g.attributes.position, col = new Float32Array(p.count * 3);
  const grass = C('#86904f'), gold = C('#b59d58'), floor = C('#667048'), rock = C('#6d6964'), snow = C('#eef3fa'), sand = C('#8b8371'), c = new THREE.Color();
  for (let k = 0; k < p.count; k++) {
    const x = p.getX(k), z = p.getZ(k), h = H[k]; p.setY(k, h);
    const e = grad(x, z), s = Math.hypot(e.x, e.z), n = noise(x * .05, z * .05);
    c.copy(grass).lerp(gold, smooth(-.4, .8, fbm(x * .02, z * .02) * 2)).lerp(floor, smooth(20, 60, h + n * 14));
    c.lerp(rock, smooth(.85, 1.25, s + n * .12)).lerp(snow, smooth(CFG.snowline - 14, CFG.snowline + 14, h + n * 16) * (1 - smooth(1.25, 1.8, s) * .8));
    if (h < 2.5) c.lerp(sand, smooth(2.5, .5, h) || (h < .5 ? 1 : 0));
    c.multiplyScalar(.93 + hash(k, 3) * .14); c.toArray(col, k * 3);
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  const m = new THREE.Mesh(g, MAT); m.receiveShadow = true; scene.add(m);
  const ice = new THREE.Mesh(new THREE.CircleGeometry(190, 48).rotateX(-Math.PI / 2), new THREE.MeshPhongMaterial({ color: '#a9c9da', shininess: 90, specular: '#8a7a66' }));
  ice.receiveShadow = true; scene.add(ice);
}

/* ---------- forest, in chunks so off-screen parts are skipped ---------- */
const chunks = [], solids = new Map();
const key = (x, z) => Math.floor(x / 8) + ',' + Math.floor(z / 8);
const addSolid = (x, z, r) => { const k = key(x, z); solids.has(k) || solids.set(k, []); solids.get(k).push({ x, z, r }); };
function scatter(geo, items, range = Infinity, shadow = true) {
  const cells = new Map(), S = 200;
  for (const it of items) { const k = Math.floor(it.x / S) + ',' + Math.floor(it.z / S); cells.has(k) || cells.set(k, []); cells.get(k).push(it); }
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler();
  for (const [k, list] of cells) {
    const mesh = new THREE.InstancedMesh(geo, MAT, list.length);
    list.forEach((it, i) => {
      E.set(it.tx || 0, it.ry || 0, it.tz || 0); Q.setFromEuler(E);
      M.compose(new V3(it.x, it.y, it.z), Q, new V3(it.s, it.s * (it.sy || 1), it.s)); mesh.setMatrixAt(i, M);
      mesh.setColorAt(i, it.c || C('#fff')); it.mesh = mesh; it.i = i;
    });
    mesh.castShadow = shadow; mesh.receiveShadow = true; mesh.computeBoundingSphere(); scene.add(mesh);
    const [a, b] = k.split(',').map(Number); chunks.push({ mesh, x: (a + .5) * S, z: (b + .5) * S, range });
  }
}
const hide = it => { it.mesh.setMatrixAt(it.i, new THREE.Matrix4().makeScale(0, 0, 0)); it.mesh.instanceMatrix.needsUpdate = true; };
// keeps a gap in the trees so the distant light can be seen from the wreck
function clearing(x, z) {
  if (Math.hypot(x - CRASH.x, z - CRASH.z) < 17 || Math.hypot(x - CAMP.x, z - CAMP.z) < 11) return true;
  const dx = CAMP.x - CRASH.x, dz = CAMP.z - CRASH.z, l = Math.hypot(dx, dz), t = ((x - CRASH.x) * dx + (z - CRASH.z) * dz) / l;
  const off = Math.abs((x - CRASH.x) * dz - (z - CRASH.z) * dx) / l;
  return off < 9 && ((t > 0 && t < 75) || (t > l - 40 && t < l));
}
{
  const pine = build([
    [cyl(.13, .24, 2.4, 5), '#5a4332', [0, 1.1, 0]],
    [cone(1.75, 3.2), '#3f5f42', [0, 2.9, 0]], [cone(1.35, 2.8), '#4a6b48', [0, 4.6, 0], [0, .5, 0]], [cone(.9, 2.5), '#56784f', [0, 6.3, 0], [0, 1, 0]]]);
  const snowy = build([
    [cyl(.13, .24, 2.4, 5), '#5a4332', [0, 1.1, 0]],
    [cone(1.75, 3.2), '#47604f', [0, 2.9, 0]], [cone(1.35, 2.8), '#9db0b4', [0, 4.6, 0], [0, .5, 0]], [cone(.9, 2.5), '#e6edf2', [0, 6.3, 0], [0, 1, 0]]]);
  const birch = build([
    [cyl(.09, .15, 4.6, 5), '#d8d2c4', [0, 2.3, 0]],
    [ball(1.35), '#c9932f', [0, 5, 0], [0, 0, 0], [1, 1.35, 1]], [ball(.95), '#d9a63c', [.6, 4, .3]]]);
  const A = [], B = [], S = [];
  for (let n = 0; n < 60000 && A.length + B.length + S.length < 17000; n++) {
    const a = rnd() * 6.283, r = 95 + Math.pow(rnd(), .88) * 830, x = Math.cos(a) * r, z = Math.sin(a) * r, h = terrain(x, z);
    if (h < 2.2 || h > 168 || clearing(x, z)) continue;
    const e = grad(x, z); if (Math.hypot(e.x, e.z) > 1.15) continue;
    if (rnd() > .28 + smooth(-.25, .25, fbm(x * .013 + 5, z * .013)) * .8 - smooth(100, 168, h) * .55) continue;
    const s = .75 + rnd() * .75, tint = .82 + rnd() * .36;
    const it = { x, y: h - .15, z, s, sy: .9 + rnd() * .35, ry: rnd() * 6.28, tx: (rnd() - .5) * .07, tz: (rnd() - .5) * .07, c: new THREE.Color(tint, tint, tint) };
    (h + noise(x * .05, z * .05) * 14 > 104 ? S : (noise(x * .02 + 70, z * .02) > .32 && h < 60 ? B : A)).push(it);
    addSolid(x, z, .3 * s + .3);
  }
  scatter(pine, A); scatter(birch, B); scatter(snowy, S);
  const rocks = [], tufts = [];
  for (let n = 0; n < 1100; n++) {
    const a = rnd() * 6.283, r = 80 + rnd() * 760, x = Math.cos(a) * r, z = Math.sin(a) * r, h = ground(x, z); if (h < .3 || clearing(x, z)) continue;
    const s = .3 + Math.pow(rnd(), 3) * 2.6; rocks.push({ x, y: h + s * .1, z, s, sy: .7, ry: rnd() * 6, tx: rnd(), c: h > CFG.snowline ? C('#fff') : C('#c9c4bc') });
    if (s > .8) addSolid(x, z, s * .85 + .3);
  }
  scatter(build([[ball(1), '#8a8781']]), rocks);
  for (let n = 0; n < 26000; n++) {
    const a = rnd() * 6.283, r = 90 + rnd() * 380, x = Math.cos(a) * r, z = Math.sin(a) * r, h = terrain(x, z); if (h < 1.2 || h > 105) continue;
    const t = .7 + rnd() * .5; tufts.push({ x, y: h, z, s: .6 + rnd() * .8, ry: rnd() * 6, c: new THREE.Color(t, t, t * .8) });
  }
  scatter(build([[cone(.05, .5, 3), '#98924e', [0, .22, 0], [.2, 0, .15]], [cone(.05, .42, 3), '#7d8443', [.12, .18, .05], [0, 0, -.35]], [cone(.05, .38, 3), '#aa9a55', [-.1, .16, .08], [.3, 0, .35]]]), tufts, 190, false);
}

/* ---------- sky ---------- */
const PAL = { night: ['#060b1c', '#14213d'], dusk: ['#33477f', '#f0935c'], day: ['#3f7fc6', '#cbdde8'] };
for (const k in PAL) PAL[k] = PAL[k].map(C);
const skyU = { top: { value: C('#000') }, bot: { value: C('#000') }, sun: { value: new V3(0, 1, 0) }, glow: { value: C('#fff') } };
const sky = new THREE.Mesh(new THREE.SphereGeometry(3000, 24, 16), new THREE.ShaderMaterial({
  uniforms: skyU, side: THREE.BackSide, depthWrite: false, fog: false,
  vertexShader: 'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: `varying vec3 d;uniform vec3 top,bot,sun,glow;void main(){vec3 n=normalize(d);
    vec3 c=mix(bot,top,pow(smoothstep(-.02,.75,n.y),.62));float s=max(dot(n,sun),0.);
    c+=glow*(pow(s,6.)*.28+pow(s,60.)*.45+smoothstep(.9994,.9997,s)*5.);
    gl_FragColor=vec4(c,1.);
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
  }`
}));
sky.renderOrder = -2; scene.add(sky);
const dot = (() => { const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'), r = g.createRadialGradient(32, 32, 0, 32, 32, 32); r.addColorStop(0, '#fff'); r.addColorStop(.25, 'rgba(255,255,255,.6)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); return new THREE.CanvasTexture(c); })();
function points(n, f, o) { const a = []; for (let i = 0; i < n; i++) a.push(...f()); const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(a, 3)); const p = new THREE.Points(g, new THREE.PointsMaterial({ map: dot, transparent: true, depthWrite: false, ...o })); p.frustumCulled = false; scene.add(p); return p; }
const stars = points(2600, () => { const band = rnd() < .45, v = new V3(rnd() - .5, rnd() - .5, rnd() - .5).normalize(); if (band) { v.y = v.x * .8 + (rnd() - .5) * .3; v.normalize(); } v.y = Math.abs(v.y); return v.multiplyScalar(2800).toArray(); }, { size: 3.4, sizeAttenuation: false, fog: false, blending: THREE.AdditiveBlending });
const moon = new THREE.Sprite(new THREE.SpriteMaterial({ map: dot, color: '#dfe8ff', fog: false, depthWrite: false, transparent: true })); moon.scale.setScalar(260); scene.add(moon);
const flakes = points(900, () => [rnd() * 40, rnd() * 24, rnd() * 40], { size: .09, color: '#fff' });
const sunLight = new THREE.DirectionalLight('#fff', 3); sunLight.castShadow = true;
sunLight.shadow.mapSize.set(2048, 2048); sunLight.shadow.bias = -.0006; sunLight.shadow.normalBias = .12;
Object.assign(sunLight.shadow.camera, { left: -80, right: 80, top: 80, bottom: -80, near: 10, far: 700 });
scene.add(sunLight, sunLight.target);
const hemi = new THREE.HemisphereLight('#fff', '#fff', 1); scene.add(hemi);
const sunDir = new V3();
function updateSky(hour) {
  const a = (hour - 6) / 12 * Math.PI, e = Math.sin(a);
  sunDir.set(Math.cos(a), e, .35).normalize();
  const nk = 1 - smooth(-.28, .0, e), dk = smooth(.0, .42, e);
  const mixc = (i, t) => t.copy(PAL.dusk[i]).lerp(PAL.day[i], dk).lerp(PAL.night[i], nk);
  mixc(0, skyU.top.value); mixc(1, skyU.bot.value);
  skyU.sun.value.copy(sunDir); skyU.glow.value.set('#ffb066').multiplyScalar(1 - nk);
  scene.fog.color.copy(skyU.bot.value);
  stars.material.opacity = nk; moon.material.opacity = nk;
  moon.position.set(-sunDir.x, Math.max(.35, -sunDir.y), -.55).normalize().multiplyScalar(2700).add(camera.position);
  const day = e > -.04, dir = day ? sunDir : moon.position.clone().sub(camera.position).normalize();
  sunLight.color.set(day ? '#ff9a55' : '#8fb0ff'); if (day) sunLight.color.lerp(C('#fff1da'), dk);
  sunLight.intensity = day ? 4 * smooth(-.04, .16, e) : .75 * smooth(-.04, -.25, e) || (day ? 0 : .75 * (1 - smooth(-.25, -.04, e)));
  const f = 4, tx = Math.round(P.pos.x / f) * f, tz = Math.round(P.pos.z / f) * f;
  sunLight.target.position.set(tx, P.pos.y, tz); sunLight.position.copy(dir); sunLight.position.y = Math.max(sunLight.position.y, .12);
  sunLight.position.multiplyScalar(320).add(sunLight.target.position);
  hemi.color.copy(skyU.top.value).lerp(skyU.bot.value, .45); hemi.groundColor.set('#5b5140');
  hemi.intensity = lerp(2.2, 3.1, dk) + nk * 2.6; hemi.groundColor.multiplyScalar(1 - nk * .93);
  renderer.toneMappingExposure = 1.05;
}

/* ---------- places and props ---------- */
const up = { x: PEAKS[0].x - CRASH.x, z: PEAKS[0].z - CRASH.z }, ul = Math.hypot(up.x, up.z); up.x /= ul; up.z /= ul;
const at = (f, s) => ({ x: CRASH.x + up.x * f - up.z * s, z: CRASH.z + up.z * f + up.x * s }); // f = uphill, s = sideways
const heliAt = at(3, 0);
const heli = put([
  [ball(1, 2), '#c8452f', [0, 1.35, 0], [0, 0, 0], [1.25, 1.2, 2.7]],
  [ball(1, 1), '#22313d', [0, 1.6, 1.25], [0, 0, 0], [1.12, .9, 1.45]],
  [box(2.5, .3, 3.1), '#efe7d6', [0, .85, -.2]],
  [box(1.1, .6, 1.9), '#8d918f', [0, 2.75, -.4]],
  [cyl(.12, .12, .8), '#444', [0, 3.2, -.4]],
  [box(.3, .06, 5.2), '#2c2d2f', [.5, 3.5, 1.9], [.22, .3, .1]], [box(.3, .06, 2.2), '#2c2d2f', [-1.2, 3.3, -1.1], [-.3, .9, .25]],
  [cyl(.32, .6, 1.7), '#c8452f', [0, 1.8, -2.7], [1.57, 0, 0]],
  [cyl(.06, .06, 3.8), '#777', [1.25, .1, 0], [1.57, 0, 0]], [cyl(.06, .06, 2.8), '#777', [-1.6, .5, .3], [1.3, .3, 0]],
  [box(.06, 1.3, 1), '#1b1d20', [1.28, 1.35, .1]],
], heliAt.x, heliAt.z, .3, -.15);
heli.rotation.z = .16;
for (const [f, s] of [[3, 0], [2.5, -1.7], [3.5, 1.7]]) { const p = at(f, s); addSolid(p.x, p.z, 1.75); }
const tailAt = at(62, 14);
put([
  [cyl(.22, .5, 5), '#c8452f', [0, .7, 0], [1.45, 0, 0]], [box(.12, 1.9, 1), '#efe7d6', [0, 1.5, -2.3], [.3, 0, 0]], [box(.07, 1.9, .16), '#2c2d2f', [.25, 1.5, -2.5], [.7, 0, 0]], [box(1.8, .08, .6), '#c8452f', [0, .9, -1.6]],
], tailAt.x, tailAt.z, .5); addSolid(tailAt.x, tailAt.z, .9);
for (let i = 0; i < 15; i++) { const t = i / 14, p = at(9 + t * 50, t * 13 + (rnd() - .5) * 7), s = .3 + rnd() * .7; put([[box(s, .05, s * .7), i % 3 ? '#c8452f' : '#efe7d6', [0, .08, 0], [rnd() * .5, 0, rnd() * .5]]], p.x, p.z, rnd() * 6); }
const medAt = at(59, 11.5);
const medkit = put([[box(.6, .36, .3), '#f4efe6', [0, .2, 0]], [box(.3, .08, .32), '#d2382c', [0, .2, 0]], [box(.08, .24, .32), '#d2382c', [0, .2, 0]]], medAt.x, medAt.z, .7);
const tomAt = at(.9, -.9);
const tomas = put([
  [new THREE.CapsuleGeometry(.24, .45, 3, 8), '#3d5a70', [0, .55, 0], [-.25, 0, 0]], [ball(.17, 2), '#c79475', [0, 1.1, -.06]], [ball(.18, 1), '#3a2b22', [0, 1.17, -.1], [0, 0, 0], [1, .75, 1]],
  [new THREE.CapsuleGeometry(.1, .75, 3, 6), '#2b2f38', [-.14, .15, .5], [1.5, 0, .1]], [new THREE.CapsuleGeometry(.1, .75, 3, 6), '#2b2f38', [.16, .15, .5], [1.5, 0, -.15]],
  [new THREE.CapsuleGeometry(.075, .45, 3, 6), '#3d5a70', [-.3, .55, .1], [-.6, 0, -.15]], [new THREE.CapsuleGeometry(.075, .45, 3, 6), '#3d5a70', [.24, .5, .2], [-1.1, 0, .5]],
], tomAt.x, tomAt.z, Math.atan2(-up.x, -up.z)); addSolid(tomAt.x, tomAt.z, .6);

const lamp = { x: CAMP.x, y: CAMP.y + 4.4, z: CAMP.z };
put([
  [cone(1.9, 1.8, 4), '#5d6a4a', [2.6, .85, 0], [0, .78, 0]], [cyl(.05, .07, 4.4, 5), '#5a4332', [0, 2.2, 0]], [box(.24, .34, .24), '#ffcf7a', [0, 4.3, 0]],
  [box(.9, .5, .55), '#6d5a3c', [-1.3, .25, .3]], [box(.62, .02, .42), '#efe4c8', [-1.3, .52, .3], [0, .2, 0]], [cyl(.45, .5, .1, 9), '#2b2725', [.3, .04, -1.9]],
], CAMP.x, CAMP.z, .3);
const camMap = { x: CAMP.x - 1.3 * Math.cos(.3) + .3 * Math.sin(.3), z: CAMP.z + 1.3 * Math.sin(.3) + .3 * Math.cos(.3) };
const light = new THREE.Sprite(new THREE.SpriteMaterial({ map: dot, color: '#ffc26b', fog: false, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending }));
light.position.set(lamp.x, lamp.y, lamp.z); scene.add(light);

const smoke = Array.from({ length: 12 }, (_, i) => { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: dot, color: '#3a3a3e', transparent: true, depthWrite: false })); s.t = i / 12; scene.add(s); return s; });

/* fallen branches and berry bushes */
const sticks = [], berries = [];
function spot(cx, cz, r0, r1) { for (let n = 0; n < 60; n++) { const a = rnd() * 6.283, r = lerp(r0, r1, rnd()), x = cx + Math.cos(a) * r, z = cz + Math.sin(a) * r, h = terrain(x, z), e = grad(x, z); if (h > 1.5 && h < 115 && Math.hypot(e.x, e.z) < .9) return { x, y: h, z }; } return { x: cx, y: ground(cx, cz), z: cz }; }
for (let i = 0; i < 230; i++) { const p = i < 70 ? spot(CRASH.x, CRASH.z, 11, 75) : spot(0, 0, 130, 430); sticks.push({ ...p, y: p.y + .06, s: 1, ry: rnd() * 6 }); }
scatter(build([[cyl(.06, .08, 1.7, 5), '#8a6a4a', [0, .05, 0], [0, 0, 1.57]], [cyl(.03, .04, .7, 4), '#9b7a56', [.3, .1, .2], [1.1, 0, .9]], [cyl(.05, .06, 1.2, 5), '#74583d', [0, .08, .16], [0, .4, 1.57]]]), sticks, 160);
for (let i = 0; i < 90; i++) { const p = i < 16 ? spot(CRASH.x, CRASH.z, 22, 95) : spot(0, 0, 140, 400); berries.push({ ...p, s: .8 + rnd() * .5, ry: rnd() * 6 }); }
const bush = [[ball(.55, 1), '#4d6a35', [0, .35, 0], [0, 0, 0], [1, .75, 1]], [ball(.4, 1), '#5b7a3c', [.4, .28, .2]]];
const fruit = Array.from({ length: 16 }, (_, i) => { const a = i * 2.4, y = .2 + (i % 5) * .11; return [ball(.055), '#d8283a', [Math.cos(a) * .55, y, Math.sin(a) * .55]]; });
scatter(build(bush), berries.map(b => ({ ...b })), 220); scatter(build(fruit), berries, 90, false);

/* ---------- fires ---------- */
const fires = [], fireLight = new THREE.PointLight('#ff8a3c', 0, 34, 1.5); scene.add(fireLight);
const flameMat = new THREE.MeshBasicMaterial({ color: '#ff9a3a', transparent: true, opacity: .8, blending: THREE.AdditiveBlending, depthWrite: false });
const fireGeo = build([...Array.from({ length: 9 }, (_, i) => [ball(.17), '#7d7a75', [Math.cos(i * .698) * .62, .07, Math.sin(i * .698) * .62]]), ...[0, 1, 2, 3].map(i => [cyl(.06, .08, .95, 5), '#4d3626', [0, .2, 0], [0, i * .8, 1.15]])]);
function makeFire(x, z) {
  const g = new THREE.Group(); g.position.set(x, ground(x, z), z); g.add(new THREE.Mesh(fireGeo, MAT));
  const fl = [[.34, 1.1, 0], [.24, .8, .16], [.22, .7, -.15]].map(([r, h, o]) => { const m = new THREE.Mesh(cone(r, h, 6), flameMat); m.position.set(o, h / 2 + .1, o * .6); m.h = h; g.add(m); return m; });
  scene.add(g); const f = { x, z, y: g.position.y, fuel: CFG.fireStart, fl }; fires.push(f); return f;
}
const nearFire = (p, r) => { let best = null, bd = r; for (const f of fires) { const d = Math.hypot(f.x - p.x, f.z - p.z); if (f.fuel > 0 && d < bd) { bd = d; best = f; } } return best; };

/* ---------- wolves ---------- */
const wolves = [0, 1].map(i => {
  const g = new THREE.Group(), body = new THREE.Mesh(build([
    [box(.36, .42, 1.05), '#5c5f66', [0, .78, 0]], [box(.42, .5, .45), '#6a6d74', [0, .82, .38]], [box(.27, .28, .34), '#5c5f66', [0, 1.05, .75]], [box(.14, .14, .26), '#3d4047', [0, .98, 1]],
    [cone(.07, .18, 4), '#3d4047', [.09, 1.26, .7]], [cone(.07, .18, 4), '#3d4047', [-.09, 1.26, .7]], [cone(.1, .65, 5), '#4a4d54', [0, .72, -.78], [-2.2, 0, 0]]]), MAT);
  body.castShadow = true; g.add(body);
  g.legs = [[.13, .4], [-.13, .4], [.13, -.4], [-.13, -.4]].map(([x, z]) => { const l = new THREE.Mesh(build([[box(.1, .62, .1), '#4a4d54', [0, -.31, 0]]]), MAT); l.position.set(x, .62, z); g.add(l); return l; });
  for (const x of [.07, -.07]) { const e = new THREE.Mesh(ball(.024, 1), new THREE.MeshBasicMaterial({ color: '#ffe38a', fog: false })); e.position.set(x, 1.1, .925); g.add(e); }
  g.visible = false; scene.add(g); return { g, flee: 0, side: i ? 1 : -1, walk: 0 };
});
function placeWolf(w, dist) { const a = P.yaw + w.side * .6, x = P.pos.x + Math.sin(a) * dist, z = P.pos.z + Math.cos(a) * dist; w.g.position.set(x, ground(x, z), z); w.flee = 0; }
let wolfWarned = false;
function updateWolves(dt, hour) {
  const night = hour > 21 || hour < 5.2;
  for (const w of wolves) {
    if (!w.g.visible) { if (night && G.step >= 3 && !G.sleeping && !nearFire(P.pos, 20)) { placeWolf(w, 48); w.g.visible = true; if (!wolfWarned) { wolfWarned = true; howl(); say('Wren', 'Wolves. They keep back from fire. And from anyone who looks at them.'); } } continue; }
    const p = w.g.position, dx = P.pos.x - p.x, dz = P.pos.z - p.z, d = Math.hypot(dx, dz) || 1;
    if (!night && d > 60) { w.g.visible = false; continue; }
    if (d > 85) { if (night) placeWolf(w, 48); continue; }
    w.flee -= dt;
    const seen = d < 40 && (-Math.sin(P.yaw) * -dx + -Math.cos(P.yaw) * -dz) / d > .82;
    let v = 0;
    if (!night || w.flee > 0 || nearFire(P.pos, 13)) v = d < 34 || !night ? -6 : 0;
    else if (seen) v = d < 12 ? -2 : 0;
    else if (d > 1.7) v = d > 16 ? 5.2 : 3.9;
    if (d < 1.9 && v >= 0 && w.flee <= 0) { hurt(15, 'The wolves were faster.'); growl(); toast('Bitten. Keep them in sight, or get to a fire.'); w.flee = 9; }
    const sx = dz / d * w.side * (v > 0 && d > 6 ? .35 : 0), sz = -dx / d * w.side * (v > 0 && d > 6 ? .35 : 0);
    p.x += (dx / d + sx) * v * dt; p.z += (dz / d + sz) * v * dt; p.y = ground(p.x, p.z);
    w.g.rotation.y = Math.atan2(dx, dz) + (v < -3 ? Math.PI : 0);
    w.walk += Math.abs(v) * dt * 2.6; w.g.legs.forEach((l, i) => l.rotation.x = v ? Math.sin(w.walk + (i % 3 ? Math.PI : 0)) * .6 : 0);
  }
}

/* ---------- sound, all synthesised ---------- */
let AC, wind, crackle, noiseBuf;
function initAudio() {
  if (AC) { AC.resume(); return; }
  try { AC = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return; }
  noiseBuf = AC.createBuffer(1, AC.sampleRate * 3, AC.sampleRate); const d = noiseBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  const loop = (type, f, q) => { const s = AC.createBufferSource(), b = AC.createBiquadFilter(), g = AC.createGain(); s.buffer = noiseBuf; s.loop = true; b.type = type; b.frequency.value = f; b.Q.value = q; g.gain.value = 0; s.connect(b).connect(g).connect(AC.destination); s.start(); return { g: g.gain, f: b.frequency }; };
  wind = loop('bandpass', 380, .8); crackle = loop('highpass', 2400, .4);
}
function burst(f, vol, len, type = 'lowpass') { if (!AC) return; const s = AC.createBufferSource(), b = AC.createBiquadFilter(), g = AC.createGain(), t = AC.currentTime; s.buffer = noiseBuf; b.type = type; b.frequency.value = f; g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.001, t + len); s.connect(b).connect(g).connect(AC.destination); s.start(t, Math.random() * 2, len); }
function tone(type, pts, vol) { if (!AC) return; const o = AC.createOscillator(), g = AC.createGain(), t = AC.currentTime, end = pts[pts.length - 1][0]; o.type = type; o.frequency.setValueAtTime(pts[0][1], t); for (const [a, f] of pts.slice(1)) o.frequency.linearRampToValueAtTime(f, t + a); g.gain.setValueAtTime(.001, t); g.gain.linearRampToValueAtTime(vol, t + end * .25); g.gain.linearRampToValueAtTime(.0001, t + end); o.connect(g).connect(AC.destination); o.start(t); o.stop(t + end); }
const howl = () => { tone('triangle', [[0, 290], [.7, 510], [2.2, 480], [3.4, 300]], .07); setTimeout(() => tone('triangle', [[0, 250], [.9, 430], [2.4, 405], [3.6, 240]], .045), 1700); };
const growl = () => tone('sawtooth', [[0, 95], [.3, 70], [.7, 50]], .12);
const iceCrack = () => { burst(2800, .35, .14, 'highpass'); tone('sine', [[0, 700], [.12, 170], [.6, 90]], .16); };

/* ---------- player and game state ---------- */
const start = at(-7, -5);
const P = { pos: new V3(start.x, ground(start.x, start.z), start.z), vy: 0, air: false, yaw: 0, pitch: -.02, slide: new V3(), step: 0, bob: 0, health: 82, warmth: 78, food: 68, stamina: 100, wood: 0, berries: 0, wet: 0, ice: 0, blanket: false };
P.yaw = Math.atan2(-(heliAt.x - start.x), -(heliAt.z - start.z));
const G = { mode: 'menu', T: CFG.startHour, step: 0, tomas: 55, tomasTreated: false, answer: null, sleeping: false, lightSeen: false, choice: null, drag: false, ended: false };
const day = () => Math.floor(G.T / 24) + 1, isNight = h => h > 20 || h < 6;
const lines = []; let lineT = 0, toastT = 0;
const say = (who, text, then) => lines.push({ who, text, then, t: 1.8 + text.length * .052 });
const toast = t => { $('toast').textContent = t; $('toast').style.opacity = 1; toastT = 3.2; };
function hurt(n, why) { if (G.mode !== 'play') return; P.health -= n; P.lastHurt = why; $('vig').style.background = 'radial-gradient(transparent 35%,rgba(150,20,10,.8))'; $('vig').style.opacity = clamp(n / 12, .1, 1); burst(180, .4, .2); if (P.health <= 0) over('You did not make it', why); }
function menu(title, text, btn, keys) { $('mTitle').textContent = title; $('mText').textContent = text; $('mBtn').textContent = btn; $('keys').style.display = keys ? '' : 'none'; $('menu').hidden = false; }
function over(title, why) { G.mode = 'dead'; G.sleeping = false; $('black').style.opacity = 0; $('hud').classList.remove('on'); menu(title, `${why}\nYou lasted ${Math.floor(G.T - CFG.startHour)} hours.`, 'Try again', false); document.exitPointerLock && document.exitPointerLock(); }

const GOALS = [
  () => ['Check on Tomas', 'He is propped against the helicopter.'],
  () => ['Find the medical kit', 'The tail tore off uphill. Follow the debris.'],
  () => ['Treat Tomas', 'Take the kit back to him.'],
  () => ['Build a fire beside Tomas', P.wood >= CFG.fireCost ? 'Stand near him and press B.' : `Gather fallen branches: ${P.wood} of ${CFG.fireCost}.`],
  () => ['Search the engine', 'Find out why you went down.'],
  () => ['Try the radio', 'It is in the cockpit.'],
  () => ['Survive until dawn', G.lightSeen ? 'Feed the fire, then press R beside it to sleep.' : 'Keep the fire fed. Watch the far slopes after dark.'],
  () => ['Find the source of the light', 'It came from the mountain across the lake. The ice is shorter. The shore is safer.'],
  () => ['End of the prototype', 'You are free to keep exploring.'],
];
const TARGET = [() => tomAt, () => tailAt, () => tomAt, () => tomAt, () => heliAt, () => heliAt, () => G.lightSeen ? CAMP : null, () => CAMP, () => null];

const tomasDead = () => G.tomas <= 0;
function talkTomas() {
  if (tomasDead()) return say('Wren', 'I’m sorry, Tomas.');
  if (G.step === 0) { say('Tomas', 'Wren? You’re up. Good. I can’t feel my leg, and I’m trying not to look at it.'); say('Wren', 'Don’t look. There’s a medical kit in the tail.'); say('Tomas', 'Then we need to find the tail.'); G.step = 1; }
  else if (G.step === 2) { G.tomasTreated = true; G.tomas += 30; P.health = Math.min(100, P.health + 12); say('Tomas', 'Ow. You fix engines like that too?'); say('Wren', 'Engines complain less. Sun’s nearly gone. I’ll get wood for a fire.'); G.step = 3; }
  else if (G.step === 6 && G.lightSeen && !G.askedLight) { G.askedLight = true; say('Wren', 'There’s a light over there. Someone’s on that mountain.'); say('Tomas', 'No. Nobody’s up here. Leave it alone, Wren.'); say('Wren', 'He answered that quickly.'); }
  else if (G.step >= 7) say('Tomas', G.askedLight ? 'You’re going over there, aren’t you? Stay off the middle of the ice.' : 'If you’re going across, stay off the middle of the ice.');
  else say('Tomas', ['Nice sunset, at least. That’s what worries me.', 'Clear sky. It’ll be a cold one.', 'I’m still here.'][Math.floor(Math.random() * 3)]);
}
function useRadio() {
  G.step = 6; burst(1800, .18, 1, 'bandpass');
  say('Radio', '...hear you, helicopter. Storm’s grounding everything. Five days. Stay alive.');
  say('Wren', 'Copy. Two survivors, one badly hurt.');
  say('Radio', 'Understood. And the cargo? Is it intact?', () => {
    G.choice = [
      ['Tell the truth: it’s intact.', () => { G.answer = 'truth'; say('Wren', 'It’s intact. Why?'); say('Radio', 'Good. Stay with it. Don’t move from the wreck.'); after(); }],
      ['Lie: it burned.', () => { G.answer = 'lie'; say('Wren', 'It burned. Nothing left.'); say('Radio', '...You’re certain? Look again tomorrow.'); after(); }]];
  });
  const after = () => { say('Wren', 'They asked about the cargo. They never asked our names.'); say('Wren', 'I need a lot more wood to get through the night.'); };
}
function readMap() {
  G.step = 8; G.ended = true;
  say('Wren', 'A camp. Still warm. They left in a hurry.'); say('Wren', 'A map of the valley. Someone’s circled our crash site.');
  say('Wren', 'It’s dated last week.', () => {
    G.mode = 'end'; document.exitPointerLock && document.exitPointerLock();
    menu('They knew', `Someone marked where you would crash before you ever took off.\n\nTomas ${tomasDead() ? 'did not survive the first night' : G.tomas > 60 ? 'is stable' : 'is alive, but fading'}. You told the radio ${G.answer === 'lie' ? 'the cargo burned, and they did not believe you' : 'the cargo is intact, and now they know where to find it'}.\n\nThis is the end of the prototype.`, 'Keep exploring', false);
  });
}
const nearHeli = (f, s, y) => { const p = at(f, s); return { x: p.x, z: p.z, y: ground(p.x, p.z) + y }; };
const things = [
  { p: { ...tomAt, y: tomas.position.y + .8 }, r: 3, label: () => G.step === 2 ? 'Treat Tomas' : 'Talk to Tomas', act: talkTomas },
  { p: { ...medAt, y: medkit.position.y + .2 }, r: 3, on: () => medkit.visible, label: () => 'Take the medical kit', act: () => { medkit.visible = false; P.blanket = true; toast('Medical kit and a wool blanket. You will lose heat more slowly.'); if (G.step < 2) G.step = 2; } },
  { p: nearHeli(3, 0, 2.4), r: 4.4, on: () => G.step === 4, label: () => 'Search the engine', act: () => { G.step = 5; say('Wren', 'Fuel line’s split. No...'); say('Wren', 'It’s a clean edge, all the way round. This was cut.'); } },
  { p: nearHeli(3, 0, 1.6), r: 4.4, on: () => G.step === 5, label: () => 'Use the radio', act: useRadio },
  { p: { ...camMap, y: CAMP.y + .5 }, r: 3, on: () => G.step === 7 || (G.step === 6 && G.lightSeen), label: () => 'Read the map', act: readMap },
];
for (const s of sticks) things.push({ p: s, r: 3.5, label: () => P.wood >= CFG.maxWood ? 'You can’t carry more wood' : 'Pick up branch', act: function () { if (P.wood >= CFG.maxWood) return; P.wood++; hide(s); this.gone = true; burst(900, .12, .08); } });
for (const b of berries) things.push({ p: { x: b.x, y: b.y + .4, z: b.z }, r: 3.5, label: () => 'Pick berries', act: function () { P.berries += 2; hide(b); this.gone = true; burst(1500, .07, .07); } });

let focus = null;
function findFocus() {
  focus = null; let best = 0; const f = new V3(); camera.getWorldDirection(f);
  const test = (p, r, o) => { const dx = p.x - camera.position.x, dy = p.y - camera.position.y, dz = p.z - camera.position.z, d = Math.hypot(dx, dy, dz); if (d > r) return; const a = (dx * f.x + dy * f.y + dz * f.z) / d, s = a - d * .03; if (a > .72 && s > best) { best = s; focus = o; } };
  for (const t of things) if (!t.gone && Math.abs(t.p.x - P.pos.x) < 5 && Math.abs(t.p.z - P.pos.z) < 5 && (!t.on || t.on())) test(t.p, t.r, t);
  for (const q of fires) test({ x: q.x, y: q.y + .3, z: q.z }, 3.2, { label: () => P.wood ? (q.fuel > 0 ? `Add wood (${q.fuel.toFixed(1)} hours left)` : 'Relight the fire') : q.fuel > 0 ? `Fire: ${q.fuel.toFixed(1)} hours left. No wood to add` : 'The fire is out. You need wood', act: () => { if (P.wood && q.fuel < CFG.fireMax - .5) { P.wood--; q.fuel = Math.min(CFG.fireMax, q.fuel + CFG.logHours); burst(700, .2, .15); } else if (P.wood) toast('It’s burning as high as it safely can.'); } });
}
function buildFire() {
  if (G.step < 3) return toast('See to Tomas first.');
  if (P.wood < CFG.fireCost) return toast(`You need ${CFG.fireCost} branches. You have ${P.wood}.`);
  const x = P.pos.x - Math.sin(P.yaw) * 2, z = P.pos.z - Math.cos(P.yaw) * 2, e = grad(x, z);
  if (terrain(x, z) < .5) return toast('Not on the ice.');
  if (Math.hypot(e.x, e.z) > .7 || Math.hypot(x - tomAt.x, z - tomAt.z) < 1.3 || Math.hypot(x - heliAt.x, z - heliAt.z) < 2.8) return toast('There’s no room for a fire here.');
  P.wood -= CFG.fireCost; makeFire(x, z); burst(500, .3, .5);
  if (G.step === 3) { if (Math.hypot(x - tomAt.x, z - tomAt.z) < 10) { G.step = 4; say('Tomas', 'That’s better. Go and look at the engine, would you? We just... dropped.'); } else toast('Tomas can’t feel it from here. Build one closer to him.'); }
}
function eat() { if (!P.berries) return toast('You have no berries.'); P.berries--; P.food = Math.min(100, P.food + 9); burst(1200, .08, .1); }
function sleep() {
  if (G.sleeping) return wake();
  const h = G.T % 24;
  if (G.step < 6) return toast('Not yet. There’s too much to do.');
  if (!isNight(h)) return toast('It’s too light to sleep.');
  if (!nearFire(P.pos, 6)) return toast('You would freeze. Sleep beside a lit fire.');
  G.sleeping = true; $('black').style.opacity = .93;
}
function wake(msg) { G.sleeping = false; $('black').style.opacity = 0; if (msg) toast(msg); }

/* ---------- input ---------- */
const K = {};
addEventListener('keydown', e => {
  if (G.mode !== 'play') return; if (['Space', 'Tab'].includes(e.code)) e.preventDefault();
  if (e.repeat) return; K[e.code] = true;
  if (G.choice) { const i = { Digit1: 0, Digit2: 1, Numpad1: 0, Numpad2: 1 }[e.code]; if (i !== undefined) { const c = G.choice[i][1]; G.choice = null; c(); } return; }
  if (e.code === 'KeyR') return sleep(); if (G.sleeping) return;
  if (e.code === 'KeyE' && focus) focus.act(); if (e.code === 'KeyB') buildFire(); if (e.code === 'KeyQ') eat();
  if (e.code === 'KeyF') { torch.visible = !torch.visible; burst(3000, .1, .03, 'highpass'); }
  if (e.code === 'Escape' && G.drag) pause();
});
addEventListener('keyup', e => K[e.code] = false);
addEventListener('blur', () => { for (const k in K) K[k] = false; });
let dragging = false;
addEventListener('mousedown', () => dragging = true); addEventListener('mouseup', () => dragging = false);
addEventListener('mousemove', e => {
  if (G.mode !== 'play' || G.sleeping || !(document.pointerLockElement || (G.drag && dragging))) return;
  const s = G.drag ? .005 : .0021; P.yaw -= clamp(e.movementX, -200, 200) * s; P.pitch = clamp(P.pitch - clamp(e.movementY, -200, 200) * s, -1.5, 1.5);
});
function pause() { G.mode = 'paused'; for (const k in K) K[k] = false; menu('Paused', G.drag ? 'Hold the mouse button and drag to look around.' : 'The mountain will wait.', 'Resume', true); if (AC) AC.suspend(); }
document.addEventListener('pointerlockchange', () => { if (!document.pointerLockElement && G.mode === 'play' && !G.drag) pause(); });
async function lock() { try { if (!renderer.domElement.requestPointerLock) throw 0; await renderer.domElement.requestPointerLock(); } catch (e) { if (G.mode === 'play' && !document.pointerLockElement) { if (e && e.name === 'SecurityError' || !document.hasFocus()) return pause(); G.drag = true; toast('Mouse capture is blocked here. Drag to look around.'); } } }
$('menu').addEventListener('click', () => {
  if (G.mode === 'dead') return location.reload();
  const first = G.mode === 'menu'; G.mode = 'play'; $('menu').hidden = true; $('hud').classList.add('on'); initAudio(); lock();
  if (first) { $('black').style.transition = 'none'; $('black').style.opacity = 1; requestAnimationFrame(() => requestAnimationFrame(() => { $('black').style.transition = 'opacity 3s'; $('black').style.opacity = 0; setTimeout(() => $('black').style.transition = '', 3000); })); burst(300, .5, 1.5); say('Wren', 'Still breathing. Where’s Tomas?'); }
});
const torch = new THREE.SpotLight('#fff0d0', 70, 60, .42, .55, 1.4); torch.visible = false; torch.position.set(.25, -.2, 0); torch.target.position.set(0, -.05, -5); camera.add(torch, torch.target);

/* ---------- movement ---------- */
function move(dt) {
  const f = (K.KeyW || K.ArrowUp ? 1 : 0) - (K.KeyS || K.ArrowDown ? 1 : 0), s = (K.KeyD || K.ArrowRight ? 1 : 0) - (K.KeyA || K.ArrowLeft ? 1 : 0);
  const frozen = G.choice || G.sleeping; let moving = (f || s) && !frozen;
  let dx = 0, dz = 0;
  if (moving) { const l = Math.hypot(f, s), sy = Math.sin(P.yaw), cy = Math.cos(P.yaw); dx = (-sy * f + cy * s) / l; dz = (-cy * f - sy * s) / l; }
  const e = grad(P.pos.x, P.pos.z), slope = Math.hypot(e.x, e.z), bottom = terrain(P.pos.x, P.pos.z), onIce = bottom < -.3 && !P.air;
  if (P.stamina <= 0) P.tired = true; if (P.stamina > 25) P.tired = false;
  const run = moving && (K.ShiftLeft || K.ShiftRight) && !P.tired;
  P.stamina = clamp(P.stamina + (run ? -13 : moving ? 7 : 16) * dt, 0, 100);
  let v = (run ? CFG.run : CFG.walk) * clamp(1 - Math.max(0, dx * e.x + dz * e.z) * .6, .28, 1) * (P.warmth < 20 ? .75 : 1) * (P.pos.y > CFG.snowline ? .8 : 1);
  // losing your footing
  if (!P.air && slope > CFG.slideSlope) { P.slide.x -= e.x / slope * 9 * dt * slope; P.slide.z -= e.z / slope * 9 * dt * slope; v *= .45; if (P.slide.length() > 5 && !P.sliding) { P.sliding = true; toast('You’re slipping!'); } }
  else if (!P.air) { const sp = P.slide.length(); if (sp > 7) hurt((sp - 6) * 4.5, 'The slope looked climbable.'); if (sp > 7) P.slide.multiplyScalar(.35); P.slide.multiplyScalar(Math.exp(-4 * dt)); if (sp < 1) P.sliding = false; }
  P.slide.clampLength(0, 22);
  P.pos.x += (dx * v + P.slide.x) * dt; P.pos.z += (dz * v + P.slide.z) * dt;
  const cx = Math.floor(P.pos.x / 8), cz = Math.floor(P.pos.z / 8);
  for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (const t of solids.get((cx + i) + ',' + (cz + j)) || []) { const ax = P.pos.x - t.x, az = P.pos.z - t.z, d = Math.hypot(ax, az); if (d < t.r && d > .001) { P.pos.x = t.x + ax / d * t.r; P.pos.z = t.z + az / d * t.r; } }
  const r = Math.hypot(P.pos.x, P.pos.z); if (r > CFG.bounds) { P.pos.x *= CFG.bounds / r; P.pos.z *= CFG.bounds / r; if (toastT <= 0) toast('Nothing out there but more mountains. Tomas is behind you.'); }
  const g = ground(P.pos.x, P.pos.z);
  if (!P.air && K.Space && !frozen && P.stamina > 8) { P.air = true; P.vy = CFG.jump; P.stamina -= 8; }
  if (P.air) { P.vy -= CFG.gravity * dt; P.pos.y += P.vy * dt; if (P.pos.y <= g) { P.pos.y = g; P.air = false; if (-P.vy > 10) hurt((-P.vy - 9) * 6, 'It was a longer drop than it looked.'); burst(200, .15, .12); if (bottom < -2) P.ice += .3; } }
  else P.pos.y = g;
  // thin ice
  if (onIce) {
    const before = P.ice; if (bottom < -2.5) P.ice += (run ? .14 : moving ? .012 : .004) * (day() > 1 ? 1.2 : 1) * dt;
    if (P.ice > .3 && before <= .3) { iceCrack(); toast(run ? 'The ice groans. Stop running.' : 'The ice groans under you.'); }
    if (P.ice > .65 && before <= .65) { iceCrack(); iceCrack(); toast('Cracks are spreading. Get off the ice.'); }
    if (P.ice >= 1) {
      iceCrack(); burst(400, .7, 1.2); let k = Math.max(r, 40); while (k < 260 && terrain(P.pos.x / (r || 1) * k, P.pos.z / (r || 1) * k) < .4) k++;
      if (r > .01) { P.pos.x *= k / r; P.pos.z *= k / r; } else P.pos.x = k; P.pos.y = ground(P.pos.x, P.pos.z);
      P.ice = 0; P.wet = 2.5; P.warmth = Math.min(P.warmth, 22); $('black').style.transition = 'none'; $('black').style.opacity = 1; setTimeout(() => { $('black').style.transition = 'opacity 2s'; $('black').style.opacity = 0; }, 500);
      hurt(18, 'The lake looked solid.'); toast('You went through. You are soaked and freezing. Find or build a fire.');
    }
  } else P.ice = Math.max(0, P.ice - dt * .08);
  if (moving && !P.air) { P.step += v * dt; P.bob += v * dt * 2.1; if (P.step > 1.9) { P.step = 0; onIce ? burst(2200, .05, .05, 'highpass') : burst(P.pos.y > CFG.snowline ? 1400 : 650, .1, .09); } }
  camera.position.set(P.pos.x, P.pos.y + 1.68 + Math.sin(P.bob * 1.5) * .035, P.pos.z);
  camera.rotation.set(P.pitch, P.yaw, 0);
}

/* ---------- body, fire and story clocks (everything here is per in-game hour) ---------- */
let coldFlag = false, hungryFlag = false;
function simulate(h) {
  G.T += h; const hr = G.T % 24, night = smooth(17.5, 21, hr) + (1 - smooth(5.5, 8.5, hr)), fire = nearFire(P.pos, 6.5);
  for (const f of fires) if (f.fuel > 0) { f.fuel -= h; if (f.fuel <= 0) { f.fuel = 0; if (Math.hypot(f.x - P.pos.x, f.z - P.pos.z) < 30) toast('The fire has gone out.'); } }
  P.wet = Math.max(0, P.wet - h * (fire ? 3 : 1));
  let cold = 3 + night * 21 + Math.max(0, P.pos.y - 50) * .16; if (P.blanket) cold *= .65; if (P.wet) cold = cold * 1.6 + 12;
  P.warmth = clamp(P.warmth + (fire ? 75 : -cold) * h, 0, 100); P.food = clamp(P.food - 4 * h, 0, 100);
  if (P.warmth <= 0) { P.health -= 32 * h; P.lastHurt = 'The night was clear, and the cold came with it.'; }
  if (P.food <= 0) { P.health -= 8 * h; P.lastHurt = 'You ran out of strength.'; }
  if (P.warmth > 45 && P.food > 20) P.health = Math.min(100, P.health + 5 * h);
  if (P.health <= 0 && G.mode === 'play') return over('You did not make it', P.lastHurt);
  if (P.warmth < 25 && !coldFlag) { coldFlag = true; say('Wren', 'Can’t feel my hands. I need a fire.'); } if (P.warmth > 50) coldFlag = false;
  if (P.food < 25 && !hungryFlag) { hungryFlag = true; say('Wren', 'I need to eat. There were red berries lower down.'); } if (P.food > 40) hungryFlag = false;
  if (!tomasDead()) {
    if (!G.tomasTreated) G.tomas -= 7 * h;
    if (isNight(hr)) G.tomas += (nearFire(tomAt, 10) ? 1.5 : -13) * h;
    G.tomas = Math.min(G.tomas, 100);
    if (tomasDead()) { G.tomas = 0; if (G.sleeping) wake(); say('Wren', 'Tomas? Tomas... no.'); if (G.step < 3) G.step = 3; }
    else if (G.tomas < 30 && !G.tomasWarn) { G.tomasWarn = true; toast('Tomas is getting worse.'); }
  }
  if (G.step === 6 && G.T >= CFG.dawn) {
    if (G.sleeping) wake(); G.step = 7; toast('Day 2. Four days until rescue.');
    say('Wren', 'We made it. Look at that sky.'); if (!tomasDead()) say('Tomas', G.tomas > 60 ? 'Told you. Tough as old boots.' : 'So cold... you should have kept it burning.');
    say('Wren', G.lightSeen ? 'Whoever lit that lamp is close. I’m going over there.' : 'There’s a lamp still burning on the far mountain. That wasn’t us.');
  }
  if (G.sleeping) { if (hr > 6 && hr < 20) wake('Morning.'); else if (!nearFire(P.pos, 6.5)) wake('The cold wakes you. The fire is out.'); else if (P.warmth < 30) wake('You wake up shivering.'); }
}

/* ---------- HUD ---------- */
const bars = ['Health', 'Warmth', 'Food', 'Stamina'].map(n => { const a = document.createElement('span'), i = document.createElement('i'), u = document.createElement('u'); a.textContent = n; i.append(u); $('stats').append(a, i); return { a, u, k: n.toLowerCase() }; });
const ticks = [['N', 0], ['E', 90], ['S', 180], ['W', 270], ['▼', -1]].map(([t, a]) => { const s = document.createElement('span'); s.textContent = t; if (a < 0) s.className = 'goal'; $('compass').append(s); return { s, a }; });
const text = (id, html) => { const e = $(id); if (e.last !== html) { e.innerHTML = html; e.last = html; } };
function hud(dt) {
  for (const b of bars) { b.u.style.width = P[b.k] + '%'; b.a.className = P[b.k] < 25 && b.k !== 'stamina' ? 'low' : ''; }
  const [a, b] = GOALS[G.step](); text('goal', `<b>${a}</b>${b}`);
  const h = G.T % 24, left = 6 - day(); text('clock', `<b>Day ${day()}, ${String(h | 0).padStart(2, '0')}:${String((h % 1 * 6 | 0) * 10).padStart(2, '0')}</b>${left} days until rescue`);
  text('bag', `Wood ${P.wood}<br>Berries ${P.berries}${P.blanket ? '<br>Wool blanket' : ''}`);
  text('prompt', G.sleeping ? 'Sleeping. Press R to wake.' : focus && !G.choice ? `E&ensp;${focus.label()}` : '');
  const head = -P.yaw * 180 / Math.PI, w = $('compass').clientWidth, tg = TARGET[G.step]();
  for (const t of ticks) { let ang = t.a; if (ang < 0) { t.s.style.display = tg ? '' : 'none'; if (!tg) continue; ang = Math.atan2(tg.x - P.pos.x, -(tg.z - P.pos.z)) * 180 / Math.PI; } const d = ((ang - head) % 360 + 540) % 360 - 180; t.s.style.left = w / 2 + d / 120 * w + 'px'; }
  if (toastT > 0 && (toastT -= dt) <= 0) $('toast').style.opacity = 0;
  const vg = $('vig'); vg.style.opacity = Math.max(0, vg.style.opacity - dt * .9);
  if (P.warmth < 30 && vg.style.opacity < .15) { vg.style.background = 'radial-gradient(transparent 40%,rgba(190,220,255,.75))'; vg.style.opacity = (30 - P.warmth) / 32; }
  if (G.choice) text('say', `<ol>${G.choice.map((c, i) => `<li><b>${i + 1}</b>&ensp;${c[0]}</li>`).join('')}</ol>`);
  else if (lines.length) { const l = lines[0]; text('say', `<b>${l.who}</b>&ensp;${l.text}`); if ((lineT += dt) > l.t) { lines.shift(); lineT = 0; l.then && l.then(); } }
  else text('say', '');
}

/* ---------- frame ---------- */
let clock = 0;
function effects(dt) {
  clock += dt; const hr = G.T % 24;
  sky.position.copy(camera.position); stars.position.copy(camera.position); updateSky(hr);
  for (const c of chunks) c.mesh.visible = c.range === Infinity || Math.hypot(c.x - P.pos.x, c.z - P.pos.z) < c.range + 60;
  smoke.forEach(s => { s.t = (s.t + dt * .06) % 1; s.position.set(heliAt.x + s.t * s.t * 7, heli.position.y + 2.8 + s.t * 15, heliAt.z + Math.sin(s.t * 9) * .5); s.scale.setScalar(1 + s.t * 6); s.material.opacity = .42 * (1 - s.t) * Math.min(1, s.t * 6) * clamp(1.3 - (G.T - CFG.startHour) / 9, 0, 1); });
  for (const f of fires) { const k = f.fuel > 0 ? .55 + Math.min(1, f.fuel / 3) * .6 : 0; f.fl.forEach((m, i) => { m.visible = k > 0; const y = k * (1 + Math.sin(clock * (11 + i * 3) + i) * .18); m.scale.set(k, y, k); m.position.y = m.h / 2 * y + .1; m.rotation.y += dt * 3; }); }
  const lit = nearFire(P.pos, 400);
  if (lit) { fireLight.position.set(lit.x, lit.y + 1.1, lit.z); fireLight.intensity = (26 + Math.sin(clock * 13) * 3 + Math.sin(clock * 7.3) * 3) * (.5 + Math.min(1, lit.fuel / 2) * .5); } else fireLight.intensity = 0;
  const on = (G.T > 20.3 && G.step < 8) ? 1 : 0, ld = camera.position.distanceTo(light.position); light.visible = !!on; light.scale.setScalar((1.6 + ld * .034) * (1 + Math.sin(clock * 5) * .06)); light.material.opacity = lerp(1, .55, smooth(6, 9, hr) * (hr < 20 ? 1 : 0));
  if (on && G.step === 6 && !G.lightSeen && !lines.length && !G.choice && !G.sleeping && G.mode === 'play') { const d = light.position.clone().sub(camera.position).normalize(), f = new V3(); camera.getWorldDirection(f); if (d.dot(f) > .955) { G.lightSeen = true; say('Wren', 'There. Across the lake. That’s a light.'); say('Wren', 'We’re supposed to be the only people out here.'); } }
  const fp = flakes.geometry.attributes.position, fo = smooth(95, 135, P.pos.y); flakes.visible = fo > 0; flakes.material.opacity = fo * .85;
  if (fo > 0) { for (let i = 0; i < fp.count; i++) { let y = fp.getY(i) - dt * 1.4; if (y < 0) y += 24; fp.setY(i, y); fp.setX(i, (fp.getX(i) + dt * 1.8) % 40); } fp.needsUpdate = true; flakes.position.set(P.pos.x - 20, P.pos.y - 8, P.pos.z - 20); }
  if (AC && wind) { wind.g.value = (.025 + clamp(P.pos.y / 220, 0, 1) * .16) * (1 + Math.sin(clock * .5) * .4); wind.f.value = 340 + Math.sin(clock * .31) * 130 + P.pos.y; const n = nearFire(P.pos, 14); crackle.g.value = n ? (Math.random() < .12 ? .09 : .008) * (1 - Math.hypot(n.x - P.pos.x, n.z - P.pos.z) / 14) : 0; }
}
function tick(dt) {
  if (G.mode === 'play') {
    move(dt); if (G.mode === 'play') simulate(G.sleeping ? dt : G.choice ? 0 : dt / CFG.secondsPerHour);
    if (G.mode === 'play') { updateWolves(dt, G.T % 24); findFocus(); hud(dt); }
  } else if (G.mode === 'menu') { // slow title shot above the wreck
    const p = at(-11, -7); camera.position.set(p.x, ground(p.x, p.z) + 3.2, p.z); camera.lookAt(heliAt.x + up.x * 40, heli.position.y + 19, heliAt.z + up.z * 40); camera.rotation.y += Math.sin(clock * .08) * .12;
  }
  effects(dt);
}
let last = performance.now();
function frame(t) { requestAnimationFrame(frame); const dt = Math.min(.05, Math.max(0, (t - last) / 1000)); last = t; if (G.mode === 'paused' ) return renderer.render(scene, camera); tick(dt); renderer.render(scene, camera); }
window.FW = { P, G, K, CFG, tick, terrain, grad, things, fires, wolves, lines, at, CRASH, CAMP, tomAt, medAt, heliAt, renderer, scene, camera, buildFire, sleep, say }; // for tinkering in the console
requestAnimationFrame(frame);
})();
