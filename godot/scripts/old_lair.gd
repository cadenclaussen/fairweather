extends Node3D
## Where the old bear lives (docs/exploring.md, 16): the bottom of the north-western pocket, a dead end under two cliffs. He sleeps beside a
## great tree that was torn out with its roots. An elk that came in here did not come out again. Everything on the way in warns: trunks with
## his claws in them higher than Wren can reach, and his prints in the snow. The mind that lives here is old_bear.gd.

const Timber := preload("res://scripts/timber.gd")
const DeadTree := preload("res://scripts/dead_tree.gd")
const AT := Vector2(-860, -1441) # the middle of the flat ground
const BED := Vector2(-864.6, -1444.9)
const ELK := Vector2(-852.6, -1441.6)
const RUBS := Vector2(-850.6, -1431.2) # the clawed trunk he rubs his back on
const GATE := Vector2(-835.5, -1416.5) # and the first, at the way in
const WAY_IN := Vector2(-824.0, -1406.0) # where Wren sees the first of it
const TREE := [Vector2(-867.3, -1447.9), 0.02] # its roots, and which way it lies
const CLEAR := [Vector3(-858, -1441, 20.0), Vector3(-843, -1428, 9.0), Vector3(-833, -1415, 7.0), Vector3(-826, -1408, 5.0)] # no trees: x, z, how far round
var world: Node3D
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
# for old_bear.gd
var bed := Vector3.ZERO
var bed_turn := 0.0
var round_: Array[Vector3] = [] # the places he goes to, one after the other
var does := [["lie"], ["eat", "eat", "sniff"], ["scratch", "sit", "sniff"], ["sniff", "yawn", "shake"]] # and what he does at each

func _init(w: Node3D) -> void:
	world = w
	position = _on(AT)
	noise.seed = 57
	noise.frequency = 1.0
	rng.seed = 57

func _on(p: Vector2) -> Vector3:
	return Vector3(p.x, world._soil(p.x, p.y), p.y)

func _ready() -> void:
	bed = _on(BED)
	bed_turn = atan2(-0.80, -0.60) # his nose towards the way in
	round_ = [bed, _on(ELK + Vector2(-1.0, 1.5)), _on(RUBS + Vector2(-1.1, -1.4)), _on(Vector2(-859.0, -1436.0))]
	var body := StaticBody3D.new()
	add_child(body)
	var t := Timber.new(world, 57)
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.80, 0.755, 0.66)
	bone.roughness = 0.75
	t.mats["bone"] = world.whiten(bone, 0.7)
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(0.34, 0.30, 0.27)
	earth.albedo_texture = world.tex("forest_floor", "diffuse")
	earth.normal_enabled = true
	earth.normal_texture = world.tex("forest_floor", "nor_gl")
	earth.roughness = 0.95
	t.mats["earth"] = earth
	_make_bed(t)
	_make_elk(t, body)
	t.finish(self).lod_bias = 100.0
	_trees()


# ---------- his bed

## A hollow pressed into the snow by a heavy animal, winter after winter, down to the needles
func _make_bed(t: Timber) -> void:
	var c := bed - position
	var turn := bed_turn
	var far := func(p: Vector2) -> float: # 1 on the rim of the hollow
		var q := p.rotated(turn)
		return Vector2(q.x / 1.02, q.y / 1.42).length() + 0.10 * noise.get_noise_2d(p.x * 1.6, p.y * 1.6)
	const HALF := 2.9
	t.sheet("drift", 84, 84, func(u: float, v: float) -> Vector3:
		var p := Vector2(lerpf(-HALF, HALF, u), lerpf(-HALF, HALF, v))
		var r: float = far.call(p)
		var up := 0.27 * smoothstep(0.80, 1.12, r) * (1.0 - smoothstep(1.10, 1.95, r))
		up *= 0.75 + 0.5 * noise.get_noise_2d(p.x * 0.8 + 9.0, p.y * 0.8)
		up += 0.02 * noise.get_noise_2d(p.x * 5.0, p.y * 5.0) * smoothstep(0.7, 1.0, r)
		var rim := smoothstep(0.0, 0.7, HALF - maxf(absf(p.x), absf(p.y)))
		return Vector3(c.x + p.x, world._soil(bed.x + p.x, bed.z + p.y) - position.y - 0.04 + (0.045 + up) * rim, c.z + p.y))
	t.sheet("earth", 48, 48, func(u: float, v: float) -> Vector3:
		var p := Vector2(lerpf(-1.75, 1.75, u), lerpf(-1.75, 1.75, v))
		var r: float = far.call(p) + 0.14 * noise.get_noise_2d(p.x * 5.0 + 40.0, p.y * 5.0)
		return Vector3(c.x + p.x, world._soil(bed.x + p.x, bed.z + p.y) - position.y + lerpf(0.030, -0.09, smoothstep(0.80, 1.02, r)) + 0.012 * noise.get_noise_2d(p.x * 9.0, p.y * 9.0), c.z + p.y), 1.6)

