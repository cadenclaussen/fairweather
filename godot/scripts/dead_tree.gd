extends RefCounted
## Grows trees that have been dead for years: no needles, no bark, the wood bleached white, the tops broken off.
## UV is metres round and up. COLOR.r is 0 on the trunk and 1 on the thinnest twig, COLOR.g is over 0 where the wood is broken (less, the deeper
## between the splinters) and COLOR.b is 1 on earth that still hangs between the roots.

var r := RandomNumberGenerator.new()
var own := RandomNumberGenerator.new() # for the ends, so that the rest of a tree does not change with them
var foot := "" # how its lower end looks: "" stands in the ground, "root" was torn out with its roots, "snap" broke off its stump
const SNAPS := 0.105 # how high up it broke, of its whole height
var st: SurfaceTool
var stubs := 0.0
var fine := 2 # 2 close by, 1 from 20 m on (and for its shadow), 0 far off

## `kind`: "spruce" has short straight branches in rings, "birch" long crooked ones that fork
## `stubs` is how many of its branches have broken off, `foot` how it came down
static func grow(seed_: int, tall: float, kind: String, whole := 0.8, stubs := 0.0, foot := "") -> Dictionary:
	var out := {}
	for level in 3:
		var t: RefCounted = new()
		t.r.seed = seed_
		t.own.seed = seed_ + 100
		t.foot = foot
		t.fine = level
		t.stubs = stubs
		t.st = SurfaceTool.new()
		t.st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var stem: PackedVector3Array = t._tree(tall, kind, whole)
		out[level] = t.st.commit()
		out.stem = stem
	out.radius = tall * (0.0125 if kind == "spruce" else 0.0105)
	return out

func _tree(tall: float, kind: String, whole: float) -> PackedVector3Array:
	var steps := 26
	var pts: Array[Vector3] = []
	var wides: Array[float] = []
	var p := Vector3(0, 0.0 if foot else -0.5, 0)
	var from := SNAPS if foot == "snap" else 0.0
	var dir := Vector3(r.randf_range(-0.05, 0.05), 1, r.randf_range(-0.05, 0.05))
	var bend := 0.018 if kind == "spruce" else 0.075
	var wide := tall * (0.0125 if kind == "spruce" else 0.0105)
	for i in steps + 1:
		pts.append(p)
		var f := lerpf(from, whole, float(i) / steps)
		var flare := 1.0 + (0.0 if foot == "snap" else 0.9) * exp(-maxf(p.y + 0.1, 0.0) / (wide * 2.6))
		wides.append(wide * flare * (1.0 - f) ** (0.8 if kind == "spruce" else 0.72) + 0.006)
		p += dir.normalized() * tall * (whole - from) / steps
		dir += Vector3(r.randf_range(-bend, bend), 0, r.randf_range(-bend, bend))
		dir.x *= 0.92
		dir.z *= 0.92
	_trunk(pts, wides)
	if whole < 0.2: # only a stump
		pass
	elif kind == "spruce":
		_rings(pts, wides, tall, whole)
	else:
		_limbs(pts, wides, tall, whole)
	var stem := PackedVector3Array([pts[0]])
	for i in range(1, pts.size()):
		if i % 3 == 0:
			stem.append(pts[i])
		if pts[i].y > 3.5:
			break
	return stem

## The trunk with its roots and hollows, and a splintered end
func _trunk(pts: Array[Vector3], wides: Array[float]) -> void:
	var sides: int = [6, 10, 20][fine]
	var a := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	var twist := r.randf_range(-0.10, 0.10)
	var rows := []
	var up := 0.0
	var sub := 2 if fine == 2 else 1
	var n := (pts.size() - 1) * sub
	for i in n + 1:
		var u := float(i) / sub
		var j := mini(int(u), pts.size() - 2)
		var c := pts[j].lerp(pts[j + 1], u - j)
		var w := lerpf(wides[j], wides[j + 1], u - j)
		var d := (pts[j + 1] - pts[j]).normalized()
		var x := d.cross(Vector3(0.3, 0.1, 1)).normalized()
		var y := x.cross(d)
		if i > 0:
			up += tall_step(pts, sub, j)
		var root := 0.0 if foot == "snap" else exp(-maxf(c.y, 0.0) / (wides[4] * 3.2))
		var row := []
		for k in sides + 1:
			var g := TAU * k / sides
			var t := g + c.y * twist
			var lump := 1.0 + 0.05 * sin(2.0 * t + a[0]) + 0.045 * sin(3.0 * t + a[1] + c.y * 0.7) + 0.02 * sin(7.0 * t + a[2])
			lump += root * 0.55 * maxf(0.0, cos(2.5 * g + a[0]) * cos(1.5 * g + a[1])) # the tops of the roots
			var o := x * cos(g) + y * sin(g)
			var q := c + o * w * lump
			row.append([q, Vector2(g * maxf(wides[6], 0.06), up)])
		rows.append(row)
	_break(rows, n, (pts[-1] - pts[-2]).normalized(), pts[-1], wides[-1])
	if foot == "snap":
		_break(rows, 0, (pts[0] - pts[1]).normalized(), pts[0], wides[0])
	_skin(rows, 0.0)
	if foot == "root":
		_torn(pts[0], wides[0])

