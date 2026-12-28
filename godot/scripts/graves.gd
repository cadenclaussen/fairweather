extends Node3D
## The three graves below the station (docs/exploring.md). Ines buried them after the raid, hurt and alone. The ground was frozen, so she could
## only scrape it open and heap stones on them. The names are cut into boards from the station (tools/graves/boards.py), and at each lies
## something that was theirs. Her shovel still stands where she stopped. The storm has half buried it all.
## The heads lie to the north, under the slope, and the names look south, to where he comes from.

const Timber := preload("res://scripts/timber.gd")
const AT := Vector2(-330, -1254)
const CLEAR := [Vector3(-330, -1254, 6.0), Vector3(-329, -1246, 4.5), Vector3(-327, -1239, 3.5)] # no trees: x, z, how far round
## Each: the middle, how it is turned, how long and high, how many stones, how the board leans (to the side, back)
const ALL := [[Vector2(-1.75, 0.10), 0.05, 2.05, 0.50, 92, 0.02, 0.07], [Vector2(0.02, -0.10), -0.03, 2.15, 0.47, 88, -0.045, 0.10], [Vector2(1.78, 0.22), 0.08, 1.95, 0.36, 36, 0.075, 0.04]]
const SHOVEL := Vector2(3.02, -0.45)
const LEFT := [Vector2(0.06, -0.70), Vector2(-0.10, -0.76)] # where the lantern and the thermos stand, from the middle of their heaps
const BOARD := Vector3(0.62, 0.17, 0.024)
const WIDE := 0.50 # half of a heap, across
var world: Node3D
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var boards: Array[Transform3D] = [] # the middle of each front, looking along +Z
var names: Node3D # he wipes the snow off them (names.gd)

func _init(w: Node3D) -> void:
	world = w
	position = w.at(AT.x, AT.y)
	noise.seed = 31
	noise.frequency = 1.0
	rng.seed = 31

## How high the storm's snow lies over the ground here, with the heaps under it
func snow(x: float, z: float) -> float:
	var up := 0.0
	for g: Array in ALL:
		var p: Vector2 = (Vector2(x, z) - g[0]).rotated(g[1])
		var e := Vector2(p.x / (WIDE + 0.20), p.y / (g[2] * 0.5 + 0.22)).abs()
		var r := pow(pow(e.x, 2.5) + pow(e.y, 2.5), 0.4)
		var lee := 1.0 + 0.10 * clampf(p.x / WIDE, -1.0, 1.0) # the wind came from the west
		up = maxf(up, g[3] * 0.80 * lee * (1.0 - smoothstep(0.25, 1.35, r)))
	up = maxf(up, 0.11 * (1.0 - smoothstep(0.05, 0.42, Vector2(x, z).distance_to(SHOVEL + Vector2(0.05, 0.04))))) # what it threw up
	return up + 0.030 * noise.get_noise_2d(x * 1.3, z * 1.3) + 0.012 * noise.get_noise_2d(x * 4.0, z * 4.0) * minf(up * 6.0, 1.0)

func _land(x: float, z: float) -> float:
	return world._soil(AT.x + x, AT.y + z) - position.y

func _ready() -> void:
	var t := Timber.new(world, 31)
	const HALF := Vector2(4.2, 3.4)
	t.sheet("drift", 112, 90, func(u: float, v: float) -> Vector3:
		var x := lerpf(-HALF.x, HALF.x, u)
		var z := lerpf(-HALF.y, HALF.y, v)
		var rim := smoothstep(0.0, 0.8, minf(HALF.x - absf(x), HALF.y - absf(z)))
		return Vector3(x, _land(x, z) - 0.03 + (0.05 + snow(x, z)) * rim, z))
	var body := StaticBody3D.new()
	add_child(body)
	for i in ALL.size():
		_heap(i, body)
		_board(t, i, body)
	_shovel(t, body)
	var made := t.finish(self)
	made.lod_bias = 1000.0
	# hers and theirs
	_thing("Lantern_01", 0, 0.5, 0.10, 1.15)
	_thing("modified_thermos", 1, 2.1, 0.13, 1.0)
	_glasses()
	names = preload("res://scripts/names.gd").new(self)
	add_child(names)

func _place(i: int, p: Vector2) -> Vector2:
	return ALL[i][0] + p.rotated(-ALL[i][1])

