extends Node3D
## One of the three signal fires (docs/exploring.md, 15): logs laid crosswise on a bed of flat stones, brushwood inside, and poles leaning together on
## top. The station's crew built them, for the day their radio would fail. In front is an opening with tinder in it, and a lid of boards against
## the snow. +Z is the way the opening looks. `age` is how many seconds it has burned, -1 before it is lit, and everything it does comes from that.

const Timber := preload("res://scripts/timber.gd")
const Fire := preload("res://scripts/fire.gd")
const Matches := preload("res://scripts/matches.gd")
const DIR := "res://assets/effects/"
const BED := 0.11 # how high the stones are
const R := 0.075 # a log
const STEP := 0.142 # from one course to the next
const HALF := 0.72 # the middles of the outer logs
const LONG := 0.96 # half of a log
const GAP := 0.30 # the logs beside the opening
const SEAT := Vector3(0.080, BED + 0.05, 0.71) # where he lights it
const STONES := 1.62 # how far the stones go
const LID := Vector2(0.60, 0.60)
const BLOCK := Vector3(-0.100, BED + 0.052, 0.800) # the middle of the top of what the matches lie on
const BLOCK_SIZE := Vector3(0.130, 0.075, 0.125)
const HANDLE := 0.0125
const FULL := 58.0 # seconds until all of it burns
const FALLS := 96.0 # when the first pole falls in
# x, height above the bed, z, width, height, first frame, frames a second, and when it begins
const FLAMES := [
	[0.080, 0.00, 0.69, 0.30, 0.46, 0.0, 27.0, 0.3], [-0.10, 0.02, 0.50, 0.42, 0.66, 23.0, 29.0, 4.0], [0.14, 0.02, 0.44, 0.46, 0.74, 41.0, 27.0, 6.0],
	[0.00, 0.20, 0.30, 0.80, 1.30, 12.0, 24.0, 10.0], [-0.34, 0.25, 0.10, 0.85, 1.35, 52.0, 25.0, 15.0], [0.36, 0.25, 0.05, 0.85, 1.40, 33.0, 23.0, 18.0],
	[0.02, 0.60, 0.00, 1.20, 2.20, 7.0, 21.0, 21.0], [-0.42, 0.70, -0.30, 1.05, 1.90, 44.0, 22.0, 26.0], [0.45, 0.70, -0.34, 1.05, 1.95, 19.0, 23.0, 29.0],
	[0.62, 0.35, 0.52, 0.70, 1.20, 28.0, 26.0, 33.0], [-0.62, 0.35, 0.52, 0.70, 1.15, 37.0, 25.0, 35.0], [0.00, 1.15, -0.05, 1.55, 2.90, 3.0, 19.0, 36.0],
	[-0.30, 1.10, 0.20, 1.20, 2.30, 49.0, 20.0, 42.0], [0.32, 1.10, 0.12, 1.20, 2.40, 16.0, 21.0, 45.0]]

var world: Node3D
var which: int # 0 to 2
var seed_: int
var tall: int # courses
var age := -1.0
var led := false # light_fire.gd moves it on, in the scene
var heat := 0.0
var clock := 0.0
var logs := [] # [node, course, its place in the course]
var poles := [] # [node, how it stands, how it lies after it fell (above the top course), when it falls]
var brush := Node3D.new()
var tinder := Node3D.new()
var lid := Node3D.new() # its middle is the handle
var lid_on: Transform3D
var box: Node3D # the matches
var mats: Array[ShaderMaterial] = []
var flames: Array[MeshInstance3D] = []
var smoke: GPUParticles3D
var smoke_mat := ShaderMaterial.new()
var sparks: GPUParticles3D
var burst: GPUParticles3D # when the poles fall in
var light := OmniLight3D.new()
var glow := MeshInstance3D.new() # in the dark it is a point of light across the whole valley
var bare := Decal.new() # wet earth, where the snow has melted
var sounds := {}
var waver := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()

func _init(w: Node3D, i: int, courses: int, stands: bool) -> void:
	world = w
	which = i
	seed_ = 300 + i * 7
	tall = courses
	rng.seed = seed_
	noise.seed = seed_
	noise.frequency = 1.0
	waver.frequency = 1.0
	poles = [] if not stands else [null]

