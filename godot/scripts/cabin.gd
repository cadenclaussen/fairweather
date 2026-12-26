extends Node3D
## The trapper's cabin (docs/exploring.md, plan 1): one room of hewn logs under a deep roof of snow. The door looks north (-z).
## Its floor is at FLOOR above the snow it stands on. The door is scripts/door.gd.

const Timber := preload("res://scripts/timber.gd")
const X := 2.2 # half the width and half the length, to the middle of the logs
const Z := 2.7
const FLOOR := 0.10
const R := 0.135
const COURSE := 0.25
const PITCH := 0.65
const RIDGE := 3.74 # where the two sides of the roof meet
const PORCH := 1.35
const DOOR := Vector2(-0.98, -0.02)
const INDOORS := 1 << 9 # a layer
const HANDS := 1 << 10 # and one for his hands and sleeves, which have a light of their own: without it they are flat in here
const SLEEVE := Color(0.100, 0.096, 0.093) # the blue light in here makes his grey sleeves blue
const PIPE := Vector2(1.38, 1.72)
const KNIFE := Vector3(-X + R + 0.055, 1.372, 0.12) # where his hand closes on it
var door: Node3D # scripts/door.gd
var pick: Node3D
var stove: Node3D # scripts/stove.gd
var takes: Array[Node3D] = [] # what he can take (scripts/take.gd)
var body := StaticBody3D.new()
var t: Timber
var w: Node3D

func _init(world: Node3D) -> void:
	w = world
	t = Timber.new(w, 11)
	t.mask = func(p: Vector3) -> float: # snow lies only outside, and thinly under the porch
		if absf(p.x) < X + 0.03 and absf(p.z) < Z + 0.03 and p.y < RIDGE - absf(p.x) * PITCH + 0.02:
			return 0.0
		return 0.25 if p.z < -Z and p.y > 0.4 and absf(p.x) < X + 0.4 else 0.85
	_walls()
	_roof()
	_floor()
	_openings()
	_furniture()
	t.finish(self)
	_things()
	_door()
	for m: Node in find_children("*", "VisualInstance3D", true, false): # what the light of the room is for, and not the snow on the roof
		m.layers |= INDOORS
	_snow()
	_light()
	_solid()

## A wall along `f` from a to b: logs one on another, cut at the openings, with clay between them.
## Each opening is [from, to, bottom, top] along the wall.
func _wall(a: Vector3, b: Vector3, first: float, rows: int, holes: Array) -> void:
	var f := (b - a).normalized()
	var long := a.distance_to(b)
	for i in rows:
		var y := first + i * COURSE
		var parts := [[-0.30 - t.rng.randf() * 0.07, long + 0.30 + t.rng.randf() * 0.07]]
		for h: Array in holes:
			if y > h[2] and y < h[3]:
				var last: Array = parts.pop_back()
				parts.append([last[0], h[0]])
				parts.append([h[1], last[1]])
		var flip := i % 2 == 0 # the thick end of the tree lies the other way in every second row
		for q: Array in parts:
			var p0: Vector3 = a + f * q[0] + Vector3(0, y, 0)
			var p1: Vector3 = a + f * q[1] + Vector3(0, y, 0)
			t.rod("log", p0, p1, R * (1.05 if flip else 0.96), R * (0.96 if flip else 1.05), 12, 0.55)
	var top := first + (rows - 0.5) * COURSE
	var bits := [[0.0, long, 0.0, top]]
	for h: Array in holes:
		var last: Array = bits.pop_back()
		bits.append([last[0], h[0], 0.0, top])
		bits.append([h[0], h[1], 0.0, h[2]])
		bits.append([h[0], h[1], h[3], top])
		bits.append([h[1], last[1], 0.0, top])
	for q: Array in bits:
		if q[3] - q[2] > 0.02:
			var y: float = (q[2] + q[3]) * 0.5
			t.board("mud", a + f * q[0] + Vector3(0, y, 0), a + f * q[1] + Vector3(0, y, 0), f.cross(Vector3.UP), q[3] - q[2], 0.17, 0.0)