## The stones: big ones round the edge, smaller ones on top, each lying on the heap and pressed into the snow
func _heap(i: int, body: StaticBody3D) -> void:
	var g: Array = ALL[i]
	var lots := {} # which stone -> where
	var laid: Array[Vector3] = []
	var go := 0
	while laid.size() < g[4] and go < 4000:
		go += 1
		var edge := go < 160 # then the ring is full
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.86, 1.0) if edge else sqrt(rng.randf()) * 0.86
		var c := Vector2(cos(a), sin(a))
		c = c.sign() * Vector2(pow(absf(c.x), 0.75), pow(absf(c.y), 0.75)) * r * Vector2(WIDE, g[2] * 0.5) # longer than round, with full corners
		var size := rng.randf_range(0.24, 0.36) if edge else rng.randf_range(0.17, 0.30)
		if laid.any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(c) < (o.z + size) * 0.40):
			continue
		if i < LEFT.size() and c.distance_to(LEFT[i]) < 0.09 + size * 0.5: # nor on what she left there
			continue
		laid.append(Vector3(c.x, c.y, size))
		var p := _place(i, c)
		var mesh: Mesh = world.rocks.kinds[rng.randi() % world.rocks.kinds.size()]
		var box := mesh.get_aabb()
		var s := size / maxf(box.size.x, box.size.z)
		const D := 0.10
		var n := Vector3(snow(p.x - D, p.y) - snow(p.x + D, p.y), 2.0 * D, snow(p.x, p.y - D) - snow(p.x, p.y + D)).normalized()
		var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
		b = b.scaled_local(Vector3(s, s * rng.randf_range(0.8, 1.0), s))
		var windy := smoothstep(0.55, -0.25, c.x + 0.45 * noise.get_noise_2d(p.x * 2.0, p.y * 2.0)) # on that side the snow blew off them
		var out := lerpf(-0.22, 0.24, windy) * box.size.y * s if edge else lerpf(-0.012, 0.050, clampf(windy + rng.randf_range(-0.3, 0.3), 0.0, 1.0))
		var y := _land(p.x, p.y) + snow(p.x, p.y) + 0.02 + out
		if not lots.has(mesh):
			lots[mesh] = []
		lots[mesh].append(Transform3D(b, Vector3(p.x, y, p.y) - b * box.get_center()))
	for mesh: Mesh in lots:
		for q: Transform3D in lots[mesh]:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.transform = q
			mi.lod_bias = 0.6
			mi.visibility_range_end = 90.0
			add_child(mi)
	var mid: Vector2 = g[0]
	Timber.solid(body, Vector3(mid.x, _land(mid.x, mid.y) + 0.10, mid.y), Vector3(WIDE * 2.0, g[3] * 1.7 + 0.2, g[2] + 0.05), Basis(Vector3.UP, g[1]))

## A board on two stakes, at the head
func _board(t: Timber, i: int, body: StaticBody3D) -> void:
	var g: Array = ALL[i]
	var foot := _place(i, Vector2(0.0, -g[2] * 0.5 - 0.20))
	var y := _land(foot.x, foot.y)
	var b := Basis(Vector3.UP, g[1]) * Basis(Vector3.BACK, g[5]) * Basis(Vector3.RIGHT, -g[6])
	var mid := Vector3(foot.x, y, foot.y) + b * Vector3(0, 0.70, 0)
	var front := Transform3D(b, mid + b.z * (BOARD.z * 0.5 + 0.001))
	boards.append(front)
	for side: float in [-1.0, 1.0]:
		var x := side * BOARD.x * 0.37
		var top := 0.115 + rng.randf_range(-0.012, 0.03)
		t.board("board", mid + b * Vector3(x + side * 0.012, -1.05, -0.030), mid + b * Vector3(x, top, -0.030), b.z, 0.055, 0.034, 1.5)
	t.board("pale", mid - b.x * BOARD.x * 0.5, mid + b.x * BOARD.x * 0.5, b.z, BOARD.y, BOARD.z, 0.0)
	# snow lies along its top
	var h := Vector2(BOARD.x * 0.5 - 0.012, 0.021)
	t.sheet("snow", 26, 8, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.0, 1.0, u)
		var w := lerpf(-1.0, 1.0, v)
		var full := sqrt(maxf(1.0 - pow(absf(a), 5.0), 0.0)) * sqrt(maxf(1.0 - w * w, 0.0))
		return mid + b * Vector3(a * h.x, BOARD.y * 0.5 - 0.004 + full * (0.040 + 0.016 * noise.get_noise_2d(a * 2.5 + i * 9.0, w)), w * h.y - 0.002))
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(BOARD.x, BOARD.y) * Vector2(0.992, 0.972)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/grave_%d.png" % (i + 1))
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/grave_%d_n.png" % (i + 1))
	m.normal_scale = 1.3
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	q.material = m
	face.mesh = q
	face.transform = front
	add_child(face)
	Timber.solid(body, mid - b.y * 0.3, Vector3(BOARD.x, 0.95, 0.10), b)