## Broken wood: the end is solid and stands up in splinters, longer towards the side where it tore last. `at` is the row of the trunk that ends there.
func _break(rows: Array, at: int, d: Vector3, middle: Vector3, wide: float) -> void:
	var edge: Array = rows[at]
	var m := edge.size() - 1
	var rings: int = [2, 3, 7][fine]
	var side := (edge[own.randi() % m][0] as Vector3) - middle
	side = side.normalized()
	var most := minf(wide * 5.0, 0.34)
	var tears: Array[float] = []
	for k in 20: # the splinters run in bundles
		tears.append(own.randf() ** 2.2)
	var grid := []
	var highs := []
	for q in rings + 1:
		var f := 1.0 - float(q) / rings
		var row := []
		var line := []
		for k in m:
			var o := ((edge[k][0] as Vector3) - middle) * f
			var tear: float = tears[(k * 20 / m + q * 3) % 20] * lerpf(0.55, 1.0, own.randf())
			var high := most * (0.16 + 0.34 * (o.dot(side) / wide) + 0.62 * tear * lerpf(0.75, 1.0, f))
			if q == rings:
				o = Vector3.ZERO
				high = most * 0.2
			line.append(maxf(high, -0.1 * most))
			row.append(middle + o * (1.0 + 0.06 * own.randf_range(-1, 1) * f) + d * line[-1])
		grid.append(row)
		highs.append(line)
	for k in m + 1: # the trunk goes up with it
		edge[k][0] = grid[0][k % m]
	for q in rings:
		for k in m:
			var j := (k + 1) % m
			var four := [[q, k], [q, j], [q + 1, k], [q, j], [q + 1, j], [q + 1, k]]
			for t in [0, 3]:
				var p: Array[Vector3] = []
				for e in 3:
					p.append(grid[four[t + e][0]][four[t + e][1]])
				var n := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
				if n.dot(d) < 0.0:
					n = -n
				for e in 3:
					var high: float = highs[four[t + e][0]][four[t + e][1]]
					st.set_color(Color(0, clampf(0.30 + 0.75 * high / most, 0.2, 1.0), 0))
					st.set_normal(n)
					var o := p[e] - middle
					st.set_uv(Vector2(o.dot(side) * 1.0 + o.dot(side.cross(d)) * 0.8, o.dot(d)))
					st.add_vertex(p[e])

## It was torn out of the ground: its roots spread out from the foot, broken off, with earth still caught between them
func _torn(on: Vector3, wide: float) -> void:
	var many: int = 13
	var bulk := FastNoiseLite.new()
	bulk.seed = own.randi() % 1000
	bulk.frequency = 2.6
	# the earth: a ragged lens, thicker in the middle
	var sides: int = [9, 14, 30][fine]
	var far := wide * 3.5
	var back := []
	var rings: int = [3, 4, 9][fine]
	for face in 2:
		var rows := []
		for q in rings + 1:
			var f := float(q) / rings
			var row := []
			for k in sides + 1:
				var g := TAU * (k % sides) / sides
				var out := Vector3(cos(g), 0, sin(g))
				var rim := far * (0.80 + 0.42 * bulk.get_noise_3d(out.x * 0.7, 3.0, out.z * 0.7) + 0.10 * sin(g * 5.0 + 1.0))
				var o := out * lerpf(0.0, rim, f)
				var lump := bulk.get_noise_3d(o.x * 2.0, face * 7.0, o.z * 2.0) * 0.17 + bulk.get_noise_3d(o.x * 6.0, face * 7.0, o.z * 6.0) * 0.06
				var thick := (1.0 - f * f) * wide * (0.95 if face == 0 else 1.10) + lump * (1.0 - f ** 4.0)
				row.append([on + o + Vector3.UP * (-thick if face == 0 else thick * 0.9 + 0.02), Vector2(o.x, o.z)])
			rows.append(row)
		if face == 0: # so that it looks outwards on both sides
			for row: Array in rows:
				row.reverse()
		_skin(rows, 0.0, 1.0)
	for i in many:
		var g := TAU * i / many + own.randf_range(-0.2, 0.2)
		var out := Vector3(cos(g), 0, sin(g))
		var d := (out + Vector3.UP * own.randf_range(-0.35, 0.10)).normalized()
		var long := wide * own.randf_range(3.2, 5.6)
		var thick := wide * own.randf_range(0.16, 0.34)
		_root(on + out * wide * 0.55 + Vector3.UP * own.randf_range(-0.10, 0.12) * wide, d, long, thick, 0)

