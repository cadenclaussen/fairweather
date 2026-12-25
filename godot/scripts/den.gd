extends Node3D
## A bear's den (docs/wildlife.md), dug into a steep hillside as real ones are: a notch cut into the slope, a low mouth in its back wall,
## a tunnel that bends away into the dark, and the earth that came out of it spread below. SITES says where they are, and what holds up
## the roof: the roots of a big tree, only the bank itself, or a slab of rock.
## The ground round it is a finer grid of its own, made here (`shape()`), and the valley's grid is sunk beneath it (_land() in wreck_night.gd).
## Everything is worked out in the den's own directions: `c` metres to the side of the mouth, `s` metres into the hill.

const SITES := [[Vector2(130, 168), "tree"], [Vector2(-427, 98), "bank"], [Vector2(784, -737), "rock"]]
const HALF := 12.0 # the finer ground reaches this far each way
const STEP := 0.25
const N := 97
const CUT := 2.2 # how far out the floor of the notch begins
const WALL := 6.0 # how steep the back wall is
const MOUTH := Vector2(0.43, 0.76) # half its width, and its height: a bear only just fits
const MODEL := "res://assets/models/%s/%s.gltf"

var world: Node3D
var kind := ""
var spot := Vector2.ZERO
var into := Vector2.ZERO # which way the hill rises
var side := Vector2.ZERO
var floor_y := 0.0
var middle := Vector2.ZERO # of the finer ground
var h := PackedFloat32Array()
const Border := preload("res://scripts/border.gd")
var trails := []
var front := Vector3.ZERO # where the bear likes to be
var lumps := FastNoiseLite.new()
var r := RandomNumberGenerator.new()

func _init(w: Node3D, at: Vector2, what: String) -> void:
	world = w
	kind = what
	spot = at
	r.seed = hash(what)
	lumps.seed = 5
	lumps.frequency = 0.9
	into = Vector2(w.height(at.x + 4, at.y) - w.height(at.x - 4, at.y), w.height(at.x, at.y + 4) - w.height(at.x, at.y - 4)).normalized()
	side = Vector2(-into.y, into.x)
	var foot := flat(0.0, -CUT)
	floor_y = _old(foot.x, foot.y)
	middle = (flat(0.0, -2.5) / 4.0).round() * 4.0
	h.resize(N * N)
	for j in N:
		for i in N:
			h[j * N + i] = shape(middle.x - HALF + i * STEP, middle.y - HALF + j * STEP)
	position = Vector3(at.x, floor_y, at.y)
	var f := flat(0.0, -8.0)
	front = Vector3(f.x, _old(f.x, f.y), f.y)

# ---------- its shape

func flat(c: float, s: float) -> Vector2:
	return spot + side * c + into * s

func own(x: float, z: float) -> Vector2: # the other way: (c, s)
	var d := Vector2(x, z) - spot
	return Vector2(d.dot(side), d.dot(into))

func point(c: float, s: float, y: float) -> Vector3:
	var p := flat(c, s)
	return Vector3(p.x, y, p.y)

## The hillside before anything dug here, on the very triangles of the valley
func _old(x: float, z: float) -> float:
	return world._triangle(world.val_h, world.VAL_W, (x - world.VAL_X) / world.VAL_STEP, (z - world.VAL_Z) / world.VAL_STEP)

func _notch(c: float, s: float) -> float:
	var wide := 0.95 + 0.25 * clampf(-s, 0.0, CUT)
	return floor_y + maxf(0.0, absf(c) - wide) * 1.9 + maxf(0.0, s) * WALL + maxf(0.0, -s) * 0.03

func shape(x: float, z: float) -> float:
	var y := _old(x, z)
	var p := own(x, z)
	var worn := smoothstep(1.1, 0.7, Vector2(p.x / 2.4, (p.y + 2.8) / 4.6).length())
	if worn > 0.0:
		var heap := 0.34 * exp(-pow((p.y + 4.3) / 1.7, 2.0) - pow(p.x / 1.6, 2.0)) * smoothstep(-1.5, -2.8, p.y)
		y += heap + worn * lumps.get_noise_2d(x * 1.6, z * 1.6) * 0.07
	var cut := _notch(p.x, p.y)
	if cut < y + 0.3 and p.y > -CUT - 1.0:
		var k := clampf(0.5 + (y - cut) / 0.24, 0.0, 1.0) # rounded where the two meet
		y = lerpf(y, cut, k) - 0.12 * k * (1.0 - k)
	return y

