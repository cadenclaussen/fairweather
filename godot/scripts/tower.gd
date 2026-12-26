extends Node3D
## The fire lookout tower (docs/exploring.md, plan 2): four braced log legs, each down to its own piece of rock, a ladder up the
## north side (-z), a hatch in the deck, and a small room with windows all round. DECK is its floor, above the ground in the middle.

const Timber := preload("res://scripts/timber.gd")
const DECK := 14.0
const CAB := 1.55 # half the room
const EDGE := 2.75 # half the deck
const HATCH := Rect2(-0.42, -2.66, 0.84, 1.10) # in the deck, where the ladder comes up
const TOP := 1.62 # half the distance between the legs, under the deck and at the ground
const FOOT := 2.75
var body := StaticBody3D.new()
var climb: Node3D # scripts/climb.gd: the ladder, and going up and down it
var t: Timber
var w: Node3D
var base: float

func _init(world: Node3D, at: Vector2) -> void:
	w = world
	base = w.height(at.x, at.y)
	position = Vector3(at.x, base, at.y)
	t = Timber.new(w, 41)
	t.mask = func(p: Vector3) -> float:
		if p.y > DECK - 0.02 and p.y < DECK + 2.5 and absf(p.x) < CAB + 0.02 and absf(p.z) < CAB + 0.02:
			return 0.0
		return 0.0 if p.y > DECK - 0.45 and p.y < DECK - 0.03 else 0.9 # and none under the deck
	_legs()
	_ladder()
	_deck()
	_room()
	_roof()
	_inside()
	t.finish(self)
	add_child(body)

func _ground(x: float, z: float) -> float:
	return w.height(position.x + x, position.z + z) - base

## Where a leg is at the height y: the legs lean in as they go up
func _leg(sx: float, sz: float, y: float) -> Vector3:
	var d := lerpf(FOOT, TOP, y / (DECK - 0.4))
	return Vector3(sx * d, y, sz * d)

func _legs() -> void:
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for c: Vector2 in corners:
		var y := 3.0
		while y > -9.0 and _leg(c.x, c.y, y).y > _ground(_leg(c.x, c.y, y).x, _leg(c.x, c.y, y).z):
			y -= 0.1
		var foot := _leg(c.x, c.y, y - 0.6)
		var top := _leg(c.x, c.y, DECK - 0.30)
		t.rod("log", foot, top, 0.19, 0.135, 14, 0.5)
		Timber.solid_rod(body, foot, top, 0.165)
	var levels := [0.9, 4.2, 7.4, 10.5, DECK - 0.5]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var out := Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5)
		for i in levels.size():
			var p := _leg(a.x, a.y, levels[i])
			var q := _leg(b.x, b.y, levels[i])
			var over := (q - p).normalized() * 0.28
			if i > 0:
				_brace(p - over + out * 0.13, q + over + out * 0.13, 0.085, 0.075, 10, 0.8)
				_bolt(p + out * 0.22, out)
				_bolt(q + out * 0.22, out)
			if i < levels.size() - 1: # two crossed poles, one inside and one outside the legs, so that they do not run through each other
				var p1 := _leg(a.x, a.y, levels[i + 1] - 0.25)
				var q1 := _leg(b.x, b.y, levels[i + 1] - 0.25)
				_brace(p + Vector3(0, 0.22, 0) + out * 0.17, q1 + out * 0.15, 0.062, 0.055, 9, 1.0)
				_brace(q + Vector3(0, 0.22, 0) - out * 0.17, p1 - out * 0.15, 0.062, 0.055, 9, 1.0)

func _brace(a: Vector3, b: Vector3, r0: float, r1: float, sides: int, crooked: float) -> void:
	t.rod("log", a, b, r0, r1, sides, crooked)
	Timber.solid_rod(body, a, b, r0)

func _bolt(p: Vector3, out: Vector3) -> void:
	t.rod("iron", p - out * 0.02, p + out * 0.015, 0.022, 0.018, 6, 0.0, "iron")

