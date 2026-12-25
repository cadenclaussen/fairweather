extends RefCounted
## Blood for the hare of Day 2: dark, because only Ines's scarf is bright red (docs/look.md). The stain on a glove.
## The cut and the wet fur are in shaders/fur.gdshader, and the blood on the ground in shaders/ground.gdshader.

## Lays a stain over the hands of arms.gd, round this place in the space of `arms`
static func glove(arms: Node3D, at: Vector3, wide: float, much: float) -> void:
	for m: MeshInstance3D in arms.arms:
		if not m.material_overlay:
			var s := ShaderMaterial.new()
			s.shader = load("res://shaders/blood.gdshader")
			m.material_overlay = s
		var s := m.material_overlay as ShaderMaterial
		s.set_shader_parameter("at", m.global_transform.affine_inverse() * (arms.global_transform * at))
		s.set_shader_parameter("wide", wide)
		s.set_shader_parameter("much", much)