func _ready() -> void:
	var t := Timber.new(world, seed_)
	for q: Array in [["bark", "pine_bark", Color(0.72, 0.66, 0.60), 1.0], ["pale", "rough_wood", Color(0.86, 0.74, 0.58), 1.0], ["board", "rough_wood", Color(0.62, 0.55, 0.47), 1.0], ["end0", "", Color(1.0, 0.92, 0.80), 1.0], ["end1", "", Color(1.12, 1.0, 0.84), 1.0], ["end2", "", Color(0.90, 0.84, 0.76), 1.0], ["end3", "", Color(1.05, 0.95, 0.80), 1.0]]:
		var k := int(String(q[0]).right(1))
		t.mats[q[0]] = _burns(t._rings([[1.1], [-2.0, 0.7], [2.7, -0.4, 1.3], []][k], [0.6, 0.45, 0.5, 0.0][k], k * 7.0) if q[1] == "" else world.tex(q[1], "diffuse"), null if q[1] == "" else world.tex(q[1], "nor_gl"), q[2], q[3])
	var body := StaticBody3D.new()
	add_child(body)
	_stones()
	_crib(t)
	_top(t)
	_inside(t)
	_lid(t)
	_fire()
	Timber.solid(body, Vector3(0, top(1.0) * 0.5, 0), Vector3(LONG * 2.0, top(1.0), LONG * 2.0))
	var round_ := CollisionShape3D.new() # the stones: he walks round them
	var c := CylinderShape3D.new()
	c.radius = STONES - 0.12
	c.height = 1.2
	round_.shape = c
	round_.position.y = 0.4
	body.add_child(round_)
	show_age()

func _burns(colour_t: Texture2D, normal_t: Texture2D, tint: Color, wood: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/pyre.gdshader")
	m.set_shader_parameter("colour_t", colour_t)
	if normal_t:
		m.set_shader_parameter("normal_t", normal_t)
	m.set_shader_parameter("colour", tint)
	m.set_shader_parameter("noise_t", world.noise_tex)
	m.set_shader_parameter("snow_n", world.tex("snow_02", "nor_gl"))
	m.set_shader_parameter("seat", to_global(SEAT))
	m.set_shader_parameter("wood", wood)
	mats.append(m)
	return m

# ---------- what it is made of

## The bed: flat stones side by side, with their tops level
func _stones() -> void:
	var lots := {}
	var laid: Array[Vector3] = []
	var go := 0
	while go < 4200:
		go += 1
		var edge := go < 500
		var r := rng.randf_range(STONES - 0.30, STONES - 0.16) if edge else sqrt(rng.randf()) * (STONES - 0.40)
		var c := Vector2.from_angle(rng.randf() * TAU) * r
		var size := rng.randf_range(0.40, 0.56) if edge else rng.randf_range(0.26, 0.50)
		if laid.any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(c) < (o.z + size) * 0.35):
			continue
		laid.append(Vector3(c.x, c.y, size))
		var mesh: Mesh = world.rocks.kinds[rng.randi() % world.rocks.kinds.size()]
		var bb := mesh.get_aabb()
		var s := size / maxf(bb.size.x, bb.size.z)
		var flat := 0.24 / (bb.size.y * s) # thick slabs, most of them under the snow
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * flat, s))
		var top_ := BED + rng.randf_range(-0.035, -0.005) - (0.02 if edge else 0.0)
		if not lots.has(mesh):
			lots[mesh] = []
		lots[mesh].append(Transform3D(b, Vector3(c.x, top_ - 0.12, c.y) - b * bb.get_center()))
	var skins := {}
	for mesh: Mesh in lots:
		var from: BaseMaterial3D = mesh.surface_get_material(0) as BaseMaterial3D
		if not from: # whitened already
			var w: ShaderMaterial = mesh.surface_get_material(0)
			if not skins.has(w):
				skins[w] = _burns(w.get_shader_parameter("colour_t"), w.get_shader_parameter("normal_t"), w.get_shader_parameter("colour"), 0.0)
		elif not skins.has(from):
			skins[from] = _burns(from.albedo_texture, from.normal_texture, from.albedo_color, 0.0)
		for q: Transform3D in lots[mesh]:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.transform = q
			mi.material_override = skins[mesh.surface_get_material(0)]
			mi.visibility_range_end = 120.0
			add_child(mi)

## A log lying along Z round zero, in a node of its own
func _log(t: Timber, key: String, half: float, r: float, crooked := 0.5) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	t.rod(key, Vector3(0, 0, -half), Vector3(0, 0, half), r, r * rng.randf_range(0.88, 0.98), 20, crooked, "end%d" % rng.randi_range(0, 3))
	t.finish(n).visibility_range_end = 700.0
	return n

