extends Node3D
## The weather station on the third mountain (docs/story.md, Day 3, and docs/exploring.md): Ines lived and worked here with Marta, Elias, Jonas and
## Viktor. The company's men have raided it: the door hangs by one hinge, the big window is broken, the radio is beaten in, and the snow of many days
## has blown in. Everything in it must fit what Day 5 tells of the five: Marta's lantern, Elias's thermos and Jonas's glasses lie on their graves and
## are gone from here, three boards of the wall became their crosses, and Viktor and Ines took their coats with them.
## It stands on the ground of the real slope, levelled by `level()`. Its front with the door and the big window looks south over the lake (+Z). Zero
## is the ground in its middle, and F its floor. West of PART is the room they shared, east of it the room with the beds.
## `WAY` is the way up to it, marked with poles. What he does in there is station_day.gd. Its papers are drawn by tools/station/papers.py, each of
## them for one place only.

const Timber := preload("res://scripts/timber.gd")
const Company := preload("res://scripts/company_radio.gd")
const Bottle := preload("res://scripts/bottle.gd")
const AT := Vector2(-240, -1268) # on a point of the land's grid
const GROUND := 172.2
const X := 5.2 # half its length and half its width, to the middle of the walls
const Z := 2.7
const F := 0.50
const PITCH := 0.50
const RIDGE := 4.15
const EAVES := 0.42
const PART := 1.30 # the wall between the two rooms, and the way through it, along z
const GAP := Vector2(0.28, 1.20)
const DOOR := Vector2(0.10, 1.00) # along the front, and
const DOOR_TOP := F + 2.0
const WINDOW := Rect2(-3.70, F + 0.86, 2.35, 0.94)
const SIDE := Rect2(-0.60, F + 0.95, 1.15, 0.80) # the window in the west, along z
const EAST := Rect2(0.45, F + 1.02, 0.85, 0.78) # and the one over Viktor's bed, where the sun comes up
const DESK := Rect2(-3.60, 2.00, 1.90, 0.60) # x, z and how large
const DESK_TOP := F + 0.765
const TABLE := Rect2(-1.30, -2.60, 1.75, 0.58)
const TABLE_TOP := F + 0.80
const RADIO := Vector3(-0.08, TABLE_TOP, -2.34)
const PAD := Vector3(-2.37, DESK_TOP, 2.03) # Ines's notes: where the middle of their lower edge lies, out over the edge of the desk
const STOVE := Vector3(-4.62, F, -2.10)
const CREW: Array[String] = ["Ines", "Marta", "Elias", "Jonas", "Viktor"]
const WAY := [Vector2(-172, -1144), Vector2(-172, -1150), Vector2(-178, -1162), Vector2(-178, -1174), Vector2(-172, -1186), Vector2(-178, -1198), Vector2(-176, -1210), Vector2(-182, -1218), Vector2(-190, -1222), Vector2(-200, -1224), Vector2(-208, -1226), Vector2(-219, -1229), Vector2(-226, -1233), Vector2(-229, -1243), Vector2(-234, -1254), Vector2(-237, -1262)]
const INDOORS := 1 << 9 # layers, as in cabin.gd
const HANDS := 1 << 10
var w: Node3D
var t: Timber
var body := StaticBody3D.new()
var radio := Company.new()
var pad := preload("res://scripts/pad.gd").new() # Ines's notes, on the desk
var bottles: Array[Node3D] = []
var cups := Node3D.new() # of the wind gauge
var gusts := 0.0
var fills: Array[Light3D] = []

func _init(world: Node3D) -> void:
	w = world
	position = Vector3(AT.x, GROUND, AT.y)
	t = Timber.new(w, 41)
	t.mask = func(_p: Vector3) -> float: return 0.0
	t.wood("paint", "distressed_painted_planks", Color(1.72, 1.74, 1.74)) # white, and worn, as on the boards at the graves
	t.wood("white", "rough_wood", Color(0.26, 0.38, 0.44)) # round the doors and windows
	t.wood("desk", "wood_table_worn", Color(0.86, 0.84, 0.80)) # seen from very near while he reads
	t.wood("cream", "distressed_painted_planks", Color(1.50, 1.45, 1.27)) # inside it is painted, pale above and green below
	t.wood("sage", "distressed_painted_planks", Color(0.60, 0.72, 0.66))
	for q: Array in [["blue", Color(0.10, 0.16, 0.24)], ["green", Color(0.13, 0.17, 0.10)], ["brown", Color(0.25, 0.17, 0.10)], ["grey", Color(0.24, 0.24, 0.24)], ["ochre", Color(0.33, 0.23, 0.08)], ["sheet", Color(0.66, 0.65, 0.60)], ["curtain", Color(0.34, 0.37, 0.33)]]:
		t.wood(q[0], "rough_linen", q[1])
	t.wood("iron", "rusty_metal_02", Color(0.19, 0.21, 0.235))
	t.wood("tin", "rusty_metal_02", Color(0.42, 0.44, 0.45))
	_walls()
	_roof()
	_floor()
	_openings()
	_furniture()
	_beds()
	t.finish(self)
	_things()
	_door()
	for m: Node in find_children("*", "VisualInstance3D", true, false):
		m.layers |= INDOORS
	_snow()
	_outside()
	_light()
	_solid()
	_poles()

## Levels the ground it stands on
static func level(h: PackedFloat32Array) -> void:
	for j in range(-2, 3):
		for i in range(-3, 4):
			var k := (int((AT.y + 1640.0) / 4.0) + j) * 601 + int((AT.x + 1200.0) / 4.0) + i
			h[k] = lerpf(h[k], GROUND, 1.0 if absi(j) < 2 and absi(i) < 3 else 0.5)

func has(p: Vector3) -> bool: # in the room
	var q := to_local(p)
	return absf(q.x) < X and absf(q.z) < Z and q.y > 0.0 and q.y < 3.6

func _top(z: float) -> float:
	return RIDGE - absf(z) * PITCH - 0.03

# ---------- the house

## A wall of upright boards from a to b: painted on both sides, and dark between them. Each hole is a Rect2 along it and up.
func _wall(a: Vector3, b: Vector3, out: Vector3, holes: Array, top: Callable, gone: Array[Rect2] = []) -> void:
	var f := (b - a).normalized()
	var long := a.distance_to(b)
	for q: Array in [["dark", 0.0, 0.085, 0.150, 0.0]]:
		var s := -float(q[4])
		while s < long:
			var wide := minf(q[3] * (1.0 if q[0] == "dark" else t.rng.randf_range(0.85, 1.12)), long - s)
			var mid := s + wide * 0.5
			var ends := [[0.30, top.call(a + f * mid)]]
			for h: Rect2 in holes:
				if mid > h.position.x - 0.01 and mid < h.end.x + 0.01:
					var last: Array = ends.pop_back()
					if h.position.y - last[0] > 0.03:
						ends.append([last[0], h.position.y])
					if last[1] - h.end.y > 0.03:
						ends.append([h.end.y, last[1]])
			for e: Array in ends:
				var at := a + f * mid + out * float(q[1])
				t.board(q[0], at + Vector3.UP * e[0], at + Vector3.UP * e[1], out, wide - (0.005 if q[0] != "dark" else -0.004), q[2], 0.0 if q[0] == "dark" else 0.7)
			s += wide
	_panel(a - out * 0.070, b - out * 0.070, -out, holes, top)
	_panel(a + out * 0.073, b + out * 0.073, out, holes + gone, top, true)

## The inside of a wall, cut out round its holes: smooth painted boards, and a rail where the green ends
func _panel(a: Vector3, b: Vector3, n: Vector3, holes: Array, top: Callable, outside := false) -> void:
	var RAIL := F + 0.96
	const TILE := 2.0 # metres of wall in one picture
	var f := (b - a).normalized()
	var cuts: Array[float] = [0.0, a.distance_to(b), a.distance_to(b) * 0.5]
	for h: Rect2 in holes:
		cuts.append_array([h.position.x, h.end.x])
	cuts.sort()
	for i in cuts.size() - 1:
		if cuts[i + 1] - cuts[i] < 0.002:
			continue
		var mid := (cuts[i] + cuts[i + 1]) * 0.5
		var tops := [top.call(a + f * cuts[i]), top.call(a + f * cuts[i + 1])]
		var ends := [[-0.15 if outside else F - 0.03, 99.0]]
		for h: Rect2 in holes:
			if mid > h.position.x and mid < h.end.x:
				var last: Array = ends.pop_back()
				if h.position.y > last[0]:
					ends.append([last[0], h.position.y])
				ends.append([h.end.y, last[1]])
		for e: Array in ends:
			for q: Array in [["paint", e[0], e[1]]] if outside else [["sage", e[0], minf(e[1], RAIL)], ["cream", maxf(e[0], RAIL), e[1]]]:
				if q[2] <= q[1]:
					continue
				var c := [Vector2(cuts[i], q[1]), Vector2(cuts[i + 1], q[1]), Vector2(cuts[i + 1], minf(q[2], tops[1])), Vector2(cuts[i], minf(q[2], tops[0]))]
				t.quad(q[0], c.map(func(v: Vector2) -> Vector3: return a + f * v.x + Vector3.UP * v.y), [n, n, n, n], c.map(func(v: Vector2) -> Vector2: return Vector2(v.x, -v.y) / TILE + Vector2(a.x + a.z, 0.0) * 0.37))
			if outside:
				continue
			if e[0] < RAIL and e[1] > RAIL:
				t.board("white", a + f * cuts[i] + Vector3.UP * RAIL + n * 0.010, a + f * cuts[i + 1] + Vector3.UP * RAIL + n * 0.010, n, 0.060, 0.022, 0.0)
			if e[0] < F:
				t.board("white", a + f * cuts[i] + Vector3.UP * (F + 0.05) + n * 0.008, a + f * cuts[i + 1] + Vector3.UP * (F + 0.05) + n * 0.008, n, 0.110, 0.018, 0.0)

