extends Node3D
## Everything that stands or lies on the ground: grass, low forest plants and loose leaves all over the valley, and in the
## meadow by the lake tall late-autumn grass with seed heads, dried stalks and the last flowers.
## Grass, low plants and leaves are squares that move along with the camera. Each square of a layer holds the same plants;
## shaders/meadow.gdshaderinc stands them on the ground and decides what grows where. Seed heads and flowers stay in place.

const SIZE := 260 # metres of meadow mapped, centred on MEADOW
# grass layers, each added to the one before: clumps per square metre, blades in a clump, joints in a blade, fade from, fade to, width of a square
const GRASS := [[1.5, 7, 2, 130.0, 200.0, 24.0], [4.5, 8, 2, 36.0, 64.0, 12.0], [16.0, 10, 3, 11.0, 21.0, 8.0]]
const FLOWERS_FULL := 70.0 # metres: from the middle of the meadow this takes in about two thirds of its flowers
const FLOWERS_GONE := 92.0
const FLOWERS_SIMPLE := 34.0 # flowers further off than this are a few triangles each
const BLOCK := 16.0 # flowers and seed heads are drawn in squares this wide

var w: Node3D
var mid: Vector2
var r := RandomNumberGenerator.new()
var mats: Array[ShaderMaterial] = []
var layers: Array[Dictionary] = []
var amount: Image
var heights: Array[ImageTexture] = []
var meadow_tex: ImageTexture

func _init(world: Node3D) -> void:
	w = world
	mid = w.MEADOW
	r.seed = 44

func _ready() -> void:
	for h: Array in [[w.VAL_W, w.VAL_H, w.val_h], [w.NEAR_N, w.NEAR_N, w.near_h]]:
		if not w.white:
			heights.append(ImageTexture.create_from_image(Image.create_from_data(h[0], h[1], false, Image.FORMAT_RF, h[2].to_byte_array())))
			continue
		# and how deep the snow is there
		var under: PackedFloat32Array = w.bare[1 - heights.size()]
		var both := PackedFloat32Array()
		both.resize(h[2].size() * 2)
		for k in h[2].size():
			both[k * 2] = h[2][k]
			both[k * 2 + 1] = h[2][k] - under[k]
		heights.append(ImageTexture.create_from_image(Image.create_from_data(h[0], h[1], false, Image.FORMAT_RGF, both.to_byte_array())))
	amount = Image.create_empty(SIZE + 1, SIZE + 1, false, Image.FORMAT_RGB8)
	_map()
	meadow_tex = ImageTexture.create_from_image(amount)
	w.ground_mat.set_shader_parameter("meadow_t", meadow_tex)
	w.ground_mat.set_shader_parameter("meadow_at", mid)
	w.ground_mat.set_shader_parameter("meadow_size", float(SIZE))
	for g: Array in GRASS:
		_layer(_clump(g[1], g[2], _mat("grass", g[3], g[4])), g[0], g[4], g[5])
	var low_mat := _mat("weeds", 16.0, 27.0)
	low_mat.set_shader_parameter("woods", 1.0)
	_layer(_plant(_bilberry, low_mat), 2.2, 27.0, 8.0)
	var leaf_mat := _mat("floor_leaf", 12.0, 20.0)
	leaf_mat.set_shader_parameter("leaf_t", load("res://assets/made/birch_leaf.png"))
	for c in [[0.25, 0.2], [0.5, -0.3], [0.75, 0.7]]:
		_layer(_curled_leaf(leaf_mat, c[0], c[1]), 7.0, 20.0, 8.0)
	# kind, plants per square metre, how common (its patches cover more of the meadow), how far it is seen
	for k: Array in [[_plume, 2.2, 0.75, 46.0], [_umbel, 0.5, 0.5, 46.0], [_yarrow, 0.7, 0.35, 32.0, [3, 0.55, 0.8, 0.10, 0.040, Color(0.60, 0.56, 0.45), 1]], [_aster, 1.2, 0.3, 30.0, [6, 0.45, 0.78, 0.15, 0.018, Color(0.48, 0.42, 0.64), 1]], [_thistle, 0.35, 0.4, 36.0]]:
		_scatter(k[0], _mat("weeds", k[3] * 0.65, k[3]), k[1], k[2], k[3], k[4] if k.size() > 4 else [])
	w.stand_on(false)
	_rocks()
	w.stand_on(true)
	# the bright ones. Never red: that belongs to Ines's scarf
	for k: Array in [[_hawkweed, 1.0, 0.6, 48.0, 5, [5, 0.62, 0.88, 0.15, 0.034, Color(1.0, 0.66, 0.01), 1]], [_gentian, 1.0, 0.55, 48.0, 9, [3, 0.62, 0.85, 0.15, 0.021, Color(0.085, 0.105, 0.72), 4]]]:
		r.seed = k[4] # so that changing another plant does not move their patches
		_scatter(k[0], _mat("weeds", k[3] * 0.65, k[3]), k[1], k[2], k[3], k[5])