func _walls() -> void:
	_wall(Vector3(-X, 0, -Z), Vector3(-X, 0, Z), 0.12, 9, [[1.70, 2.36, 0.995, 1.495]])
	_wall(Vector3(X, 0, -Z), Vector3(X, 0, Z), 0.12, 9, [[1.70, 2.36, 0.995, 1.495]])
	_wall(Vector3(-X, 0, -Z), Vector3(X, 0, -Z), 0.245, 9, [[DOOR.x + X, DOOR.y + X, 0.0, 2.12]])
	_wall(Vector3(-X, 0, Z), Vector3(X, 0, Z), 0.245, 9, [])
	for z: float in [-Z, Z]: # the gables
		var y := 0.245 + 9 * COURSE
		while y < RIDGE - 0.32:
			var half := (RIDGE - y - 0.10) / PITCH
			t.rod("log", Vector3(-half, y, z), Vector3(half, y, z), R, R * 0.97, 12, 0.5)
			y += COURSE
		for s: float in [-0.085, 0.085]: # clay behind them, right up to the boards of the roof
			var n := Vector3(0, 0, signf(s))
			var at := [Vector3(-X - 0.1, 2.2, z + s), Vector3(X + 0.1, 2.2, z + s), Vector3(X + 0.1, RIDGE - (X + 0.1) * PITCH, z + s), Vector3(0, RIDGE, z + s), Vector3(-X - 0.1, RIDGE - (X + 0.1) * PITCH, z + s)]
			for k in 3:
				var q := [at[0], at[k + 1], at[k + 2]]
				t.tri("mud", q, [n, n, n], q.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))

## A place on the roof: `s` metres down from the ridge on the side `side`, and `up` above the boards
func _on_roof(side: float, s: float, z: float, up: float) -> Vector3:
	var c := 1.0 / sqrt(1.0 + PITCH * PITCH)
	return Vector3(side * (s * c + up * PITCH * c), RIDGE - s * PITCH * c + up * c, z)

func _roof() -> void:
	var z0 := -Z - PORCH
	var z1 := Z + 0.40
	t.rod("log", Vector3(0, RIDGE - 0.16, z0 + 0.12), Vector3(0, RIDGE - 0.16, z1 - 0.10), 0.12, 0.11, 12, 0.5)
	for s: float in [-1.0, 1.0]:
		for far: float in [1.35, 2.58]:
			var p := _on_roof(s, far, 0.0, -0.115)
			t.rod("log", Vector3(p.x, p.y, z0 + 0.14), Vector3(p.x, p.y, z1 - 0.12), 0.095, 0.105, 10, 0.5)
		var z := z0
		while z < z1 - 0.02:
			var wide := t.rng.randf_range(0.17, 0.26)
			wide = minf(wide, z1 - z)
			t.board("board", _on_roof(s, 0.0, z + wide * 0.5, 0.0), _on_roof(s, 3.24 + t.rng.randf_range(-0.03, 0.05), z + wide * 0.5, 0.0), _on_roof(s, 0, 0, 1) - _on_roof(s, 0, 0, 0), wide - 0.006, 0.035)
			z += wide
		# tarred felt over the boards, so that no light comes through them
		var n := (_on_roof(s, 0, 0, 1) - _on_roof(s, 0, 0, 0))
		for up: float in [0.020, 0.024]:
			var m := n if up > 0.022 else -n
			t.quad("dark", [_on_roof(s, 0, z0 + 0.03, up), _on_roof(s, 3.2, z0 + 0.03, up), _on_roof(s, 3.2, z1 - 0.03, up), _on_roof(s, 0, z1 - 0.03, up)], [m, m, m, m], [Vector2(0, 0), Vector2(3, 0), Vector2(3, 7), Vector2(0, 7)])
	for s: float in [-1.0, 1.0]: # the porch
		t.rod("log", Vector3(s * 2.02, -0.3, z0 + 0.30), Vector3(s * 2.02, RIDGE - 2.02 * PITCH - 0.22, z0 + 0.30), 0.085, 0.075, 10, 0.8)
		t.rod("pole", Vector3(s * 2.02, 1.55, z0 + 0.30), Vector3(s * 1.50, RIDGE - 2.02 * PITCH - 0.36, z0 + 0.30), 0.04, 0.035, 8)
	t.rod("log", Vector3(-2.35, RIDGE - 2.02 * PITCH - 0.30, z0 + 0.30), Vector3(2.35, RIDGE - 2.02 * PITCH - 0.30, z0 + 0.30), 0.085, 0.08, 10, 0.6)
	for s: float in [-1.0, 1.0]:
		t.icicles(_on_roof(s, 3.24, z0 + 0.1, -0.01), _on_roof(s, 3.24, z1 - 0.1, -0.01), 46, 0.42)
	# the pipe
	var hot := RIDGE - PIPE.x * PITCH
	t.rod("iron", Vector3(PIPE.x, 0.86, PIPE.y), Vector3(PIPE.x, hot + 0.95, PIPE.y), 0.068, 0.068, 14, 0.0, "iron")
	for y: float in [1.5, 2.15, hot + 0.42]:
		t.rod("iron", Vector3(PIPE.x, y, PIPE.y), Vector3(PIPE.x, y + 0.03, PIPE.y), 0.074, 0.074, 14, 0.0, "iron")
	t.rod("iron", Vector3(PIPE.x, hot + 1.03, PIPE.y), Vector3(PIPE.x, hot + 1.13, PIPE.y), 0.15, 0.01, 14, 0.0, "iron")
	for k in 3:
		var o := Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0)) * 0.066
		t.rod("iron", Vector3(PIPE.x, hot + 0.9, PIPE.y) + o, Vector3(PIPE.x, hot + 1.05, PIPE.y) + o, 0.006, -1.0, 4, 0.0, "")