# ---------- what is left of an elk

## A rib: flat, three times as wide as it is thick, and thinner towards its end
func _rib(t: Timber, pts: Array, wide: Vector3) -> void:
	var n := pts.size() - 1
	t.sheet("bone", 10, n * 2, func(u: float, v: float) -> Vector3:
		var f := v * n
		var i := mini(int(f), n - 1)
		var p: Vector3 = pts[i].lerp(pts[i + 1], f - i)
		var d: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var w := (wide - d * wide.dot(d)).normalized()
		var a := u * TAU
		var r := lerpf(1.0, 0.7, v) * smoothstep(1.02, 0.93, v)
		return p + w * cos(a) * 0.017 * r + d.cross(w) * sin(a) * 0.0075 * r)

func _make_elk(t: Timber, body: StaticBody3D) -> void:
	var mid := _on(ELK) - position
	var along := Vector3(cos(0.5), 0, sin(0.5))
	var side := along.cross(Vector3.UP)
	var ground := func(p: Vector3) -> float: return world._soil(position.x + p.x, position.z + p.z) - position.y
	# it lies on its side with the back towards the cliff: one row of ribs stands out of the snow, of the other only some ends show
	var spine := func(x: float) -> Vector3:
		var p: Vector3 = mid + along * x - side * (0.10 * x * x + 0.03)
		p.y = ground.call(p) + 0.035 - 0.05 * smoothstep(0.55, 1.1, absf(x))
		return p
	for i in 10:
		var f := i / 9.0
		var foot: Vector3 = spine.call(-0.66 + i * 0.142 + rng.randf_range(-0.012, 0.012))
		var high := (0.50 + 0.17 * sin(f * PI * 0.8 + 0.4)) * rng.randf_range(0.93, 1.05)
		var broken: float = [1.0, 1.0, 0.42, 1.0, 0.95, 1.0, 0.8, 0.3, 1.0, 0.9][i]
		var back := rng.randf_range(0.14, 0.22) + 0.10 * f # they sweep towards the tail
		var pts := []
		for k in 13:
			var a := k / 12.0 * 2.5 * broken
			pts.append(foot + Vector3.UP * high * (sin(a * 0.9) - 0.05 * a) + side * high * 0.60 * (1.0 - cos(a)) + along * back * a * 0.42)
		_rib(t, pts, along)
		if i in [1, 4, 6, 8]:
			var other := foot + side * rng.randf_range(0.60, 0.74) + along * 0.2
			other.y = ground.call(other) - 0.05
			_rib(t, [other, other + Vector3.UP * 0.10 + side * 0.02, other + Vector3.UP * 0.17 - side * 0.03, other + Vector3.UP * 0.20 - side * 0.08], along)
	for i in 21: # the back
		var x := -0.98 + i * 0.094
		var p: Vector3 = spine.call(x)
		var d: Vector3 = (spine.call(x + 0.02) - p).normalized()
		var tilt := rng.randf_range(-0.12, 0.12)
		var w := (Vector3.UP * (0.35 + tilt) - side).normalized() # where the spines of the bones point
		for e: Array in [[-0.042, -0.018, 0.034, 0.025], [-0.018, 0.018, 0.025, 0.025], [0.018, 0.042, 0.025, 0.034]]:
			t.rod("bone", p + d * e[0], p + d * e[1], e[2], e[3], 9, 0.0, "bone" if e[0] != -0.018 else "", 1)
		var tall := 0.11 + 0.07 * smoothstep(0.1, 0.8, x)
		for g: float in [-0.014, 0.0, 0.014]:
			t.rod("bone", p + d * g, p + d * (g + 0.035) + w * tall, 0.010, 0.007, 6, 0.0, "bone", 1)
		t.rod("bone", p, p + (Vector3.UP - side * 0.1).normalized() * 0.065, 0.011, 0.007, 6, 0.0, "bone", 1)
	# a shoulder blade, half in the snow
	var blade: Vector3 = mid + along * 0.95 + side * 0.75
	blade.y = ground.call(blade)
	for face: float in [1.0, -1.0]:
		t.sheet("bone", 6, 10, func(u: float, v: float) -> Vector3:
			var wide := lerpf(0.030, 0.105, pow(v, 0.8)) * (1.0 - 0.3 * smoothstep(0.85, 1.0, v))
			var x := (u - 0.5) * 2.0
			return blade + (along * 0.8 + side * 0.6) * x * wide + (Vector3.UP * 0.62 + side * 0.45 - along * 0.4) * (0.30 - v * 0.40) + (side * 0.8 - along * 0.6) * face * (0.007 * (1.0 - x * x) + 0.002))
	for q: Array in [[Vector2(1.45, 0.9), 0.4], [Vector2(-1.2, 1.1), 1.9], [Vector2(0.5, -1.25), 2.7]]: # legs, dragged about
		var a: Vector3 = mid + Vector3(q[0].x, 0, q[0].y)
		var b := a + Vector3(cos(q[1]), 0, sin(q[1])) * 0.36
		a.y = ground.call(a) + 0.02
		b.y = ground.call(b) + 0.015
		t.rod("bone", a, b, 0.017, 0.016, 8, 0.0, "bone", 1)
		for e: Vector3 in [a, b]:
			t.rod("bone", e - side * 0.028, e + side * 0.028, 0.026, 0.024, 8, 0.0, "bone", 1)
	_skull(t.mats["bone"], mid + along * -1.55 + side * 0.25, body)
	Timber.solid(body, mid + side * 0.25 + Vector3.UP * (ground.call(mid) + 0.25), Vector3(1.4, 0.5, 0.7), Basis(Vector3.UP, -0.5))