func _process(_dt: float) -> void:
	if w.player:
		for m in mats:
			m.set_shader_parameter("player_at", w.player.global_position)
	var cam := get_viewport().get_camera_3d()
	if cam:
		_follow(Vector2(cam.global_position.x, cam.global_position.z))

func _follow(eye: Vector2) -> void:
	# squares left behind are moved to the front, so grass never runs out and nothing is made while walking
	for l in layers:
		var wide: float = l.wide
		var c := Vector2i((eye / wide).floor())
		if l.at == c:
			continue
		l.at = c
		var n: int = l.n
		for k in n * n:
			var cell := Vector2i(c.x + posmod(k % n - c.x + n / 2, n) - n / 2, c.y + posmod(k / n - c.y + n / 2, n) - n / 2)
			if l.cells[k] == cell:
				continue
			l.cells[k] = cell
			var p := (Vector2(cell) + Vector2(0.5, 0.5)) * wide
			var low := INF
			var high := -INF
			for q in 9:
				var h: float = w.height(p.x + (q % 3 - 1) * wide * 0.5, p.y + (q / 3 - 1) * wide * 0.5)
				low = minf(low, h)
				high = maxf(high, h)
			var mi: MultiMeshInstance3D = l.nodes[k]
			mi.visible = high > 0.2 and low < 170.0 # nothing grows on the ice or the peaks
			mi.position = Vector3(p.x, 0, p.y)
			mi.rotation.y = posmod(cell.x * 7 + cell.y * 13 + cell.x * cell.y, 4) * PI * 0.5
			var side := wide * 0.5 + 0.6
			mi.custom_aabb = AABB(Vector3(-side, low - 1.0, -side), Vector3(side * 2.0, high - low + 3.0, side * 2.0))

func _layer(mesh: Mesh, per_metre: float, far: float, wide: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = int(per_metre * wide * wide)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(r.randf() - 0.5, 0, r.randf() - 0.5) * wide))
	var n := ceili(far / wide) * 2 + 1
	var l := {"wide": wide, "n": n, "at": Vector2i(99999, 99999), "nodes": [], "cells": []}
	for k in n * n:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = far + wide * 0.75 # measured from the middle of the square
		add_child(mi)
		l.nodes.append(mi)
		l.cells.append(Vector2i(99999, 99999))
	layers.append(l)