func _walls() -> void:
	var flat := func(_p: Vector3) -> float: return _top(Z)
	var gable := func(p: Vector3) -> float: return _top(p.z)
	_wall(Vector3(-X, 0, Z), Vector3(X, 0, Z), Vector3.BACK, [Rect2(DOOR.x + X, 0.30, DOOR.y - DOOR.x, DOOR_TOP - 0.30), Rect2(WINDOW.position.x + X, WINDOW.position.y, WINDOW.size.x, WINDOW.size.y)], flat)
	_wall(Vector3(-X, 0, -Z), Vector3(X, 0, -Z), Vector3.FORWARD, [], flat)
	_wall(Vector3(-X, 0, -Z), Vector3(-X, 0, Z), Vector3.LEFT, [Rect2(SIDE.position.x + Z, SIDE.position.y, SIDE.size.x, SIDE.size.y)], gable, [Rect2(3.72, 1.02, 0.145, 0.62), Rect2(3.88, 1.10, 0.145, 0.62), Rect2(4.03, 0.98, 0.145, 0.62)]) # three short boards are missing: they stand at the graves
	_wall(Vector3(X, 0, -Z), Vector3(X, 0, Z), Vector3.RIGHT, [Rect2(EAST.position.x + Z, EAST.position.y, EAST.size.x, EAST.size.y)], gable)
	# the wall between the rooms
	for side: float in [-1.0, 1.0]:
		_panel(Vector3(PART + side * 0.041, 0, -Z + 0.07), Vector3(PART + side * 0.041, 0, Z - 0.07), Vector3(side, 0, 0), [Rect2(GAP.x + Z - 0.07, 0.0, GAP.y - GAP.x, DOOR_TOP)], gable)
	t.board("dark", Vector3(PART, F, -Z + 0.05), Vector3(PART, F, GAP.x), Vector3.UP, 0.05, 0.05)
	for z: float in [GAP.x, GAP.y]:
		t.board("white", Vector3(PART, F - 0.01, z), Vector3(PART, DOOR_TOP + 0.02, z), Vector3.BACK, 0.13, 0.03)
		for side: float in [-1.0, 1.0]:
			t.board("white", Vector3(PART + side * 0.052, F, z + signf(z - 0.7) * 0.045), Vector3(PART + side * 0.052, DOOR_TOP + 0.10, z + signf(z - 0.7) * 0.045), Vector3(side, 0, 0), 0.10, 0.02)
	t.board("white", Vector3(PART, DOOR_TOP, GAP.x), Vector3(PART, DOOR_TOP, GAP.y), Vector3.UP, 0.13, 0.03)
	for side: float in [-1.0, 1.0]:
		t.board("white", Vector3(PART + side * 0.053, DOOR_TOP + 0.05, GAP.x - 0.10), Vector3(PART + side * 0.053, DOOR_TOP + 0.05, GAP.y + 0.10), Vector3(side, 0, 0), 0.10, 0.02)
	for x: float in [-X, X]: # the corners
		for z: float in [-Z, Z]:
			t.board("white", Vector3(x + signf(x) * 0.085, -0.15, z), Vector3(x + signf(x) * 0.085, _top(Z), z), Vector3(signf(x), 0, 0), 0.20, 0.022)
			t.board("white", Vector3(x, -0.15, z + signf(z) * 0.085), Vector3(x, _top(Z), z + signf(z) * 0.085), Vector3(0, 0, signf(z)), 0.20, 0.022)

func _on_roof(side: float, s: float, x: float, up: float) -> Vector3:
	var c := 1.0 / sqrt(1.0 + PITCH * PITCH)
	return Vector3(x, RIDGE - s * PITCH * c + up * c, side * (s * c + up * PITCH * c))

func _roof() -> void:
	var x0 := -X - 0.36
	var x1 := X + 0.36
	var long := (Z + EAVES) * sqrt(1.0 + PITCH * PITCH)
	t.board("board", Vector3(x0 + 0.1, RIDGE - 0.13, 0), Vector3(x1 - 0.1, RIDGE - 0.13, 0), Vector3.BACK, 0.18, 0.07)
	for s: float in [-1.0, 1.0]:
		for far: float in [1.05, 2.15]: # the long beams, and the rafters under them
			var p := _on_roof(s, far, 0.0, -0.065)
			t.board("board", Vector3(x0 + 0.06, p.y, p.z), Vector3(x1 - 0.06, p.y, p.z), _on_roof(s, 0, 0, 1) - _on_roof(s, 0, 0, 0), 0.07, 0.09)
		for k in 10:
			var x := -4.68 + k * 1.04
			t.board("board", _on_roof(s, 0.02, x, -0.16), _on_roof(s, long - 0.52, x, -0.16), _on_roof(s, 0, 0, 1) - _on_roof(s, 0, 0, 0), 0.055, 0.11)
		var x := x0
		while x < x1 - 0.02:
			var wide := minf(t.rng.randf_range(0.16, 0.22), x1 - x)
			t.board("board", _on_roof(s, 0.0, x + wide * 0.5, 0.0), _on_roof(s, long - 0.03, x + wide * 0.5, 0.0), _on_roof(s, 0, 0, 1) - _on_roof(s, 0, 0, 0), wide - 0.004, 0.030)
			x += wide
		var n := (_on_roof(s, 0, 0, 1) - _on_roof(s, 0, 0, 0)).normalized()
		for up: float in [0.018, 0.022]: # so that no light comes between the boards
			var m := n if up > 0.020 else -n
			t.quad("dark", [_on_roof(s, 0, x0 + 0.02, up), _on_roof(s, long - 0.04, x0 + 0.02, up), _on_roof(s, long - 0.04, x1 - 0.02, up), _on_roof(s, 0, x1 - 0.02, up)], [m, m, m, m], [Vector2(0, 0), Vector2(3, 0), Vector2(3, 7), Vector2(0, 7)])
		# tin over them, in waves
		t.sheet("tin", 330, 3, func(u: float, v: float) -> Vector3: return _on_roof(s, lerpf(-0.01, long + 0.03, v), lerpf(x0 - 0.03, x1 + 0.03, u), 0.038 + 0.010 * sin(u * 150.0 * PI)), 1.0)
		for y: float in [x0, x1]:
			t.board("white", _on_roof(s, 0.0, y, -0.04), _on_roof(s, long, y, -0.04), Vector3(signf(y), 0, 0), 0.16, 0.022)
		t.icicles(_on_roof(s, long + 0.01, x0 + 0.1, -0.01), _on_roof(s, long + 0.01, x1 - 0.1, -0.01), 56, 0.30)
	t.board("tin", Vector3(x0 - 0.02, RIDGE + 0.055, 0), Vector3(x1 + 0.02, RIDGE + 0.055, 0), Vector3.UP, 0.22, 0.012)
	for y: float in [-3.64, -1.56, 3.64]: # ties across the rooms, which hold the roof together
		t.board("board", Vector3(y, _top(Z) - 0.05, -Z + 0.05), Vector3(y, _top(Z) - 0.05, Z - 0.05), Vector3.UP, 0.06, 0.12)

func _floor() -> void:
	var z := -Z + 0.05
	while z < Z - 0.05:
		var wide := minf(t.rng.randf_range(0.13, 0.17), Z - 0.05 - z)
		t.board("board", Vector3(-X + 0.05, F - 0.016, z + wide * 0.5), Vector3(X - 0.05, F - 0.016, z + wide * 0.5), Vector3.UP, wide - 0.005, 0.032)
		z += wide
	t.block("mud", Vector3(0, F - 0.13, 0), Vector3(X * 2.0 - 0.08, 0.09, Z * 2.0 - 0.08))
	for x: float in [-X + 0.12, -3.4, -1.7, 0.0, 1.7, 3.4, X - 0.12]: # the stones it stands on
		for zz: float in [-Z + 0.05, 0.0, Z - 0.05]:
			t.block("stone", Vector3(x, 0.10, zz), Vector3(0.42, 0.52, 0.36))
	# the steps
	var mid := (DOOR.x + DOOR.y) * 0.5
	t.board("board", Vector3(DOOR.x - 0.10, 0.325, Z + 0.28), Vector3(DOOR.y + 0.10, 0.325, Z + 0.28), Vector3.UP, 0.34, 0.045)
	t.board("board", Vector3(DOOR.x - 0.16, 0.155, Z + 0.58), Vector3(DOOR.y + 0.16, 0.155, Z + 0.58), Vector3.UP, 0.32, 0.045)
	for x: float in [-0.44, 0.44]:
		t.block("stone", Vector3(mid + x, 0.06, Z + 0.56), Vector3(0.16, 0.17, 0.26))
		t.block("stone", Vector3(mid + x, 0.15, Z + 0.27), Vector3(0.16, 0.32, 0.26))

func _frame(r: Rect2, at: Callable, out: Vector3, sill: bool) -> void:
	for x: float in [r.position.x, r.end.x]:
		t.board("white", at.call(x, r.position.y - 0.03), at.call(x, r.end.y + 0.03), (at.call(1.0, 0.0) - at.call(0.0, 0.0)), 0.20, 0.035)
		t.board("white", at.call(x + signf(x - r.get_center().x) * 0.05, r.position.y - 0.07) + out * 0.085, at.call(x + signf(x - r.get_center().x) * 0.05, r.end.y + 0.09) + out * 0.085, out, 0.11, 0.02)
	for y: float in [r.position.y, r.end.y]:
		t.board("white", at.call(r.position.x, y), at.call(r.end.x, y), Vector3.UP, 0.26 if sill and y == r.position.y else 0.20, 0.035)
		t.board("white", at.call(r.position.x - 0.10, y + signf(y - r.get_center().y) * 0.05) + out * 0.088, at.call(r.end.x + 0.10, y + signf(y - r.get_center().y) * 0.05) + out * 0.088, out, 0.11, 0.02)

