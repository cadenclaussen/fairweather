extends Node3D
## The crashed helicopter by the fire, what broke off it, and its tail uphill.
## The models are made by tools/helicopter/crash.py. X in them is forward.

const WRECK := Vector2(-1.6, -2.8)
const TAIL := Vector2(-9, 36)
var world: Node3D
var heli: Node3D # the cabin and what is fixed to it
var line: Node3D = preload("res://scripts/fuel_line.gd").new()
var snow := 0.0  # 0: frost only, as on Days 1 to 3. 1: snow on top, for after the storm on Day 4

func _init(w: Node3D) -> void:
	world = w

func _heli_mat(t: String, glass := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hull_glass.gdshader" if glass > 0.0 else "res://shaders/hull.gdshader")
	m.set_shader_parameter("noise_t", world.noise_tex)
	if glass > 0.0:
		m.set_shader_parameter("cracks", glass - 1.0)
		return m
	for k in ["c", "orm", "n"]:
		m.set_shader_parameter("base_" + k, load("res://assets/models/helicopter/%s_%s.png" % [t, k]))
	m.set_shader_parameter("worn_c", world.tex("rusty_painted_metal", "diffuse"))
	m.set_shader_parameter("snow_c", world.tex("snow_02", "diffuse"))
	return m

func _heli_part(c: MeshInstance3D) -> void:
	# materials go by the part's name; the parts are made by tools/helicopter/crash.py
	var n := String(c.name)
	if n.begins_with("glass") or n == "off_shards":
		c.material_override = _heli_mat("", 2.0 if n == "glass_cracked" else 1.0)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	if n == "ribs" or n == "wires":
		var d := StandardMaterial3D.new()
		d.albedo_color = Color(0.16, 0.155, 0.13) if n == "ribs" else Color(0.02, 0.02, 0.022)
		d.metallic = 0.6 if n == "ribs" else 0.0
		d.roughness = 0.6
		d.cull_mode = BaseMaterial3D.CULL_DISABLED
		c.material_override = d
		return
	var m := _heli_mat("cockpit" if n == "cabin" else ("miss" if n.begins_with("door") or n.begins_with("slide") or n == "off_door" or n == "tail_rotor" else "body"))
	m.set_shader_parameter("snow", 0.0 if n == "cabin" else snow)
	m.set_shader_parameter("body", 1.0 if n == "hull" or n == "tail_hull" or n.begins_with("door") or n.begins_with("slide") or n == "off_door" else 0.0)
	c.material_override = m

func _ready() -> void:
	var dir := "res://assets/models/helicopter/"
	var w: Node3D = (load(dir + "wreck.glb") as PackedScene).instantiate()
	w.position = world.at(WRECK.x, WRECK.y, -0.62)
	w.rotation = Vector3(0.09, 0.679, 0.05)
	add_child(w)
	heli = w
	for c: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		_heli_part(c)
		if c.name in ["hull", "slideL", "slideR", "doorL", "cabin", "skid_l", "blade_bent"]:
			c.create_trimesh_collision()
	# the cabin's own lamp, still running on the battery
	var l := OmniLight3D.new()
	l.light_color = Color("ffc98a")
	l.light_energy = 1.1
	l.omni_range = 3.2
	l.light_size = 0.05
	l.shadow_enabled = true
	l.position = Vector3(0.95, 1.95, 0.0)
	w.add_child(l)
	var lamp := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.035
	s.height = 0.05
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(2.6, 1.9, 1.1)
	s.material = lm
	lamp.mesh = s
	lamp.position = l.position + Vector3(0, 0.05, 0)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(lamp)
	w.add_child(line) # after the loop above, which paints everything in the wreck
	line.fall = line.cut().y - world.height(line.cut().x, line.cut().z)
	# torn off and lying in the snow: how far forward of the wreck, how far to its side, turn, height
	var loose: Node3D = (load(dir + "loose.glb") as PackedScene).instantiate()
	add_child(loose)
	var spots := {"off_door": [3.3, 2.6, 1.1, 0.03], "off_blade": [-4.3, 2.4, 0.5, 0.05], "off_skid": [0.2, 1.95, 0.12, 0.0], "off_shards": [2.2, 1.6, 0.0, 0.01]}
	for n: String in spots:
		var c := loose.find_child(n, true, false) as MeshInstance3D
		var q: Array = spots[n]
		var p: Vector2 = WRECK + Vector2(0.778, -0.628) * q[0] + Vector2(0.628, 0.778) * q[1]
		c.position = world.at(p.x, p.y, q[3])
		c.basis = _lying(p.x, p.y, 0.679 + q[2])
		_heli_part(c)
	# the tail, torn off uphill
	var t: Node3D = (load(dir + "tail.glb") as PackedScene).instantiate()
	add_child(t)
	t.position = world.at(TAIL.x, TAIL.y, 0.42)
	t.basis = _lying(TAIL.x, TAIL.y, 1.15) * Basis.from_euler(Vector3(0.32, 0, 0.06))
	for c: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		_heli_part(c)
		c.create_trimesh_collision()

func _lying(x: float, z: float, yaw: float) -> Basis:
	var up := Vector3(world.height(x - 0.7, z) - world.height(x + 0.7, z), 1.4, world.height(x, z - 0.7) - world.height(x, z + 0.7)).normalized()
	return Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, yaw)