func _crib(t: Timber) -> void:
	for k in tall:
		var along_x := k % 2 == 0
		var at := [-HALF, HALF]
		if k in [1, 3]:
			at = [-HALF, -GAP, GAP, HALF]
		elif k > 3:
			at = [-HALF, rng.randf_range(-0.08, 0.08), HALF]
		for o: float in at:
			var front := along_x and o > 0.5
			for side: float in ([-1.0, 1.0] if front and k < 4 else [0.0]): # cut in two, for the opening
				var half := LONG * rng.randf_range(0.97, 1.05)
				var mid := 0.0
				if side:
					var inner := GAP - R - 0.010
					half = (LONG * rng.randf_range(0.98, 1.05) - inner) * 0.5
					mid = side * (inner + half)
				var n := _log(t, "bark", half, R * rng.randf_range(0.93, 1.03))
				var off := o + rng.randf_range(-0.012, 0.012)
				n.rotation = Vector3(0, (PI / 2.0 if along_x else 0.0) + rng.randf_range(-0.03, 0.03) + (PI if rng.randf() < 0.5 else 0.0), 0)
				n.position = Vector3(mid, 0, off) if along_x else Vector3(off, 0, 0)
				logs.append([n, k])

## How high the top of the logs is when each is this thick
func top(thin: float) -> float:
	return BED + tall * STEP * thin

## Poles that lean together over the top course, tied where they cross
func _top(t: Timber) -> void:
	if poles.is_empty():
		return
	poles.clear()
	const MANY := 10
	var tip := Vector3(0.03, 1.55, -0.02)
	for i in MANY:
		var a := TAU * (i + 0.5) / MANY + rng.randf_range(-0.08, 0.08)
		var d := Vector2.from_angle(a)
		var foot := d * minf((HALF + 0.02) / maxf(absf(d.x), absf(d.y)), 0.92)
		var side := d.orthogonal() * 0.045 # each passes beside the others
		var f := Vector3(foot.x, 0.02, foot.y)
		var past := (Vector3(tip.x + side.x, tip.y, tip.z + side.y) - f)
		var long := past.length() + rng.randf_range(0.18, 0.42)
		var r := rng.randf_range(0.030, 0.040)
		var n := _log(t, "bark", long * 0.5, r, 1.0)
		var way := past.normalized()
		var stands := Transform3D(Basis.looking_at(-way, Vector3(d.x, 0, d.y)), f + way * long * 0.5)
		# how it lies when it has fallen in: across the top course, some on others
		var turn := a + rng.randf_range(-0.5, 0.5)
		var flat := Vector3(cos(turn), 0, sin(turn))
		var lies := Transform3D(Basis.looking_at(flat, Vector3.UP) * Basis(Vector3.BACK, rng.randf()), Vector3(d.x * 0.22, r + 0.055 * (i % 4), d.y * 0.22))
		poles.append([n, stands, lies, FALLS + (0.0 if i < 1 else 0.35 + 0.22 * ((i * 7) % MANY) + (5.0 if i > 6 else 0.0))])
	for k in 5: # the cord
		var a := k * TAU / 5.0
		for j in 6:
			var p := func(w: float) -> Vector3: return Vector3(tip.x + cos(w) * 0.088, tip.y + 0.012 * k - 0.05 + 0.004 * w, tip.z + sin(w) * 0.088)
			t.rod("cord", p.call(a + j * TAU / 6.0), p.call(a + (j + 1) * TAU / 6.0), 0.0052, -1.0, 5, 0.0, "")
	var cord := t.finish(self)
	cord.name = "cord"