func _openings() -> void:
	var front := func(x: float, y: float) -> Vector3: return Vector3(x, y, Z)
	var west := func(z: float, y: float) -> Vector3: return Vector3(-X, y, z)
	_frame(Rect2(DOOR.x, F - 0.01, DOOR.y - DOOR.x, DOOR_TOP - F), front, Vector3.BACK, false)
	_frame(WINDOW, front, Vector3.BACK, true)
	_frame(SIDE, west, Vector3.LEFT, true)
	_frame(EAST, func(z: float, y: float) -> Vector3: return Vector3(X, y, z), Vector3.RIGHT, true)
	var post := WINDOW.position.x + WINDOW.size.x / 3.0
	for k in 2: # the big window has three panes
		t.board("white", front.call(post + k * WINDOW.size.x / 3.0, WINDOW.position.y), front.call(post + k * WINDOW.size.x / 3.0, WINDOW.end.y), Vector3.BACK, 0.05, 0.05)
	# what is left of them: splinters all round the edge, and one pane only cracked at a corner
	for k in 3:
		_splinters(Rect2(WINDOW.position.x + k * WINDOW.size.x / 3.0 + 0.02, WINDOW.position.y + 0.015, WINDOW.size.x / 3.0 - 0.04, WINDOW.size.y - 0.03), [0.16, 0.24, 0.13][k])
	for q: Array in [[SIDE, -X, Vector3.LEFT], [EAST, X, Vector3.RIGHT]]:
		var r: Rect2 = q[0]
		var n: Vector3 = q[2]
		t.quad("glass", [Vector3(q[1], r.position.y, r.position.x), Vector3(q[1], r.position.y, r.end.x), Vector3(q[1], r.end.y, r.end.x), Vector3(q[1], r.end.y, r.position.x)], [n, n, n, n], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		t.board("white", Vector3(q[1], r.position.y, r.get_center().x), Vector3(q[1], r.end.y, r.get_center().x), n, 0.035, 0.035)
		t.board("white", Vector3(q[1], r.get_center().y, r.position.x), Vector3(q[1], r.get_center().y, r.end.x), n, 0.035, 0.035)

func _splinters(r: Rect2, deep: float) -> void:
	var round_ := (r.size.x + r.size.y) * 2.0
	var along := func(s: float) -> Array:
		s = fposmod(s, round_)
		if s < r.size.x:
			return [r.position + Vector2(s, 0), Vector2(0, 1)]
		s -= r.size.x
		if s < r.size.y:
			return [r.position + Vector2(r.size.x, s), Vector2(-1, 0)]
		s -= r.size.y
		if s < r.size.x:
			return [r.end - Vector2(s, 0), Vector2(0, -1)]
		return [Vector2(r.position.x, r.end.y - (s - r.size.x)), Vector2(1, 0)]
	var s := 0.0
	while s < round_:
		var wide := t.rng.randf_range(0.05, 0.16)
		var a: Array = along.call(s)
		var b: Array = along.call(s + wide)
		if a[1] == b[1] and t.rng.randf() < 0.86:
			var c: Vector2 = (a[0] as Vector2).lerp(b[0], t.rng.randf_range(0.1, 0.9)) + (a[1] as Vector2) * deep * t.rng.randf_range(0.25, 1.25)
			var p := [a[0], b[0], c].map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, Z))
			t.tri("glass", p, [Vector3.BACK, Vector3.BACK, Vector3.BACK], [a[0], b[0], c])
		s += wide

func _furniture() -> void:
	# the desk under the big window
	for k in 3:
		var z := DESK.position.y + (k + 0.5) * DESK.size.y / 3.0
		t.board("desk", Vector3(DESK.position.x, DESK_TOP - 0.016, z), Vector3(DESK.end.x, DESK_TOP - 0.016, z), Vector3.UP, DESK.size.y / 3.0 - 0.003, 0.032)
	for x: float in [DESK.position.x + 0.05, DESK.end.x - 0.05]:
		for z: float in [DESK.position.y + 0.05, DESK.end.y - 0.05]:
			t.board("board", Vector3(x, F, z), Vector3(x, DESK_TOP - 0.03, z), Vector3.RIGHT, 0.055, 0.055)
		t.board("board", Vector3(x, DESK_TOP - 0.085, DESK.position.y + 0.05), Vector3(x, DESK_TOP - 0.085, DESK.end.y - 0.05), Vector3.RIGHT, 0.10, 0.022)
	t.board("board", Vector3(DESK.position.x + 0.05, DESK_TOP - 0.085, DESK.end.y - 0.04), Vector3(DESK.end.x - 0.05, DESK_TOP - 0.085, DESK.end.y - 0.04), Vector3.BACK, 0.10, 0.022)
	# the table with the radios
	for k in 3:
		var z := TABLE.position.y + (k + 0.5) * TABLE.size.y / 3.0
		t.board("desk", Vector3(TABLE.position.x, TABLE_TOP - 0.018, z), Vector3(TABLE.end.x, TABLE_TOP - 0.018, z), Vector3.UP, TABLE.size.y / 3.0 - 0.003, 0.036)
	for x: float in [TABLE.position.x + 0.06, TABLE.end.x - 0.06]:
		for z: float in [TABLE.position.y + 0.05, TABLE.end.y - 0.05]:
			t.board("board", Vector3(x, F, z), Vector3(x, TABLE_TOP - 0.03, z), Vector3.RIGHT, 0.065, 0.065)
	t.board("board", Vector3(TABLE.position.x + 0.06, TABLE_TOP - 0.095, TABLE.end.y - 0.03), Vector3(TABLE.end.x - 0.06, TABLE_TOP - 0.095, TABLE.end.y - 0.03), Vector3.BACK, 0.10, 0.022)
	# a row of hooks for their coats, on the wall between the rooms, and a shelf over the kitchen for their mugs
	t.board("white", Vector3(PART - 0.055, F + 1.74, -2.40), Vector3(PART - 0.055, F + 1.74, -0.10), Vector3.LEFT, 0.11, 0.024, 0.0)
	t.board("board", Vector3(-4.10, F + 1.66, -Z + 0.17), Vector3(-2.98, F + 1.66, -Z + 0.17), Vector3.UP, 0.20, 0.026)
	t.board("board", Vector3(-4.08, F + 1.585, -Z + 0.083), Vector3(-3.00, F + 1.585, -Z + 0.083), Vector3.BACK, 0.10, 0.02, 0.0)
	for x: float in [-4.085, -2.995]:
		t.board("board", Vector3(x, F + 1.45, -Z + 0.08), Vector3(x, F + 1.64, -Z + 0.25), Vector3.RIGHT, 0.03, 0.03)
	# firewood beside the stove
	for k in 17:
		var row := 0 if k < 7 else 1 if k < 13 else 2
		var z: float = -1.48 + (k - [0, 7, 13][row]) * 0.118 + row * 0.059
		t.rod("log", Vector3(-X + 0.10, F + 0.055 + row * 0.098, z), Vector3(-X + 0.10 + t.rng.randf_range(0.40, 0.47), F + 0.055 + row * 0.098, z + t.rng.randf_range(-0.01, 0.01)), t.rng.randf_range(0.046, 0.055), -1.0, 9, 0.3)
	# the pipe of the stove
	var o := Vector3(STOVE.x, F, STOVE.z)
	t.block("stone", o + Vector3(0, 0.012, 0), Vector3(0.84, 0.05, 0.84))
	t.rod("iron", o + Vector3(0, 0.84, -0.14), Vector3(o.x, RIDGE - 0.15, o.z - 0.14), 0.060, 0.060, 14, 0.0, "iron")
	for y: float in [1.15, 1.80]:
		t.rod("iron", Vector3(o.x, F + y, o.z - 0.14), Vector3(o.x, F + y + 0.03, o.z - 0.14), 0.066, 0.066, 14, 0.0, "iron")
	t.rod("iron", Vector3(o.x, RIDGE - 0.10, o.z - 0.14), Vector3(o.x, RIDGE, o.z - 0.14), 0.13, 0.01, 14, 0.0, "iron")

## Five iron beds, each as the one who slept in it left it. Zero of a bed is the floor in its middle, -Z its head.
const BEDS := [ # whose, where, which way it is turned, and its blanket
	["Ines", Vector2(1.86, -1.58), 0.0, "green"], ["Jonas", Vector2(4.06, -2.13), -PI / 2.0, "grey"], ["Elias", Vector2(4.06, -0.62), -PI / 2.0, "ochre"],
	["Viktor", Vector2(4.06, 0.88), -PI / 2.0, "blue"], ["Marta", Vector2(4.06, 2.14), -PI / 2.0, "brown"]]
const SPRINGS := 0.497 # what the mattress lies on

func _beds() -> void:
	for k in BEDS.size():
		var b: Array = BEDS[k]
		var at := Transform3D(Basis(Vector3.UP, b[2]), Vector3(b[1].x, F, b[1].y))
		t.model(self, "old_bed_frame", at)
		Timber.solid(body, at * Vector3(0, 0.34, 0), Vector3(0.90, 0.68, 2.0), at.basis)
		var torn: bool = b[0] == "Ines" # they looked in it for the proof
		var n := t.noise
		t.sheet("sheet", 26, 44, func(u: float, v: float) -> Vector3:
			var e := minf(minf(u, 1.0 - u) * 0.80, minf(v, 1.0 - v) * 1.85)
			var r := sqrt(maxf(0.0, 1.0 - pow(1.0 - minf(e / 0.06, 1.0), 2.0)))
			var slit := exp(-pow((u - 0.55 - 0.15 * sin(v * 9.0)) / 0.10, 2.0)) * smoothstep(0.15, 0.3, v) * smoothstep(0.85, 0.7, v) if torn else 0.0
			return at * Vector3(lerpf(-0.40, 0.40, u), SPRINGS + (0.125 - 0.085 * slit) * r + n.get_noise_2d(u * 3.0 + k * 9.0, v * 6.0) * 0.018 * r, lerpf(-0.92, 0.93, v)), 0.5)
		# a pillow
		var turned := Basis(Vector3.UP, [0.7, 0.05, -0.12, 0.0, 0.03][k])
		var lies := Vector3(0.78 if torn else 0.0, 0, 0.42 if torn else -0.70)
		t.sheet("sheet", 20, 14, func(u: float, v: float) -> Vector3:
			var q := Vector2(u * 2.0 - 1.0, v * 2.0 - 1.0)
			var thick := pow(maxf(0.0, (1.0 - pow(absf(q.x), 4.0)) * (1.0 - pow(absf(q.y), 3.0))), 0.45)
			return at * (lies + turned * Vector3(q.x * 0.29, (-0.012 if torn else SPRINGS + 0.108) + (0.145 if torn else 0.10) * thick * (1.0 - 0.25 * exp(-q.length_squared() * 3.0)) + 0.012 * n.get_noise_2d(q.x * 4.0 + k, q.y * 4.0), q.y * 0.19)), 0.5)
		# how he or she left the blanket: [from, to (along the bed), how far down the side it hangs, how rumpled]
		var how: Array = [[-0.10, 0.60, 0.50, 1.6], [-0.38, 0.98, 0.20, 0.45], [0.10, 0.98, 0.34, 1.9], [-0.42, 0.98, 0.18, 0.15], [-0.36, 0.98, 0.20, 0.3]][k]
		t.sheet(b[3], 46, 50, func(u: float, v: float) -> Vector3:
			var x := lerpf(-0.44 - how[2], 0.44 + how[2], u)
			var over := maxf(0.0, absf(x) - 0.415)
			var crease := (absf(n.get_noise_2d(u * 5.0 + k * 20.0, v * 2.6)) * 0.050 + absf(n.get_noise_2d(u * 11.0, v * 7.0 + k * 5.0)) * 0.018) * (how[3] as float)
			var bend := 1.0 - exp(-over * 14.0) # round the edge, and then straight down
			var z := lerpf(how[0], how[1], v) + 0.05 * sin(x * 4.0 + k) * (how[3] as float)
			var fold := (0.018 * sin(z * 21.0 + 2.0 * sin(z * 5.0 + k)) + 0.022) * smoothstep(0.02, 0.15, over)
			var roll := 0.035 * exp(-pow((v - 0.05) / 0.05, 2.0)) # turned back at the top
			return at * Vector3(signf(x) * (minf(absf(x), 0.415) + 0.030 * bend + fold), maxf(SPRINGS + 0.150 - maxf(0.0, over - 0.012) * 0.97 + (crease + roll) * (1.0 - bend * 0.8) - 0.055 * smoothstep(0.88, 0.935, z), 0.02), minf(z, 0.935 + 0.008 * sin(x * 9.0))), 0.4)
	# what stands between the beds
	for q: Array in [[Vector2(4.80, -1.375), 0], [Vector2(4.80, 0.13), 1]]:
		var s := t.model(self, "painted_wooden_nightstand", Transform3D(Basis(Vector3.UP, -PI / 2.0).scaled(Vector3(0.98, 0.98, 0.98)), Vector3(q[0].x, F, q[0].y)))
		Timber.solid(body, Vector3(q[0].x, F + 0.3, q[0].y), Vector3(0.5, 0.6, 0.5))
		if q[1] == 0: # one drawer has been pulled out
			for c: Node3D in s.find_children("*drawer*", "", true, false):
				c.position.z += 0.16
	# a curtain at Viktor's window, drawn aside so that he could see the sun
	t.rod("iron", Vector3(X - 0.140, EAST.end.y + 0.10, EAST.position.x - 0.10), Vector3(X - 0.140, EAST.end.y + 0.10, EAST.end.x + 0.10), 0.008, -1.0, 8, 0.0, "iron")
	t.sheet("curtain", 50, 16, func(u: float, v: float) -> Vector3:
		return Vector3(X - 0.140 + (0.026 + 0.012 * v) * sin(u * 44.0 + 1.3 * sin(v * 2.4)), lerpf(EAST.end.y + 0.108, EAST.position.y - 0.10, v), EAST.end.x + 0.07 - u * (0.36 + 0.10 * v)), 0.5)