func _plant(kind: Callable, m: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	kind.call(st)
	st.set_material(m)
	return st.commit()

func _scatter(kind: Callable, m: Material, per_metre: float, common: float, far: float, simple := []) -> void:
	# one kind of meadow plant, growing in patches of its own. Flowers also have a simple shape, to be seen from far off
	var light: Mesh
	if simple:
		light = _far_flower(simple, _mat("weeds", FLOWERS_FULL, FLOWERS_GONE))
		for q in [["fade_from", 900.0], ["fade_to", 999.0]]:
			m.set_shader_parameter(q[0], q[1]) # the simple shape takes over instead
	var shapes: Array[Mesh] = [_plant(kind, m), _plant(kind, m)]
	var patches := FastNoiseLite.new()
	patches.seed = r.randi() % 1000
	patches.frequency = 0.03
	var blocks := {}
	for i in int(per_metre * SIZE * SIZE):
		var u := r.randf() * SIZE
		var v := r.randf() * SIZE
		var a := amount.get_pixel(int(u), int(v))
		if a.r < 0.05 or r.randf() > a.r * smoothstep(0.12, 0.4, a.g):
			continue
		var p := Vector2(mid.x + u - SIZE * 0.5, mid.y + v - SIZE * 0.5)
		if r.randf() > smoothstep(0.35 - common * 0.8, 0.6 - common * 0.8, patches.get_noise_2dv(p)):
			continue
		var key := Vector3i(floori(p.x / BLOCK), floori(p.y / BLOCK), r.randi() % 2)
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(p)
	for key: Vector3i in blocks:
		var c := (Vector2(key.x, key.y) + Vector2(0.5, 0.5)) * BLOCK
		var list: Array = blocks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shapes[key.z]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(list[i].x - c.x, 0, list[i].y - c.y)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = Vector3(c.x, 0, c.y)
		var h: float = w.height(c.x, c.y)
		mi.custom_aabb = AABB(Vector3(-BLOCK * 0.55, h - 6.0, -BLOCK * 0.55), Vector3(BLOCK * 1.1, 14.0, BLOCK * 1.1))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = FLOWERS_SIMPLE if light else far + BLOCK * 0.75
		add_child(mi)
		if light:
			var mm2 := MultiMesh.new()
			mm2.transform_format = MultiMesh.TRANSFORM_3D
			mm2.mesh = light
			mm2.instance_count = list.size()
			for i in list.size():
				mm2.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(list[i].x - c.x, 0, list[i].y - c.y)))
			var mi2: MultiMeshInstance3D = mi.duplicate()
			mi2.multimesh = mm2
			mi2.visibility_range_begin = FLOWERS_SIMPLE
			mi2.visibility_range_end = FLOWERS_GONE + BLOCK * 0.75
			add_child(mi2)

func _trail(x: float, z: float) -> float:
	# how far this place is from the path the elk have worn from the woods to the lake
	var t := z - mid.y
	return absf(x - mid.x - 14.0 - sin(t * 0.045) * 13.0 - sin(t * 0.13 + 1.0) * 2.5)

func _map() -> void:
	var big := FastNoiseLite.new()
	big.seed = 3
	big.frequency = 0.022
	big.fractal_octaves = 3
	var back := 80.0
	for o: Array in w.OPEN:
		if Vector2(o[0], o[1]) == mid:
			back = o[2]
	for j in SIZE + 1:
		for i in SIZE + 1:
			var x := mid.x + i - SIZE * 0.5
			var z := mid.y + j - SIZE * 0.5
			var h: float = w.height(x, z)
			# the same ragged edge the trees keep to in _woods(), and a little way in under them
			var d: float = Vector2(x, z).distance_to(mid) / back + w.glades.get_noise_2d(x, z) * 0.45
			var much := smoothstep(1.32, 0.98, d) * smoothstep(0.25, 0.9, h)
			if much > 0.0:
				much *= smoothstep(0.75, 0.45, w._slope(x, z))
			var path := smoothstep(0.35, 1.3, _trail(x, z))
			var tall := clampf(0.62 + big.get_noise_2d(x, z) * 0.9, 0.34, 1.0) * lerpf(0.4, 1.0, path) * lerpf(0.55, 1.0, much)
			amount.set_pixel(i, j, Color(much * lerpf(0.6, 1.0, path), tall, smoothstep(6.0, 0.5, h)))