func has(x: float, z: float) -> bool:
	return absf(x - middle.x) < HALF and absf(z - middle.y) < HALF

func height(x: float, z: float) -> float:
	return world._triangle(h, N, (x - middle.x + HALF) / STEP, (z - middle.y + HALF) / STEP)

## No trunk may stand in the notch, or in the way in
func clears(p: Vector3) -> bool:
	var q := own(p.x, p.z)
	return q.y > -9.0 and q.y < 3.4 and absf(q.x) < 1.8 or absf(q.y) < 3.0 and absf(q.x) < 3.4

## What the shaders need to know: where it is, and which way it goes in
func mark() -> Vector4:
	return Vector4(spot.x, spot.y, into.x, into.y)

## The way in and out for the bear: `s` metres into the hill
func tunnel(s: float) -> Vector3:
	var bend := 0.45 * smoothstep(0.4, 2.6, s) * (1.0 if kind == "bank" else -1.0)
	var p := flat(bend, s)
	var y: float = floor_y + 0.03 + maxf(0.0, s) * 0.05
	return Vector3(p.x, y if s > -0.6 else minf(y, height(p.x, p.y)), p.y)

const LEG := 6.0 # metres between two points of a trail
const STEEPEST := 0.6 # a bear takes the easy way

## The trails it walks by day, each a row of places that begins in front of the den. Always the same ones, and clear of trunks and steep ground
func _lay_trails() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(kind)
	for attempt in 60:
		var heading: float = [-1.15, 0.05, 1.15][attempt] if attempt < 3 else dice.randf_range(-2.0, 2.0)
		var whim := 0.0 if attempt < 3 else 0.8
		if trails.size() == 3:
			break
		var line: Array[Vector3] = [front]
		var at := Vector2(front.x, front.z)
		var ahead := (-into).rotated(heading)
		var way := ahead
		for i in 9:
			var best := INF
			var to := Vector2.ZERO
			for turn: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.1, -1.1]:
				var q := at + way.rotated(turn) * LEG
				var steep := _steepest(at, q)
				if steep > STEEPEST or absf((q - at).angle_to(ahead)) > 1.5 or not _open_ground(at, q):
					continue
				var cost := absf(turn) * 0.5 + absf((q - at).angle_to(ahead)) * 0.4 + steep * 1.6 + dice.randf() * whim
				if cost < best:
					best = cost
					to = q
			if best == INF:
				break
			way = (to - at).normalized()
			at = to
			line.append(world.at(at.x, at.y))
		# at least 40 m, and ending somewhere of its own
		if line[-1].distance_to(front) > 40.0 and trails.all(func(l: Array) -> bool: return l[-1].distance_to(line[-1]) > 14.0):
			trails.append(line)

## The steepest metre between two places
func _steepest(a: Vector2, b: Vector2) -> float:
	var n := ceili(a.distance_to(b))
	var most := 0.0
	var side_ := (b - a).normalized().orthogonal() * 0.5
	for i in n:
		var p := a.lerp(b, i / float(n))
		var q := a.lerp(b, (i + 1) / float(n))
		most = maxf(most, absf(world.height(q.x, q.y) - world.height(p.x, p.y)) / p.distance_to(q))
		most = maxf(most, absf(world.height(q.x + side_.x, q.y + side_.y) - world.height(q.x - side_.x, q.y - side_.y)) * 0.8)
	return most