## Brushwood that fills it, and in the opening split sticks, curls of birch bark and the matches
func _inside(t: Timber) -> void:
	add_child(brush)
	var kinds: Array = world.meshes("res://assets/models/dry_branches_medium_01/dry_branches_medium_01.gltf")
	var from: Material = kinds[0].surface_get_material(0)
	var dry := _burns(from.albedo_texture if from is BaseMaterial3D else from.get_shader_parameter("colour_t"), from.normal_texture if from is BaseMaterial3D else from.get_shader_parameter("normal_t"), Color(1.0, 0.92, 0.82), 1.0)
	var high := top(1.0) - BED
	const STICKS := 84
	for i in STICKS:
		var up := float(i) / STICKS
		var y := BED + 0.05 + up * (high + (0.30 if poles.size() else -0.04))
		var a := i * 2.4 + rng.randf_range(-0.4, 0.4)
		var way := Vector3(cos(a), rng.randf_range(-0.18, 0.30), sin(a)).normalized()
		var half := rng.randf_range(0.42, 0.58)
		var mid := Vector3(rng.randf_range(-0.14, 0.14), y, rng.randf_range(-0.16, 0.10))
		if y < BED + 0.60: # room for the tinder
			mid.z -= 0.26
			half = minf(half, 0.42)
			way = Vector3(way.x, way.y * 0.5, way.z * 0.45).normalized()
		if y > top(1.0) - 0.1:
			half *= 0.72
		var mi := MeshInstance3D.new()
		mi.mesh = kinds[i % kinds.size()]
		mi.material_override = dry
		var bb := mi.mesh.get_aabb()
		var thick := rng.randf_range(0.050, 0.085) / minf(bb.size.x, bb.size.y)
		var b := Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, rng.randf() * TAU) * Basis.from_scale(Vector3(thick, thick, half * 2.0 / bb.size.z))
		mi.transform = Transform3D(b, mid - b * bb.get_center())
		mi.visibility_range_end = 220.0
		brush.add_child(mi)
	add_child(tinder)
	# old needles and bark under it, between the stones
	t.mats["litter"] = _burns(world.tex("leaves_forest_ground", "diffuse"), world.tex("leaves_forest_ground", "nor_gl"), Color(0.40, 0.39, 0.38), 1.0)
	t.sheet("litter", 22, 26, func(u: float, v: float) -> Vector3:
		var p := Vector2(u * 2.0 - 1.0, v * 2.0 - 1.0)
		var far := p.length()
		return Vector3(p.x * 0.36, BED - 0.030 - 0.075 * far * far * far + 0.018 * noise.get_noise_2d(p.x * 6.0, p.y * 6.0), 0.60 + p.y * 0.46), 0.7)
	t.mask = func(_p: Vector3) -> float: return 0.0
	for i in 26: # split kindling, leaning together
		var x := rng.randf_range(-0.17, 0.17)
		var a := Vector3(x, BED + 0.012 + 0.006 * (i % 3), rng.randf_range(0.46, 0.66))
		var b := Vector3(x * 0.3 + rng.randf_range(-0.10, 0.10), BED + rng.randf_range(0.20, 0.36), rng.randf_range(0.22, 0.40))
		if i % 4 == 0: # and some lying
			a = Vector3(-0.17 + rng.randf() * 0.04, BED + 0.02 + 0.010 * (i / 4), 0.50 + rng.randf_range(-0.04, 0.12))
			b = a + Vector3(0.33, rng.randf_range(-0.004, 0.02), rng.randf_range(-0.05, 0.05))
		t.board("pale", a, b, Vector3(rng.randf_range(-0.4, 0.4), 1, 0.3).normalized(), rng.randf_range(0.010, 0.018), rng.randf_range(0.007, 0.012), 0.6)
	t.block("pale", BLOCK - Vector3(0, BLOCK_SIZE.y * 0.5, 0), BLOCK_SIZE)
	t.finish(tinder)
	var birch := _burns(world.tex("rough_wood", "diffuse"), world.tex("rough_wood", "nor_gl"), Color(1.35, 1.24, 1.08), 1.0)
	var curl := _burns(world.tex("rough_wood", "diffuse"), null, Color(1.05, 0.62, 0.36), 1.0)
	t.mats["birch"] = birch
	t.mats["curl"] = curl
	for i in 7: # bark that has rolled itself up, pale outside and brown inside
		var mid := Vector3(SEAT.x + rng.randf_range(-0.06, 0.07), BED + 0.020 + 0.016 * (i % 3), SEAT.z + rng.randf_range(-0.05, 0.05))
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2))
		var r := rng.randf_range(0.013, 0.021)
		var half := rng.randf_range(0.035, 0.065)
		var rounds := rng.randf_range(4.2, 6.6)
		for face: float in [0.0, 1.0]:
			t.sheet("birch" if face == 0.0 else "curl", 6, 22, func(u: float, v: float) -> Vector3:
				var w := v * rounds
				var rr := r * (1.0 - 0.36 * v) - face * 0.0009
				return mid + turn * Vector3((u * 2.0 - 1.0) * half * (1.0 + 0.10 * sin(w * 2.0 + i)), cos(w) * rr, sin(w) * rr), 0.4)
	var bark := t.finish(tinder)
	for m: ShaderMaterial in [birch, curl]:
		m.shader = _both_sides()
	bark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static var both: Shader