## Its skull, with the antlers of the living elk
func _skull(bone: Material, at: Vector3, body: StaticBody3D) -> void:
	var whole := Node3D.new()
	var turn := Basis(Vector3.UP, 0.75) * Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, -0.50)
	at.y = world._soil(position.x + at.x, position.z + at.z) - position.y
	whole.transform = Transform3D(turn, at - turn * Vector3(0, 1.385, 0.80))
	add_child(whole)
	var elk: ArrayMesh = load("res://assets/models/animals/elk.res")
	var a := elk.surface_get_arrays(1)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in a[Mesh.ARRAY_INDEX]:
		if uv[i].y < 0.5 and p[i].y > 1.60:
			s.set_normal(n[i])
			s.set_uv(Vector2(0.5, 0.5))
			s.add_vertex(p[i])
	var horn := StandardMaterial3D.new()
	horn.albedo_color = Color(0.43, 0.33, 0.235)
	horn.roughness = 0.7
	_part(whole, s, world.whiten(horn, 0.8))
	# from the back of the head to the tip of the nose: how far along, half as wide, up, down
	const FORM := [[0.0, 0.020, 0.030, 0.030], [0.02, 0.055, 0.062, 0.050], [0.12, 0.076, 0.072, 0.066], [0.24, 0.086, 0.070, 0.070], [0.34, 0.098, 0.062, 0.072], [0.42, 0.088, 0.054, 0.076], [0.52, 0.062, 0.047, 0.080], [0.64, 0.047, 0.042, 0.066], [0.76, 0.038, 0.034, 0.046], [0.88, 0.033, 0.022, 0.028], [0.96, 0.029, 0.013, 0.018], [1.0, 0.012, 0.005, 0.008]]
	var from := Vector3(0, 1.605, 0.615)
	var way := Vector3(0, 1.272, 1.075) - from
	var up := way.normalized().cross(Vector3.RIGHT).normalized()
	if up.y < 0.0:
		up = -up
	var hole := func(p: Vector3) -> float: # 1 in the middle of the eye sockets and the nose
		var eye := Vector3(absf(p.x), p.y, p.z) - (from + way * 0.345 + up * 0.012 + Vector3.RIGHT * 0.098)
		var e := smoothstep(0.044, 0.026, eye.length())
		var q := p - (from + way * 0.86 + up * 0.030)
		var along := q.dot(way.normalized())
		return maxf(e, smoothstep(1.0, 0.62, Vector2(q.x / 0.021, along / 0.062).length()) * smoothstep(-0.03, -0.006, q.dot(up)))
	var skin := func(u: float, v: float) -> Vector3:
		var k := 0
		while k < FORM.size() - 2 and v > FORM[k + 1][0]:
			k += 1
		var f := smoothstep(0.0, 1.0, (v - FORM[k][0]) / (FORM[k + 1][0] - FORM[k][0]))
		f = lerpf((v - FORM[k][0]) / (FORM[k + 1][0] - FORM[k][0]), f, 0.4)
		var w := u * TAU
		var x := signf(cos(w)) * pow(absf(cos(w)), 0.85) * lerpf(FORM[k][1], FORM[k + 1][1], f)
		var y := signf(sin(w)) * pow(absf(sin(w)), 0.85)
		y *= lerpf(FORM[k][2], FORM[k + 1][2], f) if y > 0.0 else lerpf(FORM[k][3], FORM[k + 1][3], f)
		x *= 1.0 - 0.30 * smoothstep(-0.02, -0.06, y) # narrower where the teeth are
		return from + way * v + Vector3.RIGHT * x + up * y
	const ROUND := 72
	const LONG := 110
	var pts: Array[Vector3] = []
	var dark := PackedFloat32Array()
	for j in LONG + 1:
		for i in ROUND:
			var q: Vector3 = skin.call(i / float(ROUND), j / float(LONG))
			var h: float = hole.call(q)
			dark.append(h)
			var into := from + way * (j / float(LONG)) - q
			pts.append(q + into * h * 0.62 + into.normalized() * 0.0018 * noise.get_noise_3d(q.x * 60.0, q.y * 60.0, q.z * 60.0))
	var norms: Array[Vector3] = []
	for j in LONG + 1:
		for i in ROUND:
			var u0 := pts[j * ROUND + (i + 1) % ROUND] - pts[j * ROUND + (i + ROUND - 1) % ROUND]
			var v0 := pts[mini(j + 1, LONG) * ROUND + i] - pts[maxi(j - 1, 0) * ROUND + i]
			norms.append(v0.cross(u0).normalized())
	var light := SurfaceTool.new()
	var deep := SurfaceTool.new()
	light.begin(Mesh.PRIMITIVE_TRIANGLES)
	deep.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := 1.0 if norms[LONG / 2 * ROUND + ROUND / 4].dot(up) > 0.0 else -1.0
	for j in LONG:
		for i in ROUND:
			var q := [j * ROUND + i, j * ROUND + (i + 1) % ROUND, (j + 1) * ROUND + (i + 1) % ROUND, (j + 1) * ROUND + i]
			for tri: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var g: Vector3 = (pts[tri[1]] - pts[tri[0]]).cross(pts[tri[2]] - pts[tri[0]])
				if g.dot(norms[tri[0]] * out) > 0.0: # Godot shows the side that is seen clockwise
					tri = [tri[0], tri[2], tri[1]]
				var to: SurfaceTool = deep if dark[tri[0]] + dark[tri[1]] + dark[tri[2]] > 1.9 else light
				for k: int in tri:
					to.set_normal(norms[k] * out)
					to.set_uv(Vector2(0.5, 0.5))
					to.add_vertex(pts[k])
	_part(whole, light, bone)
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0.10, 0.075, 0.055)
	shade.roughness = 1.0
	_part(whole, deep, shade)
	# the teeth of the upper jaw
	var t := Timber.new(world, 58)
	t.mats["bone"] = bone
	for x: float in [-1.0, 1.0]:
		for i in 6:
			var c := from + way * (0.46 + i * 0.043) + Vector3.RIGHT * x * (0.036 - i * 0.0016) - up * (0.076 - i * 0.0055)
			t.rod("bone", c + up * 0.02, c - up * 0.012, 0.0095, 0.0080, 7, 0.0, "bone", 1)
	t.finish(whole)
	Timber.solid(body, at + Vector3.UP * 0.25, Vector3(0.5, 0.6, 0.5))