func _floor() -> void:
	var x := -X + 0.05
	while x < X - 0.05:
		var wide := minf(t.rng.randf_range(0.18, 0.27), X - 0.05 - x)
		t.board("board", Vector3(x + wide * 0.5, FLOOR - 0.02, -Z + 0.02), Vector3(x + wide * 0.5, FLOOR - 0.02, Z - 0.05), Vector3.UP, wide - 0.007, 0.04)
		x += wide
	t.block("mud", Vector3(0, 0.0, 0), Vector3(X * 2.0 - 0.1, 0.10, Z * 2.0 - 0.1)) # so that nothing is seen through the cracks
	t.board("log", Vector3(DOOR.x - 0.12, 0.05, -Z - 0.38), Vector3(DOOR.y + 0.12, 0.05, -Z - 0.38), Vector3.UP, 0.34, 0.10) # the step

func _openings() -> void:
	var m := (DOOR.x + DOOR.y) * 0.5
	for x: float in [DOOR.x, DOOR.y]:
		t.board("board", Vector3(x, FLOOR, -Z), Vector3(x, 2.12, -Z), Vector3.RIGHT, 0.32, 0.055)
	t.board("board", Vector3(DOOR.x - 0.03, 2.10, -Z), Vector3(DOOR.y + 0.03, 2.10, -Z), Vector3.UP, 0.32, 0.055)
	t.board("board", Vector3(DOOR.x, FLOOR - 0.005, -Z), Vector3(DOOR.y, FLOOR - 0.005, -Z), Vector3.UP, 0.32, 0.05)
	for s: float in [-1.0, 1.0]:
		var z0 := -Z + 1.70
		var z1 := -Z + 2.36
		var y0 := 0.995
		var y1 := 1.495
		for y: float in [y0, y1]:
			t.board("board", Vector3(s * X, y, z0 - 0.05), Vector3(s * X, y, z1 + 0.05), Vector3.UP, 0.36 if y == y0 else 0.31, 0.045)
		for z: float in [z0, z1]:
			t.board("board", Vector3(s * X, y0, z), Vector3(s * X, y1, z), Vector3.BACK, 0.31, 0.045)
		t.board("board", Vector3(s * X, y0, (z0 + z1) * 0.5), Vector3(s * X, y1, (z0 + z1) * 0.5), Vector3.BACK, 0.03, 0.025)
		t.board("board", Vector3(s * X, (y0 + y1) * 0.5, z0), Vector3(s * X, (y0 + y1) * 0.5, z1), Vector3.UP, 0.03, 0.025)
		var n := Vector3(s, 0, 0)
		t.quad("glass", [Vector3(s * X, y0, z0), Vector3(s * X, y0, z1), Vector3(s * X, y1, z1), Vector3(s * X, y1, z0)], [n, n, n, n], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		# a shutter outside, folded back against the wall
		for k in 3:
			t.board("dark", Vector3(s * (X + R + 0.035), y0 - 0.03, z1 + 0.16 + k * 0.2), Vector3(s * (X + R + 0.035), y1 + 0.03, z1 + 0.16 + k * 0.2), Vector3(s, 0, 0), 0.19, 0.025)
		for y: float in [y0 + 0.09, y1 - 0.09]:
			t.board("dark", Vector3(s * (X + R + 0.06), y, z1 + 0.07), Vector3(s * (X + R + 0.06), y, z1 + 0.65), Vector3(s, 0, 0), 0.07, 0.022)

func _furniture() -> void:
	var f := FLOOR
	# the bunk: poles, a straw sack, a red blanket and a skin
	var bx := Vector2(-X + R + 0.03, -1.12)
	var bz := Vector2(0.52, 2.50)
	for x: float in [bx.x + 0.05, bx.y]:
		for z: float in [bz.x, bz.y]:
			t.rod("pole", Vector3(x, f, z), Vector3(x, f + (0.74 if z == bz.y else 0.60), z), 0.045, 0.040, 9)
		t.rod("pole", Vector3(x, f + 0.36, bz.x - 0.08), Vector3(x, f + 0.36, bz.y + 0.02), 0.042, 0.038, 9)
	for k in 13:
		var z := lerpf(bz.x + 0.05, bz.y - 0.05, k / 12.0)
		t.rod("pole", Vector3(bx.x + 0.02, f + 0.41, z), Vector3(bx.y + 0.03, f + 0.41, z), 0.022, 0.020, 7)
	var soft := func(x0: float, x1: float, z0: float, z1: float, y: float, thick: float, lumps: float, seed_: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var e := minf(minf(u, 1.0 - u) * (x1 - x0), minf(v, 1.0 - v) * (z1 - z0))
			var r := sqrt(maxf(0.0, 1.0 - pow(1.0 - minf(e / minf(0.07, thick), 1.0), 2.0)))
			return Vector3(lerpf(x0, x1, u) + t.noise.get_noise_2d(v * 4.0 + seed_, 3.0) * 0.02, y + thick * r + t.noise.get_noise_2d(u * 2.6 + seed_, v * 5.0) * lumps * r, lerpf(z0, z1, v) + t.noise.get_noise_2d(u * 4.0 + seed_, 9.0) * 0.02)
	t.sheet("cloth", 26, 50, soft.call(bx.x + 0.04, bx.y - 0.02, bz.x + 0.04, bz.y - 0.03, f + 0.42, 0.12, 0.035, 0.0), 0.5)
	t.sheet("cloth", 18, 12, soft.call(bx.x + 0.14, bx.y - 0.12, bz.y - 0.40, bz.y - 0.08, f + 0.52, 0.10, 0.03, 20.0), 0.4)
	t.sheet("wool", 34, 44, func(u: float, v: float) -> Vector3: # the blanket hangs over the side
		var x := lerpf(bx.x + 0.06, bx.y + 0.30, u)
		var over := maxf(0.0, x - (bx.y + 0.045))
		var fold := t.noise.get_noise_2d(u * 2.0 + 40.0, v * 4.5) * 0.03 + absf(t.noise.get_noise_2d(u * 1.5, v * 9.0 + 7.0)) * 0.025
		return Vector3(x - over + absf(fold) * minf(over * 5.0, 1.0) * 1.2 + 0.015, f + 0.590 + fold * (1.0 - minf(over * 4.0, 1.0)) - over, lerpf(bz.x + 0.06, bz.y - 0.62, v) + t.noise.get_noise_2d(u * 2.0, 70.0) * 0.04), 0.35)
	t.sheet("fur", 26, 26, soft.call(bx.x + 0.08, bx.y - 0.06, bz.x + 0.08, bz.x + 0.78, f + 0.603, 0.04, 0.03, 60.0), 0.35)
	# the table under the window
	var tx := -X + R + 0.36
	var tz := -0.72
	for k in 3:
		t.board("board", Vector3(tx - 0.22 + k * 0.22, f + 0.74, tz - 0.55), Vector3(tx - 0.22 + k * 0.22, f + 0.74, tz + 0.55), Vector3.UP, 0.215, 0.038)
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.45, 0.45]:
			t.rod("pole", Vector3(tx + x * 1.12, f, tz + z * 1.08), Vector3(tx + x, f + 0.72, tz + z), 0.032, 0.030, 8)
	for z: float in [-0.45, 0.45]:
		t.board("board", Vector3(tx - 0.30, f + 0.68, tz + z), Vector3(tx + 0.30, f + 0.68, tz + z), Vector3.BACK, 0.07, 0.03)
	# shelves on the back wall
	for y: float in [1.28, 1.66]:
		t.board("pole", Vector3(-0.85, y, Z - R - 0.12), Vector3(0.55, y, Z - R - 0.12), Vector3.UP, 0.23, 0.03)
		for x: float in [-0.68, 0.38]:
			t.board("board", Vector3(x, y - 0.17, Z - R - 0.015), Vector3(x, y - 0.015, Z - R - 0.20), Vector3(0, 1, 1), 0.045, 0.03)
	# the stove: a barrel on its side, on iron legs over flat stones
	for k in 6:
		t.block("stone", Vector3(PIPE.x - 0.27 + (k % 2) * 0.55, f + 0.02, PIPE.y - 0.72 + floori(k / 2.0) * 0.5), Vector3(0.52, 0.05, 0.47))
	var sz := PIPE.y - 0.60 # its front
	for x: float in [-0.19, 0.19]:
		for z: float in [0.12, 0.60]:
			t.board("iron", Vector3(PIPE.x + x * 1.15, f + 0.04, sz + z), Vector3(PIPE.x + x * 0.8, f + 0.34, sz + z), Vector3.BACK, 0.035, 0.012, 0.0)
	t.board("iron", Vector3(X - R - 0.02, f + 0.05, PIPE.y - 0.15), Vector3(X - R - 0.02, f + 1.25, PIPE.y - 0.15), Vector3.RIGHT, 1.1, 0.008, 0.0) # tin on the wall behind it
	# firewood along the wall
	var row := 0
	while row < 5:
		var many := 7 - (row % 2)
		for k in many:
			var z := -0.10 + (k + (row % 2) * 0.5) * 0.115
			var r := t.rng.randf_range(0.046, 0.058)
			t.rod("bark", Vector3(X - R - 0.47 + t.rng.randf_range(-0.03, 0.03), f + 0.055 + row * 0.097, z), Vector3(X - R - 0.03, f + 0.055 + row * 0.097, z), r, r * 0.95, 9, 1.0)
		row += 1
	# pegs and hooks
	for p: Vector3 in [Vector3(-0.56, 2.02, Z - R), Vector3(0.0, 2.02, Z - R), Vector3(-X + R, 1.62, 1.2), Vector3(-X + R, 1.62, 1.62)]:
		var out := Vector3(0, 0.03, -0.10) if p.z > 2.0 else Vector3(0.10, 0.03, 0)
		t.rod("pole", p - out * 0.4, p + out, 0.012, 0.011, 7)
	# hides: one inside by the door, one under the porch
	t.stretched(Transform3D(Basis(Vector3.UP, 0.0).rotated(Vector3.RIGHT, -0.10), Vector3(1.10, 1.02, -Z - R - 0.17)), 1.15, 1.70)
	t.stretched(Transform3D(Basis(Vector3.UP, 0.0).rotated(Vector3.RIGHT, 0.09), Vector3(0.95, 0.80, -Z + R + 0.13)), 0.85, 1.25)

func _snow() -> void:
	var s := Timber.new(w, 23)
	var z0 := -Z - PORCH - 0.06
	var z1 := Z + 0.46
	const LONG := 3.31
	s.sheet("snow", 72, 60, func(u: float, v: float) -> Vector3:
		var d := (u * 2.0 - 1.0) * LONG
		var z := lerpf(z0, z1, v)
		var edge := minf(LONG - absf(d), minf(z - z0, z1 - z))
		var r := sqrt(maxf(0.0, 1.0 - pow(1.0 - minf(edge / 0.24, 1.0), 2.0)))
		var thick := 0.36 * (1.0 + 0.45 * s.noise.get_noise_2d(d * 0.5, z * 0.5) + 0.16 * s.noise.get_noise_2d(d * 1.8, z * 1.8))
		var side := 1.0 if d >= 0.0 else -1.0
		var p := _on_roof(side, absf(d), z, 0.0)
		thick *= smoothstep(0.10, 0.34, Vector2(p.x, p.z).distance_to(PIPE)) # melted round the pipe
		p = _on_roof(side, absf(d), z, 0.012)
		p.x = lerpf(p.x, side * absf(d) / sqrt(1.0 + PITCH * PITCH), 1.0)
		p.y += thick * r * 1.1 - 0.12 * exp(-absf(d) * 3.0) * r - 0.05 * (1.0 - r)
		return p, 1.0)
	# drifts against the walls. The door stays free.
	var high := func(x: float, z: float) -> float:
		var d := Vector2(maxf(0.0, absf(x) - X), maxf(0.0, absf(z) - Z)).length()
		var a := 0.75 + 0.35 * smoothstep(-Z, Z, z) + 0.30 * s.noise.get_noise_2d(x * 0.5, z * 0.5)
		if z < -1.6:
			a *= lerpf(1.0, 0.12, smoothstep(X + 0.7, X - 0.1, absf(x))) # sheltered by the porch
			a *= smoothstep(0.7, 1.7, Vector2(maxf(0.0, absf(x + 0.5) - 0.3), minf(0.0, z + 3.6)).length())
		var up := a * pow(1.0 - smoothstep(-0.2, 2.9, d), 1.9)
		return up - 0.15 * (1.0 - smoothstep(0.0, 0.10, up)) # it dives under the snow of the land where it ends
	var piece := func(u: float, v: float) -> Vector3:
		var x := lerpf(-5.6, 5.6, u)
		var z := lerpf(-6.2, 6.0, v)
		var in_x := X + 0.07 - absf(x)
		var in_z := Z + 0.07 - absf(z)
		if in_x > 0.0 and in_z > 0.0: # it ends in the wall, and does not come through
			if in_x < in_z:
				x = signf(x) * (X + 0.07)
			else:
				z = signf(z) * (Z + 0.07)
		return Vector3(x, w._soil(built_at.x + x, built_at.y + z) - Y + high.call(x, z), z)
	s.sheet("drift", 64, 70, piece, 1.0, func(u: float, v: float) -> bool: return absf(lerpf(-5.6, 5.6, u)) > X - 0.05 or absf(lerpf(-6.2, 6.0, v)) > Z - 0.05)
	var mi := s.finish(self)
	var shape := CollisionShape3D.new()
	shape.shape = mi.mesh.create_trimesh_shape()
	(shape.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(shape)

const built_at := Vector2(856, 268)
const Y := 76.9

func _things() -> void:
	var f := FLOOR
	var barrel: Node3D = t.model(self, "barrel_stove", Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3.ONE * 0.82), Vector3(PIPE.x, f + 0.50, PIPE.y + 0.10)), 0.0, Color(0.40, 0.38, 0.38))
	_open_front(barrel)
	stove = preload("res://scripts/stove.gd").new(self, Vector3(PIPE.x, f + 0.50, PIPE.y - 0.60))
	add_child(stove)
	Timber.solid_thing(body, t.model(self, "wooden_stool_02", Transform3D(Basis(Vector3.UP, 1.25).scaled(Vector3.ONE * 2.2), Vector3(-0.98, f, -0.72)), 0.0, Color(0.55, 0.60, 0.66)))
	Timber.solid_thing(body, t.model(self, "wooden_bucket_01", Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.72, f, 2.15)), 0.0, Color(0.60, 0.66, 0.72)))
	t.model(self, "wooden_crate_01", Transform3D(Basis(Vector3.UP, 1.72), Vector3(1.66, f + 0.008, -1.35)), 0.0, Color(0.58, 0.64, 0.70))
	t.model(self, "wooden_lantern_01", Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 0.8), Vector3(-1.86, f + 0.77, -0.38)))
	t.model(self, "pot_enamel_01", Transform3D(Basis(Vector3.UP, 2.4), Vector3(-0.58, 1.295, Z - R - 0.13)), 0.0, Color(0.30, 0.36, 0.44))
	# the saw on its two pegs over the bunk, and the ice pick over the shelves, its head to the right hand of the wall and its point down
	t.model(self, "handsaw_wood", Transform3D(Basis.IDENTITY, Vector3(-X + R + 0.045, 1.67, 1.42)))
	pick = preload("res://scripts/finds.gd").ice_pick()
	pick.transform = Transform3D(Basis(Vector3.BACK, -PI / 2.0) * Basis(Vector3.UP, -PI / 2.0), Vector3(-0.24, 2.065, Z - R - 0.065))
	add_child(pick)
	_finds()