func _mat(shader: String, from: float, to: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for q in [["valley_t", heights[0]], ["wreck_t", heights[1]], ["meadow_t", meadow_tex], ["noise_t", w.noise_tex], ["meadow_at", mid], ["meadow_size", float(SIZE)], ["fade_from", from], ["fade_to", to], ["den_at", w.ground_mat.get_shader_parameter("den_at")]]:
		m.set_shader_parameter(q[0], q[1])
	mats.append(m)
	return m

func _curled_leaf(mat: Material, fold: float, curl: float) -> Mesh:
	# one leaf 8 cm long: folded along its middle rib and curled from stem to tip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		for j in 3:
			var u := i / 4.0
			var v := j / 2.0
			var a := (u - 0.5) * 2.0
			var g := (0.55 if j == 1 else 1.0) * (0.8 + 0.2 * u) # darker along the rib and by the stem
			st.set_color(Color(g, g, g))
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(a * 0.04, absf(v - 0.5) * 0.08 * fold + a * a * 0.04 * curl, (v - 0.5) * 0.08))
	for i in 4:
		for j in 2:
			var k := i * 3 + j
			for q in [k, k + 3, k + 1, k + 1, k + 3, k + 4]:
				st.add_index(q)
	st.generate_normals()
	st.set_material(mat)
	return st.commit()

func _clump(blades: int, joints: int, m: Material) -> Mesh:
	# UV: side and how far up. UV2: where the blade is rooted. COLOR: two random numbers. NORMAL: the way it faces
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := 0
	for b in blades:
		var a := r.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * r.randf() * 0.24
		var lean := Vector3(cos(a), 0, sin(a)).rotated(Vector3.UP, r.randfn(0.0, 0.8))
		var tall := r.randf_range(0.42, 0.95)
		var bend := r.randf_range(0.08, 0.55) * tall
		var c := Color(r.randf(), r.randf(), 0)
		for k in joints + 1:
			var f := float(k) / joints
			var p := root + lean * bend * f * f + Vector3.UP * tall * (f - f * f * 0.22 * bend / tall)
			for s in (1 if k == joints else 2):
				st.set_color(c)
				st.set_normal(lean)
				st.set_uv(Vector2(s if k < joints else 0.5, f))
				st.set_uv2(Vector2(root.x, root.z))
				st.add_vertex(p)
		for k in joints:
			for q in ([0, 1, 2] if k == joints - 1 else [0, 1, 2, 1, 3, 2]):
				st.add_index(at + k * 2 + q)
		at += joints * 2 + 1
	st.set_material(m)
	return st.commit()

func _tri(st: SurfaceTool, p: Array, c: Color, first := Color(0, 0, 0, 0)) -> void:
	# `first` is the colour of the first corner, if it differs
	var o: Vector3 = (p[0] + p[1] + p[2]) / 3.0
	for k in 3:
		var q: Vector3 = p[k]
		st.set_color(first if k == 0 and first.a > 0.0 else c)
		st.set_normal((q - o).normalized())
		st.add_vertex(q)

func _stalk(st: SurfaceTool, a: Vector3, b: Vector3, wide: float, c: Color) -> void:
	# two crossed strips
	var turn := r.randf() * PI
	for k in 2:
		var s := Vector3(cos(turn + k * PI * 0.5), 0, sin(turn + k * PI * 0.5))
		for q in [[a, -1.0], [a, 1.0], [b, -0.7], [a, 1.0], [b, 0.7], [b, -0.7]]:
			st.set_color(c)
			st.set_normal(s * q[1])
			st.add_vertex(q[0] + s * wide * q[1])

func _any() -> Vector3:
	return Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()