static func _both_sides() -> Shader:
	if not both:
		both = Shader.new()
		both.code = preload("res://shaders/pyre.gdshader").code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;").replace('#include "', '#include "res://shaders/')
	return both

## Boards on two battens with a stick for a handle. It leans against the opening, and its space begins at the handle: X along it, Z out of the boards.
func _lid(t: Timber) -> void:
	add_child(lid)
	t.mats["planks"] = _plank() # without snow: it would grow on the boards as he lays them down
	const Z := -0.052
	var x := -LID.x * 0.5
	for i in 4:
		var wide := LID.x / 4.0
		t.board("planks", Vector3(x + wide * 0.5, -LID.y * 0.5 + rng.randf_range(-0.012, 0.012), Z), Vector3(x + wide * 0.5, LID.y * 0.5 + rng.randf_range(-0.012, 0.012), Z), Vector3.BACK, wide - 0.004, 0.018, 1.0)
		x += wide
	for y: float in [-0.19, 0.19]:
		t.board("planks", Vector3(-LID.x * 0.46, y, Z + 0.018), Vector3(LID.x * 0.46, y, Z + 0.018), Vector3.BACK, 0.060, 0.018, 1.0)
	t.rod("pole", Vector3(-0.115, 0, 0), Vector3(0.115, 0, 0), HANDLE, HANDLE * 0.94, 10, 0.3)
	for s: float in [-0.095, 0.095]: # two blocks hold it off the boards
		t.board("planks", Vector3(s, -0.035, -0.027), Vector3(s, 0.035, -0.027), Vector3.BACK, 0.026, 0.034, 0.3)
	t.finish(lid)
	# its foot on the stones, its head against the ends of the logs
	var lean := 0.20
	var foot := Vector3(0.0, BED - 0.008, LONG * 1.05 + 0.028 + LID.y * sin(lean))
	var turn := Basis(Vector3.RIGHT, -lean)
	lid_on = Transform3D(turn, foot + turn * Vector3(0, LID.y * 0.5 + 0.006, -Z + 0.009))
	lid.transform = lid_on
	box = Matches.box()
	add_child(box)
	box.transform = box_lies()

func _plank() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = world.tex("rough_wood", "diffuse")
	m.albedo_color = Color(1.45, 1.32, 1.16)
	m.normal_enabled = true
	m.normal_texture = world.tex("rough_wood", "nor_gl")
	m.roughness = 0.9
	return m

## The matchbox stands on its long side on a block at the left of the tinder, the label towards him and the open end to the right
func box_lies() -> Transform3D:
	var b := Basis(Vector3.UP, 0.10) * Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)
	return Transform3D(b, Vector3(-0.095, BLOCK.y + 0.0295, 0.832) - b.y * 0.010)

## And one loose match along its top, with its end out to the right
func match_lies() -> Transform3D:
	var b := box_lies()
	var y := (-b.basis.z + b.basis.x * 0.05).normalized()
	var x := Vector3(0.20, 0.25, 0.95)
	x = (x - y * x.dot(y)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), b * Vector3(0.0275 + Matches.MATCH, 0.010, 0.071))

# ---------- how it burns

func _flame(f: Array, i: int) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/pyre_flame.gdshader")
	m.set_shader_parameter("sheet", load(DIR + "flame.webp"))
	m.set_shader_parameter("start", f[5])
	m.set_shader_parameter("speed", f[6])
	m.set_shader_parameter("flip", 1.0 if i % 2 == 0 else -1.0)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.center_offset = Vector3(0, 0.44, 0)
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	return mi