## The little rack for the knife between the table and the bunk: a board, and two straps of leather over the blade. It slides out
## to his right, so he can take it the way a hand takes a knife.
func _rack() -> void:
	var r := Timber.new(w, 74)
	r.mask = func(_p: Vector3) -> float: return 0.0
	var z := KNIFE.z + 0.066
	r.board("board", Vector3(KNIFE.x - 0.0265, KNIFE.y, z), Vector3(KNIFE.x - 0.0265, KNIFE.y, z + 0.17), Vector3.RIGHT, 0.13, 0.046, 0.4)
	r.finish(self)
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.40, 0.30, 0.22)
	leather.albedo_texture = load("res://assets/textures/brown_leather/brown_leather_diffuse.jpg")
	leather.roughness = 0.85
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.10, 0.09, 0.085)
	iron.metallic = 0.6
	iron.roughness = 0.6
	for k in 2:
		var at := Vector3(KNIFE.x, KNIFE.y, z + 0.045 + k * 0.075)
		# over the blade, and down to the board above and below it
		for q: Array in [[Vector3(0.0045, 0, 0), Vector3(0.0022, 0.046, 0.021), 0.0], [Vector3(0.0008, 0.0275, 0), Vector3(0.0022, 0.013, 0.021), 0.55], [Vector3(0.0008, -0.0275, 0), Vector3(0.0022, 0.013, 0.021), -0.55], [Vector3(-0.0018, 0.041, 0), Vector3(0.0022, 0.020, 0.021), 0.0], [Vector3(-0.0018, -0.041, 0), Vector3(0.0022, 0.020, 0.021), 0.0]]:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = q[1]
			m.mesh = b
			m.material_override = leather
			m.transform = Transform3D(Basis(Vector3.BACK, q[2]), at + q[0])
			add_child(m)
		for y: float in [-0.043, 0.043]:
			var n := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.0042
			s.height = 0.005
			n.mesh = s
			n.material_override = iron
			n.basis = Basis(Vector3.BACK, PI / 2.0)
			n.position = at + Vector3(0.0, y, 0)
			add_child(n)

