extends Node3D
## Tomas's hand radio, standing on the ground beside him. `voice` lights its lamp while somebody speaks.

const TALL := 0.15
const WIDE := 0.066
const DEEP := 0.036
var voice := false
var lamp := StandardMaterial3D.new()
var glow := OmniLight3D.new()
var clock := 0.0

func _ready() -> void:
	var shell := _mat(Color(0.34, 0.33, 0.24), 0.6)
	shell.normal_enabled = true
	shell.normal_scale = 0.25
	shell.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	shell.uv1_triplanar = true
	shell.uv1_scale = Vector3.ONE * 12.0
	var black := _mat(Color(0.02, 0.02, 0.02), 0.7)
	var steel := _mat(Color(0.45, 0.45, 0.43), 0.35)
	steel.metallic = 0.8
	_box(Vector3(WIDE, TALL, DEEP), Vector3(0, TALL / 2.0, 0), shell)
	_box(Vector3(WIDE + 0.004, 0.012, DEEP + 0.004), Vector3(0, 0.012, 0), black) # rubber at the foot and the shoulders
	_box(Vector3(WIDE + 0.004, 0.010, DEEP + 0.004), Vector3(0, TALL - 0.012, 0), black)
	for i in 7: # the speaker
		_box(Vector3(0.044, 0.0032, 0.002), Vector3(0, 0.074 + i * 0.0068, DEEP / 2.0 + 0.0006), black)
	_box(Vector3(0.044, 0.020, 0.002), Vector3(0, 0.046, DEEP / 2.0 + 0.0006), black)
	_box(Vector3(0.006, 0.040, 0.018), Vector3(-WIDE / 2.0 - 0.002, 0.095, 0), black) # the button to speak
	_rod(0.0085, 0.016, Vector3(-0.016, TALL + 0.008, 0), black)
	_rod(0.006, 0.012, Vector3(0.002, TALL + 0.006, 0), steel)
	_rod(0.0062, 0.030, Vector3(0.022, TALL + 0.015, 0), black)
	_rod(0.0032, 0.19, Vector3(0.022, TALL + 0.12, 0), black)
	lamp.albedo_color = Color(0.10, 0.05, 0.01)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.55, 0.12)
	_box(Vector3(0.034, 0.010, 0.002), Vector3(0, 0.046, DEEP / 2.0 + 0.002), lamp)
	glow.light_color = Color(1.0, 0.6, 0.2)
	glow.omni_range = 0.7
	glow.position = Vector3(0.05, 0.14, 0.16)
	add_child(glow)

func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _show(mesh: Mesh, at: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = m
	add_child(mi)

func _box(size: Vector3, at: Vector3, m: Material) -> void:
	var b := BoxMesh.new()
	b.size = size
	_show(b, at, m)

func _rod(wide: float, tall: float, at: Vector3, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = wide
	c.bottom_radius = wide
	c.height = tall
	c.radial_segments = 16
	_show(c, at, m)

func _process(dt: float) -> void:
	clock += dt
	# the lamp wavers with the voice, and glows faintly between
	var much := 0.35 + 0.65 * absf(sin(clock * 9.0) * sin(clock * 5.3 + 1.0)) if voice else 0.12
	lamp.emission_energy_multiplier = much * 3.0
	glow.light_energy = 0.05 + much * 0.16