func _root(from: Vector3, d: Vector3, long: float, thick: float, level: int) -> void:
	var parts: int = [8, 5, 3][level]
	var line: Array[Vector3] = [from]
	var ways: Array[Vector3] = []
	for q in parts:
		ways.append(d)
		line.append(line[-1] + d * long / parts)
		d = (d + Vector3(own.randf_range(-0.32, 0.32), own.randf_range(-0.30, 0.18), own.randf_range(-0.32, 0.32))).normalized()
	_stick(line, thick, thick * 0.22, [[4, 3, 3], [5, 3, 3], [9, 6, 4]][fine][level], [0.1, 0.3, 0.6][level])
	if level == 2 or fine == 0:
		return
	for q in range(2, parts + 1):
		if own.randf() < 0.65:
			var off := ways[q - 1].cross(Vector3(own.randf_range(-1, 1), own.randf_range(-1, 1), own.randf_range(-1, 1))).normalized()
			_root(line[q], (ways[q - 1] * 0.7 + off * 0.8).normalized(), long * own.randf_range(0.22, 0.45), lerpf(thick, thick * 0.3, float(q) / parts) * 0.7, level + 1)

func tall_step(pts: Array[Vector3], sub: int, j: int) -> float:
	return pts[j].distance_to(pts[j + 1]) / sub

## Rows of [place, uv], with normals worked out from the shape itself
func _skin(rows: Array, twig: float, earth := 0.0) -> void:
	var m: int = rows[0].size() - 1
	var ns := []
	for i in rows.size():
		var line := []
		for k in m + 1:
			var side: Vector3 = rows[i][(k + 1) % m][0] - rows[i][(k + m - 1) % m][0]
			var way: Vector3 = rows[mini(i + 1, rows.size() - 1)][k][0] - rows[maxi(i - 1, 0)][k][0]
			line.append(side.cross(way).normalized())
		ns.append(line)
	for i in rows.size() - 1:
		for k in m:
			for q: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1), Vector2i(i + 1, k)]:
				st.set_color(Color(twig, 0, earth))
				st.set_normal(ns[q.x][q.y])
				st.set_uv(rows[q.x][q.y][1])
				st.add_vertex(rows[q.x][q.y][0])

func _stick(pts: Array[Vector3], r0: float, r1: float, sides: int, twig: float) -> void:
	var rows := []
	var up := r.randf() * 5.0
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3(0.31, 0.12, 0.94)).normalized()
		var y := x.cross(d)
		var w := lerpf(r0, r1, float(i) / (pts.size() - 1))
		if i > 0:
			up += pts[i].distance_to(pts[i - 1])
		var row := []
		for k in sides + 1:
			var g := TAU * k / sides
			row.append([pts[i] + (x * cos(g) + y * sin(g)) * w, Vector2(g * 0.03, up)])
		rows.append(row)
	_skin(rows, twig)

func _on(pts: Array[Vector3], wides: Array[float], f: float) -> Array:
	var u := clampf(f, 0.0, 0.999) * (pts.size() - 1)
	return [pts[int(u)].lerp(pts[int(u) + 1], u - int(u)), lerpf(wides[int(u)], wides[int(u) + 1], u - int(u))]