## The ice pick over the shelves, the trapper's knife in its rack, and the tin on the shelf
func _finds() -> void:
	var Take := preload("res://scripts/take.gd")
	var Finds := preload("res://scripts/finds.gd")
	var grip := func(x: Vector3, y: Vector3, at: Vector3) -> Transform3D:
		x = (x - y.normalized() * x.dot(y.normalized())).normalized()
		return Transform3D(Basis(x, y.normalized(), x.cross(y.normalized())), at)
	# the grips are given in the thing's own space, so what he sees is turned back into it
	var held := func(thing: Node3D, x: Vector3, y: Vector3, at: Vector3) -> Transform3D:
		return grip.call(thing.basis.inverse() * x, thing.basis.inverse() * y, at)
	takes.append(Take.new(self, "pick", "the ice pick", pick, {"grip": held.call(pick, Vector3(-0.2, -0.75, -0.65), Vector3.RIGHT, Vector3(0, -0.13, 0)), "thick": 0.0182,
		"stands": Vector3(-0.12, 0, 2.00), "off": Vector3(0, 0.07, -0.06), "sound": "wood", "shows": grip.call(Vector3(0.15, -0.45, 0.88), Vector3(-0.50, 0.86, -0.10), Vector3(0.20, -0.24, -0.50))}))
	var knife: Node3D = Finds.knife()
	knife.transform = Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), KNIFE)
	add_child(knife)
	_rack()
	takes.append(Take.new(self, "knife", "the knife", knife, {"grip": held.call(knife, Vector3(0.70, -0.70, 0), Vector3.BACK, Vector3(0, -0.012, 0)), "thick": 0.0135, "slant": 0.35,
		"stands": Vector3(-1.44, 0, 0.12), "off": Vector3(0.012, 0, -0.17), "sound": "knife", "shows": grip.call(Vector3(0.45, -0.30, 0.84), Vector3(-0.62, 0.76, 0.0), Vector3(0.13, -0.15, -0.42))}))
	var tin: Node3D = Finds.peaches()
	tin.transform = Transform3D(Basis(Vector3.UP, 1.65), Vector3(0.24, 1.675, Z - R - 0.13))
	add_child(tin)
	takes.append(Take.new(self, "peaches", "the peaches", tin, {"grip": held.call(tin, Vector3(-0.55, 0, -0.83), Vector3.UP, Vector3(0, 0.062, 0)), "thick": Finds.TIN.x, "slant": 0.05,
		"stands": Vector3(0.38, 0, 1.84), "off": Vector3(0, 0.03, -0.12), "sound": "metal", "shows": grip.call(Vector3(0.62, -0.12, 0.77), Vector3(0.05, 0.98, 0.18), Vector3(0.05, -0.12, -0.42))}))
	for n: Node3D in takes:
		add_child(n)

