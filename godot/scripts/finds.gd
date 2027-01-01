extends RefCounted
## The things made in code that he finds on the open day: the trapper's knife, his ice pick, the tin of peaches and the climbing rope.

const BLADE := 0.150 # how long the trapper's blade is: Wren's own is 0.118
const TIN := Vector2(0.0505, 0.119) # half as wide as it is, and how high

static func _metal(tint: Color, rough: float, picture := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.metallic = 0.85
	m.roughness = rough
	return m

## A solid turned round Y. Each row is [height, half as wide, half as thick, where its middle is: x]
static func turned(on: Node3D, m: Material, rows: Array, sides := 28, bumps := Callable()) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := []
	for r: Array in rows:
		var ring := []
		for k in sides + 1:
			var a := (k % sides) * TAU / sides
			var much := 1.0 + (bumps.call(r[0], a) as float if bumps.is_valid() else 0.0)
			ring.append(Vector3(cos(a) * r[1] * much + (r[3] if r.size() > 3 else 0.0), r[0], sin(a) * r[2] * much))
		v.append(ring)
	for i in rows.size() - 1:
		for k in sides:
			for j: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1), Vector2i(i + 1, k)]:
				st.set_smooth_group(0)
				st.set_uv(Vector2(j.y / float(sides), rows[j.x][0] * 8.0))
				st.add_vertex(v[j.x][j.y])
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	on.add_child(mi)
	return mi

## The trapper's knife: a grip of antler, a brass guard and a long clipped blade. As in snare.gd, Y runs along it with the
## blade up, zero is where the hand closes, and -X is the edge.
static func knife() -> Node3D:
	var out := Node3D.new()
	var horn := StandardMaterial3D.new()
	horn.albedo_color = Color(0.43, 0.35, 0.25)
	horn.roughness = 0.55
	horn.vertex_color_use_as_albedo = true
	horn.normal_enabled = true
	horn.normal_scale = 0.8
	horn.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	horn.uv1_triplanar = true
	horn.uv1_scale = Vector3(22, 5, 22)
	var n := FastNoiseLite.new()
	n.seed = 12
	n.frequency = 1.0
	var rows := []
	for i in 25:
		var t := i / 24.0
		var y := lerpf(-0.066, 0.046, t)
		var fat := 0.0128 + 0.0026 * pow(1.0 - t, 2.0) + 0.0008 * sin(t * 9.0)
		fat *= sqrt(clampf(1.0 - pow(1.0 - minf(t / 0.07, 1.0), 2.0), 0.02, 1.0)) # round at the end
		rows.append([y, fat * 1.12, fat * 0.90, 0.0025 * sin(t * PI)])
	turned(out, horn, rows, 28, func(y: float, a: float) -> float: # the furrows of an antler run along it
		var f := n.get_noise_3d(cos(a) * 2.6, y * 16.0, sin(a) * 2.6)
		return -0.13 * pow(1.0 - minf(absf(f) * 3.4, 1.0), 2.0) + 0.05 * f)
	var brass := _metal(Color(0.62, 0.45, 0.20), 0.42)
	turned(out, brass, [[0.0455, 0.001, 0.001], [0.0455, 0.0150, 0.0118], [0.0500, 0.0150, 0.0118], [0.0500, 0.001, 0.001]])
	turned(out, brass, [[0.0498, 0.001, 0.001, -0.004], [0.0500, 0.0245, 0.0095, -0.004], [0.0512, 0.0258, 0.0105, -0.004], [0.0548, 0.0258, 0.0105, -0.004], [0.0560, 0.0245, 0.0095, -0.004], [0.0562, 0.001, 0.001, -0.004]])
	turned(out, brass, [[-0.0675, 0.001, 0.001], [-0.0670, 0.0045, 0.0045], [-0.0650, 0.0055, 0.0055], [-0.0630, 0.0055, 0.0055]], 14)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.60, 0.62, 0.65)
	steel.metallic = 0.88
	steel.roughness = 0.24
	steel.vertex_color_use_as_albedo = true
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var b := MeshInstance3D.new()
	b.name = "blade"
	b.mesh = blade(false)
	b.material_override = steel
	out.add_child(b)
	return out