func _part(to: Node3D, s: SurfaceTool, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = s.commit()
	mi.material_override = m
	to.add_child(mi)

# ---------- the trees

func _trees() -> void:
	var wood: Material = world.grove.wood
	var fell := DeadTree.grow(21, 21.0, "spruce", 0.72, 0.88, "root")
	var from: Vector2 = TREE[0]
	var way := Vector2.from_angle(TREE[1])
	var long: float = fell[2].get_aabb().end.y * 0.95
	var a := _on(from)
	var b := _on(from + way * long)
	for i in range(1, 16): # it lies on whatever is highest under it
		var on := a.lerp(b, i / 16.0)
		var over: float = world._soil(on.x, on.z) - on.y
		if over > 0.0:
			a.y += over * (1.0 - i / 16.0)
			b.y += over * i / 16.0
	a.y += fell.radius * 1.4
	var up := (b - a).normalized()
	var x := up.cross(Vector3.UP).normalized()
	var lies := Transform3D(Basis(x, up, x.cross(up)) * Basis(Vector3.UP, 0.7), a + Vector3.UP * fell.radius * 0.6)
	_stand(fell, wood, lies)
	var plate := CylinderShape3D.new()
	plate.radius = fell.radius * 5.0
	plate.height = fell.radius * 2.5
	var cs := CollisionShape3D.new()
	cs.shape = plate
	cs.transform = Transform3D(Basis(x, up, x.cross(up)), a - position)
	var body := StaticBody3D.new()
	body.add_child(cs)
	add_child(body)
	world.bases.register(lies, fell.stem, fell.radius, false)
	# where trees once stood on his ground, he has broken them or worn them down
	for q: Array in [[RUBS, 22, 21.0, 0.21, 0.4], [GATE, 23, 19.0, 0.34, 2.0], [Vector2(-869.6, -1437.6), 24, 17.0, 0.30, 1.0], [Vector2(-846.2, -1446.4), 25, 15.0, 0.55, 4.0], [Vector2(-841.0, -1409.5), 26, 16.0, 0.62, 3.0]]:
		var k := DeadTree.grow(q[1], q[2], "spruce", q[3], 0.85)
		var foot: Vector2 = q[0]
		var y := INF
		for i in 6:
			var o := foot + Vector2.from_angle(TAU * i / 6.0) * 0.35
			y = minf(y, world._soil(o.x, o.y))
		var t := Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), 0.04) * Basis(Vector3.UP, q[4]), Vector3(foot.x, y - 0.02, foot.y))
		_stand(k, _claws(wood, t) if q[0] in [RUBS, GATE] else wood, t)
		world.bases.register(t, k.stem, k.radius * 1.05, false)

