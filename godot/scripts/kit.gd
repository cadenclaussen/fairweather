extends Node3D
## The cargo, open at last (docs/story.md): the case with the water testing equipment that Ines asked for. It stands on its own zero,
## its front is +Z and its lid stands open at the back. `bottles` stand in the foam.

const Bottle := preload("res://scripts/bottle.gd")
const W := 0.42
const D := 0.30
const H := 0.130
const FOAM := 0.104
const SLOTS := [Vector2(-0.138, 0.068), Vector2(-0.046, 0.068), Vector2(0.046, 0.068), Vector2(0.138, 0.068)]
const LOW := 0.018 # how high the bottles stand over the bottom
var bottles: Array[Node3D] = []

func _init() -> void:
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color(0.105, 0.125, 0.115)
	shell.roughness = 0.62
	shell.normal_enabled = true
	shell.normal_scale = 0.35
	shell.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	shell.uv1_triplanar = true
	shell.uv1_scale = Vector3.ONE * 9.0
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color(0.050, 0.052, 0.056)
	foam.roughness = 1.0
	foam.normal_enabled = true
	foam.normal_scale = 0.7
	foam.normal_texture = load("res://assets/textures/curly_teddy_natural/curly_teddy_natural_nor_gl.jpg")
	foam.uv1_triplanar = true
	foam.uv1_scale = Vector3.ONE * 14.0
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.52, 0.53, 0.54)
	steel.metallic = 0.9
	steel.roughness = 0.35
	# the lower half: up the outside, over the rim and down the inside, with a rib all round
	_loft(self, shell, [[0, 0.012, 0.02], [0.004, 0.003, 0.022], [0.012, 0, 0.024], [0.060, 0, 0.024], [0.063, -0.004, 0.026], [0.073, -0.004, 0.026], [0.076, 0, 0.024], [0.116, 0, 0.024], [0.118, -0.006, 0.028], [H - 0.002, -0.006, 0.028], [H, -0.004, 0.027], [H, 0.005, 0.018], [H - 0.004, 0.007, 0.017], [0.02, 0.008, 0.016]], W, D)
	_loft(self, foam, [[FOAM - 0.02, 0.0075, 0.016], [FOAM - 0.002, 0.0075, 0.016], [FOAM, 0.010, 0.016], [FOAM, 0.14, 0.004]], W, D)
	var hole := StandardMaterial3D.new()
	hole.albedo_color = Color(0.008, 0.008, 0.009)
	hole.roughness = 1.0
	for q: Vector2 in SLOTS:
		_disc(hole, Vector3(q.x, FOAM + 0.0006, q.y), 0.0385)
		var b := Bottle.new()
		b.position = Vector3(q.x, LOW, q.y)
		add_child(b)
		bottles.append(b)
	# the meter, with its small screen, and a row of glass tubes in their holes
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(0.72, 0.50, 0.06)
	yellow.roughness = 0.5
	var meter := Node3D.new()
	add_child(meter)
	meter.position = Vector3(-0.100, FOAM - 0.010, -0.070)
	_loft(meter, yellow, [[0, 0, 0.012], [0.024, 0, 0.012], [0.030, 0.004, 0.010], [0.031, 0.030, 0.002]], 0.155, 0.078)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.045, 0.060, 0.050)
	dark.roughness = 0.12
	_loft(meter, dark, [[0.0305, 0, 0.004], [0.0318, 0.001, 0.004], [0.0318, 0.018, 0.001]], 0.074, 0.048, Vector3(-0.028, 0, 0))
	for i in 3:
		_loft(meter, hole, [[0.030, 0, 0.004], [0.0336, 0.0006, 0.004], [0.0340, 0.005, 0.001]], 0.015, 0.012, Vector3(0.038, 0, -0.022 + i * 0.022))
	var tube := ShaderMaterial.new()
	tube.shader = preload("res://shaders/bottle.gdshader")
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.50, 0.07, 0.05)
	red.roughness = 0.5
	const Finds := preload("res://scripts/finds.gd")
	for i in 6:
		var t := Node3D.new()
		t.position = Vector3(0.030 + i * 0.029, FOAM, -0.072)
		add_child(t)
		_disc(hole, t.position + Vector3.UP * 0.0006, 0.0100)
		Finds.turned(t, tube, [[-0.002, 0.0080, 0.0080], [0.022, 0.0080, 0.0080]], 16)
		Finds.turned(t, red, [[0.021, 0.0080, 0.0080], [0.021, 0.0094, 0.0094], [0.037, 0.0090, 0.0090], [0.038, 0.0080, 0.0080], [0.038, 0.0001, 0.0001]], 16)
	# the lid, leaning back a little on its hinges
	var lid := Node3D.new()
	add_child(lid)
	lid.position = Vector3(0, H + 0.002, -D * 0.5 - 0.004)
	lid.rotation.x = deg_to_rad(-106.0)
	var top := Node3D.new() # the lid as it lies when it is shut
	lid.add_child(top)
	top.position.z = D * 0.5 + 0.004
	_loft(top, shell, [[0.0, 0.007, 0.017], [0.0, -0.005, 0.027], [0.002, -0.006, 0.028], [0.012, -0.006, 0.028], [0.014, 0, 0.024], [0.078, 0, 0.024], [0.087, 0.003, 0.022], [0.092, 0.012, 0.018], [0.092, 0.130, 0.002]], W, D)
	_loft(top, foam, [[0.0, 0.007, 0.017], [0.030, 0.012, 0.016], [0.030, 0.14, 0.002]], W, D, Vector3.ZERO, true)
	var says := StandardMaterial3D.new()
	says.albedo_texture = load("res://assets/textures/kit_label.png")
	says.roughness = 0.7
	var plate := QuadMesh.new()
	plate.size = Vector2(0.21, 0.07)
	for q: Array in [[top, Vector3(0, 0.0925, 0.02), Vector3(-PI / 2, 0, 0)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = plate
		mi.material_override = says
		mi.position = q[1]
		mi.rotation = q[2]
		(q[0] as Node3D).add_child(mi)
	# the handle, and two catches that hang open
	for x: float in [-0.125, 0.125]:
		_loft(self, steel, [[0, 0, 0.002], [0.034, 0, 0.002], [0.036, 0.002, 0.002], [0.036, 0.012, 0.0005]], 0.034, 0.006, Vector3(x, H - 0.058, D * 0.5 + 0.007))
	for x: float in [-0.055, 0.055]:
		_loft(self, shell, [[0, 0.002, 0.004], [0.002, 0, 0.004], [0.026, 0, 0.004], [0.028, 0.002, 0.004], [0.028, 0.010, 0.001]], 0.018, 0.024, Vector3(x, H - 0.066, D * 0.5 + 0.010))
	var grip := Node3D.new()
	add_child(grip)
	grip.position = Vector3(0, H - 0.052, D * 0.5 + 0.024)
	grip.rotation.z = PI / 2
	Finds.turned(grip, shell, [[-0.064, 0.0001, 0.0001], [-0.064, 0.008, 0.008], [-0.058, 0.0095, 0.0095], [0.058, 0.0095, 0.0095], [0.064, 0.008, 0.008], [0.064, 0.0001, 0.0001]], 18)

func _disc(m: Material, at: Vector3, r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 32:
		for a: float in [-1.0, k * TAU / 32, (k + 1) * TAU / 32]:
			st.set_normal(Vector3.UP)
			st.add_vertex(at + (Vector3.ZERO if a < 0.0 else Vector3(cos(a), 0, sin(a)) * r))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)

## Rounded rectangles over each other, closed at the end: each row is [height, how much smaller than w x d on every side, how round its corners are]
static func _loft(on: Node3D, m: Material, rows: Array, w: float, d: float, at := Vector3.ZERO, inside := false) -> void:
	const CORNER := 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := []
	for r: Array in rows:
		var ring := []
		var x: float = w * 0.5 - r[1]
		var z: float = d * 0.5 - r[1]
		var c := minf(r[2], minf(x, z) * 0.98)
		for q in 4:
			var mid := Vector2([x - c, -(x - c), -(x - c), x - c][q], [z - c, z - c, -(z - c), -(z - c)][q])
			for k in CORNER + 1:
				var a := (q + k / float(CORNER)) * PI / 2
				ring.append(Vector3(mid.x + cos(a) * c, r[0], mid.y + sin(a) * c) + at)
		ring.append(ring[0])
		v.append(ring)
	var many: int = v[0].size() - 1
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		for p: Vector3 in ([a, c, b] if inside else [a, b, c]):
			st.add_vertex(p)
	for i in rows.size() - 1:
		# edges stay sharp enough to catch the light, corners are round
		st.set_smooth_group(i)
		for k in many:
			tri.call(v[i][k], v[i][k + 1], v[i + 1][k])
			tri.call(v[i][k + 1], v[i + 1][k + 1], v[i + 1][k])
	st.set_smooth_group(rows.size())
	var middle := Vector3(0, rows[-1][0], 0) + at
	for k in many:
		tri.call(v[-1][k], v[-1][k + 1], middle)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	on.add_child(mi)