static func blade(blood: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var smear := FastNoiseLite.new()
	smear.seed = 5
	smear.frequency = 26.0
	const N := 48
	const ACROSS := 14
	for face: float in [1.0, -1.0]:
		for i in N + 1:
			var t := i / float(N)
			# the back is straight, and hollowed out towards the point. The edge sweeps up to meet it
			var tip := smoothstep(0.62, 1.0, t)
			var back := 0.0130 - 0.0105 * tip - 0.0022 * sin(tip * PI)
			var edge := -0.0165 - 0.0022 * sin(t * PI * 0.9) + 0.0190 * pow(t, 7.0)
			for k in ACROSS + 1:
				var q := k / float(ACROSS)
				var fat := 0.0021 * (1.0 if q < 0.45 else 1.0 - (q - 0.45) / 0.55) * (1.0 - 0.75 * t * t)
				var groove := smoothstep(0.10, 0.17, q) * smoothstep(0.34, 0.27, q) * smoothstep(0.04, 0.10, t) * smoothstep(0.66, 0.58, t)
				fat -= 0.0008 * groove
				var c := Color.WHITE * (1.0 - 0.35 * groove) if q < 0.5 else Color(1.2, 1.2, 1.2)
				if blood:
					var on := smoothstep(-0.10, 0.25, smear.get_noise_2d(lerpf(back, edge, q) * 0.8, t * 0.10) + (q - 0.62) * 1.1 + smoothstep(0.25, 0.5, t) * 0.55 - 0.18)
					c = c.lerp(Color(0.135, 0.006, 0.005), on * 0.96)
				st.set_smooth_group(-1 if q >= 0.5 else 0)
				st.set_color(c)
				st.add_vertex(Vector3(lerpf(back, edge, q), 0.055 + t * BLADE, fat * face))
	for f in 2:
		for i in N:
			for k in ACROSS:
				var a := f * (N + 1) * (ACROSS + 1) + i * (ACROSS + 1) + k
				var b := a + ACROSS + 1
				for j: int in ([a, b, a + 1, a + 1, b, b + 1] if f == 0 else [a, a + 1, b, a + 1, b + 1, b]):
					st.add_index(j)
	st.generate_normals()
	return st.commit()

static func tinned() -> StandardMaterial3D:
	var tin := StandardMaterial3D.new()
	tin.albedo_texture = load("res://assets/textures/rusty_metal_02/rusty_metal_02_diffuse.jpg")
	tin.albedo_color = Color(0.86, 0.84, 0.82)
	tin.metallic = 0.55
	tin.roughness = 0.55
	tin.uv1_triplanar = true
	tin.uv1_scale = Vector3.ONE * 5.0
	return tin

## A sealed tin with its paper label. It stands on its own zero.
static func peaches() -> Node3D:
	var out := Node3D.new()
	var r := TIN.x
	var h := TIN.y
	var tin := tinned()
	var rows := [[0.0025, 0.0005], [0.0025, r - 0.004], [0.0, r - 0.0025], [0.0, r], [0.0035, r + 0.0006], [0.0045, r - 0.0012]]
	rows.append([h - 0.0045, r - 0.0012])
	rows.append_array([[h - 0.0035, r + 0.0006], [h, r], [h, r - 0.0025], [h - 0.0035, r - 0.0035]]) # the rim, and the lid inside it
	for q: Array in [[0.80, 0.0], [0.77, 0.0012], [0.73, 0.0012], [0.70, 0.0], [0.52, 0.0], [0.49, 0.0010], [0.46, 0.0], [0.01, 0.0]]:
		rows.append([h - 0.0035 + q[1], r * q[0]])
	turned(out, tin, rows.map(func(q: Array) -> Array: return [q[0], q[1], q[1]]), 56)
	label(out)
	return out

## Its paper label
static func label(out: Node3D) -> void:
	var r := TIN.x
	var h := TIN.y
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://assets/textures/peach_label.png")
	paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paper.alpha_scissor_threshold = 0.5
	paper.roughness = 0.78
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 64
	for i in SIDES:
		for j: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i, 1), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var a := -j.x * TAU / SIDES
			var way := Vector3(cos(a), 0, sin(a))
			st.set_normal(way)
			st.set_uv(Vector2(j.x / SIDES, j.y))
			st.add_vertex(way * (r - 0.0007) + Vector3(0, lerpf(h - 0.0065, 0.0065, j.y), 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = paper
	out.add_child(mi)

## The climbing rope: fifty metres and more, laid in a ring by hand, held together by a few turns of its own end, which then lies loose on the ground
static func rope() -> Node3D:
	const THICK := 0.0055
	const RING := 0.235
	const TURNS := 34
	var slots: Array[Vector2] = [] # where each turn lies in the bundle: how far out, how high
	for row in 6:
		for k in 9 - row:
			slots.append(Vector2((k - (8 - row) * 0.5) * 0.0113, THICK + row * 0.0097))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# no turn is as wide as the one before, and each lies a little askew
	var own: Array[Vector3] = []
	for i in TURNS + 1:
		own.append(Vector3(rng.randfn(0.0, 0.007), rng.randf() * TAU, rng.randf_range(0.004, 0.013)))
	var line: Array[Vector3] = []
	for i in TURNS * 72:
		var a := i * TAU / 72.0
		var turn := i / 72
		var t := fmod(a, TAU) / TAU
		# it goes over to its next place under the wrapping
		var over := smoothstep(0.93, 1.0, t)
		var s: Vector2 = slots[turn].lerp(slots[mini(turn + 1, slots.size() - 1)], over)
		var mine := own[turn].lerp(own[turn + 1], over)
		var away := sin(t * PI) # and lies looser far from it
		var out := RING + s.x * (1.0 + away * 0.45) + (mine.x + sin(a * 2.0 + mine.y) * mine.z) * away + sin(a + 0.6) * 0.014
		line.append(Vector3(cos(a) * out, maxf(THICK, s.y * (1.0 - away * 0.20) + sin(a * 3.0 + mine.y * 2.0) * 0.0025 * away), sin(a) * out * 1.09))
	# the wrapping: round the bundle, whose middle is here
	var middle := Vector3(RING + 0.008, 0.030, 0)
	for i in 9 * 20 + 1:
		var a := i * TAU / 20.0 + 0.9
		var p := middle + Vector3(cos(a) * 0.0500, sin(a) * 0.0360, 0.056 - i * 0.00066)
		line.append(Vector3(p.x, maxf(p.y, THICK * 0.6), p.z))
	var end := line[-1]
	var tail := line.size() # from here on it is loose
	for i in range(1, 40):
		var t := i / 39.0
		line.append(Vector3(end.x + 0.05 * sin(t * 2.0) + t * 0.20, lerpf(end.y, THICK, smoothstep(0.0, 0.16, t)), end.z - 0.03 * t - 0.17 * t * t + 0.05 * sin(t * 6.0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 9
	var far := 0.0
	var loose := 0.0
	var side := Vector3.UP
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		side = (side - way * side.dot(way)).normalized()
		var other := way.cross(side)
		far += line[i].distance_to(line[i - 1]) if i else 0.0
		loose += line[i].distance_to(line[i - 1]) if i >= tail else 0.0
		for k in SIDES + 1:
			var a := k * TAU / SIDES
			var n := side * cos(a) + other * sin(a)
			st.set_normal(n)
			st.set_tangent(Plane(-side * sin(a) + other * cos(a), 1.0))
			st.set_uv(Vector2(k / float(SIDES), far))
			st.set_uv2(Vector2(loose, 0))
			st.add_vertex(line[i] + n * THICK * (0.4 if i == line.size() - 1 else 1.0))
	for i in line.size() - 1:
		for k in SIDES:
			var q := i * (SIDES + 1) + k
			for j: int in [q, q + 1, q + SIDES + 1, q + 1, q + SIDES + 2, q + SIDES + 1]:
				st.add_index(j)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rope.gdshader")
	m.set_shader_parameter("root", end)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	return mi

## The trapper's ice pick: an ash shaft with leather round its grip and a spike at its foot, and a forged head with a long toothed pick
## to one side and a small adze to the other. Y runs up the shaft, 0 is its middle, and the pick points along -Z.
const PICK_HEAD := 0.285 # how high its head sits

static func ice_pick() -> Node3D:
	var out := Node3D.new()
	var ash := StandardMaterial3D.new()
	ash.albedo_texture = load("res://assets/textures/rough_wood/rough_wood_diffuse.jpg")
	ash.albedo_color = Color(0.86, 0.70, 0.52)
	ash.roughness = 0.62
	ash.uv1_triplanar = true
	ash.uv1_scale = Vector3(9.0, 1.6, 9.0)
	var rows := []
	for i in 41:
		var t := i / 40.0
		var y := lerpf(-0.285, PICK_HEAD + 0.016, t)
		var fat := 0.0142 + 0.0022 * smoothstep(0.30, 0.0, t) + 0.0012 * smoothstep(0.75, 1.0, t)
		rows.append([y, fat * 0.86, fat * 1.12])
	rows.append([PICK_HEAD + 0.019, 0.0105, 0.0135])
	rows.append([PICK_HEAD + 0.0195, 0.0005, 0.0005])
	turned(out, ash, rows, 26, func(y: float, a: float) -> float: return 0.012 * sin(y * 31.0 + a * 2.0) * sin(y * 13.0))
	# leather wound round the grip, each turn a little over the last
	var leather := StandardMaterial3D.new()
	leather.albedo_texture = load("res://assets/textures/brown_leather/brown_leather_diffuse.jpg")
	leather.normal_enabled = true
	leather.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	leather.albedo_color = Color(0.46, 0.35, 0.27)
	leather.roughness = 0.8
	leather.uv1_triplanar = true
	leather.uv1_scale = Vector3.ONE * 7.0
	var wound := []
	for i in 97:
		var t := i / 96.0
		var y := lerpf(-0.245, -0.025, t)
		wound.append([y, 0.0155 + 0.0016 * smoothstep(0.4, 0.0, t), 0.0193 + 0.0018 * smoothstep(0.4, 0.0, t)])
	wound.push_front([-0.2455, 0.0130, 0.0165])
	wound.push_back([-0.0245, 0.0118, 0.0155])
	turned(out, leather, wound, 26, func(y: float, a: float) -> float: # the edge of the strip winds up the shaft
		var f := fposmod(y / 0.019 - a / TAU, 1.0)
		return 0.055 * f - 0.05 * exp(-pow(minf(f, 1.0 - f) / 0.07, 2.0)))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.36, 0.35, 0.34)
	steel.metallic = 0.45 # old forged iron: more would only mirror the blue of the sky
	steel.roughness = 0.46
	steel.vertex_color_use_as_albedo = true
	steel.normal_enabled = true
	steel.normal_scale = 0.35
	steel.normal_texture = load("res://assets/textures/rusty_metal_02/rusty_metal_02_nor_gl.jpg")
	steel.uv1_triplanar = true
	steel.uv1_scale = Vector3.ONE * 9.0
	# the spike and its collar
	turned(out, steel, [[-0.345, 0.0004, 0.0004], [-0.338, 0.0018, 0.0018], [-0.315, 0.0052, 0.0052], [-0.302, 0.0078, 0.0082], [-0.300, 0.0150, 0.0188], [-0.297, 0.0156, 0.0196], [-0.262, 0.0154, 0.0192], [-0.259, 0.0148, 0.0184], [-0.258, 0.0120, 0.0150]], 22)
	var forged := SurfaceTool.new()
	forged.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the eye the shaft goes through
	var eye := []
	for q: Array in [[-0.0275, 0.86], [-0.0255, 1.0], [0.0115, 1.0], [0.0135, 0.90]]:
		eye.append(_section(Vector3(0, PICK_HEAD + q[0], 0), Vector3(0.0180 * q[1], 0, 0), Vector3(0, 0, 0.0225 * q[1]), 0.45, 0.72))
	_loft(forged, eye)
	# the pick: high and thin, bent down, with teeth on its lower edge
	var rings := []
	const MANY := 64
	for i in MANY + 1:
		var t := i / float(MANY)
		var high := lerpf(0.0155, 0.0030, pow(t, 0.85))
		var low := high
		if t > 0.42:
			low -= 0.0036 * (1.0 - t * 0.4) * fposmod((t - 0.42) / 0.58 * 7.0, 1.0)
		var bend := Vector3(0, -0.058 * pow(t, 1.9), -0.0165 - 0.172 * t)
		var way := Vector3(0, -0.058 * 1.9 * pow(t, 0.9), -0.172).normalized()
		var up := Vector3(1, 0, 0).cross(way).normalized()
		up = up if up.y > 0.0 else -up
		var thin := lerpf(0.0062, 0.0014, smoothstep(0.0, 1.0, t))
		var middle := Vector3(0, PICK_HEAD - 0.007, 0) + bend + up * (high - low) * 0.5
		rings.append(_section(middle, Vector3(thin, 0, 0), up * (high + low) * 0.5, 0.55, lerpf(0.62, 1.0, smoothstep(0.35, 0.95, t))))
	_loft(forged, rings)
	# the adze: it widens and thins to an edge
	var back := []
	for i in 19:
		var t := i / 18.0
		back.append(_section(Vector3(0, PICK_HEAD - 0.007 - 0.020 * t * t, 0.0165 + 0.066 * t), Vector3(lerpf(0.0085, 0.0235, smoothstep(0.1, 1.0, t)), 0, 0), Vector3(0, lerpf(0.0125, 0.0009, pow(t, 0.7)), 0.0008), 0.3, lerpf(0.62, 1.0, smoothstep(0.6, 1.0, t))))
	_loft(forged, back)
	# two tongues down the shaft, each with its rivets
	for s: float in [-1.0, 1.0]:
		var tongue := []
		for i in 7:
			var t := i / 6.0
			tongue.append(_section(Vector3(s * 0.0133, PICK_HEAD - 0.024 - 0.085 * t, 0), Vector3(0.0012, 0, 0), Vector3(0, 0, 0.0075 * (sqrt(1.0 - pow(maxf(t - 0.8, 0.0) / 0.2, 2.0) * 0.9))), 0.5, 0.70))
		_loft(forged, tongue)
	var head := MeshInstance3D.new()
	forged.generate_normals()
	head.mesh = forged.commit()
	head.material_override = steel
	out.add_child(head)
	for s: float in [-1.0, 1.0]:
		for y: float in [-0.052, -0.088]:
			var m := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = 0.0034
			ball.height = 0.0036
			ball.radial_segments = 12
			ball.rings = 6
			m.mesh = ball
			m.material_override = steel
			m.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * 0.0146, PICK_HEAD + y, 0))
			out.add_child(m)
	return out

## Eight corners of a bar with its edges hammered off: half its width and half its height as arrows, and how bright it is worn
static func _section(at: Vector3, a: Vector3, b: Vector3, cut: float, bright: float) -> Array:
	var k := 1.0 - cut * 0.6
	return [[at + a + b * k * 0.8, at + a * k + b, at - a * k + b, at - a + b * k * 0.8, at - a - b * k * 0.8, at - a * k - b, at + a * k - b, at + a - b * k * 0.8], bright]

static func _loft(st: SurfaceTool, rings: Array) -> void:
	var put := func(p: Array, c: Array, inside: Vector3) -> void:
		var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
		var order := [0, 1, 2] if n.dot((p[0] + p[1] + p[2]) / 3.0 - inside) < 0.0 else [0, 2, 1] # clockwise seen from outside
		for i: int in order:
			st.set_smooth_group(-1)
			st.set_color(Color(c[i], c[i], c[i] * 1.01))
			st.add_vertex(p[i])
	var middle := func(r: Array) -> Vector3: return r[0].reduce(func(a: Vector3, b: Vector3) -> Vector3: return a + b) / 8.0
	for i in rings.size() - 1:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		var m: Vector3 = (middle.call(a) + middle.call(b)) * 0.5
		for k in 8:
			var j := (k + 1) % 8
			var edge: float = 1.18 if k % 2 == 0 else 1.0 # the worn edges shine
			put.call([a[0][k], a[0][j], b[0][k]], [a[1] * edge, a[1] * edge, b[1] * edge], m)
			put.call([a[0][j], b[0][j], b[0][k]], [a[1] * edge, b[1] * edge, b[1] * edge], m)
	for e: Array in [[rings[0], rings[1]], [rings[-1], rings[-2]]]:
		var c: Vector3 = middle.call(e[0])
		for k in 8:
			put.call([c, e[0][0][k], e[0][0][(k + 1) % 8]], [e[0][1], e[0][1], e[0][1]], middle.call(e[1]))