func _fire() -> void:
	for i in FLAMES.size():
		var mi := _flame(FLAMES[i], i)
		add_child(mi)
		flames.append(mi)
	light.light_color = Color("ff9240")
	light.omni_range = 34.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = true
	light.shadow_blur = 2.5
	light.light_volumetric_fog_energy = 0.6
	light.distance_fade_enabled = true
	light.distance_fade_begin = 260.0
	light.distance_fade_shadow = 90.0
	light.distance_fade_length = 60.0
	add_child(light)
	var im := Image.create(256, 256, true, Image.FORMAT_RGBA8)
	var earth: Image = world.tex("forest_floor", "diffuse").get_image()
	if earth.is_compressed():
		earth.decompress()
	earth.resize(256, 256)
	for y in 256:
		for x in 256:
			var p := Vector2(x - 127.5, y - 127.5) / 127.5
			var edge := p.length() + noise.get_noise_2d(p.x * 3.0, p.y * 3.0) * 0.16 + noise.get_noise_2d(p.x * 11.0, p.y * 11.0) * 0.07
			var c := earth.get_pixel(x, y).darkened(0.45)
			c.a = smoothstep(0.86, 0.70, edge)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	bare.texture_albedo = ImageTexture.create_from_image(im)
	bare.size = Vector3(1, 0.5, 1)
	bare.cull_mask = 1
	for m: MeshInstance3D in lid.find_children("*", "MeshInstance3D", true, false):
		m.layers = 2 # not on the lid, which lies there
	bare.upper_fade = 0.6
	bare.lower_fade = 0.6
	bare.normal_fade = 0.3
	bare.distance_fade_enabled = true
	bare.distance_fade_begin = 90.0
	add_child(bare)
	var gq := QuadMesh.new()
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/flare.gdshader")
	gm.set_shader_parameter("least", 0.040)
	gm.set_shader_parameter("tint", Vector3(1.0, 0.42, 0.10))
	gq.material = gm
	glow.mesh = gq
	glow.extra_cull_margin = 40.0
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	_smoke()
	sparks = _sparks(110, 3.4, 0.45, 1.6, 4.2)
	burst = _sparks(170, 3.2, 0.60, 2.2, 6.5)
	burst.one_shot = true
	burst.explosiveness = 0.85
	burst.emitting = false

func _sparks(many: int, life: float, wide: float, slow: float, fast: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = many
	p.lifetime = life
	p.randomness = 0.8
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 18, 16))
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 20.0
	m.initial_velocity_min = slow
	m.initial_velocity_max = fast
	m.gravity = _local(Vector3(0.55, 0.20, 0.12))
	m.damping_min = 0.2
	m.damping_max = 0.8
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.6
	m.turbulence_noise_scale = 2.0
	m.turbulence_influence_min = 0.05
	m.turbulence_influence_max = 0.18
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = wide
	m.lifetime_randomness = 0.6
	m.scale_min = 0.6
	m.scale_max = 1.5
	m.scale_curve = Fire._curve([Vector2(0, 1), Vector2(0.7, 0.8), Vector2(1, 0)])
	m.color_ramp = Fire._ramp([[0.0, Color(7.0, 3.6, 1.0)], [0.35, Color(5.0, 1.5, 0.2)], [0.8, Color(1.6, 0.2, 0.02)], [1.0, Color(0.2, 0.01, 0.0)]])
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.024)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.vertex_color_use_as_albedo = true
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.disable_fog = true
	q.material = s
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func _local(v: Vector3) -> Vector3:
	return global_basis.inverse() * v

const RISES := 46.0 # seconds that the smoke lives

## The column: it climbs well over a hundred metres and bends to the east, so that it can be seen from the whole valley
func _smoke() -> void:
	smoke = GPUParticles3D.new()
	smoke.amount = 230
	smoke.lifetime = RISES
	smoke.emitting = false
	smoke.position.y = 1.0
	smoke.visibility_aabb = AABB(Vector3(-130, -5, -130), Vector3(260, 240, 260))
	smoke.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 3.2
	m.initial_velocity_min = 3.3
	m.initial_velocity_max = 4.1
	m.gravity = _local(Vector3(0.052, -0.012, 0.014)) # the wind comes from the west
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.45
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -5.0
	m.angular_velocity_max = 5.0
	m.anim_offset_max = 1.0
	m.scale_curve = Fire._curve([Vector2(0, 0.055), Vector2(0.10, 0.15), Vector2(0.4, 0.42), Vector2(1, 1.0)])
	m.scale_min = 24.0
	m.scale_max = 34.0
	m.color_ramp = Fire._ramp([[0.0, Color(0.42, 0.40, 0.38, 0.0)], [0.012, Color(0.42, 0.40, 0.38, 0.80)], [0.10, Color(0.52, 0.51, 0.51, 0.90)], [0.45, Color(0.60, 0.60, 0.61, 0.78)], [0.80, Color(0.68, 0.68, 0.70, 0.52)], [1.0, Color(0.74, 0.74, 0.76, 0.0)]])
	smoke.process_material = m
	smoke_mat.shader = preload("res://shaders/pyre_smoke.gdshader")
	smoke_mat.set_shader_parameter("sheet", load(DIR + "smoke.webp"))
	var q := QuadMesh.new()
	q.material = smoke_mat
	smoke.draw_pass_1 = q
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)

