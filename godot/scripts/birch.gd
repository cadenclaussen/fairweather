extends RefCounted
## Grows birches in code: a white trunk, thin rising branches and cards of golden leaves.
## Surface 0 is bark, surface 1 is leaves. Trees with the same seed are the same tree.

static func grow(tree_seed: int, tall: float, bark: Material, leaves: Material, cards := 5, sides := 9) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = tree_seed
	var b := SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := SurfaceTool.new()
	l.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	var p := Vector3(0, -0.42, 0) if tall > 3.0 else Vector3(0, -0.12, 0)
	var dir := Vector3(r.randf_range(-0.06, 0.06), 1, r.randf_range(-0.06, 0.06))
	var steps := 14
	for i in steps + 1:
		pts.append(p)
		p += dir.normalized() * tall / steps
		dir += Vector3(r.randf_range(-0.07, 0.07), 0, r.randf_range(-0.07, 0.07))
		dir.x *= 0.9
		dir.z *= 0.9
	var wide := tall * 0.0115
	_tube(b, pts, wide, wide * 0.12, sides, 0.0)
	# Keep the woody silhouette identical when the leaf detail changes.
	var foliage := RandomNumberGenerator.new()
	foliage.seed = tree_seed + 1000
	var mid := Vector3(0, tall * 0.66, 0)
	var n := int(16 + tall * 1.1)
	for i in n:
		var f := lerpf(0.26, 0.97, pow(float(i) / (n - 1), 0.85))
		var k := f * steps
		var at := pts[int(k)].lerp(pts[mini(int(k) + 1, steps)], k - int(k))
		var yaw := i * 2.4 + r.randf_range(-0.4, 0.4)
		var long := tall * lerpf(0.23, 0.07, clampf((f - 0.35) / 0.65, 0, 1)) * r.randf_range(0.75, 1.2)
		var d := Vector3(cos(yaw), r.randf_range(0.65, 1.1), sin(yaw)).normalized()
		var arm: Array[Vector3] = []
		for q in 6:
			arm.append(at)
			at += d * long / 5.0
			d = (d + Vector3(0, -0.17, 0) + Vector3(r.randf_range(-0.1, 0.1), 0, r.randf_range(-0.1, 0.1))).normalized()
		_tube(b, arm, wide * lerpf(0.30, 0.12, f), 0.004, 4 if sides > 5 else 3, 0.75)
		# Fork off the main limb so the outer sprays have woody support.
		if sides > 5:
			for side in [-1.0, 1.0]:
				var start := 2 if side < 0 else 3
				var fork := Vector3(-sin(yaw) * side, 0.45, cos(yaw) * side) * long * 0.20
				var twig: Array[Vector3] = [arm[start], arm[start + 1] + fork * 0.58, arm[start + 2] + fork]
				_tube(b, twig, wide * 0.085, 0.002, 3, 0.85)
				_card(l, foliage, twig[2], fork.normalized(), foliage.randf_range(0.66, 1.02), mid)
		for c in cards:
			var u := lerpf(0.3, 1.0, (c + foliage.randf()) / cards) * 5.0
			var o := arm[mini(int(u), 4)].lerp(arm[mini(int(u) + 1, 5)], u - int(u))
			var out := (Vector3(cos(yaw), 0, sin(yaw)) + Vector3(foliage.randf_range(-1, 1), foliage.randf_range(-0.75, 0.45), foliage.randf_range(-1, 1))).normalized()
			_card(l, foliage, o, out, foliage.randf_range(0.85, 1.35) * minf(1.0, 0.35 + tall * 0.06) * sqrt(5.0 / cards), mid)
	b.set_material(bark)
	var mesh := b.commit()
	l.set_material(leaves)
	l.commit(mesh)
	var stem := PackedVector3Array([pts[0]])
	for i in range(1, pts.size()):
		if tall < 3.0 and i != steps and i % 5 != 0:
			continue
		stem.append(pts[i])
		if pts[i].y > 3.5:
			break
	mesh.set_meta("stem", stem)
	mesh.set_meta("radius", wide)
	return mesh

static func _card(l: SurfaceTool, r: RandomNumberGenerator, o: Vector3, up: Vector3, size: float, mid: Vector3) -> void:
	var side := up.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1))).normalized() * size * 0.5
	var bend := up.cross(side).normalized() * size * r.randf_range(-0.14, 0.14)
	# lit as part of a round crown, and darker towards the middle of it
	var away := o - mid
	var n := (away.normalized() + Vector3(0, 0.35, 0) + up * 0.3).normalized()
	var shade := clampf(0.62 + Vector2(away.x, away.z).length() * 0.22, 0.6, 1.0) * r.randf_range(0.86, 1.1)
	var v := [o - side, o + side, o + side + up * size + bend, o - side + up * size + bend]
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 1, 2, 0, 2, 3]:
		l.set_color(Color(shade, shade, shade))
		l.set_normal(n)
		l.set_uv(uv[i])
		l.add_vertex(v[i])

static func _tube(b: SurfaceTool, pts: Array[Vector3], r0: float, r1: float, sides: int, dark: float) -> void:
	var rings := []
	var up := 0.0
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3(0.3, 0.1, 1)).normalized()
		var y := x.cross(d)
		var f := float(i) / (pts.size() - 1)
		var w := lerpf(r0, r1, f) * (1.35 if i == 0 and dark == 0.0 else 1.0)
		if i > 0:
			up += pts[i].distance_to(pts[i - 1])
		var ring := []
		for k in sides + 1:
			var a := k * TAU / sides
			var n := x * cos(a) + y * sin(a)
			ring.append([pts[i] + n * w, n, Vector2(a * r0, up)])
		rings.append(ring)
	for i in pts.size() - 1:
		for k in sides:
			for q in [rings[i][k], rings[i][k + 1], rings[i + 1][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]:
				b.set_color(Color(dark, 0, 0))
				b.set_normal(q[1])
				b.set_uv(q[2])
				b.add_vertex(q[0])