func _ladder() -> void:
	# it leans like the legs do, and stands clear of the braces
	var spot := func(y: float) -> Vector3: return Vector3(0, y, -lerpf(FOOT, TOP, y / (DECK - 0.4)) - 0.38)
	var y0 := 2.0
	while y0 > -8.0 and y0 > _ground(0, spot.call(y0).z):
		y0 -= 0.1
	var a: Vector3 = spot.call(y0 - 0.4)
	var b: Vector3 = spot.call(DECK + 1.45)
	var f := (b - a).normalized()
	for s: float in [-1.0, 1.0]:
		t.board("board", a + Vector3(s * 0.25, 0, 0), b + Vector3(s * 0.25, 0, 0), Vector3.RIGHT, 0.10, 0.045)
	Timber.solid(body, (a + b) * 0.5, Vector3(0.55, a.distance_to(b), 0.08), Basis(Quaternion(Vector3.UP, f)))
	climb = preload("res://scripts/climb.gd").new(self, a, b)
	for i in climb.rungs:
		if i != climb.WEAK: # that one is a node of its own: it breaks
			var p: Vector3 = climb.rung(i)
			t.rod("pole", p - Vector3(0.275, 0, 0), p + Vector3(0.275, 0, 0), climb.THICK, climb.THICK, 8, 0.0)
	add_child(climb)
	for y: float in [4.2, 7.4, 10.5, DECK - 0.5]: # held to the tower
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = spot.call(y)
			t.board("board", p + Vector3(s * 0.285, 0, -0.04), Vector3(s * 0.285, y, -lerpf(FOOT, TOP, y / (DECK - 0.4)) - 0.10), Vector3.RIGHT, 0.09, 0.035)

func _deck() -> void:
	for x: float in [-TOP, TOP]:
		t.rod("log", Vector3(x, DECK - 0.23, -EDGE + 0.03), Vector3(x, DECK - 0.23, EDGE - 0.03), 0.12, 0.115, 12, 0.4)
	for k in 9: # joists
		var x := lerpf(-EDGE + 0.05, EDGE - 0.05, k / 8.0)
		for q: Array in ([[-EDGE + 0.02, HATCH.position.y - 0.02], [HATCH.end.y + 0.02, EDGE - 0.02]] if absf(x) < 0.42 else [[-EDGE + 0.02, EDGE - 0.02]]):
			t.board("dark", Vector3(x, DECK - 0.10, q[0]), Vector3(x, DECK - 0.10, q[1]), Vector3.UP, 0.05, 0.13)
	var z := -EDGE
	while z < EDGE - 0.01:
		var wide := minf(0.163, EDGE - z)
		var m := z + wide * 0.5
		for q: Array in ([[-EDGE, HATCH.position.x], [HATCH.end.x, EDGE]] if m > HATCH.position.y and m < HATCH.end.y else [[-EDGE, EDGE]]):
			for r: Array in ([[-EDGE, -CAB], [-CAB, CAB], [CAB, EDGE]] if absf(m) < CAB else [q]): # cut under the walls: no snow inside
				t.board("board", Vector3(r[0], DECK - 0.018, m), Vector3(r[1], DECK - 0.018, m), Vector3.UP, wide - 0.008, 0.036)
		z += wide
	# the rail, open nowhere: he comes up through the hatch
	for k in 4:
		var way := Vector3.RIGHT.rotated(Vector3.UP, k * PI / 2.0)
		var out := way.cross(Vector3.UP) * (EDGE - 0.06)
		for i in 5:
			var p := out + way * lerpf(-EDGE + 0.06, EDGE - 0.06, i / 5.0)
			t.rod("pole", p + Vector3(0, DECK - 0.22, 0), p + Vector3(0, DECK + 1.06, 0), 0.040, 0.036, 9, 0.6)
		for y: float in [0.38, 0.72, 1.05]:
			t.rod("pole", out - way * (EDGE + 0.05) + Vector3(0, DECK + y, 0), out + way * (EDGE + 0.05) + Vector3(0, DECK + y, 0), 0.034 if y > 1.0 else 0.026, 0.030 if y > 1.0 else 0.024, 9, 1.0)
		Timber.solid(body, out + Vector3(0, DECK + 0.6, 0), Vector3(EDGE * 2.0, 1.2, 0.1), Basis(Vector3.UP, k * PI / 2.0))
	var h := HATCH
	Timber.solid(body, Vector3(h.get_center().x, DECK + 0.6, h.get_center().y), Vector3(h.size.x - 0.1, 1.2, h.size.y - 0.1)) # so that nobody walks into the hole. The one on the ladder goes through it.
	for q: Array in [[-EDGE, h.position.x, -EDGE, EDGE], [h.end.x, EDGE, -EDGE, EDGE], [h.position.x, h.end.x, h.end.y, EDGE], [h.position.x, h.end.x, -EDGE, h.position.y]]:
		Timber.solid(body, Vector3((q[0] + q[1]) * 0.5, DECK - 0.1, (q[2] + q[3]) * 0.5), Vector3(q[1] - q[0], 0.2, q[3] - q[2]))