func _plume(st: SurfaceTool) -> void:
	# tall grass with a drooping, feathery seed head
	var c := Color(0.46, 0.33, 0.15)
	for n in 3:
		var a := r.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var root := out * r.randf() * 0.12
		var tall := r.randf_range(0.85, 1.2)
		var last := root
		for k in range(1, 5):
			var f := k / 4.0
			var p := root + Vector3.UP * tall * f * 0.8 + out * 0.12 * f * f
			_stalk(st, last, p, 0.0016, c * 0.85)
			last = p
		for k in 44:
			var f := k / 43.0
			var p := last + Vector3.UP * (0.24 * f - 0.09 * f * f) + out * 0.13 * f * f
			var away := (_any() * 0.8 + Vector3.UP * 0.7 + out * 0.4).normalized()
			var len := 0.040 * (1.0 - f * 0.65)
			var s := away.cross(_any()).normalized() * 0.0019
			_tri(st, [p - s, p + s, p + away * len], c.lerp(Color(0.60, 0.48, 0.30), r.randf()))

func _disc(st: SurfaceTool, p: Vector3, size: float, c: Color) -> void:
	var turn := r.randf() * TAU
	var tip := Vector3(r.randfn(0, 0.2), 0, r.randfn(0, 0.2)) * size
	for k in 5:
		var a := turn + k * TAU / 5.0
		var b := a + TAU / 5.0
		_tri(st, [p + tip + Vector3.UP * size * 0.3, p + Vector3(cos(a), 0, sin(a)) * size * r.randf_range(0.8, 1.1), p + Vector3(cos(b), 0, sin(b)) * size], c * r.randf_range(0.8, 1.15))

func _head(st: SurfaceTool, p: Vector3, rays: int, wide: float, up: float, dot: float, stem: Color, c: Color) -> void:
	for k in rays:
		var a := k * 2.4
		var f := sqrt((k + 0.5) / rays)
		var q := p + Vector3(cos(a) * wide * f, up * (1.15 - f * f * 0.3), sin(a) * wide * f)
		_stalk(st, p, q, 0.0008, stem)
		_disc(st, q, dot * r.randf_range(0.8, 1.2), c)

func _far_flower(s: Array, m: Material) -> Mesh:
	# s: stems, lowest and highest, how far they spread, size of a flower, colour, flowers down each stem
	var own := RandomNumberGenerator.new() # so that nothing else in the meadow moves
	own.seed = 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n: int in s[0]:
		var a := n * 2.4 + own.randf()
		var top := Vector3(cos(a) * s[3], own.randf_range(s[1], s[2]), sin(a) * s[3])
		for k: int in s[6]:
			var p := top * (1.0 - k * 0.14)
			var turn := own.randf() * TAU
			for q in 2: # one lying and one standing triangle, so it shows from every side
				var c: Color = s[5] * own.randf_range(0.8, 1.1)
				var corners := []
				for v in 3:
					var b := turn + v * TAU / 3.0
					corners.append(p + (Vector3(cos(b), 0.2, sin(b)) if q == 0 else Vector3(cos(turn) * cos(b), sin(b) * 0.7, sin(turn) * cos(b))) * s[4])
				_tri(st, corners, c)
	st.set_material(m)
	return st.commit()

func _bilberry(st: SurfaceTool) -> void:
	# a low bush of small oval leaves, green going russet
	for n in 7:
		var a := r.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * r.randf() * 0.12
		var top := root * 2.0 + Vector3.UP * r.randf_range(0.12, 0.26)
		_stalk(st, root, top, 0.0012, Color(0.09, 0.075, 0.03))
		var c := Color(0.085, 0.115, 0.030).lerp(Color(0.24, 0.125, 0.045), pow(r.randf(), 1.5))
		for k in 7:
			var p := root.lerp(top, 0.3 + k * 0.117)
			var out := (Vector3(cos(k * 2.4), r.randf_range(0.1, 0.7), sin(k * 2.4))).normalized() * r.randf_range(0.020, 0.032)
			var s := out.cross(Vector3.UP).normalized() * 0.0085
			var g := c * r.randf_range(0.75, 1.3)
			_tri(st, [p, p + out * 0.5 - s, p + out], g)
			_tri(st, [p, p + out, p + out * 0.5 + s], g * 0.85)