func _open_ground(a: Vector2, b: Vector2) -> bool:
	if world.height(b.x, b.y) < 5.0 or b.distance_to(world.FIRE) < 120.0 or Border.edge(b.x, b.y) > 0.0 or b.distance_to(spot) < 6.0:
		return false
	for i in range(-1, 2):
		for j in range(-1, 2):
			for t: Array in world.bases.cells.get(Vector2i(floori(b.x / 24.0) + i, floori(b.y / 24.0) + j), []):
				var o := Vector2(t[0].origin.x, t[0].origin.z)
				if Geometry2D.get_closest_point_to_segment(o, a, b).distance_to(o) < 0.85:
					return false
	return true

# ---------- the ground

func _tilt(x: float, z: float) -> Vector2: # how the valley's own shading leans here
	var u: float = (x - world.VAL_X) / world.VAL_STEP
	var v: float = (z - world.VAL_Z) / world.VAL_STEP
	var i := int(u)
	var j := int(v)
	var g := []
	for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]:
		var k: int = q.y * world.VAL_W + q.x
		g.append(Vector2(world.val_h[k + 1] - world.val_h[k - 1], world.val_h[k + world.VAL_W] - world.val_h[k - world.VAL_W]) / (2.0 * world.VAL_STEP))
	return (g[0] as Vector2).lerp(g[1], u - i).lerp((g[2] as Vector2).lerp(g[3], u - i), v - j)

func ground() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var dug := PackedFloat32Array() # how much was dug or heaped up
	dug.resize(N * N)
	var hidden := PackedByteArray() # behind the back wall that _burrow() makes
	hidden.resize(N * N)
	for j in N:
		for i in N:
			var k := j * N + i
			var x := middle.x - HALF + i * STEP
			var z := middle.y - HALF + j * STEP
			v.append(Vector3(x, h[k], z))
			dug[k] = h[k] - _old(x, z)
			var q := own(x, z)
			hidden[k] = 1 if absf(q.x) < 1.15 and q.y > -0.55 and q.y < _top(q.x) + 0.25 else 0
	for j in N:
		for i in N:
			var k := j * N + i
			var g := _tilt(v[k].x, v[k].z)
			if i > 0 and j > 0 and i < N - 1 and j < N - 1:
				g += Vector2(dug[k + 1] - dug[k - 1], dug[k + N] - dug[k - N]) / (2.0 * STEP)
			n.append(Vector3(-g.x, 1.0, -g.y).normalized())
	var id := PackedInt32Array()
	for j in N - 1:
		for i in N - 1:
			var k := j * N + i
			for t: Array in [[k, k + 1, k + N], [k + 1, k + N + 1, k + N]]:
				if hidden[t[0]] + hidden[t[1]] + hidden[t[2]] < 3:
					id.append_array(t)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = id
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_show(mesh, world.ground_mat)
	var hs := HeightMapShape3D.new()
	hs.map_width = N
	hs.map_depth = N
	var hh := PackedFloat32Array()
	for y in h:
		hh.append(y / STEP)
	hs.map_data = hh
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3.ONE * STEP
	var sb := StaticBody3D.new()
	sb.top_level = true
	sb.position = Vector3(middle.x, 0, middle.y)
	sb.add_child(cs)
	add_child(sb)