func _room() -> void:
	# boards up to the sill, then glass all round. The door is in the east side.
	const SILL := 0.92
	const LINTEL := 2.04
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		t.board("board", Vector3(c.x * CAB, DECK, c.y * CAB), Vector3(c.x * CAB, DECK + 2.22, c.y * CAB), Vector3.RIGHT, 0.11, 0.11)
	for k in 4:
		var way := Vector3.RIGHT.rotated(Vector3.UP, k * PI / 2.0)
		var n := way.cross(Vector3.UP) # outwards
		var out := n * CAB + Vector3(0, DECK, 0)
		var door := n.x > 0.9
		var from := -CAB + 0.055
		var to := CAB - 0.055
		var gap := Vector2(-0.42, 0.42) # the doorway
		t.board("board", out + way * -CAB + Vector3(0, 2.15, 0), out + way * CAB + Vector3(0, 2.15, 0), n, 0.20, 0.07)
		for q: Array in ([[from, gap.x], [gap.y, to]] if door else [[from, to]]):
			var y := 0.0
			while y < SILL - 0.02: # weatherboards, each over the one below
				t.board("board", out + way * q[0] + n * 0.028 + Vector3(0, y + 0.085, 0), out + way * q[1] + n * 0.028 + Vector3(0, y + 0.085, 0), (n + Vector3(0, 0.12, 0)).normalized(), 0.175, 0.022)
				y += 0.154
			t.board("board", out + way * q[0] - n * 0.02 + Vector3(0, SILL * 0.5, 0), out + way * q[1] - n * 0.02 + Vector3(0, SILL * 0.5, 0), n, SILL, 0.02, 0.0) # and the wall inside
			t.board("board", out + way * q[0] + n * 0.01 + Vector3(0, SILL + 0.015, 0), out + way * q[1] + n * 0.01 + Vector3(0, SILL + 0.015, 0), Vector3.UP, 0.15, 0.035)
			t.board("board", out + way * q[0] + Vector3(0, LINTEL, 0), out + way * q[1] + Vector3(0, LINTEL, 0), Vector3.UP, 0.07, 0.05)
			var panes := 1 if door else 4
			for i in panes + 1:
				var s := lerpf(q[0], q[1], i / float(panes))
				t.board("board", out + way * s + Vector3(0, SILL, 0), out + way * s + Vector3(0, LINTEL, 0), n, 0.045, 0.05)
			for i in panes:
				var s0 := lerpf(q[0], q[1], i / float(panes))
				var s1 := lerpf(q[0], q[1], (i + 1) / float(panes))
				t.board("board", out + way * s0 + Vector3(0, 1.48, 0), out + way * s1 + Vector3(0, 1.48, 0), n, 0.026, 0.026)
				if k == 2 and i == 1:
					continue # one is gone
				t.quad("glass", [out + way * s0 + Vector3(0, SILL, 0), out + way * s1 + Vector3(0, SILL, 0), out + way * s1 + Vector3(0, LINTEL, 0), out + way * s0 + Vector3(0, LINTEL, 0)], [n, n, n, n], [Vector2(i, 0), Vector2(i + 0.7, 0), Vector2(i + 0.7, 1), Vector2(i, 1)])
			Timber.solid(body, out + way * (q[0] + q[1]) * 0.5 + Vector3(0, 1.1, 0), Vector3(q[1] - q[0], 2.2, 0.12), Basis(Vector3.UP, k * PI / 2.0))