func _stand(k: Dictionary, wood: Material, t: Transform3D) -> void:
	for level in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = k[level]
		mi.material_override = wood
		mi.transform = Transform3D(t.basis, t.origin - position)
		mi.visibility_range_begin = [75.0, 18.0, 0.0][level]
		mi.visibility_range_end = [0.0, 75.0, 18.0][level]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## Where he has drawn his claws down the trunk, over and over, as high as he can reach. The side that looks at who comes in
func _claws(wood: Material, t: Transform3D) -> Material:
	var m: ShaderMaterial = wood.duplicate()
	var to := t.affine_inverse() * Vector3(WAY_IN.x, t.origin.y, WAY_IN.y)
	var turn := atan2(to.x, to.z)
	var at: Array[Vector4] = [] # how high, which way round, how it leans, how long
	for q: Array in [[2.30, -0.25, 0.10, 0.62], [1.86, 0.42, -0.12, 0.74], [2.52, 0.62, -0.05, 0.52], [1.50, -0.30, 0.06, 0.66], [2.05, 1.45, 0.14, 0.60], [1.78, -1.15, -0.08, 0.62]]:
		at.append(Vector4(q[0], turn + q[1], q[2], q[3]))
	at.resize(8)
	m.set_shader_parameter("clawed", 6)
	m.set_shader_parameter("claws", PackedVector4Array(at))
	m.set_shader_parameter("claw_t", _furrows())
	world.laid["clawed%d" % world.laid.size()] = m # so that it follows the hour
	return m