## A mesh whose points are places in the world
func _show(mesh: Mesh, m: Material, far := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.top_level = true
	mi.visibility_range_end = far
	add_child(mi)
	return mi

## How far in the back wall reaches the old hillside, `c` to the side
func _top(c: float) -> float:
	var s := 0.0
	while s < 0.8:
		var p := flat(c, s)
		if _notch(c, s) >= _old(p.x, p.y):
			return s
		s += 0.02
	return s

## The back wall as a sheet: `v` runs along the floor to the wall (below 0), up it, and then over the grass above
func _sheet(c: float, v: float, tops: Dictionary) -> Vector3:
	var key := roundi(c * 40.0)
	if not tops.has(key):
		tops[key] = _top(c)
	var tall: float = tops[key] * WALL
	var s: float = v if v < 0.0 else v / WALL if v < tall else tops[key] + (v - tall) * 0.8
	var p := flat(c, s)
	var out := 0.0
	if v > 0.0:
		var full := smoothstep(0.25, 0.9, tall)
		out = 0.035 + full * lumps.get_noise_2d(c * 2.6, v * 2.6) * 0.09 * smoothstep(0.0, 0.2, v) * smoothstep(tall + 0.5, tall, v)
		out += 0.17 * full * exp(-pow((v - tall) / 0.17, 2.0)) # the turf hangs over a little
	var q := flat(c, s - out)
	return Vector3(q.x, shape(p.x, p.y) + 0.02, q.y)

## Back wall, mouth, tunnel and chamber: one skin, in rings round the mouth from the hillside to the far end
func _burrow() -> void:
	const AROUND := 72
	const WALLS := 22
	const DEEP := 20
	var tops := {}
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var over := _top(0.0) * WALL + 0.55
	for k in WALLS + DEEP:
		for i in AROUND + 1:
			var a := TAU * (i % AROUND) / AROUND
			var e := Vector2(cos(a), sin(a))
			var rough := 1.0 + lumps.get_noise_2d(e.x * 1.3 + 40.0, e.y * 1.3) * 0.22
			var lip := Vector2(MOUTH.x * signf(e.x) * pow(absf(e.x), 0.8) * rough, maxf(0.0, MOUTH.y * (0.44 + 0.56 * e.y * rough)))
			if k < WALLS:
				var t := pow(1.0 - k / float(WALLS - 1), 1.25)
				var far := e / maxf(absf(e.x), absf(e.y))
				var edge := Vector2(far.x * 1.55, 0.33 + (far.y * (over - 0.33) if far.y > 0.0 else far.y * 1.25))
				var q := lip.lerp(edge, t)
				var p := _sheet(q.x, q.y, tops)
				if k == 0:
					p.y -= 0.06 # its rim goes under the ground
				v.append(p)
				var shade := lerpf(0.50, 1.0, smoothstep(0.0, 0.42, t)) if q.y > 0.02 else lerpf(0.62, 1.0, smoothstep(0.0, 0.5, t))
				col.append(Color(shade, smoothstep(0.72, 1.0, t), lerpf(0.25, 1.0, smoothstep(0.0, 0.55, t)) if q.y <= 0.02 else 1.0))
			else:
				var d := pow((k - WALLS + 1) / float(DEEP), 1.3) * 2.9
				var wide := lerpf(1.0, 0.88, smoothstep(0.0, 0.5, d)) * lerpf(1.0, 1.55, smoothstep(0.9, 1.9, d)) * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, d - 1.9) / 1.0, 2.0)))
				var bend := 0.75 * smoothstep(0.4, 2.6, d) * (1.0 if kind == "bank" else -1.0)
				var bump := lumps.get_noise_3d(e.x * 1.5, e.y * 1.5, d * 2.2) * 0.10 * smoothstep(0.0, 0.3, d)
				var at := lip * (1.0 + bump) * Vector2(wide, lerpf(1.0, wide, 0.7))
				var start := lerpf(lip.y / WALL - 0.035, 0.0, smoothstep(0.0, 0.5, d))
				v.append(point(at.x + bend, start + d, floor_y + 0.02 + at.y + d * 0.05))
				col.append(Color(0.50 * exp(-d * 1.55), 0.0, 0.0 if lip.y < 0.06 else 1.0))
	var id := PackedInt32Array()
	for k in WALLS + DEEP - 1:
		for i in AROUND:
			var p := k * (AROUND + 1) + i
			id.append_array([p, p + 1, p + AROUND + 1, p + 1, p + AROUND + 2, p + AROUND + 1])
	# which way it faces, from the wall above the mouth
	var n := PackedVector3Array()
	n.resize(v.size())
	for t in range(0, id.size(), 3):
		var f := (v[id[t + 2]] - v[id[t]]).cross(v[id[t + 1]] - v[id[t]])
		for q in 3:
			n[id[t + q]] += f
	var up := 14 * (AROUND + 1) + AROUND / 4
	var turned := n[up].dot(Vector3(-into.x, 0.3, -into.y)) < 0.0
	for k in WALLS + DEEP: # the first and last point of a ring are one
		var p := k * (AROUND + 1)
		n[p] += n[p + AROUND]
		n[p + AROUND] = n[p]
	for i in n.size():
		n[i] = n[i].normalized() * (-1.0 if turned else 1.0)
	if turned:
		id.reverse()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = id
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_show(mesh, world.ground_mat)

