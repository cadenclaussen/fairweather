extends Node3D
## Wren's bed at the camp on the open day (docs/exploring.md, 17): fir boughs on the snow, a piece of canvas, his rolled-up coat for a pillow, and the wool blanket
## from Day 1. This node's space: his eyes are over (0, 0), his feet towards -Z, which is north, and the fire on his left.
## How the blanket lies, over nothing and over him, is worked out by tools/bed/make.py. `over()` puts him under it.

const Timber := preload("res://scripts/timber.gd")
const AT := Vector2(7.92, 1.2) # the flattest place beside the fire
const TOP := 0.115 # as in tools/bed/make.py
const SHELLS := 20
static var frames: Texture2DArray
static var size := Vector3i.ZERO
static var points: PackedFloat32Array # for the checks
var world: Node3D
var night: Node3D # he goes to sleep in it (night.gd)
var wool: MeshInstance3D
var fur: MeshInstance3D
var mats: Array[ShaderMaterial] = []
var leg := 0.0 # his bent leg, stretched out at 1

func _init(w: Node3D) -> void:
	world = w
	# the plane that lies nearest to the snow under it
	var mid := 0.0
	var side := 0.0
	var along := 0.0
	for x: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		for z: float in [0.3, -0.25, -0.8, -1.35, -1.9]:
			var h: float = w.height(AT.x + x, AT.y + z)
			mid += h / 25.0
			side += x * h / 3.125
			along += (z + 0.8) * h / 15.125
	rotation = Vector3(-atan(along), 0.0, atan(side))
	position = Vector3(AT.x, mid + along * 0.8 - 0.008, AT.y)

func _ready() -> void:
	_load()
	_boughs()
	var t := Timber.new(world, 91)
	t.mask = func(_p: Vector3) -> float: return 0.0 # shaken off
	t.mats["cloth"] = t.mats["cloth"].duplicate()
	t.mats["cloth"].set_shader_parameter("colour", Color(0.30, 0.275, 0.225))
	t.sheet("cloth", 44, 84, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 1.02 + t.noise.get_noise_2d(v * 5.0, 3.0) * 0.025
		var z := lerpf(0.44, -1.98, v) + t.noise.get_noise_2d(u * 4.0, 9.0) * 0.03
		var e := minf(0.51 - absf(x), minf(z + 1.98, 0.44 - z))
		return Vector3(x, TOP * smoothstep(-0.03, 0.10, e) - 0.006 + 0.022 + absf(t.noise.get_noise_2d(x * 5.0, z * 7.0)) * 0.012 - 0.022, z), 0.5)
	# the pillow: a folded coat, pressed in where his head lies
	t.wood("roll", "rough_linen", Color(0.25, 0.235, 0.20))
	for part: Array in [[0.60, 0.38, 0.080, 0.0, 31.0], [0.55, 0.33, 0.150, 0.010, 57.0]]: # the lower fold, and the upper one on it
		t.sheet("roll", 56, 40, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * float(part[0])
			var z := (v - 0.5) * float(part[1])
			var e := minf(0.5 - absf(u - 0.5), 1.0) * float(part[0])
			e = minf(e, (0.5 - absf(v - 0.5)) * float(part[1]))
			var r := sqrt(maxf(0.0, 1.0 - pow(1.0 - minf(e / 0.085, 1.0), 2.4)))
			var fold: float = 0.010 * sin(z * 26.0 + 2.2 * sin(x * 7.0 + part[4])) + 0.007 * sin(x * 15.0 - z * 19.0 + part[4]) + t.noise.get_noise_2d(x * 1.5 + part[4], z * 2.0) * 0.014
			var dent := 0.055 * exp(-(x * x) / 0.011 - pow(z + 0.02, 2.0) / 0.022) * float(part[2]) / 0.150
			return Vector3(x + float(part[3]) + t.noise.get_noise_2d(v * 5.0, part[4]) * 0.02, TOP - 0.02 + float(part[2]) * r + fold * r * r * r - dent, 0.20 + z + t.noise.get_noise_2d(u * 5.0, part[4] + 9.0) * 0.02), 0.25)
	t.finish(self)
	wool = _cloth(61, 80, 1)
	fur = _cloth(58, 76, SHELLS)
	lies_empty()
	night = preload("res://scripts/night.gd").new(world, self)
	add_child(night)
	var body := StaticBody3D.new()
	add_child(body)
	Timber.solid(body, Vector3(0, 0.12, -0.78), Vector3(1.0, 0.26, 2.4))

