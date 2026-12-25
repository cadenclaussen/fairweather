extends "res://scripts/roll_body.gd"
## Wren's gloved hands and sleeves, seen when he holds something: branches (wood.gd) or food (ration.gd).
## Pose each arm with _arm(), then sleeve() and grip().

func _ready() -> void:
	super()
	visible = true
	for m in legs:
		m.visible = false
	var glove := StandardMaterial3D.new()
	glove.albedo_color = Color(0.30, 0.21, 0.15)
	glove.albedo_texture = load("res://assets/textures/brown_leather/brown_leather_diffuse.jpg")
	glove.normal_enabled = true
	glove.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	glove.roughness = 0.8
	glove.uv1_triplanar = true
	glove.uv1_scale = Vector3.ONE * 7.0
	for m in arms:
		m.visible = not str(m.name).begins_with("jacket") # it tears in this pose
		m.material_override = glove

## Closes the hand round what it holds, joint by joint, towards the palm. The little finger closes the most.
func grip(side: String, s: float, fingers: Vector3, palm: Vector3, tight: float, thumb := [0.92, -0.10, -0.05]) -> void:
	close(skel, skel.global_basis.inverse() * global_basis, side, s, fingers, palm, tight, thumb)

## The same for any skeleton with these hands (tomas.gd). `into` turns `fingers` and `palm` into its space.
static func close(skel: Skeleton3D, into: Basis, side: String, s: float, fingers: Vector3, palm: Vector3, tight: float, thumb: Array) -> void:
	for f in range(1, 6):
		var bends: Array = thumb if f == 1 else [0.46 + 0.025 * f, 0.62 + 0.02 * f, 0.32]
		# read them all first: moving one joint carries the later ones with it
		var joints: Array[int] = []
		var poses: Array[Transform3D] = []
		for j in range(1, 4):
			var b: int = skel.find_bone("finger%d-%d%s" % [f, j, side])
			joints.append(b)
			poses.append(skel.get_bone_global_pose(b))
		# each finger bends in its own plane, or neighbours lean into each other
		var along := (poses[1].origin - poses[0].origin).normalized()
		var axis := (into * (-fingers * s)).normalized() if f == 1 else along.cross(into * palm).normalized()
		var bent := Transform3D.IDENTITY
		for j in 3:
			var about := axis
			if f == 1 and j == 0:
				about = (into * (palm * -s + fingers * s * 0.75)).normalized() # the thumb opens out to the side, away from the fingers
			var turn := Basis(about, bends[j] * tight)
			var at := bent * poses[j].origin
			bent = Transform3D(turn, at - turn * at) * bent
			skel.set_bone_global_pose(joints[j], bent * poses[j])

## A coat sleeve from the wrist back to the elbow, with a few folds
func sleeve(wrist: Vector3, elbow: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 26
	var sides := 20
	for i in rings + 1:
		var t := i / float(rings)
		# a cuff, and folds that slide round the arm
		var wide := lerpf(0.040, 0.056, t) + (0.006 if t < 0.12 else 0.0) - (0.005 if i == 0 else 0.0)
		for k in sides + 1:
			var a := k * TAU / sides
			var fold := (sin(t * 27.0 + sin(a + 0.6) * 2.6) * 0.0034 + sin(t * 49.0 - a * 2.0 + wrist.x * 30.0) * 0.0016) * smoothstep(0.12, 0.3, t)
			st.set_uv(Vector2(k / float(sides), t * 2.0))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a), sin(a), 0.0) * (wide + fold) + Vector3(0, -sin(t * PI) * 0.012, t * wrist.distance_to(elbow)))
	for i in rings:
		for k in sides:
			var n := i * (sides + 1) + k
			for j: int in [n, n + 1, n + sides + 1, n + 1, n + sides + 2, n + sides + 1]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.085, 0.105, 0.135)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.normal_scale = 0.5
	m.normal_texture = load("res://assets/textures/curly_teddy_natural/curly_teddy_natural_nor_gl.jpg")
	m.uv1_scale = Vector3(3, 3, 1)
	preload("res://scripts/pelt.gd").over(m, true)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(Basis.looking_at(wrist - elbow), wrist)
	add_child(mi)