# ---------- what stands and lies round it. Called once the forest is there

func dress() -> void:
	_burrow()
	_lay_trails()
	var stones: Array = world.meshes(MODEL % ["rock_moss_set_02", "rock_moss_set_02"])
	var big: Array = world.meshes(MODEL % ["rock_moss_set_01", "rock_moss_set_01"])
	match kind:
		"tree":
			_tree_roots()
		"rock":
			# a slab lies across the top, and others hold it up
			_rock(big[1], 0.05, 0.42, floor_y + MOUTH.y + 0.56, atan2(side.x, side.y) + 0.08, 1.12, 0.10)
			_rock(big[3], -1.62, 0.25, floor_y + 0.45, 1.9, 0.80, -0.1)
			_rock(big[5], 1.75, 0.35, floor_y + 0.40, 0.4, 0.66, 0.15)
			_rock(big[2], -2.6, 0.9, INF, 2.7, 0.75, 0.55, 0.62)
		"bank":
			var stump: Mesh = world.meshes(MODEL % ["tree_stump_01", "tree_stump_01"])[0]
			_rock(stump, -1.0, 1.7, INF, 0.7, 1.05, 0.35, 0.55)
	# stones it threw out with the earth
	for i in 11:
		var s := -1.2 - r.randf() * 5.6
		_rock(stones[r.randi() % stones.size()], r.randf_range(-1.0, 1.0) * (0.7 + 0.25 * -s), s, INF, r.randf() * TAU, r.randf_range(0.05, 0.15), r.randf_range(-0.3, 0.3), 0.4, false)
	# boughs and sticks it has dragged in to lie on
	var sticks: Array = world.meshes(MODEL % ["dry_branches_medium_01", "dry_branches_medium_01"])
	for i in 9:
		var p := Vector2(r.randf_range(-0.36, 0.36), r.randf_range(-0.9, 0.75)) if i < 6 else Vector2(r.randf_range(-1.3, 1.3), r.randf_range(-3.2, -1.0))
		var mi := MeshInstance3D.new()
		mi.mesh = sticks[i % sticks.size()]
		mi.top_level = true
		var y := floor_y + 0.05 if p.y > -0.3 else height(flat(p.x, p.y).x, flat(p.x, p.y).y) + 0.03
		mi.transform = Transform3D(Basis(Vector3.UP, atan2(into.x, into.y) + r.randf_range(-0.8, 0.8)) * Basis(Vector3.RIGHT, r.randf_range(-0.05, 0.05)) * Basis.from_scale(Vector3.ONE * r.randf_range(0.45, 0.8)), point(p.x, p.y, y))
		mi.visibility_range_end = 60.0
		add_child(mi)
	_hair_roots()
	_claws()

func _rock(mesh: Mesh, c: float, s: float, y: float, yaw: float, size: float, tip: float, sunk := 0.38, solid := true) -> void:
	var box := mesh.get_aabb()
	var p := flat(c, s)
	var turn := Basis(Vector3(side.x, 0, side.y), tip) * Basis(Vector3.UP, yaw)
	var foot := box.get_center()
	if y == INF: # it lies on the ground, partly in it
		y = height(p.x, p.y)
		foot.y = box.position.y + box.size.y * sunk
	var body := StaticBody3D.new()
	body.top_level = true
	body.transform = Transform3D(turn, Vector3(p.x, y, p.y) - turn * (foot * size))
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.scale = Vector3.ONE * size
	m.visibility_range_end = 220.0 if solid else 50.0
	body.add_child(m)
	if solid:
		var shape_ := CollisionShape3D.new()
		shape_.shape = mesh.create_convex_shape(true, true)
		shape_.scale = m.scale
		body.add_child(shape_)
	add_child(body)