## How strongly it burns after so many seconds: it catches, burns high for eight minutes, sinks, and smokes on as a heap of coals
static func strength(s: float) -> float:
	if s < 0.0:
		return 0.0
	const LINE := [[0.0, 0.015], [8.0, 0.08], [22.0, 0.32], [40.0, 0.74], [FULL, 1.0], [480.0, 1.0], [900.0, 0.62], [1500.0, 0.34], [2700.0, 0.20]]
	for i in LINE.size() - 1:
		if s < LINE[i + 1][0]:
			return lerpf(LINE[i][1], LINE[i + 1][1], (s - LINE[i][0]) / (LINE[i + 1][0] - LINE[i][0]))
	return LINE[-1][1]

## How thick the logs still are
static func thin(s: float) -> float:
	return lerpf(1.0, 0.42, smoothstep(90.0, 1700.0, s))

## Puts everything where it is after `age` seconds
func show_age() -> void:
	heat = strength(age)
	var lit := age >= 0.0
	var part := thin(age)
	for l: Array in logs:
		var n: Node3D = l[0]
		n.position.y = BED + (l[1] + 0.5) * STEP * part
		n.scale = Vector3(part, part, lerpf(0.90, 1.0, part))
	var up := top(part)
	for p: Array in poles:
		var stands: Transform3D = p[1]
		var lies: Transform3D = p[2]
		var falls := clampf((age - p[3]) / 0.75, 0.0, 1.0)
		var u := falls * falls
		var hop := 0.0 if falls < 1.0 else 0.05 * absf(sin((age - p[3] - 0.75) * 9.0)) * exp(-(age - p[3] - 0.75) * 7.0)
		var k := maxf(0.25, lerpf(1.0, 0.30, smoothstep(200.0, 700.0, age)))
		var g := Transform3D(Basis(stands.basis.get_rotation_quaternion().slerp(lies.basis.get_rotation_quaternion(), u)), stands.origin.lerp(lies.origin * Vector3(1, k, 1), u))
		g.origin.y += up + hop
		p[0].transform = g * Transform3D(Basis.from_scale(Vector3(k, k, 1.0)), Vector3.ZERO)
		p[0].visible = age < 760.0
	if has_node("cord"):
		get_node("cord").position.y = up
		get_node("cord").visible = age < FALLS - 20.0
	# the brushwood is eaten first
	var left := 1.0 - smoothstep(50.0, 210.0, age)
	brush.visible = left > 0.03
	brush.scale = Vector3(1.0, maxf(left, 0.05), 1.0)
	brush.position.y = BED * (1.0 - brush.scale.y)
	tinder.visible = age < 40.0
	for m in mats:
		m.set_shader_parameter("burnt", 0.0 if not lit else 0.16 + 3.4 * smoothstep(2.0, FULL + 6.0, age))
		m.set_shader_parameter("melt", 0.0 if not lit else 0.25 + 4.2 * smoothstep(0.0, FULL, age))
		m.set_shader_parameter("heat", smoothstep(0.02, 0.9, heat) if lit else 0.0)
		m.set_shader_parameter("ash", smoothstep(200.0, 900.0, age))
	for i in flames.size():
		var f: Array = FLAMES[i]
		var grows := smoothstep(f[7], f[7] + 9.0 + 0.12 * f[7], age) if lit else 0.0
		var dies := smoothstep(0.30 if i < 3 else 0.28 + 0.045 * i, 1.0, heat) if age > FULL else 1.0
		var k := grows * lerpf(0.30, 1.0, dies)
		flames[i].visible = k > 0.01 and (age < FULL or dies > 0.02)
		flames[i].scale = Vector3(f[3] * lerpf(0.22, 1.0, k), f[4] * lerpf(0.13, 1.0, k), 1.0)
		flames[i].position = Vector3(f[0], BED + f[1] * lerpf(0.45, 1.0, part), f[2])
		(flames[i].material_override as ShaderMaterial).set_shader_parameter("heat", smoothstep(0.0, 0.12, k))
	light.visible = lit
	if not lit:
		glow.hide()
	bare.visible = age > 12.0
	var wide := 2.0 + 4.6 * smoothstep(12.0, 420.0, age)
	bare.size = Vector3(wide, 0.5, wide)
	bare.albedo_mix = smoothstep(12.0, 60.0, age)
	smoke.emitting = age > 3.0 # never fewer puffs with amount_ratio: that leaves a gap in the column
	smoke_mat.set_shader_parameter("amount", lerpf(0.75, 1.0, smoothstep(0.02, 0.4, heat)) * (1.0 - 0.35 * smoothstep(900.0, 2700.0, age)))
	sparks.emitting = heat > 0.25
	sparks.amount_ratio = clampf(heat, 0.05, 1.0)
	sparks.position.y = up * 0.7
	burst.position.y = up
	light.position = Vector3(0.0, 0.5 + up * 1.15 * smoothstep(0.05, 0.6, heat), 0.55 * (1.0 - smoothstep(0.05, 0.5, heat)))