func _furrows() -> Texture2D:
	const N := 256
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var deep := PackedFloat32Array() # below 0 is cut in, above it the wood stands up beside it
	deep.resize(N * N)
	for i in 5:
		var x := N * (0.14 + 0.18 * i)
		var from := N * (0.05 + 0.05 * absf(i - 2.0) + r.randf() * 0.05)
		var to := N * (0.95 - 0.09 * absf(i - 2.0) - r.randf() * 0.12)
		for y in range(int(from), int(to)):
			var f := clampf((y - from) / (to - from), 0.001, 0.999)
			var at := x + sin(f * 2.6 + i * 0.5) * N * 0.025 + noise.get_noise_2d(i * 30.0, y * 0.022) * N * 0.016
			var wide := N * 0.027 * pow(sin(PI * pow(f, 0.6)), 0.6) * (1.0 + 0.35 * noise.get_noise_2d(y * 0.05, i * 9.0))
			for px in range(maxi(0, int(at - wide * 3.0)), mini(N, int(at + wide * 3.0) + 1)):
				var e := absf(px - at) / maxf(wide, 0.5)
				var v := -1.0 + e * e if e < 1.0 else 0.45 * smoothstep(2.2, 1.1, e) * maxf(0.0, 0.5 + 0.9 * noise.get_noise_2d(px * 0.12 + i * 7.0, y * 0.035))
				var k := y * N + px
				if v < 0.0:
					deep[k] = minf(deep[k], v)
				elif deep[k] >= 0.0:
					deep[k] = maxf(deep[k], v)
	var im := Image.create_empty(N, N, false, Image.FORMAT_RF)
	for y in N:
		for x in N:
			im.set_pixel(x, y, Color(deep[y * N + x] * 0.5 + 0.5, 0, 0))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

# ---------- his prints

## Where he has walked since the storm: his round, and out to the first trunk and back
func trail() -> void:
	var t: Node = world.tracks
	if t == null:
		return
	var path := Curve2D.new()
	var pts: Array[Vector2] = [BED + Vector2(1.6, 1.2), ELK + Vector2(-1.6, 1.4), RUBS + Vector2(-0.6, -1.3), Vector2(-843.5, -1424.0), GATE + Vector2(-1.4, 0.6), Vector2(-832.6, -1413.6), GATE + Vector2(1.5, -1.0), Vector2(-841.5, -1428.5), RUBS + Vector2(1.4, 0.2), Vector2(-859.0, -1435.0), BED + Vector2(0.6, 1.9)]
	for i in pts.size():
		var way := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.17
		path.add_point(pts[i], -way, way)
	var s := 0.0
	var n := 0
	while s < path.get_baked_length() - 0.4:
		var p := path.sample_baked(s)
		var d := (path.sample_baked(s + 0.3) - p).normalized()
		var out := Vector2(-d.y, d.x) * (0.17 if n % 2 else -0.17)
		t.paw(p + out - d * 0.21, d.angle(), 1.32, false) # the hind paw comes down in front of where the front one was
		t.paw(p + out * 0.92 + d * 0.15, d.angle(), 1.32, true)
		s += rng.randf_range(0.56, 0.66)
		n += 1