## A root along these points, thinner towards its end
func _root(st: SurfaceTool, count: int, line: Array, thick: float, end: float, shade := 1.0) -> int:
	const SIDES := 8
	var c := Curve3D.new()
	for i in line.size():
		var way: Vector3 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) * 0.17
		c.add_point(line[i], -way, way)
	var steps := maxi(6, int(c.get_baked_length() / 0.07))
	for i in steps + 1:
		var f := i / float(steps)
		var p := c.sample_baked(f * c.get_baked_length())
		var way := (c.sample_baked(minf(f + 0.03, 1.0) * c.get_baked_length()) - c.sample_baked(maxf(f - 0.03, 0.0) * c.get_baked_length())).normalized()
		var x := way.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var z := way.cross(x)
		for k in SIDES:
			var a := TAU * k / SIDES
			var out := x * cos(a) + z * sin(a)
			st.set_normal(out)
			st.set_color(Color(shade, 0.75, 0))
			st.add_vertex(p + out * lerpf(thick, end, pow(f, 0.8)) * (1.0 + 0.35 * lumps.get_noise_3d(p.x * 3.0 + out.x, p.y * 3.0, p.z * 3.0 + out.z)))
			if i < steps:
				var u := count + i * SIDES + k
				var w := count + i * SIDES + (k + 1) % SIDES
				for q: int in [u, w + SIDES, w, u, u + SIDES, w + SIDES]:
					st.add_index(q)
	return count + (steps + 1) * SIDES

func _finish(st: SurfaceTool, far: float) -> void:
	var m: ShaderMaterial = world.bases.bark
	_show(st.commit(), m, far)

const TREE := Vector2(0.2, 1.7) # where the big fir stands: c and s
const TREE_SIZE := 1.75

## The big fir over the mouth: its roots come over the edge and hold the roof up
func _tree_roots() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	var t := flat(TREE.x, TREE.y)
	var foot := height(t.x, t.y)
	var edge := _top(0.0)
	for q: Array in [[-1.75, 0.0, 0.13], [-1.15, 0.0, 0.15], [-0.62, 0.0, 0.11], [-0.25, 0.92, 0.07], [0.22, 0.98, 0.08], [0.60, 0.0, 0.14], [1.05, 0.0, 0.10], [1.6, 0.0, 0.14], [2.3, 0.0, 0.10]]:
		var c: float = q[0]
		var lie := func(cc: float, s: float, up: float) -> Vector3:
			var p := flat(cc, s)
			return Vector3(p.x, height(p.x, p.y) + up, p.y)
		var line := [point(TREE.x + c * 0.07, TREE.y - 0.06, foot + 0.40), lie.call(lerpf(TREE.x, c, 0.35), TREE.y - 0.55, 0.05), lie.call(c * 0.72, edge + 0.22, 0.06)]
		var tall := foot - floor_y - 1.0
		if absf(c) < 1.3:
			line.append(point(c * 0.86, -0.13, floor_y + maxf(tall, 1.0) * 0.86))
		if absf(c) >= 1.3: # these run down the slope beside it, half in the ground
			for n: Array in [[1.0, 0.0, 0.03], [1.12, -0.7, 0.02], [1.2, -1.5, -0.12]]:
				line.append(lie.call(c * n[0] + signf(c) * 0.25, n[1], n[2]))
		elif q[1] > 0.0: # it ends over the mouth
			line.append(point(c * 1.1, -0.10, floor_y + q[1]))
			line.append(point(c * 1.6, 0.10, floor_y + q[1] - 0.10))
		else:
			line.append(point(c * 1.0 + r.randf_range(-0.06, 0.06), -0.10, floor_y + 0.62 + maxf(0.0, absf(c) - 0.95) * 1.5))
			line.append(point(c * 1.08, -0.26, floor_y + 0.10 + maxf(0.0, absf(c) - 0.95) * 1.7))
			line.append(point(c * 1.2, -0.55, floor_y - 0.20 + maxf(0.0, absf(c) - 1.0) * 1.7))
		count = _root(st, count, line, q[2], q[2] * 0.42, 0.62)
	_finish(st, 120.0)

