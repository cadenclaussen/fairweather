extends MeshInstance3D
## The wool blanket Wren sleeps on, spread over the ground beside the fire

const LONG := 1.85
const WIDE := 0.85
const N := 56
const M := 28
var world: Node3D

func _init(w: Node3D, at: Vector2, turn: float) -> void:
	world = w
	var folds := FastNoiseLite.new()
	folds.seed = 4
	folds.frequency = 1.0
	position = w.at(at.x, at.y)
	for g: ShaderMaterial in w.evening.frosted: # no grass grows through it
		g.set_shader_parameter("bed", Vector4(at.x, at.y, turn, 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spot := func(i: int, k: int) -> Vector3:
		var u := i / float(N) - 0.5
		var v := k / float(M) - 0.5
		# the edges are not quite straight, and a corner is turned in
		var p := Vector2(u * LONG, v * WIDE) + Vector2(folds.get_noise_2d(v * 2.5, 40.0), folds.get_noise_2d(u * 3.0, 80.0)) * 0.05
		p = p.rotated(turn)
		var edge := minf(0.5 - absf(u), (0.5 - absf(v)) * WIDE / LONG)
		var high := 0.018 + 0.030 * absf(folds.get_noise_2d(u * 5.0 + v * 1.4, v * 1.6)) + 0.022 * maxf(0.0, folds.get_noise_2d(u * 2.0 - v * 3.0, 9.0))
		high *= smoothstep(-0.004, 0.03, edge)
		return Vector3(p.x, w.height(at.x + p.x, at.y + p.y) - position.y + high, p.y)
	for i in N + 1:
		for k in M + 1:
			var u := i / float(N)
			var band := 1.0 if u > 0.07 and u < 0.10 or u > 0.115 and u < 0.13 or u > 0.90 and u < 0.93 or u > 0.87 and u < 0.885 else 0.0
			st.set_color(Color(0.33, 0.37, 0.34).lerp(Color(0.66, 0.60, 0.48), band))
			st.set_uv(Vector2(u * LONG, k / float(M) * WIDE) * 3.0)
			st.add_vertex(spot.call(i, k))
	for i in N:
		for k in M:
			var n := i * (M + 1) + k
			for j: int in [n, n + M + 1, n + 1, n + 1, n + M + 1, n + M + 2]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.1
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.normal_scale = 0.9
	m.normal_texture = load("res://assets/textures/curly_teddy_natural/curly_teddy_natural_nor_gl.jpg")
	material_override = m
