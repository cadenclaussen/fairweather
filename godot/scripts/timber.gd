extends RefCounted
## Builds things of wood, stone, cloth and snow: logs, boards, sheets. cabin.gd and tower.gd are made with it.
## Everything of one material becomes one surface. `mask` says how much snow may lie at a point (0 indoors).

const GRAIN := 2.7 # metres of wood in one picture: long, so that its knots do not come back like the joints of bamboo
var world: Node3D
var sts := {} # material name -> SurfaceTool
var mats := {}
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var mask := func(_p: Vector3) -> float: return 1.0

func _init(w: Node3D, seed_: int) -> void:
	world = w
	rng.seed = seed_
	noise.seed = seed_
	noise.frequency = 1.0
	wood("log", "rough_wood", Color(0.80, 0.70, 0.60))
	wood("pole", "rough_wood", Color(0.95, 0.86, 0.74))
	wood("board", "rough_wood", Color(0.72, 0.62, 0.52))
	wood("pale", "rough_wood", Color(0.92, 0.94, 0.92))
	wood("dark", "rough_wood", Color(0.45, 0.37, 0.30))
	wood("bark", "pine_bark", Color(0.75, 0.70, 0.66))
	wood("iron", "rusty_metal_02", Color(0.30, 0.26, 0.24))
	wood("stone", "rock_face_03", Color(0.80, 0.80, 0.80))
	wood("shingle", "grey_roof_01", Color(0.85, 0.80, 0.76))
	wood("cloth", "rough_linen", Color(0.47, 0.41, 0.31))
	wood("wool", "rough_linen", Color(0.24, 0.055, 0.045))
	wood("fur", "curly_teddy_natural", Color(0.26, 0.20, 0.155))
	var hide := StandardMaterial3D.new()
	hide.albedo_color = Color(0.88, 0.70, 0.50)
	hide.albedo_texture = world.noise_tex # thin and thick places
	hide.normal_enabled = true
	hide.normal_texture = world.tex("brown_leather", "nor_gl")
	hide.normal_scale = 1.6
	hide.roughness = 0.85
	mats["hide"] = hide
	var mud := StandardMaterial3D.new()
	mud.albedo_color = Color(0.43, 0.39, 0.33)
	mud.albedo_texture = world.tex("rock_face_03", "diffuse")
	mud.normal_enabled = true
	mud.normal_texture = world.tex("rock_face_03", "nor_gl")
	mud.roughness = 1.0
	mats["mud"] = mud
	var end := StandardMaterial3D.new()
	end.albedo_texture = _rings()
	end.roughness = 0.95
	mats["end"] = end
	var cord := StandardMaterial3D.new()
	cord.albedo_color = Color(0.42, 0.34, 0.24)
	cord.roughness = 1.0
	mats["cord"] = cord
	mats["snow"] = world.laid_snow(false)
	mats["drift"] = world.laid_snow(true)
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.80, 0.90, 0.97, 0.62)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.roughness = 0.08
	ice.metallic_specular = 0.7
	mats["ice"] = ice
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/hull_glass.gdshader")
	glass.set_shader_parameter("noise_t", world.noise_tex)
	mats["glass"] = glass

func wood(key: String, picture: String, tint: Color) -> void:
	var b := StandardMaterial3D.new()
	b.albedo_color = tint
	b.albedo_texture = world.tex(picture, "diffuse")
	b.normal_enabled = true
	b.normal_texture = world.tex(picture, "nor_gl")
	b.roughness_texture = world.tex(picture, "arm")
	b.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if picture == "rough_linen": # its own picture is blue
		b.albedo_texture = null
	var m: Material = world.whiten(b)
	if m is ShaderMaterial:
		m.set_shader_parameter("masked", 1.0)
	mats[key] = m

## The end of a sawn log: rings, cracks and a dark rim
## The end of a log: its rings, and where it has cracked as it dried
func _rings(cracks := [0.4, 2.3, -1.7], deep := 0.75, from := 0.0) -> ImageTexture:
	var im := Image.create(128, 128, true, Image.FORMAT_RGB8)
	for j in 128:
		for i in 128:
			var p := Vector2(i - 63.5, j - 63.5) / 63.5
			var r := p.length() + noise.get_noise_2d(p.x * 2.0 + from, p.y * 2.0) * 0.12
			var c := Color(0.50, 0.40, 0.29).lerp(Color(0.33, 0.25, 0.17), 0.5 + 0.5 * sin(r * 62.0 + noise.get_noise_1d(r * 9.0) * 5.0))
			c = c.lerp(Color(0.40, 0.38, 0.35), 0.45) # weathered grey
			var a := p.angle()
			for q: float in cracks:
				c = c.darkened(deep * smoothstep(0.05, 0.0, absf(angle_difference(a, q + r * 0.3)) * r) * smoothstep(0.95, 0.2, r))
			im.set_pixel(i, j, c.darkened(0.5 * smoothstep(0.86, 1.0, r)))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func st(key: String) -> SurfaceTool:
	if not sts.has(key):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts[key] = s
	return sts[key]