## It has been burning for a while when he comes back to the valley
func been(seconds: float) -> void:
	age = seconds
	smoke.preprocess = minf(seconds, RISES)
	smoke.restart()
	show_age()

func _process(dt: float) -> void:
	if age >= 0.0 and not led:
		go_on(dt)

func go_on(dt: float) -> void:
	var before := age
	age += dt
	clock += dt
	show_age()
	for p: Array in poles:
		if before < p[3] + 0.7 and age >= p[3] + 0.7:
			if not burst.emitting:
				burst.restart()
				burst.emitting = true
			_sound("wood", 5.0, Vector3(0, top(1.0), 0))
			_sound("flare", 2.0, Vector3(0, top(1.0), 0))
	flicker()
	_hear()

func flicker() -> void:
	var swell := waver.get_noise_1d(clock * 1.1)
	var flutter := waver.get_noise_1d(100.0 + clock * 6.0)
	var gust := Vector2(0.17 + 0.16 * swell, 0.04 + 0.08 * waver.get_noise_1d(300.0 + clock * 0.8))
	for f in flames:
		var m := f.material_override as ShaderMaterial
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("power", 1.05 / world.env.tonemap_exposure)
		m.set_shader_parameter("wind", gust)
	for m in mats + [smoke_mat]:
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("foot", global_position)
	light.light_energy = lerpf(26.0, 8.0, smoothstep(-5.0, 12.0, world.evening.height())) * smoothstep(0.0, 1.0, heat) * (1.0 + swell * 0.24 + flutter * 0.16) + 0.10 * smoothstep(0.0, 3.0, age)
	var far: float = global_position.distance_to(get_viewport().get_camera_3d().global_position) if get_viewport().get_camera_3d() else 0.0
	glow.visible = far > 90.0 and heat > 0.05
	glow.position.y = top(thin(age)) + 1.2
	if glow.visible:
		var dark := 1.0 - smoothstep(-8.0, 6.0, world.evening.height())
		(glow.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("bright", lerpf(0.10, 0.75, dark) * smoothstep(0.0, 0.7, heat) * smoothstep(90.0, 260.0, far) * (1.0 + 0.25 * swell + 0.15 * flutter) / world.env.tonemap_exposure)
	light.light_color = Color("ff7a2c").lerp(Color("ff9647"), clampf(heat + swell * 0.4, 0.0, 1.0))

## The same flames as the camp fire, deeper, louder and heard from further
func _hear() -> void:
	if not world.sound:
		return
	if sounds.is_empty():
		for q: Array in [["fire", 7.0, 160.0, 0.82], ["crackle", 5.0, 110.0, 0.92]]:
			var p: AudioStreamPlayer3D = world.sound._place(q[1], q[2])
			var s: AudioStreamOggVorbis = load("res://assets/sound/%s.ogg" % q[0]).duplicate()
			s.loop = true
			p.stream = s
			p.pitch_scale = q[3]
			p.position.y = 1.0
			add_child(p)
			p.play(rng.randf() * 10.0)
			sounds[q[0]] = p
	sounds.fire.volume_linear = maxf(0.001, 0.95 * smoothstep(0.08, 1.0, heat))
	sounds.crackle.volume_linear = maxf(0.001, 0.80 * smoothstep(0.0, 0.5, heat))

func _sound(n: String, louder: float, at: Vector3) -> void:
	if world.sound:
		world.sound.play(n, to_global(at), louder)

## How much of its warmth reaches this place, from 0 to 1. It is far bigger than the camp fire, so it warms from further.
func warmth(at: Vector3) -> float:
	return smoothstep(0.05, 0.45, heat) * (1.0 - smoothstep(5.0, 11.0, Vector2(at.x - global_position.x, at.z - global_position.z).length()))