func _umbel(st: SurfaceTool) -> void:
	# the brown skeleton of cow parsley
	var c := Color(0.15, 0.092, 0.045)
	var top := Vector3(r.randfn(0, 0.06), r.randf_range(0.95, 1.2), r.randfn(0, 0.06))
	_stalk(st, Vector3.ZERO, top, 0.0032, c)
	_head(st, top, 13, 0.075, 0.05, 0.011, c, c * 1.25)
	for k in 3:
		var a := r.randf() * TAU
		var from := top * r.randf_range(0.45, 0.75)
		var to := from + Vector3(cos(a) * 0.16, r.randf_range(0.18, 0.3), sin(a) * 0.16)
		_stalk(st, from, to, 0.002, c)
		_head(st, to, 9, 0.05, 0.035, 0.009, c, c * 1.25)

func _yarrow(st: SurfaceTool) -> void:
	# yarrow, still in flower: flat cream heads
	var stem := Color(0.17, 0.16, 0.07)
	for n in 3:
		var a := r.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * 0.07
		var top := root * 2.2 + Vector3.UP * r.randf_range(0.55, 0.8)
		_stalk(st, root, top, 0.0022, stem)
		_head(st, top, 19, 0.045, 0.03, 0.010, stem, Color(0.66, 0.62, 0.50))

func _aster(st: SurfaceTool) -> void:
	# the last pale lilac asters
	var stem := Color(0.12, 0.13, 0.045)
	for n in 6:
		var a := r.randf() * TAU
		var top := Vector3(cos(a) * 0.16, r.randf_range(0.5, 0.75), sin(a) * 0.16) * r.randf_range(0.85, 1.1)
		_stalk(st, Vector3.ZERO, top, 0.0018, stem)
		var tilt := Basis(_any(), 0.5)
		var c := Color(0.40, 0.33, 0.60).lerp(Color(0.60, 0.55, 0.72), r.randf())
		for k in 13:
			var b := k * TAU / 13.0
			var out := tilt * Vector3(cos(b), 0.12, sin(b))
			var s := tilt * Vector3(-sin(b), 0, cos(b)) * 0.0042
			_tri(st, [top, top + out * 0.021 - s, top + out * 0.021 + s], c)
		_disc(st, top + Vector3.UP * 0.002, 0.006, Color(0.52, 0.34, 0.05))

func _hawkweed(st: SurfaceTool) -> void:
	# golden yellow, like small dandelions on tall stems
	var stem := Color(0.13, 0.15, 0.045)
	for n in 5:
		var a := r.randf() * TAU
		var top := Vector3(cos(a) * 0.15, r.randf_range(0.62, 0.88), sin(a) * 0.15)
		_stalk(st, Vector3(cos(a), 0, sin(a)) * 0.03, top, 0.0019, stem)
		var tilt := Basis(_any(), 0.45)
		var c := Color(0.92, 0.56, 0.015) * r.randf_range(0.85, 1.05)
		for ring in 3: # the outer petals lie flat, the inner ones stand up
			for k in 13 - ring * 3:
				var b := (k + ring * 0.5 + r.randf_range(-0.2, 0.2)) * TAU / (13.0 - ring * 3.0)
				var out := tilt * Vector3(cos(b), 0.12 + ring * 0.55, sin(b)) * (0.023 - ring * 0.006) * r.randf_range(0.82, 1.1)
				var s := tilt * Vector3(-sin(b), 0, cos(b)) * 0.0034
				_tri(st, [top, top + out - s, top + out + s], c * r.randf_range(0.75, 1.05), Color(0.36, 0.17, 0.01))
		for k in 5: # the green cup underneath
			var b := k * TAU / 5.0
			_tri(st, [top - Vector3.UP * 0.012, top + tilt * Vector3(cos(b), 0, sin(b)) * 0.006, top + tilt * Vector3(cos(b + 1.26), 0, sin(b + 1.26)) * 0.006], stem)

