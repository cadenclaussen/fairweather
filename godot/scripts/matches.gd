extends RefCounted
## A match and the matchbox: at the stove in the trapper's cabin (stove.gd), and at the signal fires (pyre.gd, light_fire.gd).

const Finds := preload("res://scripts/finds.gd")
const MATCH := 0.0013 # half as thick as a match
const HEAD := 0.050 # from his fingers to its head
const LID := Vector3(0.058, 0.020, 0.070) # the box, without the tray that is pushed out
const HEAD_ROWS := [[HEAD - 0.005, 0.0012, 0.0012], [HEAD - 0.003, 0.0021, 0.0021], [HEAD, 0.0023, 0.0023], [HEAD + 0.0018, 0.0014, 0.0014], [HEAD + 0.0022, 0.0001, 0.0001]]

static func _wood() -> StandardMaterial3D:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.72, 0.58, 0.38)
	return wood

static func _red() -> StandardMaterial3D:
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.42, 0.06, 0.04)
	red.roughness = 0.9
	return red

## The match: Y along it past his thumb, zero where he holds it. It has a "flame" and a "spark", its light, both out.
static func stick() -> Node3D:
	var out := Node3D.new()
	Finds.turned(out, _wood(), [[-0.012, 0.0001, 0.0001], [-0.012, MATCH, MATCH], [HEAD, MATCH, MATCH], [HEAD, 0.0001, 0.0001]], 6)
	Finds.turned(out, _red(), HEAD_ROWS, 8)
	var tip := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.024, 0.046)
	q.center_offset = Vector3(0, 0.017, 0)
	tip.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flame.gdshader")
	m.set_shader_parameter("sheet", load("res://assets/effects/flame.webp"))
	m.set_shader_parameter("speed", 1.6)
	m.set_shader_parameter("heat", 0.8)
	tip.material_override = m
	tip.name = "flame"
	tip.position = Vector3(0, HEAD - 0.002, 0)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(tip)
	var spark := OmniLight3D.new()
	spark.name = "spark"
	spark.position = Vector3(0, HEAD + 0.03, 0)
	spark.light_color = Color("ffb060")
	spark.omni_range = 2.2
	spark.light_volumetric_fog_energy = 0.0
	out.add_child(spark)
	spark.light_energy = 0.0
	tip.hide()
	return out

## How well it burns, `lit` from 0 to 1. `flash` is above 1 at the moment it catches.
static func burn(one: Node3D, lit: float, flash: float, clock: float, exposure: float) -> void:
	var flame := one.get_node("flame") as MeshInstance3D
	flame.visible = lit > 0.02
	flame.scale = Vector3.ONE * maxf(lit, 0.001) * lerpf(1.0, flash, 0.5)
	flame.global_basis = Basis.from_scale(flame.scale) # it always burns upwards
	(flame.material_override as ShaderMaterial).set_shader_parameter("clock", clock)
	(flame.material_override as ShaderMaterial).set_shader_parameter("power", 0.95 / exposure)
	(one.get_node("spark") as OmniLight3D).light_energy = 0.7 * lit * flash

## The box, half open: Y up from what it lies on, and Z the way the tray is pushed out
static func box() -> Node3D:
	var out := Node3D.new()
	var card := StandardMaterial3D.new()
	card.albedo_color = Color(0.36, 0.27, 0.17)
	card.roughness = 1.0
	var slab := func(size: Vector3, at: Vector3, m: Material) -> void:
		var i := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		i.mesh = b
		i.material_override = m
		i.position = at
		out.add_child(i)
	slab.call(Vector3(LID.x, 0.001, LID.z), Vector3(0, LID.y - 0.0005, 0), card)
	slab.call(Vector3(LID.x, 0.001, LID.z), Vector3(0, 0.0005, 0), card)
	for s: float in [-1.0, 1.0]:
		slab.call(Vector3(0.001, LID.y, LID.z), Vector3(s * (LID.x - 0.001) * 0.5, LID.y * 0.5, 0), card)
		slab.call(Vector3(0.001, 0.015, 0.066), Vector3(s * 0.0265, 0.009, 0.030), card) # the tray, pushed out
	slab.call(Vector3(0.053, 0.001, 0.066), Vector3(0, 0.0018, 0.030), card)
	slab.call(Vector3(0.053, 0.015, 0.001), Vector3(0, 0.009, 0.0625), card)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://assets/textures/match_label.png")
	paper.roughness = 0.9
	var l := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(LID.x, LID.z)
	l.mesh = flat
	l.material_override = paper
	l.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, LID.y + 0.0003, 0)) # he reads it from the front
	out.add_child(l)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var wood := _wood()
	var red := _red()
	for k in 30:
		var one := Node3D.new()
		one.transform = Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.0225 + (k % 10) * 0.005 + rng.randf_range(-0.0006, 0.0006), 0.0045 + floori(k / 10.0) * 0.0036, 0.006 + rng.randf_range(-0.002, 0.002)))
		Finds.turned(one, wood, [[-0.012, MATCH, MATCH], [HEAD, MATCH, MATCH]], 6)
		Finds.turned(one, red, HEAD_ROWS, 8)
		out.add_child(one)
	return out