## Whether he is in the room: nothing in here can be used through a wall
func holds(p: Vector3) -> bool:
	var at := to_local(p)
	return absf(at.x) < X and absf(at.z) < Z and at.y > -0.3 and at.y < 2.6

## Takes the lid off the front of the barrel, for the stove to have an inside
func _open_front(barrel: Node3D) -> void:
	for m: MeshInstance3D in barrel.find_children("*", "MeshInstance3D", true, false):
		var a := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var top := m.mesh.get_aabb().end.y
		var keep := PackedInt32Array()
		for i in range(0, from.size(), 3):
			var a0 := v[from[i]]
			var flat := (v[from[i + 1]] - a0).cross(v[from[i + 2]] - a0).normalized()
			var mid := (a0 + v[from[i + 1]] + v[from[i + 2]]) / 3.0
			if not (mid.y > top - 0.09 and (absf(flat.y) > 0.5 or Vector2(mid.x, mid.z).length() < 0.272)):
				keep.append_array([from[i], from[i + 1], from[i + 2]])
		a[Mesh.ARRAY_INDEX] = keep
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var skin := m.get_active_material(0)
		m.mesh = mesh
		m.set_surface_override_material(0, skin)

func _door() -> void:
	door = preload("res://scripts/door.gd").new(self, DOOR.y - DOOR.x - 0.07)
	door.position = Vector3(DOOR.x + 0.035, FLOOR + 0.02, -Z + 0.10)
	add_child(door)