func tri(key: String, p: Array, n: Array, uv: Array) -> void:
	var s := st(key)
	var g: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if g.length_squared() < 1e-14:
		return
	for i: int in ([0, 2, 1] if g.dot(n[0] + n[1] + n[2]) > 0.0 else [0, 1, 2]):
		s.set_color(Color(mask.call(p[i]), 1, 1))
		s.set_normal(n[i])
		s.set_uv(uv[i])
		s.add_vertex(p[i])

func quad(key: String, p: Array, n: Array, uv: Array) -> void:
	tri(key, [p[0], p[1], p[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]])
	tri(key, [p[0], p[2], p[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]])

## Makes a model that is already placed solid, as a box round it that is turned with it
static func solid_thing(on: StaticBody3D, thing: Node3D) -> void:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var to := Transform3D.IDENTITY
		var n: Node3D = m
		while n != thing:
			to = n.transform * to
			n = n.get_parent()
		var b := to * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var big := thing.transform.basis.get_scale()
	solid(on, thing.transform * box.get_center(), box.size * big, thing.transform.basis.orthonormalized())

## A log or pole from a to b. It is never quite straight or round.
func rod(key: String, a: Vector3, b: Vector3, r0: float, r1 := -1.0, sides := 10, crooked := 1.0, end := "end", pieces := 0) -> void:
	if r1 < 0.0:
		r1 = r0
	var way := b - a
	var tall := way.length()
	var f := way / tall
	var u := f.cross(Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := f.cross(u)
	var n := pieces if pieces else clampi(ceili(tall / 0.45), 1, 12)
	var s := rng.randf() * 500.0
	var turn := rng.randf() * TAU
	var wide := maxf(1.0, roundf(TAU * r0 / 0.55))
	if r0 < 0.05:
		wide = 0.34
	var rings := []
	for i in n + 1:
		var t := i / float(n)
		var r := lerpf(r0, r1, t)
		var c := a + way * t + (u * noise.get_noise_2d(s, t * tall * 0.35) + v * noise.get_noise_2d(s + 50.0, t * tall * 0.35)) * r * 0.45 * crooked * sin(PI * t)
		var ring := []
		for k in sides + 1:
			var w := turn + TAU * (k % sides) / sides
			var out := u * cos(w) + v * sin(w)
			var rr := r * (1.0 + 0.10 * crooked * noise.get_noise_3d(cos(w) * 0.8 + s, sin(w) * 0.8, t * tall * 0.7))
			ring.append([c + out * rr, out, Vector2(k / float(sides) * wide * 0.5 + s, t * tall / GRAIN + s)])
		rings.append(ring)
	for i in n:
		for k in sides:
			var q := [rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]
			quad(key, q.map(func(e: Array) -> Vector3: return e[0]), q.map(func(e: Array) -> Vector3: return e[1]), q.map(func(e: Array) -> Vector2: return e[2]))
	if end:
		for e: Array in [[rings[0], a, -f], [rings[n], b, f]]:
			for k in sides:
				var w0 := TAU * k / sides + turn
				var w1 := TAU * (k + 1) / sides + turn
				tri(end, [e[1], e[0][k][0], e[0][k + 1][0]], [e[2], e[2], e[2]], [Vector2(0.5, 0.5), Vector2(0.5 + cos(w0) * 0.5, 0.5 + sin(w0) * 0.5), Vector2(0.5 + cos(w1) * 0.5, 0.5 + sin(w1) * 0.5)])

## A board from a to b (the grain runs along it), `wide` across and `thick` along `up`, with worn edges
func board(key: String, a: Vector3, b: Vector3, up: Vector3, wide: float, thick: float, worn := 1.0) -> void:
	var way := b - a
	var tall := way.length()
	var f := way / tall
	var x := f.cross(up).normalized() * wide * 0.5
	var y := x.cross(f).normalized() * thick * 0.5
	var c := minf(wide, thick) * 0.16
	var kx := 1.0 - c / (wide * 0.5)
	var ky := 1.0 - c / (thick * 0.5)
	var shape := [Vector2(-kx, -1), Vector2(kx, -1), Vector2(1, -ky), Vector2(1, ky), Vector2(kx, 1), Vector2(-kx, 1), Vector2(-1, ky), Vector2(-1, -ky)]
	var n := clampi(ceili(tall / 0.6), 1, 6)
	var s := Vector2(rng.randf(), rng.randf())
	var rings := []
	for i in n + 1:
		var t := i / float(n)
		var warp := y.normalized() * noise.get_noise_2d(s.x * 300.0, t * tall) * 0.006 * worn
		var edge := 1.0 + 0.03 * worn * noise.get_noise_2d(s.y * 300.0, t * tall * 2.0)
		rings.append(shape.map(func(q: Vector2) -> Vector3: return a + way * t + warp + x * q.x * edge + y * q.y))
	var run := s.x
	for k in 8:
		var m := (k + 1) % 8
		var p: Array = [rings[0][k], rings[0][m]]
		var across: float = p[0].distance_to(p[1])
		var side: Vector3 = (p[1] - p[0]).cross(f).normalized()
		if side.dot(x.normalized() * (shape[k].x + shape[m].x) + y.normalized() * (shape[k].y + shape[m].y)) < 0.0:
			side = -side
		for i in n:
			var v0 := s.y + i / float(n) * tall / GRAIN
			var v1 := s.y + (i + 1) / float(n) * tall / GRAIN
			quad(key, [rings[i][k], rings[i][m], rings[i + 1][m], rings[i + 1][k]], [side, side, side, side], [Vector2(run, v0), Vector2(run + across, v0), Vector2(run + across, v1), Vector2(run, v1)])
		run += across
	for e: Array in [[rings[0], -f], [rings[n], f]]:
		for k in range(1, 7):
			tri(key, [e[0][0], e[0][k], e[0][k + 1]], [e[1], e[1], e[1]], [s, s + Vector2(shape[k].x * wide, shape[k].y * thick), s + Vector2(shape[k + 1].x * wide, shape[k + 1].y * thick)])

## A block standing on its middle point
func block(key: String, at: Vector3, size: Vector3) -> void:
	board(key, at - Vector3(0, 0, size.z * 0.5), at + Vector3(0, 0, size.z * 0.5), Vector3.UP, size.x, size.y, 0.3)

## A soft sheet: `spot` gives the place of every point for u and v from 0 to 1
func sheet(key: String, n: int, m: int, spot: Callable, tile := 1.0, keep := Callable()) -> void:
	var ps := []
	for j in m + 1:
		for i in n + 1:
			ps.append(spot.call(i / float(n), j / float(m)))
	var ns := []
	for j in m + 1:
		for i in n + 1:
			var a: Vector3 = ps[j * (n + 1) + mini(i + 1, n)] - ps[j * (n + 1) + maxi(i - 1, 0)]
			var b: Vector3 = ps[mini(j + 1, m) * (n + 1) + i] - ps[maxi(j - 1, 0) * (n + 1) + i]
			ns.append(b.cross(a).normalized())
	var up := 0.0
	for c: Vector3 in ns:
		up += c.y
	if up < 0.0: # one side for the whole sheet, also where it hangs straight down
		ns = ns.map(func(c: Vector3) -> Vector3: return -c)
	var wide: float = ps[0].distance_to(ps[n]) / tile
	var deep: float = ps[0].distance_to(ps[m * (n + 1)]) / tile
	for j in m:
		for i in n:
			if keep.is_valid() and not keep.call((i + 0.5) / n, (j + 0.5) / m):
				continue
			var q := [j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i]
			quad(key, q.map(func(k: int) -> Vector3: return ps[k]), q.map(func(k: int) -> Vector3: return ns[k]),
				[Vector2(i / float(n) * wide, j / float(m) * deep), Vector2((i + 1) / float(n) * wide, j / float(m) * deep), Vector2((i + 1) / float(n) * wide, (j + 1) / float(m) * deep), Vector2(i / float(n) * wide, (j + 1) / float(m) * deep)])

## An animal's skin, laced into a frame of four poles. It hangs in the plane of `t`, x across and y up.
func stretched(t: Transform3D, wide: float, high: float) -> void:
	var poles := [[Vector2(-1.12, -1), Vector2(1.12, -1)], [Vector2(-1.12, 1), Vector2(1.12, 1)], [Vector2(-1, -1.12), Vector2(-1, 1.12)], [Vector2(1, -1.12), Vector2(1, 1.12)]]
	var half := Vector2(wide, high) * 0.5
	for i in 4:
		var z := 0.0 if i < 2 else 0.035
		rod("pole", t * Vector3(poles[i][0].x * half.x, poles[i][0].y * half.y, z), t * Vector3(poles[i][1].x * half.x, poles[i][1].y * half.y, z), 0.022, 0.017, 7, 1.5)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: # lashings
		for k in 4:
			var c := Vector3(q.x * half.x, q.y * half.y + (k - 1.5) * 0.009, 0.017)
			rod("cord", t * (c + Vector3(-0.026, 0, 0.022)), t * (c + Vector3(0.026, 0, 0.022)), 0.0045, -1.0, 5, 0.0, "")
	var s := rng.randf() * 100.0
	var rim := func(a: float) -> Vector2: # four legs, a neck and a tail
		var legs := 0.0
		for g: float in [0.80, 2.34, -0.72, -2.42]:
			legs += exp(-pow(angle_difference(a, g) / 0.17, 2.0)) * 0.30
		var neck := exp(-pow(angle_difference(a, PI / 2.0) / 0.26, 2.0)) * 0.20 + exp(-pow(angle_difference(a, -PI / 2.0) / 0.09, 2.0)) * 0.12
		return Vector2(cos(a), sin(a)) * (0.80 + legs + neck + noise.get_noise_2d(cos(a) * 3.0 + s, sin(a) * 3.0) * 0.06) * Vector2(0.84, 0.90)
	const M := 72
	for face: float in [1.0, -1.0]:
		for ring in 5:
			for k in M:
				var ps := []
				for c: Vector2i in [Vector2i(ring, k), Vector2i(ring, k + 1), Vector2i(ring + 1, k + 1), Vector2i(ring + 1, k)]:
					var e: Vector2 = rim.call(TAU * (c.y % M) / M) * (c.x / 5.0) * half
					ps.append(t * Vector3(e.x, e.y, 0.018 + noise.get_noise_2d(e.x * 4.0 + s, e.y * 4.0) * 0.012 + face * 0.002))
				var n := t.basis.z.normalized() * face
				quad("hide", ps, [n, n, n, n], ps.map(func(p: Vector3) -> Vector2: var l: Vector3 = t.affine_inverse() * p; return Vector2(l.x, l.y) * 0.22 + Vector2(s, s)))
	for k in 30: # the lacing
		var a := TAU * (k + 0.5) / 30.0
		var e: Vector2 = rim.call(a) * half * 0.975
		var d := Vector2(cos(a) * half.x, sin(a) * half.y)
		var to := d * minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
		rod("cord", t * Vector3(e.x, e.y, 0.02), t * Vector3(to.x, to.y, 0.022), 0.0042, -1.0, 4, 0.0, "")

## Icicles along the line from a to b
func icicles(a: Vector3, b: Vector3, many: int, longest: float) -> void:
	for i in many:
		var t := rng.randf()
		var p := a.lerp(b, t)
		var tall := longest * pow(rng.randf(), 2.2) * (0.6 + 0.8 * absf(noise.get_noise_1d(t * 6.0))) + 0.04
		rod("ice", p + Vector3(0, 0.02, 0), p - Vector3(0, tall, 0), 0.006 + tall * 0.045, 0.001, 6, 0.8, "")

func finish(parent: Node3D) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for key: String in sts:
		var s: SurfaceTool = sts[key]
		s.index()
		s.generate_tangents()
		s.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats[key])
	sts.clear()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	parent.add_child(mi)
	return mi