func _rings(pts: Array[Vector3], wides: Array[float], tall: float, whole: float) -> void:
	var y := tall * r.randf_range(0.10, 0.16)
	var turn := 0.0
	while y < tall * whole * 0.985:
		var f := y / tall
		turn += r.randf_range(0.5, 1.1)
		var many := r.randi_range(3, 6)
		for i in many:
			var g := turn + TAU * i / many + r.randf_range(-0.35, 0.35)
			var on := _on(pts, wides, (y + 0.5 + r.randf_range(-0.10, 0.10)) / (tall * whole + 0.0))
			var long := tall * lerpf(0.17, 0.035, f) * r.randf_range(0.6, 1.15)
			var fate := r.randf()
			var stub := fate < maxf(stubs, 0.55 if f < 0.35 else 0.28)
			if stub:
				long *= r.randf_range(0.08, 0.35)
			var out := Vector3(cos(g), 0, sin(g))
			var d := (out + Vector3(0, lerpf(-0.22, 0.35, f) + r.randf_range(-0.12, 0.12), 0)).normalized()
			var arm: Array[Vector3] = [on[0] + out * on[1] * 0.3]
			var parts := 3 if stub else 7
			for q in parts:
				arm.append(arm[-1] + d * long / parts)
				d = (d + Vector3(r.randf_range(-0.09, 0.09), r.randf_range(-0.10, 0.02) + 0.09 * q / parts, r.randf_range(-0.09, 0.09))).normalized()
			var thick := clampf(on[1] * 0.26, 0.007, 0.030) * r.randf_range(0.8, 1.2)
			_stick(arm, thick, thick * (0.55 if stub else 0.16), [3, 3, 5][fine], 0.35)
			if stub:
				continue
			# the twigs hang to both sides of it
			for q in r.randi_range(5, 10):
				var at := r.randf_range(0.22, 0.97) * (arm.size() - 1)
				var from := arm[int(at)].lerp(arm[int(at) + 1], at - int(at))
				var side := (1.0 if r.randf() < 0.5 else -1.0)
				var way := (d * 0.6 + d.cross(Vector3.UP).normalized() * side + Vector3(0, r.randf_range(-0.75, 0.0), 0)).normalized()
				var size := long * r.randf_range(0.10, 0.30) * (1.15 - at / arm.size())
				var twig: Array[Vector3] = [from]
				for e in 2:
					twig.append(twig[-1] + way * size / 2.0)
					way = (way + Vector3(r.randf_range(-0.2, 0.2), -0.13, r.randf_range(-0.2, 0.2))).normalized()
				if fine == 2 or fine == 1 and q % 2 == 0:
					_stick(twig, thick * 0.32, 0.0015, 3, 0.8)
		y += r.randf_range(0.26, 0.55) * lerpf(1.1, 0.7, f)

func _limbs(pts: Array[Vector3], wides: Array[float], tall: float, whole: float) -> void:
	var n := int(6 + tall * 0.55)
	for i in n:
		var f := lerpf(0.26, 0.98, (i + r.randf() * 0.6) / n)
		var on := _on(pts, wides, f)
		var g := i * 2.4 + r.randf_range(-0.5, 0.5)
		var long := tall * lerpf(0.34, 0.12, f) * r.randf_range(0.7, 1.2)
		_limb(on[0], Vector3(cos(g), r.randf_range(0.55, 1.15), sin(g)).normalized(), long, on[1] * r.randf_range(0.40, 0.60), 0, r.randf() < maxf(stubs, 0.16))

func _limb(from: Vector3, d: Vector3, long: float, thick: float, level: int, broken: bool) -> void:
	if broken:
		long *= r.randf_range(0.15, 0.45)
	var parts: int = [8, 5, 3, 2][level]
	var line: Array[Vector3] = [from]
	var ways: Array[Vector3] = []
	for q in parts:
		ways.append(d)
		line.append(line[-1] + d * long / parts)
		var k: float = [0.17, 0.22, 0.26, 0.3][level]
		d = (d + Vector3(r.randf_range(-k, k), r.randf_range(-k, k) * 0.7 + 0.02, r.randf_range(-k, k))).normalized()
	if level < [2, 3, 4][fine]:
		_stick(line, thick, thick * (0.7 if broken else 0.28) + 0.001, [[3, 3, 3, 3], [4, 3, 3, 3], [8, 4, 3, 3]][fine][level], [0.2, 0.45, 0.75, 1.0][level])
	if level == 3 or broken:
		return
	for q in range(1, parts + 1):
		if r.randf() > [0.80, 0.78, 0.75][level]:
			continue
		var way := ways[q - 1]
		var off := way.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1))).normalized()
		_limb(line[q], (way * 0.85 + off * r.randf_range(0.6, 0.95) + Vector3(0, 0.12, 0)).normalized(), long * r.randf_range(0.30, 0.52), lerpf(thick, thick * 0.28, float(q) / parts) * 0.62, level + 1, r.randf() < 0.08)