func _light() -> void:
	var p := ReflectionProbe.new() # indoors the sky does not light everything from all sides
	p.size = Vector3(X * 2.0 + 0.1, 3.8, Z * 2.0 + 0.1)
	p.position = Vector3(0, 1.85, 0)
	p.interior = true
	p.reflection_mask = INDOORS
	p.box_projection = true
	p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	p.ambient_color = Color(0.62, 0.66, 0.74)
	p.ambient_color_energy = 3.0
	p.blend_distance = 0.15
	add_child(p)
	var q := ReflectionProbe.new() # and less of it on his hands, or they are flat
	q.size = p.size
	q.position = p.position
	q.interior = true
	q.reflection_mask = HANDS
	q.box_projection = true
	q.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	q.ambient_color = Color(0.66, 0.66, 0.70)
	q.ambient_color_energy = 1.9
	q.blend_distance = 0.15
	add_child(q)
	for s: float in [-1.0, 1.0]:
		var fill := OmniLight3D.new()
		fill.position = Vector3(s * 0.75, 2.75, -0.2)
		fill.light_cull_mask = HANDS
		fill.light_color = Color(1.0, 0.95, 0.86)
		fill.light_energy = 1.5 if s < 0.0 else 0.75 # from one side, for shape
		fill.light_specular = 0.6
		fill.omni_range = 7.0
		fill.omni_attenuation = 0.7
		fill.light_volumetric_fog_energy = 0.0
		fill.distance_fade_enabled = true
		fill.distance_fade_begin = 30.0
		fill.distance_fade_length = 10.0
		add_child(fill)
	for s: float in [-1.0, 1.0]: # daylight through each window
		var l := SpotLight3D.new()
		l.position = Vector3(s * (X + 0.5), 1.62, -0.67)
		add_child(l)
		l.basis = Basis.looking_at(Vector3(-s, -0.42, 0.10))
		l.spot_angle = 34.0
		l.shadow_bias = 0.12
		l.shadow_normal_bias = 3.0
		l.shadow_blur = 2.5
		l.spot_range = 6.0
		l.light_energy = 16.0
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.light_color = Color(0.86, 0.92, 1.0)
		l.shadow_enabled = true
		l.distance_fade_enabled = true
		l.distance_fade_begin = 30.0
		l.distance_fade_length = 10.0

