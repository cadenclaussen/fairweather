extends Node3D
## The stand-in to practise on: a wolf-sized bundle of sacking on stick legs. It is only as good as it has to be, and shows
## clearly what foe.gd is doing.

var foe: Node3D
var body := Node3D.new()
var head := Node3D.new()
var legs: Array[Node3D] = []
var run := 0.0

func _init(f: Node3D) -> void:
	foe = f

func _ready() -> void:
	var sack := StandardMaterial3D.new()
	sack.albedo_texture = load("res://assets/textures/rough_linen/rough_linen_diffuse.jpg")
	sack.albedo_color = Color(0.62, 0.52, 0.38)
	sack.normal_enabled = true
	sack.normal_texture = load("res://assets/textures/rough_linen/rough_linen_nor_gl.jpg")
	sack.normal_scale = 1.5
	sack.uv1_triplanar = true
	sack.uv1_scale = Vector3.ONE * 2.5
	sack.roughness = 1.0
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.20, 0.14, 0.09)
	add_child(body)
	_ball(body, sack, Vector3(0, 0, 0.02), Vector3(0.19, 0.21, 0.52))
	_ball(body, sack, Vector3(0, 0.03, -0.30), Vector3(0.21, 0.25, 0.27))
	for z in [-0.12, 0.28]:
		_ball(body, rope, Vector3(0, 0, z), Vector3(0.205, 0.225, 0.02))
	body.add_child(head)
	head.position = Vector3(0, 0.14, -0.48)
	_ball(head, sack, Vector3(0, 0, -0.05), Vector3(0.12, 0.12, 0.16))
	_ball(head, sack, Vector3(0, -0.04, -0.22), Vector3(0.055, 0.055, 0.13))
	for s in [-1.0, 1.0]:
		_ball(head, sack, Vector3(s * 0.07, 0.13, 0.0), Vector3(0.03, 0.07, 0.02))
	for i in 4:
		var hip := Node3D.new()
		hip.position = Vector3(-0.12 if i % 2 == 0 else 0.12, -0.05, -0.32 if i < 2 else 0.36)
		body.add_child(hip)
		_ball(hip, rope, Vector3(0, -0.25, 0), Vector3(0.03, 0.27, 0.03))
		legs.append(hip)

func _ball(on: Node3D, m: Material, at: Vector3, size: Vector3) -> void:
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 20
	s.rings = 10
	b.mesh = s
	b.scale = size
	b.position = at
	b.material_override = m
	on.add_child(b)

func _process(dt: float) -> void:
	run += dt * foe.speed * 3.4
	var stride: float = minf(foe.speed / 3.0, 1.0) * (1.0 - foe.leap)
	var hop: float = absf(sin(run)) * 0.05 * stride
	body.position.y = 0.56 + hop - foe.low * 0.20 + foe.leap * 0.42 - foe.limp * 0.05 * (1.0 + sin(run)) * stride
	body.rotation = Vector3(foe.leap * 0.25 - foe.low * 0.16, 0, foe.lean * 0.55)
	head.rotation.x = foe.low * 0.35 - foe.leap * 0.2
	for i in 4:
		legs[i].rotation.x = sin(run + i * PI * 0.5 + (0.0 if i < 2 else 1.0)) * 0.55 * stride + foe.leap * (0.9 if i < 2 else -0.9)
		legs[i].scale.y = 1.0 - foe.low * 0.38