var atlas := {} # one material for each picture

func _picture(n: String) -> StandardMaterial3D:
	if not atlas.has(n):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/made/" + n)
		m.albedo_color = Color(0.74, 0.74, 0.74) if n == "station_rota.jpg" else Color(0.62, 0.62, 0.60) if n == "station_sign.png" else Color(0.90, 0.865, 0.79)
		m.roughness = 0.95
		m.metallic_specular = 0.2
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if n.ends_with(".png"):
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
		atlas[n] = m
	return atlas[n]

## Something printed: a part of a picture, as large as `size`. It lies on the XZ plane of `at`, its top at -Z. `curl` lifts two of its corners.
func _paper(n: String, part: Rect2, at: Transform3D, size: Vector2, curl := 0.0) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 8
	for j in N + 1:
		for i in N + 1:
			var u := i / float(N)
			var v := j / float(N)
			s.set_uv(part.position + part.size * Vector2(lerpf(0.003, 0.997, u), lerpf(0.003, 0.997, v)))
			s.add_vertex(Vector3((u - 0.5) * size.x, curl * (pow(maxf(0.0, u - 0.55), 2.0) * maxf(v, 0.3) * 1.6 + pow(maxf(0.0, v - 0.7), 2.0)), (v - 0.5) * size.y))
	for j in N:
		for i in N:
			var q := j * (N + 1) + i
			for c: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
				s.add_index(c)
	s.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = s.commit()
	mi.material_override = _picture(n)
	mi.transform = at
	add_child(mi)

## On a wall that looks to `out`, turned a little
static func on_wall(at: Vector3, out: Vector3, tilt := 0.0) -> Transform3D:
	var r := Vector3.UP.cross(out)
	return Transform3D(Basis(out, tilt) * Basis(r, out, r.cross(out)), at)

func _sheet(which: int, at: Transform3D, curl := 0.03) -> void:
	_paper("station_papers.jpg", Rect2((which % 5) / 5.0, (which / 5) / 3.0, 0.2, 1.0 / 3.0), at, Vector2(0.205, 0.287), curl)

func _name(k: int, at: Transform3D, size := 0.13) -> void:
	_paper("station_labels.png", Rect2((k % 2) * 500 / 1024.0, (k / 2) * 170 / 1024.0, 480 / 1024.0, 150 / 1024.0), at, Vector2(size, size * 0.3125))

func _things() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8
	radio.position = RADIO
	radio.rotation.y = -0.10
	add_child(radio)
	pad.transform = Transform3D(Basis(Vector3.UP, PI), PAD)
	add_child(pad)
	# the crew's own set, thrown from its place, and another beaten in. The company's men put theirs where it stood, with their own boxes
	var one := Company.broken(r, Vector3(0.44, 0.25, 0.30), Color(0.19, 0.20, 0.185))
	one.transform = Transform3D(Basis(Vector3.UP, 0.18), Vector3(-0.98, TABLE_TOP, -2.38))
	add_child(one)
	var two := Company.broken(r, Vector3(0.36, 0.20, 0.27), Color(0.15, 0.16, 0.15))
	two.transform = Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, PI / 2.0), Vector3(-1.22, F + 0.18, -1.72))
	add_child(two)
	Timber.solid(body, two.position, Vector3(0.36, 0.36, 0.40), Basis(Vector3.UP, 0.9))
	t.model(self, "wooden_military_crate", Transform3D(Basis(Vector3.UP, 0.06), Vector3(0.40, F + 0.002, -2.28)), 0.0, Color(0.44, 0.74, 0.72))
	Timber.solid(body, Vector3(0.40, F + 0.22, -2.28), Vector3(1.24, 0.44, 0.52), Basis(Vector3.UP, 0.06))
	t.model(self, "ammo_box", Transform3D(Basis(Vector3.UP, 1.2), Vector3(0.27, TABLE_TOP, -2.44)), 0.0, Color(0.54, 0.95, 0.90))
	_table(r)
	_kitchen(r)
	_desk(r)
	_hooks()
	_sleepers()
	_walls_full()
	_books()

## The table where they ate, with one chair for each of the five
func _table(r: RandomNumberGenerator) -> void:
	const TOP := 0.767
	var mid := Vector3(-2.02, F, -0.16)
	t.model(self, "painted_wooden_table", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.8), mid))
	Timber.solid(body, mid + Vector3(0, 0.39, 0), Vector3(1.90, 0.78, 0.90))
	for q: Array in [[Vector3(-2.52, 0, -0.80), 0.06], [Vector3(-1.58, 0, -0.84), -0.20], [Vector3(-2.58, 0, 0.55), PI + 0.12], [Vector3(-3.30, 0, -0.10), PI / 2.0 - 0.10]]:
		Timber.solid_thing(body, t.model(self, "painted_wooden_chair_02", Transform3D(Basis(Vector3.UP, q[1]).scaled(Vector3.ONE * 0.76), Vector3(q[0].x, F, q[0].z))))
	# the fifth was knocked over, with its back to the floor
	Timber.solid_thing(body, t.model(self, "painted_wooden_chair_02", Transform3D((Basis(Vector3.UP, 2.5) * Basis(Vector3.RIGHT, -PI / 2.0 - 0.06)).scaled(Vector3.ONE * 0.76), Vector3(-0.62, F + 0.262, -0.55))))
	# a game that nobody will finish
	var game: Node3D = t.model(self, "chess_set", Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.08).scaled(Vector3.ONE * 0.78), mid + Vector3(-0.42, TOP, 0.02)))
	for q: Array in [["pawn_white_04", Vector3(0, 0, 0.116)], ["pawn_black_04", Vector3(0, 0, -0.116)], ["knight_white_01", Vector3(-0.058, 0, 0.116)], ["bishop_black_01", Vector3(-0.174, 0, -0.174)], ["pawn_white_06", Vector3(0, 0, 0.058)], ["queen_black", Vector3(0.116, 0, 0.116)]]:
		for c: Node3D in game.find_children("*" + q[0] + "*", "", true, false):
			c.position += q[1]
	for c: Node3D in game.find_children("*king_white*", "", true, false): # one king has fallen
		c.transform = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI / 2.0), c.position + Vector3(0.02, 0.021, 0.02))
	var ukulele := t.model(self, "Ukulele_01", Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.RIGHT, -PI / 2.0), mid + Vector3(0.50, TOP + 0.024, 0.20)))
	ukulele.name = "ukulele"
	_mug(Transform3D(Basis(Vector3.UP, 2.0), mid + Vector3(0.10, TOP, -0.24)), Color(0.20, 0.27, 0.16))
	_mug(Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, PI / 2.0), mid + Vector3(0.30, TOP + 0.041, -0.18)), Color(0.45, 0.34, 0.12)) # tipped over
	Timber.solid_thing(body, t.model(self, "metal_toolbox", Transform3D(Basis(Vector3.UP, 2.9), Vector3(-3.62, F, 0.92))))

func _mug(at: Transform3D, c: Color) -> void:
	var n := Node3D.new()
	n.transform = at
	add_child(n)
	var m := Company.mat(c, 0.28)
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	const Finds := preload("res://scripts/finds.gd")
	Finds.turned(n, m, [[0.0, 0.0001, 0.0001], [0.0, 0.036, 0.036], [0.003, 0.0395, 0.0395], [0.078, 0.041, 0.041], [0.080, 0.0405, 0.0405], [0.078, 0.0390, 0.0390], [0.006, 0.0375, 0.0375], [0.005, 0.0001, 0.0001]], 28)
	var ear := Node3D.new()
	ear.transform = Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD), Vector3(0.0395, 0.0, 0.0))
	n.add_child(ear)
	Company.wire(ear, Vector3(0.018, 0, 0), Vector3(0.064, 0, 0), 0.038, m, 0.0038)