func _solid() -> void:
	add_child(body)
	# for the animals it is one plain shape, with no corner to be caught in (solid.gd): the walls, the porch and the deep snow at them
	body.add_to_group("not_for_beasts")
	var plain := StaticBody3D.new()
	plain.collision_layer = 16
	add_child(plain)
	Timber.solid(plain, Vector3(0, 1.5, (Z + 0.7 - Z - PORCH - 0.2) * 0.5), Vector3((X + 0.7) * 2.0, 5.0, Z * 2.0 + PORCH + 0.9))
	var side := func(s: float, z0: float, z1: float) -> void: Timber.solid(body, Vector3(s * X, 1.2, (z0 + z1) * 0.5), Vector3(0.28, 2.5, z1 - z0))
	side.call(-1.0, -Z - 0.2, Z + 0.2)
	side.call(1.0, -Z - 0.2, Z + 0.2)
	Timber.solid(body, Vector3(0, 1.8, Z), Vector3(X * 2.0, 3.6, 0.28))
	Timber.solid(body, Vector3((-X + DOOR.x) * 0.5, 1.2, -Z), Vector3(DOOR.x + X, 2.5, 0.28))
	Timber.solid(body, Vector3((X + DOOR.y) * 0.5, 1.2, -Z), Vector3(X - DOOR.y, 2.5, 0.28))
	Timber.solid(body, Vector3(0, 2.9, -Z), Vector3(X * 2.0, 1.5, 0.28))
	Timber.solid(body, Vector3(0, FLOOR - 0.1, 0), Vector3(X * 2.0, 0.2, Z * 2.0))
	Timber.solid(body, Vector3((DOOR.x + DOOR.y) * 0.5, -0.02, -Z - 0.42), Vector3(1.3, 0.2, 0.9), Basis(Vector3.RIGHT, -0.13)) # up the step
	for s: float in [-1.0, 1.0]:
		Timber.solid(body, _on_roof(s, 1.62, -0.475, 0.12), Vector3(3.3, 0.3, 7.2), Basis(Vector3.BACK, -s * atan(PITCH)))
		Timber.solid(body, Vector3(s * 2.02, 1.1, -Z - PORCH + 0.30), Vector3(0.17, 2.4, 0.17))
	Timber.solid(body, Vector3(-1.60, 0.35, 1.51), Vector3(1.0, 0.7, 2.05)) # the bunk
	Timber.solid(body, Vector3(-1.70, 0.45, -0.72), Vector3(0.72, 0.9, 1.15)) # the table
	Timber.solid(body, Vector3(PIPE.x, 0.55, PIPE.y - 0.2), Vector3(0.55, 1.1, 0.85)) # the stove
	Timber.solid(body, Vector3(1.80, 0.35, 0.24), Vector3(0.5, 0.7, 0.85)) # the firewood
	Timber.solid(body, Vector3(1.66, 0.25, -1.35), Vector3(0.45, 0.5, 0.85)) # the box
	Timber.solid(body, Vector3(0.83, 0.27, 0.92), Vector3(0.24, 0.34, 0.24)) # the chopping block