func _roof() -> void:
	const OUT := 2.35 # half the roof at the eaves
	const LOW := 2.20
	const HIGH := 3.55
	var peak := Vector3(0, DECK + HIGH, 0)
	for k in 4:
		var way := Vector3.RIGHT.rotated(Vector3.UP, k * PI / 2.0)
		var n := way.cross(Vector3.UP)
		var a := n * OUT - way * OUT + Vector3(0, DECK + LOW, 0)
		var b := n * OUT + way * OUT + Vector3(0, DECK + LOW, 0)
		var up := (n * (HIGH - LOW) + Vector3(0, OUT, 0)).normalized()
		var long := sqrt(OUT * OUT + pow(HIGH - LOW, 2.0))
		t.tri("shingle", [a + up * 0.03, b + up * 0.03, peak + up * 0.03], [up, up, up], [Vector2(0, long) * 0.5, Vector2(OUT * 2.0, long) * 0.5, Vector2(OUT, 0) * 0.5])
		t.tri("dark", [a, b, peak], [-up, -up, -up], [Vector2(0, 0), Vector2(0, OUT * 2.0), Vector2(long, OUT)])
		t.board("board", a - up * 0.01, b - up * 0.01, n, 0.11, 0.03) # the board along the eaves
		t.board("dark", a + (peak - a) * 0.02 - Vector3(0, 0.06, 0), peak - Vector3(0, 0.06, 0), Vector3.UP, 0.05, 0.09) # rafters
		for s: float in [-0.5, 0.0, 0.5]:
			t.board("dark", n * (OUT - 0.02) + way * s * OUT + Vector3(0, DECK + LOW - 0.05, 0), n * (OUT * absf(s)) + way * s * OUT + Vector3(0, DECK + lerpf(HIGH, LOW, absf(s)) - 0.06, 0), Vector3.UP, 0.045, 0.08)
		t.icicles(a + Vector3(0, -0.05, 0), b + Vector3(0, -0.05, 0), 20, 0.38)
	t.rod("iron", peak - Vector3(0, 0.1, 0), peak + Vector3(0, 1.5, 0), 0.014, 0.004, 6, 0.0, "iron") # the lightning rod, and its wire to the ground
	t.rod("iron", peak + Vector3(0, 0.15, 0), Vector3(-OUT, DECK + LOW + 0.05, OUT), 0.005, -1.0, 5, 0.0, "")
	t.rod("iron", Vector3(-OUT, DECK + LOW + 0.05, OUT), Vector3(-EDGE - 0.04, DECK - 0.2, EDGE + 0.04), 0.005, -1.0, 5, 0.0, "")
	t.rod("iron", Vector3(-EDGE - 0.04, DECK - 0.2, EDGE + 0.04), _leg(-1, 1, _ground(-FOOT, FOOT) - 0.3) + Vector3(-0.2, 0, 0.2), 0.005, -1.0, 5, 0.0, "")
	var s := Timber.new(w, 53)
	const REACH := OUT + 0.05
	s.sheet("snow", 56, 56, func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * REACH
		var z := (v * 2.0 - 1.0) * REACH
		var far := maxf(absf(x), absf(z))
		var r := sqrt(maxf(0.0, 1.0 - pow(1.0 - minf((REACH - far) / 0.22, 1.0), 2.0)))
		var soft := pow(pow(absf(x), 5.0) + pow(absf(z), 5.0), 0.2) # the corners of the roof are rounded off by the snow
		var thick := 0.30 * (1.0 + 0.5 * s.noise.get_noise_2d(x * 0.6, z * 0.6) + 0.2 * s.noise.get_noise_2d(x * 2.0, z * 2.0))
		return Vector3(x, DECK + HIGH - lerpf(far, soft, r) * (HIGH - LOW) / OUT + 0.02 + thick * r - 0.10 * exp(-far * 3.0), z))
	# what the wind left on the deck: deep in the lee of the room, nothing by the hatch
	s.sheet("snow", 60, 60, func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * (EDGE - 0.03)
		var z := (v * 2.0 - 1.0) * (EDGE - 0.03)
		var e := smoothstep(0.0, 0.20, EDGE - 0.03 - maxf(absf(x), absf(z)))
		var clear := smoothstep(0.75, 1.40, Vector2(x, z + 2.10).length()) * smoothstep(0.5, 1.1, Vector2(x - 2.0, z).length())
		var thick := (0.05 + 0.10 * smoothstep(-0.5, 2.0, z) + 0.07 * s.noise.get_noise_2d(x * 1.2, z * 1.2)) * e * clear
		return Vector3(x, DECK - 0.012 + thick, z), 1.0, func(u: float, v: float) -> bool: return maxf(absf(u * 2.0 - 1.0), absf(v * 2.0 - 1.0)) * (EDGE - 0.03) > CAB + 0.02 and not HATCH.grow(0.05).has_point(Vector2((u * 2.0 - 1.0) * EDGE, (v * 2.0 - 1.0) * EDGE)))
	s.finish(self)