## Elias's corner: the stove, the cupboard, and a mug for each of them
func _kitchen(_r: RandomNumberGenerator) -> void:
	t.model(self, "barrel_stove", Transform3D(Basis(Vector3.UP, 0.5), STOVE + Vector3(0, 0.036, 0)), 0.0, Color(0.20, 0.235, 0.26))
	Timber.solid(body, STOVE + Vector3(0, 0.45, 0), Vector3(0.66, 0.9, 0.66))
	Timber.solid(body, Vector3(-X + 0.32, F + 0.16, -1.13), Vector3(0.50, 0.32, 0.86))
	t.model(self, "brass_pot_01", Transform3D(Basis(Vector3.UP, 0.8).scaled(Vector3.ONE * 0.85), STOVE + Vector3(0.05, 0.892, 0.10)), 0.0, Color(0.42, 0.44, 0.46))
	var c := Vector3(-3.54, F, -Z + 0.34)
	t.model(self, "painted_wooden_cabinet", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.84), c))
	Timber.solid(body, c + Vector3(0, 0.5, 0.02), Vector3(1.02, 1.0, 0.52))
	var top := c + Vector3(0, 1.182 * 0.84, 0)
	t.model(self, "metal_jug", Transform3D(Basis(Vector3.UP, 2.2).scaled(Vector3.ONE * 0.9), top + Vector3(-0.36, 0, -0.06)))
	t.model(self, "wooden_cutting_board", Transform3D(Basis(Vector3.UP, 0.15).scaled(Vector3.ONE * 0.8), top + Vector3(0.18, 0, 0.04)))
	var food := t.model(self, "long_life_food", Transform3D(Basis(Vector3.UP, 0.2).scaled(Vector3.ONE * 0.9), top + Vector3(-0.02, 0, -0.11)), 0.0, Color(0.55, 0.60, 0.60))
	for m: Node3D in food.find_children("*milk*", "", true, false):
		m.visible = false
	# the drawers under the map: they have been through all of them
	var files := t.model(self, "vintage_wooden_drawer_01", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.64), Vector3(-2.00, F, -Z + 0.36)), 0.0, Color(0.62, 0.66, 0.70))
	for m: Node3D in files.find_children("*drawer0*", "", true, false):
		m.position.z += {"1": 0.42, "3": 0.10, "5": 0.55}.get(str(m.name).right(1), 0.0)
	Timber.solid(body, Vector3(-2.00, F + 0.35, -Z + 0.40), Vector3(1.10, 0.70, 0.66))
	t.model(self, "wicker_basket_01", Transform3D(Basis(Vector3.UP, 1.5) * Basis(Vector3.RIGHT, PI - 0.02), Vector3(-3.72, F + 0.118, -1.62)))
	# five mugs on the shelf once: two are on the table, and three are still in their places, each over its name
	var hues := [Color(0.13, 0.25, 0.36), Color(0.62, 0.60, 0.54), Color(0.45, 0.34, 0.12), Color(0.17, 0.11, 0.07), Color(0.20, 0.27, 0.16)]
	for k in 5:
		var x := -3.98 + k * 0.22
		if k in [0, 1, 3]:
			_mug(Transform3D(Basis(Vector3.UP, [0.5, 2.6, 0.9][[0, 1, 3].find(k)]), Vector3(x, F + 1.673, -Z + 0.17)), hues[k])
		_name(k, on_wall(Vector3(x, F + 1.586, -Z + 0.0950), Vector3.BACK, [0.02, -0.03, 0.04, 0.0, -0.05][k]), 0.17)
	_sheet(6, on_wall(Vector3(-3.50, F + 1.27, -Z + 0.076), Vector3.BACK, -0.03), 0.05)

## Ines's desk under the big window: her pad, her microscope, and what she took out of the lake
func _desk(r: RandomNumberGenerator) -> void:
	for k in 4: # three bottles stand, and one has fallen over
		var b: Node3D = Bottle.new()
		b.full = [0.62, 0.66, 0.58, 0.40][k]
		b.transform = Transform3D(Basis(Vector3.UP, [0.3, -0.4, 0.1, 0.0][k]), Vector3(-3.37 + k * 0.105, DESK_TOP, 2.40 + [0.0, 0.03, -0.01, 0.0][k]))
		if k == 3:
			b.transform = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI / 2.0), Vector3(-2.85, DESK_TOP + Bottle.WIDE, 2.26))
		add_child(b)
		bottles.append(b)
	t.model(self, "vintage_microscope", Transform3D(Basis(Vector3.UP, 2.6), Vector3(-1.86, DESK_TOP, 2.26)))
	var pens := t.model(self, "stationery_supplies", Transform3D(Basis(Vector3.UP, 2.4), Vector3(-2.02, DESK_TOP, 2.14)))
	for c: Node3D in pens.find_children("*", "MeshInstance3D", true, false):
		c.visible = "pencil_new_a" in c.name or "pen_blue" in c.name or "pencil_used" in c.name
	_sheet(4, Transform3D(Basis(Vector3.UP, PI + 0.16), Vector3(-2.68, DESK_TOP + 0.0016, 2.20)), 0.02) # the nine places, where he sees it beside the pad
	_sheet(0, Transform3D(Basis(Vector3.UP, 1.9), Vector3(-3.28, DESK_TOP + 0.0016, 2.16)), 0.10)
	# her chair, pushed back from it
	Timber.solid_thing(body, t.model(self, "wooden_stool_02", Transform3D((Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI / 2.0 + 0.12)).scaled(Vector3.ONE * 2.2), Vector3(-3.20, F + 0.25, 1.62)), 0.0, Color(0.50, 0.58, 0.66)))
	# the glass of the big window, on the desk and the floor
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 60:
		var at := Vector3(r.randf_range(-3.7, -1.1), F + 0.004, r.randf_range(0.95, 1.95))
		if i % 4 == 0:
			at = Vector3(r.randf_range(-3.05, -2.60), DESK_TOP + 0.0045, r.randf_range(2.05, 2.30))
		var a := r.randf() * TAU
		for k in 3:
			var b := a + k * 2.1 + r.randf_range(-0.5, 0.5)
			glass.set_normal(Vector3(r.randf_range(-0.1, 0.1), 1, r.randf_range(-0.1, 0.1)).normalized())
			glass.add_vertex(at + Vector3(cos(b), 0, sin(b)) * r.randf_range(0.012, 0.055))
	var bits := MeshInstance3D.new()
	bits.mesh = glass.commit()
	var clear := StandardMaterial3D.new()
	clear.albedo_color = Color(0.70, 0.80, 0.80, 0.30)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.cull_mode = BaseMaterial3D.CULL_DISABLED
	clear.roughness = 0.06
	clear.metallic_specular = 0.9
	bits.material_override = clear
	add_child(bits)

## Five hooks with five names. Three coats still hang there: whoever wore them did not go out.
func _hooks() -> void:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_texture = load("res://assets/characters/ines/jacket_color.png")
	cloth.normal_enabled = true
	cloth.normal_texture = load("res://assets/characters/ines/jacket_normal.png")
	cloth.roughness = 0.9
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel := Company.mat(Color(0.10, 0.10, 0.10), 0.45, 0.7)
	for k in 5:
		var z := -2.24 + k * 0.50
		var p := Vector3(PART - 0.067, F + 1.72, z)
		var n := Node3D.new()
		n.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), p)
		add_child(n)
		Company.wire(n, Vector3.ZERO, Vector3(0, 0.030, 0.062), -0.030, steel, 0.0042)
		if k in [1, 2, 3]:
			var c := MeshInstance3D.new()
			c.mesh = load("res://assets/made/coat.res")
			c.material_override = cloth
			c.transform = Transform3D(Basis(Vector3.BACK, [0.0, 0.02, -0.03, 0.015][k]).scaled(Vector3([1.0, 1.10, 1.24, 1.18][k], [1.0, 1.16, 1.34, 1.26][k], 1.25)), Vector3(0, 0.0, 0.006))
			n.add_child(c)
		_name(k, on_wall(Vector3(PART - 0.0685, F + 1.768, z), Vector3.LEFT, [0.03, -0.02, 0.0, 0.04, -0.03][k]), 0.16)
	for q: Array in [[0, -1.72, 0.1], [2, -1.22, -0.15], [0, -0.76, 0.05]]: # and their boots under them
		var b := t.model(self, "rubber_boots", Transform3D.IDENTITY, 0.0, Color(0.42, 0.34, 0.40))
		var i := 0
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			m.visible = i == q[0] or i == q[0] + 1
			m.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0 + q[2] + i * 0.08), Vector3(PART - 0.24, F, q[1] + (i - q[0] - 0.5) * 0.125))
			i += 1

## What lies by each bed
func _sleepers() -> void:
	for k in BEDS.size(): # a name on the foot of each
		var b: Array = BEDS[k]
		var at := Transform3D(Basis(Vector3.UP, b[2]), Vector3(b[1].x, F, b[1].y))
		_name(CREW.find(b[0]), on_wall(at * Vector3(0, 0.66, 1.008), at.basis.z, [0.03, -0.04, 0.02, 0.0, -0.02][k]), 0.17)
	var case_ := t.model(self, "vintage_suitcase", Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.95, F + 0.002, -0.36)))
	for c: Node3D in case_.find_children("*_02_*", "", true, false):
		c.visible = false
	case_.transform = Transform3D(Basis(Vector3.UP, 1.5) * Basis(Vector3.RIGHT, 0.0), Vector3(1.66, F, 0.02) + Vector3(0, 0, 0.0))
	# Elias: cards he was writing, a deck to play with. Jonas: his notes of the clouds. Viktor: his clock, set for the sun
	t.model(self, "alarm_clock_01", Transform3D(Basis(Vector3.UP, -1.9 + PI / 2.0), Vector3(4.86, F + 0.604, 0.24)))
	t.model(self, "binder_notebook", Transform3D(Basis(Vector3.UP, -1.3).scaled(Vector3.ONE * 0.9), Vector3(4.83, F + 0.604, -1.36)))
	_sheet(7, on_wall(Vector3(X - 0.076, F + 1.34, 0.18), Vector3.LEFT, 0.03), 0.05)
	_sheet(12, on_wall(Vector3(X - 0.076, F + 1.42, -2.02), Vector3.LEFT, -0.04), 0.04)
	_sheet(10, Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.5), Vector3(3.62, F + SPRINGS + 0.196, 2.12)), 0.03) # Marta's letter, on her bed
	# Marta's wall: a card from every place she meant to see
	var all := t.model(self, "postcard_set_01", Transform3D.IDENTITY)
	var i := 0
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		m.visible = i < 9
		var w_ := on_wall(Vector3(4.62 - (i % 5) * 0.225 - (i / 5) * 0.10 + r.randf_range(-0.015, 0.015), F + 1.52 - (i / 5) * 0.155 + r.randf_range(-0.012, 0.012), Z - 0.0765), Vector3.FORWARD, r.randf_range(-0.09, 0.09))
		m.transform = w_
		i += 1

