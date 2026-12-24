extends GPUParticles3D
## Breath that shows in cold air. It leaves the mouth along -Z, and hangs in the air where it was breathed out.

var strength := 0.0 # 0 in mild air, 1 in hard frost
var effort := 0.0 # 0 at rest, 1 after running
var clock := 0.0
var mat := ShaderMaterial.new()

func _init() -> void:
	amount = 44
	lifetime = 1.9
	local_coords = false
	emitting = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw_order = GPUParticles3D.DRAW_ORDER_REVERSE_LIFETIME
	visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -0.12, -1)
	pm.spread = 13.0
	pm.initial_velocity_min = 0.22
	pm.initial_velocity_max = 0.95
	pm.inherit_velocity_ratio = 0.85
	pm.gravity = Vector3(0.03, 0.10, 0.02)
	pm.damping_min = 0.45
	pm.damping_max = 0.7
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.9
	pm.turbulence_noise_scale = 4.0
	pm.turbulence_influence_min = 0.04
	pm.turbulence_influence_max = 0.12
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.anim_offset_max = 1.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.14))
	c.add_point(Vector2(0.35, 0.6))
	c.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	pm.scale_min = 0.16
	pm.scale_max = 0.40
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0.86, 0.9, 0.95, 0.0), Color(0.86, 0.9, 0.95, 0.15), Color(0.86, 0.9, 0.95, 0.075), Color(0.86, 0.9, 0.95, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	process_material = pm
	mat.shader = load("res://shaders/smoke.gdshader")
	mat.set_shader_parameter("sheet", load("res://assets/effects/smoke.webp"))
	mat.set_shader_parameter("clear_of_eyes", 0.32) # walking into it must not white out the view
	var q := QuadMesh.new()
	q.material = mat
	draw_pass_1 = q

func _process(dt: float) -> void:
	clock += dt / lerpf(3.9, 1.7, effort) # one breath
	emitting = strength > 0.02 and fmod(clock, 1.0) < 0.30
	mat.set_shader_parameter("amount", strength)
