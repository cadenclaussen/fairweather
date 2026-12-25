extends GPUParticles3D
## A little snow falling round the camp, just before Wren falls asleep on the first night. It begins thin and thickens.

const HIGH := 7.0
var mat := ShaderMaterial.new()

func _init(w: Node3D, at: Vector3) -> void:
	position = at + Vector3.UP * HIGH * 0.5
	amount = 5000
	lifetime = 8.0
	amount_ratio = 0.3
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-16, -10, -16), Vector3(32, 20, 32))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9.0, HIGH * 0.5, 9.0)
	pm.direction = Vector3(0.12, -1.0, 0.07)
	pm.spread = 9.0
	pm.initial_velocity_min = 0.45
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.08
	pm.scale_min = 0.020
	pm.scale_max = 0.046
	process_material = pm
	mat.shader = preload("res://shaders/snowflake.gdshader")
	mat.set_shader_parameter("fire_at", w.fire.global_position)
	mat.set_shader_parameter("fire_heat", w.fire.heat)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = mat
	draw_pass_1 = q

func _process(dt: float) -> void:
	amount_ratio = move_toward(amount_ratio, 1.0, dt / 10.0)