## The walls of the big room: her map, the blackboard, and the sheets that each of them put up
func _walls_full() -> void:
	_paper("station_map.png", Rect2(0, 0, 1, 1), on_wall(Vector3(-1.93, F + 1.62, -Z + 0.077), Vector3.BACK, 0.008), Vector2(1.20, 0.905), 0.02)
	_sheet(13, on_wall(Vector3(-2.70, F + 1.80, -Z + 0.0765), Vector3.BACK, 0.02), 0.05)
	_sheet(9, on_wall(Vector3(-2.71, F + 1.46, -Z + 0.0765), Vector3.BACK, -0.05), 0.06)
	_sheet(11, on_wall(Vector3(-0.06, F + 1.36, -Z + 0.0765), Vector3.BACK, 0.0), 0.02)
	_sheet(3, on_wall(Vector3(-0.70, F + 1.50, -Z + 0.0765), Vector3.BACK, 0.03), 0.05)
	_sheet(2, on_wall(Vector3(-0.40, F + 1.62, -Z + 0.0775), Vector3.BACK, -0.04), 0.03)
	_sheet(8, on_wall(Vector3(-1.02, F + 1.45, Z - 0.0765), Vector3.FORWARD, 0.03), 0.04)
	# pins
	var pins := Company.mat(Color(0.35, 0.28, 0.10), 0.3, 0.8)
	for p: Vector3 in [Vector3(-2.52, F + 2.06, 0), Vector3(-1.34, F + 2.06, 0), Vector3(-2.52, F + 1.18, 0), Vector3(-1.34, F + 1.18, 0), Vector3(-2.70, F + 1.93, 0), Vector3(-2.71, F + 1.59, 0), Vector3(-0.70, F + 1.63, 0), Vector3(-0.40, F + 1.75, 0), Vector3(-3.50, F + 1.40, 0)]:
		var m := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = 0.005
		b.height = 0.006
		b.radial_segments = 10
		b.rings = 5
		m.mesh = b
		m.material_override = pins
		m.position = Vector3(p.x, p.y, -Z + 0.080)
		add_child(m)
	# on the floor: the log they stopped writing on the eleventh, her request, and the way up the river
	_sheet(1, Transform3D(Basis(Vector3.UP, PI - 0.5), Vector3(-1.52, F + 0.0035, 1.28)), 0.10)
	_sheet(5, Transform3D(Basis(Vector3.UP, 0.35), Vector3(-0.72, F + 0.003, 0.62)), 0.14)
	_sheet(14, Transform3D(Basis(Vector3.UP, 0.15), Vector3(-0.66, F + 0.003, -1.42)), 0.12)
	# who does what, in chalk, beside the door to the beds
	var mid := Vector3(PART - 0.055, F + 1.45, 1.93)
	var f := Timber.new(w, 88)
	f.mask = func(_p: Vector3) -> float: return 0.0
	for q: Array in [[Vector3(0, -0.42, -0.58), Vector3(0, -0.42, 0.58)], [Vector3(0, 0.42, -0.58), Vector3(0, 0.42, 0.58)], [Vector3(0, -0.44, -0.56), Vector3(0, 0.44, -0.56)], [Vector3(0, -0.44, 0.56), Vector3(0, 0.44, 0.56)]]:
		f.board("board", mid + q[0], mid + q[1], Vector3.LEFT, 0.05, 0.03)
	f.board("board", mid + Vector3(-0.035, -0.455, -0.50), mid + Vector3(-0.035, -0.455, 0.50), Vector3.UP, 0.06, 0.012)
	f.finish(self)
	_paper("station_rota.jpg", Rect2(0, 0, 1, 1), on_wall(mid + Vector3(-0.008, 0, 0), Vector3.LEFT), Vector2(1.10, 0.82))

## Books and folders: many still stand, others were swept to the floor
func _books() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var coats: Array[Color] = [Color(0.085, 0.115, 0.10), Color(0.12, 0.10, 0.065), Color(0.06, 0.085, 0.13), Color(0.16, 0.155, 0.14), Color(0.045, 0.045, 0.05), Color(0.13, 0.065, 0.045), Color(0.20, 0.16, 0.07)]
	var sts: Array[SurfaceTool] = []
	for k in coats.size() + 1:
		sts.append(SurfaceTool.new())
		sts[k].begin(Mesh.PRIMITIVE_TRIANGLES)
	# Y is its thickness, X across it with the back at -X, Z its height
	var book := func(at: Transform3D, size: Vector3, c: int) -> void:
		for q: Array in [[Vector3.ZERO, Vector3(size.x, 0.003, size.z), c], [Vector3(0, size.y - 0.003, 0), Vector3(size.x, 0.003, size.z), c], [Vector3(-size.x * 0.5 + 0.0015, 0.001, 0), Vector3(0.004, size.y - 0.002, size.z), c], [Vector3(0.0, 0.003, 0), Vector3(size.x - 0.008, size.y - 0.006, size.z - 0.008), coats.size()]]:
			var b := BoxMesh.new()
			b.size = q[1]
			sts[q[2]].append_from(b, 0, at * Transform3D(Basis.IDENTITY, q[0] + Vector3(0, q[1].y * 0.5, 0)))
	const BIG := 0.90
	var shelf := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-X + 0.36, F, 1.38))
	t.model(self, "wooden_bookshelf_worn", shelf * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * BIG), Vector3.ZERO), 0.0, Color(0.62, 0.56, 0.48))
	Timber.solid(body, shelf * Vector3(0, 0.93, 0), Vector3(1.24, 1.86, 0.52), shelf.basis)
	var upright := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)) # the back to the room, thick along the shelf
	for row in 6:
		var y: float = [0.10, 0.40, 0.68, 0.96, 1.28, 1.66][row] * BIG + 0.001
		var high: float = [0.25, 0.22, 0.22, 0.24, 0.28, 0.29][row]
		var x: float = -0.55 + [0.0, 0.3, 0.0, 0.05, 0.0, 0.0][row]
		var to: float = [-0.1, 0.55, -0.20, 0.50, 0.12, 0.30][row]
		while x < to:
			var s := Vector3(r.randf_range(0.14, 0.19), r.randf_range(0.016, 0.052), minf(r.randf_range(0.19, 0.265), high - 0.01))
			book.call(shelf * Transform3D(upright, Vector3(x, y + s.z * 0.5, 0.10 + r.randf_range(-0.012, 0.012))), s, r.randi() % coats.size())
			x += s.y + 0.0012
			if r.randf() < 0.07:
				x += r.randf_range(0.05, 0.14)
		if row in [0, 2]: # and a few lie flat on it
			var lie := y
			for k in 3:
				var s := Vector3(r.randf_range(0.15, 0.19), r.randf_range(0.02, 0.045), r.randf_range(0.21, 0.26))
				book.call(shelf * Transform3D(Basis(Vector3.UP, r.randf_range(1.3, 1.8)), Vector3(0.28, lie, 0.06)), s, r.randi() % coats.size())
				lie += s.y
	for q: Array in [[-4.10, 1.02, 0.0], [-3.98, 1.62, 0.0], [-4.28, 1.42, 0.0], [-3.90, 0.55, 0.0], [-4.24, 0.66, 0.0], [-4.26, 1.44, 0.042], [-0.28, 0.02, 0.0], [-4.02, 0.02, 0.0], [2.55, 0.55, 0.0], [2.70, -1.30, 0.0]]:
		var s := Vector3(r.randf_range(0.15, 0.19), 0.042 if q[0] == -4.28 else r.randf_range(0.018, 0.045), r.randf_range(0.21, 0.265))
		book.call(Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(q[0], F + 0.001 + q[2], q[1])), s, r.randi() % coats.size())
	var out := ArrayMesh.new()
	for k in sts.size():
		sts[k].commit(out)
		out.surface_set_material(k, Company.paint(coats[k]) if k < coats.size() else Company.mat(Color(0.52, 0.49, 0.41), 0.95))
	var mi := MeshInstance3D.new()
	mi.mesh = out
	add_child(mi)

## In front of the door: the sign, the empty hook of Marta's lantern, and wood for the winter
func _porch(o: Timber) -> void:
	o.wood("trim", "rough_wood", Color(0.26, 0.38, 0.44))
	o.board("trim", Vector3(1.48, F + 1.52, Z + 0.092), Vector3(4.02, F + 1.52, Z + 0.092), Vector3.BACK, 0.27, 0.030, 0.0)
	_paper("station_sign.png", Rect2(0, 0, 1, 1), on_wall(Vector3(2.75, F + 1.52, Z + 0.1085), Vector3.BACK), Vector2(2.42, 0.263))
	var steel := Company.mat(Color(0.10, 0.10, 0.10), 0.5, 0.7)
	o.board("trim", Vector3(-0.28, F + 1.68, Z + 0.085), Vector3(-0.28, F + 1.84, Z + 0.085), Vector3.BACK, 0.09, 0.024)
	Company.wire(self, Vector3(-0.28, F + 1.80, Z + 0.096), Vector3(-0.28, F + 1.765, Z + 0.25), 0.05, steel, 0.006)
	Company.wire(self, Vector3(-0.28, F + 1.765, Z + 0.25), Vector3(-0.28, F + 1.80, Z + 0.285), -0.02, steel, 0.006)
	_paper("station_labels.png", Rect2(500 / 1024.0, 340 / 1024.0, 480 / 1024.0, 320 / 1024.0), on_wall(Vector3(-0.28, F + 1.55, Z + 0.0775), Vector3.BACK, 0.03), Vector2(0.165, 0.11), 0.04)
	# split wood, stacked under the eaves east of the door
	for row in 6:
		for k in 12 - row % 2:
			var x := 1.74 + k * 0.150 + (row % 2) * 0.075
			var y := 0.10 + row * 0.128
			o.rod("log", Vector3(x, y, Z + 0.12), Vector3(x + o.rng.randf_range(-0.01, 0.01), y, Z + 0.50 + o.rng.randf_range(-0.02, 0.04)), o.rng.randf_range(0.068, 0.078), -1.0, 11, 0.6, "pole")
	Timber.solid(body, Vector3(2.58, 0.45, Z + 0.32), Vector3(1.90, 0.90, 0.46))
	t.model(self, "wooden_axe_02", Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -0.16), Vector3(1.55, 0.06, Z + 0.30)))