## Thin torn roots hang from the roof of the mouth and stick out of the wall
func _hair_roots() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	var tops := {}
	for i in 46:
		var c := r.randf_range(-1.3, 1.3)
		var over := MOUTH.y * sqrt(maxf(0.0, 1.0 - pow(c / 0.5, 2.0)))
		var tall := _top(c) * WALL
		if tall < 0.3:
			continue
		var v := r.randf_range(maxf(over + 0.02, tall * 0.35), tall)
		if i < 17: # these hang in the mouth itself
			c = r.randf_range(-0.36, 0.36)
			v = MOUTH.y * (0.44 + 0.56 * sqrt(maxf(0.0, 1.0 - pow(c / 0.43, 2.0)))) + 0.03
		var p := _sheet(c, v, tops)
		var out := Vector3(-into.x, 0, -into.y)
		var long := r.randf_range(0.10, 0.34) if i < 17 else r.randf_range(0.12, 0.45)
		var sway := Vector3(side.x, 0, side.y) * r.randf_range(-0.09, 0.09)
		var line := [p - out * 0.05, p + out * r.randf_range(0.02, 0.07) + Vector3.DOWN * 0.02, p + out * r.randf_range(0.03, 0.10) + sway + Vector3.DOWN * long * 0.55, p + out * r.randf_range(0.0, 0.09) + sway * r.randf_range(0.4, 2.2) + Vector3.DOWN * long]
		count = _root(st, count, line, r.randf_range(0.004, 0.013), 0.0015, 0.8)
	_finish(st, 45.0)

func _decal(at: Vector3, turn: Basis, size: Vector3, picture: Image, albedo := 1.0) -> void:
	var d := Decal.new()
	picture.generate_mipmaps()
	d.texture_albedo = ImageTexture.create_from_image(picture)
	d.size = size
	d.albedo_mix = albedo
	d.basis = turn
	d.position = at
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 60.0
	d.distance_fade_length = 20.0
	add_child(d)

## Long pale gashes in the bark, as high as it can reach
func _claws() -> void:
	var i := Image.create_empty(64, 128, false, Image.FORMAT_RGBA8)
	i.fill(Color(0.42, 0.29, 0.17, 0.0))
	for stroke in 9:
		var x := 9.0 + (stroke % 5) * 10.5 + (5.0 if stroke > 4 else 0.0)
		var top := r.randi_range(4, 30) + (34 if stroke > 4 else 0)
		var long := r.randi_range(46, 74)
		var lean := r.randf_range(-0.05, 0.14)
		for y in long:
			if top + y > 127:
				break
			var t := y / float(long)
			var wide := 2.1 * sin(PI * pow(t, 0.7)) + 0.4
			for k in range(-4, 5):
				var px := int(x + lean * y) + k
				if px >= 0 and px < 64:
					var edge := absf(k) / wide
					var c := Color(0.50, 0.35, 0.20) if edge < 0.65 else Color(0.09, 0.06, 0.04)
					c.a = smoothstep(1.5, 1.0, edge)
					if c.a > i.get_pixel(px, top + y).a:
						i.set_pixel(px, top + y, c)
	var done := 0
	var near := []
	for j in range(-1, 2):
		for k in range(-1, 2):
			near.append_array(world.bases.cells.get(Vector2i(floori(front.x / 24.0) + j, floori(front.z / 24.0) + k), []))
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0].origin.distance_to(front) < b[0].origin.distance_to(front))
	for t: Array in near:
		var wide: float = t[2] * t[0].basis.x.length()
		if wide < 0.09 or done >= 4:
			continue
		done += 1
		var to: Vector3 = (front - t[0].origin) * Vector3(1, 0, 1)
		var out := to.normalized()
		var at: Vector3 = t[0].origin + Vector3.UP * r.randf_range(1.35, 1.75) + out * wide
		var turn := Basis(Vector3.UP.cross(out), out, Vector3.UP.cross(out).cross(out))
		_decal(at - position, turn, Vector3(wide * 1.9, wide * 1.6, wide * 3.8), i.duplicate())