## Her shovel, stuck into the last heap of loose stones and snow
func _shovel(t: Timber, body: StaticBody3D) -> void:
	var p := SHOVEL
	var foot := Vector3(p.x, _land(p.x, p.y), p.y)
	var b := Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, -0.17) * Basis(Vector3.RIGHT, -0.10)
	var on := func(q: Vector3) -> Vector3: return foot + b * q
	# the blade, a hollow sheet of iron, stands in the ground up to its shoulders
	t.sheet("iron", 12, 12, func(u: float, v: float) -> Vector3:
		var x := lerpf(-1.0, 1.0, u)
		var wide := 0.112 * (1.0 - 0.55 * smoothstep(0.55, 1.0, 1.0 - v))
		return on.call(Vector3(x * wide, lerpf(-0.16, 0.135, v), 0.030 * x * x - 0.012 + 0.02 * v)))
	t.rod("iron", on.call(Vector3(0, 0.06, -0.004)), on.call(Vector3(0, 0.36, 0.0)), 0.023, 0.020, 12, 0.0)
	for side: float in [-1.0, 1.0]: # the edge he steps on
		t.rod("iron", on.call(Vector3(side * 0.112, 0.135, 0.036)), on.call(Vector3(side * 0.02, 0.137, 0.006)), 0.006, -1.0, 8, 0.0)
	t.rod("pole", on.call(Vector3(0, 0.30, 0)), on.call(Vector3(0, 0.98, 0)), 0.0175, 0.0165, 12, 0.35, "end", 6)
	# the grip, a D of iron with a wooden bar
	var last := Vector3(0, 0.95, 0)
	for side: float in [-1.0, 1.0]:
		var pts := [Vector3(0, 0.95, 0), Vector3(side * 0.022, 0.985, 0), Vector3(side * 0.046, 1.02, 0), Vector3(side * 0.055, 1.055, 0), Vector3(side * 0.055, 1.095, 0)]
		for k in 4:
			t.rod("iron", on.call(pts[k]), on.call(pts[k + 1]), 0.0085, -1.0, 8, 0.0)
	t.rod("pole", on.call(Vector3(-0.060, 1.085, 0)), on.call(Vector3(0.060, 1.085, 0)), 0.0145, -1.0, 12, 0.2)
	Timber.solid(body, on.call(Vector3(0, 0.55, 0)), Vector3(0.12, 1.1, 0.10), b)
	# stones she did not use
	for k in 7:
		var c := p + Vector2(0.42, 0.55) + Vector2.from_angle(k * 2.4) * (0.10 + 0.085 * k) * Vector2(0.8, 1.0)
		var mesh: Mesh = world.rocks.kinds[(k * 5 + 2) % world.rocks.kinds.size()]
		var box := mesh.get_aabb()
		var s := rng.randf_range(0.20, 0.32) / maxf(box.size.x, box.size.z)
		var bb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.transform = Transform3D(bb, Vector3(c.x, _land(c.x, c.y) + snow(c.x, c.y) + 0.02 + box.size.y * s * 0.05, c.y) - bb * box.get_center())
		mi.lod_bias = 0.6
		mi.visibility_range_end = 60.0
		add_child(mi)

## Something of theirs, standing on the heap in front of the board, a little sunk
func _thing(n: String, i: int, yaw: float, lean: float, size: float) -> void:
	var c := _place(i, LEFT[i])
	var t := Timber.new(world, 5)
	var b := Basis(Vector3(cos(yaw), 0, sin(yaw)), lean) * Basis(Vector3.UP, yaw)
	t.model(self, n, Transform3D(b.scaled(Vector3.ONE * size), Vector3(c.x, _land(c.x, c.y) + snow(c.x, c.y) - 0.015, c.y)), 0.9)

## Wire spectacles, hung by one arm over the third board
func _glasses() -> void:
	var t := Timber.new(world, 6)
	t.mask = func(_p: Vector3) -> float: return 0.0
	var f := boards[2]
	var on := Transform3D(f.basis * Basis(Vector3.BACK, -0.20), f * Vector3(0.232, 0.028, 0.014))
	for side: float in [-1.0, 1.0]:
		var mid := Vector3(side * 0.034, -0.045, 0.004)
		for k in 20:
			var a := TAU * k / 20.0
			var e := TAU * (k + 1) / 20.0
			t.rod("iron", on * (mid + Vector3(cos(a) * 0.0235, sin(a) * 0.0215, 0)), on * (mid + Vector3(cos(e) * 0.0235, sin(e) * 0.0215, 0)), 0.0015, -1.0, 6, 0.0, "")
		var lens := CylinderMesh.new()
		lens.top_radius = 0.0225
		lens.bottom_radius = 0.0225
		lens.height = 0.0012
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.62, 0.68, 0.16)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic_specular = 0.8
		lens.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = lens
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = on * Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3(1.0, 0.92, 1.0)), mid)
		add_child(mi)
		# the arms go up over the edge of the board and down behind it
		var hinge := Vector3(side * 0.0585, -0.040, 0.004)
		var over := Vector3(side * 0.056, 0.074, 0.006)
		var behind := Vector3(side * 0.055, 0.066, -0.052)
		t.rod("iron", on * hinge, on * over, 0.0014, -1.0, 6, 0.0, "")
		t.rod("iron", on * over, on * behind, 0.0014, -1.0, 6, 0.0, "")
		t.rod("iron", on * (mid + Vector3(side * 0.0235, 0.005, 0)), on * hinge, 0.0014, -1.0, 6, 0.0, "")
	t.rod("iron", on * Vector3(-0.011, -0.040, 0.004), on * Vector3(0.011, -0.040, 0.004), 0.0014, -1.0, 6, 0.0, "")
	t.finish(self)