## It has been kicked in: it hangs by its lower hinge, leans into the room, and the board at the lock is split
func _door() -> void:
	var d := Node3D.new()
	d.transform = Transform3D(Basis(Vector3.UP, 1.95) * Basis(Vector3.BACK, 0.055) * Basis(Vector3.RIGHT, -0.06), Vector3(DOOR.x + 0.05, F + 0.05, Z - 0.03))
	add_child(d)
	var q := Timber.new(w, 77)
	q.mask = func(_p: Vector3) -> float: return 0.0
	q.wood("paint", "rough_wood", Color(0.26, 0.38, 0.44))
	var wide := DOOR.y - DOOR.x - 0.06
	for k in 5:
		var x := (k + 0.5) * wide / 5.0
		if k == 4: # split where the lock was
			q.board("paint", Vector3(x, 0, 0), Vector3(x, 0.86, 0), Vector3.BACK, wide / 5.0 - 0.005, 0.03)
			q.board("paint", Vector3(x - 0.01, 1.22, 0), Vector3(x, 1.94, 0), Vector3.BACK, wide / 5.0 - 0.005, 0.03)
			for s: Array in [[-0.05, 0.86, 1.01], [-0.015, 0.86, 0.95], [0.03, 0.86, 1.06], [-0.04, 1.22, 1.11], [0.02, 1.22, 1.03]]:
				var n := Vector3.BACK
				for side: float in [-1.0, 1.0]:
					q.tri("board", [Vector3(x + s[0] - 0.022, s[1], 0.013 * side), Vector3(x + s[0] + 0.022, s[1], 0.013 * side), Vector3(x + s[0] + 0.006, s[2], 0.004 * side)], [n * side, n * side, n * side], [Vector2(0, 0), Vector2(0.04, 0), Vector2(0.02, 0.15)])
		else:
			q.board("paint", Vector3(x, 0, 0), Vector3(x, 1.94, 0), Vector3.BACK, wide / 5.0 - 0.005, 0.03)
	for y: float in [0.24, 1.66]:
		q.board("board", Vector3(0.02, y, -0.028), Vector3(wide - 0.02, y, -0.028), Vector3.BACK, 0.12, 0.026)
	q.board("board", Vector3(0.08, 0.34, -0.028), Vector3(wide - 0.10, 1.56, -0.028), Vector3.BACK, 0.11, 0.024)
	q.board("iron", Vector3(-0.03, 0.24, 0.02), Vector3(0.34, 0.24, 0.02), Vector3.BACK, 0.05, 0.008, 0.0)
	q.board("iron", Vector3(0.02, 1.66, 0.02), Vector3(0.34, 1.69, 0.03), Vector3.BACK, 0.05, 0.008, 0.0)
	q.finish(d)
	Timber.solid(body, d.transform * Vector3(wide * 0.5, 0.97, 0), Vector3(wide, 1.94, 0.10), d.basis)

# ---------- the snow

## How high the snow lies in the room over the floor
func drift(x: float, z: float) -> float:
	var h := 0.26 * exp(-pow((x - 0.55) / 0.62, 2.0) - pow((z - 2.35) / 1.15, 2.0)) # through the door
	h += 0.30 * exp(-pow((x + 5.05) / 0.60, 2.0) - pow((z - 2.65) / 0.55, 2.0)) # in the corner
	h += 0.19 * exp(-pow((x + 3.50) / 0.55, 2.0) - pow((z - 2.15) / 0.55, 2.0)) # under the window
	h += 0.16 * exp(-pow((x + 1.10) / 0.5, 2.0) - pow((z - 2.5) / 0.6, 2.0))
	h *= smoothstep(-4.45, -4.15, x) + smoothstep(2.22, 2.40, z) * (1.0 - smoothstep(-4.45, -4.15, x)) # it lies round the foot of the bookshelf, not in it
	h += 0.018 * t.noise.get_noise_2d(x * 5.0, z * 5.0) * smoothstep(0.01, 0.06, h)
	h *= 1.0 - smoothstep(PART - 0.10, PART - 0.04, x) # not in the other room
	if x > DOOR.x - 0.3 and x < DOOR.y + 0.3:
		h *= smoothstep(Z + 0.06, Z - 0.75, z) # trodden down at the door, so that he can walk in
	h = h * (1.0 + 0.5 * t.noise.get_noise_2d(x * 1.3, z * 1.3)) - 0.035
	# it ends in a round edge and then goes well down, or thin snow would show in the gaps between the boards
	return h + 0.016 * smoothstep(0.0, 0.012, h) if h > 0.0 else maxf(h * 7.0, -0.10)

func _snow() -> void:
	var s := Timber.new(w, 23)
	var x0 := -X - 0.42
	var x1 := X + 0.42
	var long := (Z + EAVES) * sqrt(1.0 + PITCH * PITCH) + 0.05
	s.sheet("snow", 130, 66, func(u: float, v: float) -> Vector3:
		var d := (v * 2.0 - 1.0) * long
		var x := lerpf(x0, x1, u)
		var edge := minf(long - absf(d), minf(x - x0, x1 - x))
		var r := sqrt(maxf(0.0, 1.0 - pow(1.0 - minf(edge / 0.18, 1.0), 2.0)))
		var thick := 0.20 * (1.0 + 0.5 * s.noise.get_noise_2d(x * 0.5, d * 0.5) + 0.18 * s.noise.get_noise_2d(x * 1.8, d * 1.8))
		thick *= smoothstep(0.08, 0.30, Vector2(x, signf(d) * absf(d) * 0.894).distance_to(Vector2(STOVE.x, STOVE.z)))
		var p := _on_roof(1.0 if d >= 0.0 else -1.0, absf(d), x, 0.030)
		p.y += thick * r - 0.07 * exp(-absf(d) * 4.0) * r - 0.02 * (1.0 - r)
		return p, 1.0)
	s.finish(self)
	# in the room, high enough to walk on
	var inside := Timber.new(w, 24)
	var nx := 170
	var nz := 110
	var spot := func(u: float, v: float) -> Vector3:
		var x := lerpf(-X + 0.07, PART - 0.04, u)
		var z := lerpf(-Z + 0.07, Z + 0.10, v)
		if z > Z - 0.08 and (x < DOOR.x or x > DOOR.y):
			z = Z - 0.07
		return Vector3(x, F + drift(x, z), z)
	inside.sheet("snow", nx, nz, spot, 1.0, func(u: float, v: float) -> bool:
		for i: float in [-0.5, 0.5]:
			for j: float in [-0.5, 0.5]:
				var p: Vector3 = spot.call(clampf(u + i / nx, 0.0, 1.0), clampf(v + j / nz, 0.0, 1.0))
				if p.y > F - 0.004:
					return true
		return false)
	# and on the desk and the sill, where it came in through the window
	inside.sheet("snow", 40, 20, func(u: float, v: float) -> Vector3:
		var x := lerpf(DESK.position.x + 0.03, DESK.end.x - 0.02, u)
		var z := lerpf(DESK.position.y + 0.10, Z - 0.072, v)
		var h := (0.115 * smoothstep(0.55, 1.0, v) + 0.03 * v) * (0.55 + 0.9 * absf(t.noise.get_noise_2d(x * 2.2, 4.0))) + 0.055 * exp(-pow((x + 3.37) / 0.25, 2.0)) * v
		h *= smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.9, u)
		h = lerpf(h, 0.0, smoothstep(0.17, 0.08, absf(x - PAD.x)) * smoothstep(2.50, 2.36, z)) # her pages turn over onto the bare desk
		return Vector3(x, DESK_TOP - 0.012 + h, z), 1.0)
	var mi := inside.finish(self)
	mi.layers |= INDOORS
	var shape := CollisionShape3D.new()
	shape.shape = mi.mesh.create_trimesh_shape()
	(shape.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(shape)
	# blown up against the walls outside, most at the back and in the west. The door stays free.
	var out := Timber.new(w, 25)
	var high := func(x: float, z: float) -> float:
		var d := Vector2(maxf(0.0, absf(x) - X), maxf(0.0, absf(z) - Z)).length()
		var a := 0.42 + 0.34 * smoothstep(Z, -Z, z) + 0.24 * smoothstep(1.0, -X, x) + 0.40 * out.noise.get_noise_2d(x * 0.45, z * 0.45)
		a *= smoothstep(0.55, 1.5, Vector2(maxf(0.0, absf(x - 0.55) - 0.45), maxf(0.0, Z - z)).length())
		var up := a * pow(1.0 - smoothstep(-0.2, 2.6, d), 1.9) - 0.03
		return up - 0.10 * (1.0 - smoothstep(-0.01, 0.07, up)) + 0.02 * out.noise.get_noise_2d(x * 2.6, z * 2.6)
	out.sheet("drift", 104, 72, func(u: float, v: float) -> Vector3:
		var x := lerpf(-X - 2.8, X + 2.8, u)
		var z := lerpf(-Z - 2.8, Z + 2.8, v)
		var in_x := X + 0.06 - absf(x)
		var in_z := Z + 0.06 - absf(z)
		if in_x > 0.0 and in_z > 0.0:
			if in_x < in_z:
				x = signf(x) * (X + 0.06)
			else:
				z = signf(z) * (Z + 0.06)
		return Vector3(x, w._soil(AT.x + x, AT.y + z) - GROUND + high.call(x, z), z), 1.0, func(u: float, v: float) -> bool: return absf(lerpf(-X - 2.8, X + 2.8, u)) > X - 0.08 or absf(lerpf(-Z - 2.8, Z + 2.8, v)) > Z - 0.08)
	var mo := out.finish(self)
	var so := CollisionShape3D.new()
	so.shape = mo.mesh.create_trimesh_shape()
	(so.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(so)

# ---------- outside

func _ground(x: float, z: float) -> float:
	return w._soil(AT.x + x, AT.y + z) - GROUND

func _outside() -> void:
	var o := Timber.new(w, 52)
	o.mask = func(_p: Vector3) -> float: return 0.0
	o.wood("white", "rough_wood", Color(1.0, 1.0, 0.96))
	_porch(o)
	# the white box for the thermometers, on four legs, knocked askew
	var b := Vector3(-7.3, _ground(-7.3, 5.0), 5.0)
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.22, 0.22]:
			o.board("white", b + Vector3(x * 1.25, -0.2, z * 1.25), b + Vector3(x, 1.06, z), Vector3.RIGHT, 0.05, 0.05)
	for k in 7: # its sides are slats
		var y := 1.10 + k * 0.062
		for s: float in [-1.0, 1.0]:
			o.board("white", b + Vector3(-0.28, y, s * 0.24), b + Vector3(0.28, y, s * 0.24), Vector3(0, -0.6, s * 0.8), 0.075, 0.010)
			o.board("white", b + Vector3(s * 0.29, y, -0.23), b + Vector3(s * 0.29, y, 0.23), Vector3(s * 0.8, -0.6, 0), 0.075, 0.010)
	o.board("white", b + Vector3(-0.38, 1.58, 0), b + Vector3(0.38, 1.60, 0), Vector3.UP, 0.66, 0.03)
	o.board("white", b + Vector3(-0.32, 1.06, 0), b + Vector3(0.32, 1.06, 0), Vector3.UP, 0.52, 0.025)
	# the mast for the wind, held by three wires
	var m := Vector3(7.4, _ground(7.4, -2.6), -2.6)
	o.rod("iron", m + Vector3(0, -0.3, 0), m + Vector3(0.05, 6.4, 0), 0.040, 0.026, 12, 0.0, "iron")
	o.board("iron", m + Vector3(-0.45, 6.2, 0), m + Vector3(0.55, 6.2, 0), Vector3.BACK, 0.03, 0.03, 0.0)
	o.finish(self)
	var wire := Company.mat(Color(0.20, 0.20, 0.20), 0.5, 0.6)
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		var e := m + Vector3(cos(a), 0, sin(a)) * 2.9
		e.y = _ground(e.x, e.z) + 0.02
		Company.wire(self, m + Vector3(0.04, 4.6, 0), e, -0.12, wire, 0.004)
		var peg := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.016
		c.bottom_radius = 0.012
		c.height = 0.34
		peg.mesh = c
		peg.material_override = wire
		peg.position = e
		peg.rotation = Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)
		add_child(peg)
	# three cups that still turn
	cups.position = m + Vector3(0.52, 6.34, 0)
	add_child(cups)
	var tin := Company.mat(Color(0.10, 0.10, 0.105), 0.5, 0.3)
	tin.cull_mode = BaseMaterial3D.CULL_DISABLED
	const Finds := preload("res://scripts/finds.gd")
	Finds.turned(cups, tin, [[-0.14, 0.012, 0.012], [0.02, 0.012, 0.012], [0.03, 0.02, 0.02], [0.04, 0.0001, 0.0001]], 14)
	for k in 3:
		var arm := Node3D.new()
		arm.rotation.y = k * TAU / 3.0
		cups.add_child(arm)
		var rod := Node3D.new()
		rod.rotation.z = -PI / 2.0
		arm.add_child(rod)
		Finds.turned(rod, tin, [[0.0, 0.005, 0.005], [0.17, 0.005, 0.005]], 8)
		var cup := Node3D.new()
		cup.position = Vector3(0.19, 0, 0)
		cup.rotation.x = PI / 2.0
		arm.add_child(cup)
		Finds.turned(cup, tin, [[-0.045, 0.0001, 0.0001], [-0.040, 0.020, 0.020], [-0.022, 0.038, 0.038], [0.0, 0.045, 0.045]], 20)
	Timber.solid(body, m + Vector3(0, 1.5, 0), Vector3(0.14, 3.4, 0.14))
	Timber.solid(body, b + Vector3(0, 0.8, 0), Vector3(0.70, 1.7, 0.62))