func _inside() -> void:
	var f := DECK
	# the fire finder: a round map on a stand, with a brass ring to look along
	t.board("board", Vector3(0, f, 0), Vector3(0, f + 0.94, 0), Vector3.RIGHT, 0.16, 0.16)
	t.block("board", Vector3(0, f + 0.03, 0), Vector3(0.46, 0.06, 0.46))
	t.block("board", Vector3(0, f + 0.95, 0), Vector3(0.62, 0.035, 0.62))
	var disc := CylinderMesh.new()
	disc.top_radius = 0.25
	disc.bottom_radius = 0.25
	disc.height = 0.012
	disc.radial_segments = 48
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://assets/made/map.jpg")
	paper.uv1_scale = Vector3(1.7, 1.7, 1.0)
	paper.uv1_offset = Vector3(0.05, 0.06, 0.0)
	paper.roughness = 0.9
	disc.material = paper
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.52, 0.40, 0.20)
	brass.metallic = 0.9
	brass.roughness = 0.42
	var ring := TorusMesh.new()
	ring.inner_radius = 0.25
	ring.outer_radius = 0.28
	ring.material = brass
	for q: Array in [[disc, 0.978], [ring, 0.984]]:
		var mi := MeshInstance3D.new()
		mi.mesh = q[0]
		mi.position = Vector3(0, f + q[1], 0)
		add_child(mi)
	for s: float in [-1.0, 1.0]: # the two sights and the bar between them
		var sight := BoxMesh.new()
		sight.size = Vector3(0.05, 0.14, 0.006)
		sight.material = brass
		var mi := MeshInstance3D.new()
		mi.mesh = sight
		mi.transform = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, f + 1.06, 0) + Vector3(0, 0, s * 0.262).rotated(Vector3.UP, 0.5))
		add_child(mi)
	Timber.solid(body, Vector3(0, f + 0.5, 0), Vector3(0.6, 1.0, 0.6))
	# a bench along the south wall, with what they left behind
	t.board("board", Vector3(-CAB + 0.06, f + 0.44, CAB - 0.30), Vector3(CAB - 0.06, f + 0.44, CAB - 0.30), Vector3.UP, 0.46, 0.04)
	for x: float in [-1.3, 0.0, 1.3]:
		t.board("board", Vector3(x, f, CAB - 0.30), Vector3(x, f + 0.42, CAB - 0.30), Vector3.RIGHT, 0.40, 0.035)
	t.sheet("wool", 24, 16, func(u: float, v: float) -> Vector3:
		var e := minf(minf(u, 1.0 - u) * 0.7, minf(v, 1.0 - v) * 0.4)
		return Vector3(lerpf(-1.40, -0.72, u), f + 0.462 + 0.10 * smoothstep(0.0, 0.05, e) + t.noise.get_noise_2d(u * 3.0, v * 3.0) * 0.02 * smoothstep(0.0, 0.05, e), lerpf(CAB - 0.48, CAB - 0.12, v)), 0.35)
	Timber.solid(body, Vector3(0, f + 0.23, CAB - 0.30), Vector3(CAB * 2.0 - 0.1, 0.46, 0.46))
	t.model(self, "Lantern_01", Transform3D(Basis(Vector3.UP, 0.7), Vector3(1.05, f + 0.46, CAB - 0.28)))
	t.model(self, "modified_thermos", Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.42, f + 0.46, CAB - 0.26)))
	Timber.solid_thing(body, t.model(self, "wooden_stool_02", Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 2.2), Vector3(-0.95, f, -0.75)), 0.0, Color(0.55, 0.60, 0.66)))