## A scanned model from assets/models, standing in `parent`
func model(parent: Node3D, n: String, t: Transform3D, snow := 0.0, tint := Color.WHITE) -> Node3D:
	var r: Node3D = (load("res://assets/models/%s/%s.gltf" % [n, n]) as PackedScene).instantiate()
	r.transform = t
	parent.add_child(r)
	if tint != Color.WHITE:
		for c: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			for i in c.mesh.get_surface_count():
				var m: BaseMaterial3D = c.mesh.surface_get_material(i).duplicate()
				m.albedo_color = tint
				c.set_surface_override_material(i, m)
	if snow > 0.0:
		for c: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			for i in c.mesh.get_surface_count():
				c.set_surface_override_material(i, world.whiten(c.mesh.surface_get_material(i), snow))
	return r

## A log or pole from a to b that he cannot walk through
static func solid_rod(body: StaticBody3D, a: Vector3, b: Vector3, r: float) -> void:
	solid(body, (a + b) * 0.5, Vector3(r * 1.8, a.distance_to(b), r * 1.8), Basis(Quaternion(Vector3.UP, (b - a).normalized())))

## Something solid. Boxes only, turned by `basis`.
static func solid(body: StaticBody3D, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.transform = Transform3D(basis, at)
	body.add_child(c)