static func _load() -> void:
	if frames:
		return
	var f := FileAccess.open("res://assets/made/bed.bin", FileAccess.READ)
	size = Vector3i(f.get_32(), f.get_32(), f.get_32())
	points = f.get_buffer(size.x * size.y * size.z * 12).to_float32_array()
	var pictures: Array[Image] = []
	for i in size.z:
		pictures.append(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBF, points.slice(i * size.x * size.y * 3, (i + 1) * size.x * size.y * 3).to_byte_array()))
	frames = Texture2DArray.new()
	frames.create_from_images(pictures)

func _cloth(n: int, m: int, layers: int) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.size = Vector2.ONE
	p.subdivide_width = n - 2
	p.subdivide_depth = m - 2
	var c := MeshInstance3D.new()
	c.mesh = p
	c.custom_aabb = AABB(Vector3(-1, -0.2, -2.2), Vector3(2, 1.0, 2.6))
	var first: ShaderMaterial
	var before: ShaderMaterial
	for i in layers:
		var k := ShaderMaterial.new()
		k.shader = load("res://shaders/bedding.gdshader")
		k.set_shader_parameter("frames", frames)
		k.set_shader_parameter("noise_t", world.noise_tex)
		k.set_shader_parameter("weave_n", load("res://assets/textures/curly_teddy_natural/curly_teddy_natural_nor_gl.jpg"))
		k.set_shader_parameter("layer", -1.0 if layers == 1 else i / (layers - 1.0))
		if before:
			before.next_pass = k
		else:
			first = k
		before = k
		mats.append(k)
	c.material_override = first
	add_child(c)
	return c

## Fir boughs, their tips outwards, two layers deep: they keep him off the snow
func _boughs() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7: # one bough: a long piece that droops towards its tip
		for s: float in [-1.0, 0.0, 1.0]:
			var v := i / 6.0
			st.set_uv(Vector2(0.5 + s * 0.46, 0.98 - v * 0.96))
			st.set_normal(Vector3(s * 0.25, 1.0, -0.2 * v).normalized())
			st.add_vertex(Vector3(s * 0.19, 0.020 - absf(s) * 0.022 - 0.045 * v * v, -v * 0.52))
	for i in 6:
		for k in 2:
			var n := i * 3 + k
			for j: int in [n, n + 3, n + 1, n + 1, n + 3, n + 4]:
				st.add_index(j)
	st.generate_tangents()
	var m := StandardMaterial3D.new()
	m.albedo_texture = preload("res://assets/made/fir_spray.png")
	m.albedo_color = Color(0.72, 0.80, 0.72)
	m.roughness = 0.86
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.38
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var all: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for row in 2:
		for k in 62:
			var a := k / 62.0
			var long := 2.10
			var d := a * 2.0 * (1.0 + long)
			var at := Vector3.ZERO
			var out := 0.0
			if d < long:
				at = Vector3(-0.30, 0, 0.30 - d)
				out = PI / 2.0
			elif d < long + 1.0:
				at = Vector3(d - long - 0.5, 0, 0.30 - long + 0.14)
				out = 0.0
			elif d < 2.0 * long + 1.0:
				at = Vector3(0.30, 0, 0.30 - long + (d - long - 1.0))
				out = -PI / 2.0
			else:
				at = Vector3(0.5 - (d - 2.0 * long - 1.0), 0, 0.10)
				out = PI
			var turn := Basis(Vector3.UP, out + rng.randf_range(-0.5, 0.5) + 0.25) * Basis(Vector3.RIGHT, rng.randf_range(-0.10, 0.02)) * Basis(Vector3.BACK, rng.randf_range(-0.25, 0.25))
			all.append(Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.85, 1.25)), at + Vector3(rng.randf_range(-0.05, 0.05), 0.035 + 0.035 * row + rng.randf() * 0.015, rng.randf_range(-0.06, 0.06))))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.mesh.surface_set_material(0, m)
	mm.instance_count = all.size()
	for i in all.size():
		mm.set_instance_transform(i, all[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)

func _show(what: String, to: Variant) -> void:
	for m in mats:
		m.set_shader_parameter(what, to)

func lies_empty() -> void:
	_show("now", 0.0)
	_show("breath", 0.0)
	fur.visible = false

## He lies under it: `breath` from 0 to 1, `stretched` his bent leg, `furs` whether he has any to put over it
func over(breath: float, stretched: float, furs: bool) -> void:
	leg = stretched
	var last := size.z - 1
	_show("now", 1.0 if stretched <= 0.0 else lerpf(3.0, last, stretched) if stretched > 0.06 else 1.0)
	_show("breath", breath)
	fur.visible = furs