func _process(dt: float) -> void:
	gusts += dt
	cups.rotation.y -= dt * (2.2 + 1.5 * sin(gusts * 0.37) + 0.8 * sin(gusts * 0.91))
	var eye := get_viewport().get_camera_3d()
	if eye: # its own lights, only near by
		var near := eye.global_position.distance_to(global_position) < 40.0
		for l in fills:
			l.visible = near

## Poles that mark the way up, as walkers set them where the path gets lost in snow
func _poles() -> void:
	var o := Timber.new(w, 61)
	o.mask = func(_p: Vector3) -> float: return 0.0
	o.wood("band", "rough_linen", Color(0.85, 0.62, 0.05))
	var left := 6.0
	for i in WAY.size() - 1:
		var a: Vector2 = WAY[i]
		var b: Vector2 = WAY[i + 1]
		var l := a.distance_to(b)
		while left < l:
			var side := (b - a).normalized().orthogonal() * 1.15
			var p := a.lerp(b, left / l) + side
			var at := Vector3(p.x - AT.x, w._soil(p.x, p.y) - GROUND, p.y - AT.y)
			var lean := Vector3(o.rng.randf_range(-0.10, 0.10), 0, o.rng.randf_range(-0.10, 0.10))
			o.rod("pole", at - lean * 0.2 + Vector3(0, -0.25, 0), at + lean + Vector3(0, 1.45, 0), 0.026, 0.019, 9, 0.6)
			o.rod("band", at + lean * 0.86 + Vector3(0, 1.24, 0), at + lean * 0.94 + Vector3(0, 1.36, 0), 0.0245, 0.0240, 10, 0.0, "")
			left += 11.0
		left -= l
	o.finish(self)

# ---------- light, and what is solid

func _light() -> void:
	# indoors the sky does not light everything from all sides. Each room has its own, and the one with the beds is darker.
	for room: Array in [[-X, PART, 1.0], [PART, X, 0.72]]:
		for q: Array in [[INDOORS, Color(0.66, 0.68, 0.74), 1.25], [HANDS, Color(0.66, 0.66, 0.70), 1.7]]:
			var p := ReflectionProbe.new()
			p.size = Vector3(room[1] - room[0] + 0.1, 4.1, Z * 2.0 + 0.1)
			p.position = Vector3((room[0] + room[1]) * 0.5, 2.1, 0)
			p.interior = true
			p.reflection_mask = q[0]
			p.box_projection = true
			p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
			p.ambient_color = q[1]
			p.ambient_color_energy = q[2] * room[2]
			p.blend_distance = 0.10
			add_child(p)
	for q: Array in [[Vector3(-2.65, 2.75, 0.8), 1.4], [Vector3(-0.85, 2.75, 0.8), 0.7]]: # for his hands, at the desk and at the radio
		var fill := OmniLight3D.new()
		fill.position = q[0]
		fill.light_cull_mask = HANDS
		fill.light_color = Color(1.0, 0.95, 0.86)
		fill.light_energy = q[1]
		fill.light_specular = 0.6
		fill.omni_range = 7.0
		fill.omni_attenuation = 0.7
		add_child(fill)
		fills.append(fill)
	# daylight through the big window, the door and the two small windows
	for q: Array in [[Vector3(-2.52, F + 1.55, Z + 0.10), Vector3(0.05, -0.34, -1), 70.0, 3.6], [Vector3(0.55, F + 1.45, Z + 0.10), Vector3(-0.12, -0.34, -1), 62.0, 3.2],
			[Vector3(-X - 0.10, F + 1.40, -0.02), Vector3(1, -0.30, 0.05), 62.0, 3.0], [Vector3(X + 0.10, F + 1.45, 0.87), Vector3(-1, -0.34, -0.12), 66.0, 3.0]]:
		var l := SpotLight3D.new()
		l.position = q[0]
		add_child(l)
		l.basis = Basis.looking_at(q[1])
		l.spot_angle = q[2]
		l.spot_range = 7.0
		l.light_energy = q[3]
		l.light_specular = 0.15
		l.light_color = Color(0.92, 0.94, 1.0)
		l.light_volumetric_fog_energy = 0.0
		l.shadow_enabled = true
		l.shadow_bias = 0.10
		l.shadow_normal_bias = 2.5
		l.shadow_blur = 2.5
		fills.append(l)

func _solid() -> void:
	add_child(body)
	body.add_to_group("not_for_beasts")
	var plain := StaticBody3D.new()
	plain.collision_layer = 16
	add_child(plain)
	Timber.solid(plain, Vector3(0, 1.8, 0), Vector3((X + 0.6) * 2.0, 5.0, (Z + 0.7) * 2.0))
	var high := RIDGE - 0.2
	Timber.solid(body, Vector3(-X, high * 0.5, 0), Vector3(0.18, high, Z * 2.0 + 0.18))
	Timber.solid(body, Vector3(X, high * 0.5, 0), Vector3(0.18, high, Z * 2.0 + 0.18))
	Timber.solid(body, Vector3(0, high * 0.5, -Z), Vector3(X * 2.0, high, 0.18))
	Timber.solid(body, Vector3((-X + DOOR.x) * 0.5, high * 0.5, Z), Vector3(DOOR.x + X, high, 0.18)) # nobody climbs through the splinters
	Timber.solid(body, Vector3((X + DOOR.y) * 0.5, high * 0.5, Z), Vector3(X - DOOR.y, high, 0.18))
	Timber.solid(body, Vector3((DOOR.x + DOOR.y) * 0.5, DOOR_TOP + 0.55, Z), Vector3(1.0, 1.1, 0.18))
	Timber.solid(body, Vector3(PART, high * 0.5, (-Z + GAP.x) * 0.5), Vector3(0.10, high, GAP.x + Z))
	Timber.solid(body, Vector3(PART, high * 0.5, (Z + GAP.y) * 0.5), Vector3(0.10, high, Z - GAP.y))
	Timber.solid(body, Vector3(PART, DOOR_TOP + 0.6, (GAP.x + GAP.y) * 0.5), Vector3(0.10, 1.2, 1.0))
	Timber.solid(body, Vector3(0, F - 0.25, 0), Vector3(X * 2.0, 0.5, Z * 2.0))
	Timber.solid(body, Vector3((DOOR.x + DOOR.y) * 0.5, 0.165, Z + 0.50), Vector3(1.15, 0.20, 1.35), Basis(Vector3.RIGHT, 0.43)) # up the steps
	for s: float in [-1.0, 1.0]:
		Timber.solid(body, _on_roof(s, 1.75, 0.0, 0.1), Vector3(X * 2.0 + 0.8, 0.25, 3.5), Basis(Vector3.RIGHT, s * atan(PITCH)))
	Timber.solid(body, Vector3(DESK.get_center().x, F + 0.40, DESK.get_center().y + 0.03), Vector3(DESK.size.x, 0.80, DESK.size.y))
	Timber.solid(body, Vector3(TABLE.get_center().x, F + 0.50, TABLE.get_center().y), Vector3(TABLE.size.x, 1.0, TABLE.size.y))

## Whether he walks on its boards, and not on the snow that lies on them
func wooden(p: Vector3) -> bool:
	var q := to_local(p)
	return has(p) and q.y < F + 0.06 + maxf(0.0, drift(q.x, q.z)) and drift(q.x, q.z) < 0.02