func _gentian(st: SurfaceTool) -> void:
	# deep blue trumpets up an arching stem
	var stem := Color(0.10, 0.13, 0.04)
	for n in 3:
		var a := r.randf() * TAU
		var lean := Vector3(cos(a), 0, sin(a))
		var tall := r.randf_range(0.62, 0.85)
		_stalk(st, lean * 0.03, lean * 0.18 + Vector3.UP * tall, 0.0024, stem)
		for q in 7:
			var f := 1.0 - q * 0.075
			var from := lean * (0.03 + 0.15 * f) + Vector3.UP * tall * f
			var b := q * 2.4
			var out := (Vector3(cos(b), 0.9, sin(b)) if q > 0 else Vector3.UP + lean * 0.3).normalized()
			var x := out.cross(Vector3(0.3, 0.2, 0.9)).normalized()
			var y := out.cross(x)
			var c := Color(0.045, 0.085, 0.62).lerp(Color(0.13, 0.12, 0.80), r.randf())
			for k in 5:
				var u := k * TAU / 5.0
				var v := u + TAU / 5.0
				var rim := from + out * 0.040
				var p1 := rim + (x * cos(u) + y * sin(u)) * 0.010
				var p2 := rim + (x * cos(v) + y * sin(v)) * 0.010
				_tri(st, [from, p1, p2], c * 0.8, Color(0.05, 0.07, 0.16))
				_tri(st, [p1, p2, rim + out * 0.010 + (x * cos((u + v) * 0.5) + y * sin((u + v) * 0.5)) * 0.026], c * 1.15)

func _thistle(st: SurfaceTool) -> void:
	# thistles gone to white fluff
	var c := Color(0.21, 0.15, 0.075)
	var top := Vector3(r.randfn(0, 0.05), r.randf_range(0.85, 1.1), r.randfn(0, 0.05))
	_stalk(st, Vector3.ZERO, top, 0.0036, c)
	for k in 12:
		var p := top * r.randf_range(0.15, 0.8)
		var a := r.randf() * TAU
		var out := Vector3(cos(a), r.randf_range(-0.2, 0.5), sin(a))
		_tri(st, [p, p + Vector3.UP * 0.03, p + out * r.randf_range(0.08, 0.16)], c * r.randf_range(0.8, 1.3))
	for k in 4:
		var a := k * 2.1 + r.randf()
		var p := top if k == 0 else top * r.randf_range(0.75, 0.9) + Vector3(cos(a), 0.6, sin(a)) * 0.11
		_stalk(st, top * 0.7, p, 0.0022, c)
		_disc(st, p, 0.013, c)
		for q in 26:
			var out := (_any() + Vector3.UP * 0.7).normalized()
			var s := out.cross(_any()).normalized() * 0.0022
			_tri(st, [p, p + out * 0.027 - s, p + out * 0.027 + s], Color(0.62, 0.57, 0.47))

func _rocks() -> void:
	# a few boulders the ice left behind, sunk in the grass
	var kinds: Array = w.rocks.kinds
	for i in 26:
		var a := r.randf() * TAU
		var p := mid + Vector2(cos(a), sin(a)) * sqrt(r.randf()) * 95.0
		if amount.get_pixel(int(p.x - mid.x + SIZE * 0.5), int(p.y - mid.y + SIZE * 0.5)).r < 0.4 or p.distance_to(mid) < 29.0 or _trail(p.x, p.y) < 7.0:
			continue # the middle stays clear: the helicopter lands there
		var mesh: Mesh = kinds[r.randi() % kinds.size()]
		var s := r.randf_range(0.5, 1.5)
		w.rocks.cluster(mesh, p, r.randf() * TAU, s)
