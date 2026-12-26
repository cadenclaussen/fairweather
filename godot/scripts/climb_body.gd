extends "res://scripts/roll_body.gd"
## What he sees of himself on the ladder (climb.gd) when he looks round or down: his coat and shoulders, his legs, and his boots
## on the rungs. His arms and hands are climb.gd's own. Like roll_body.gd it is in his own space: forwards is -Z.

const ANKLE := 0.115 # how high the ankle is above the sole
const SOLE := 0.085 # how far behind a rung the ankle is
var coat := MeshInstance3D.new()
var shoulders: Array[MeshInstance3D] = []
var knees := Vector3(0.75, 0.15, -0.75) # which way they bend: outwards, up, back
var hip := -0.80 # how far his hips are below his eyes
var tips := [0.0, 0.0] # how far the toes of each boot point up (ice_climb.gd)

func wear(cloth: Material) -> void:
	for m in arms:
		m.queue_free()
	arms.clear()
	dark.get_parent().queue_free()
	coat.mesh = _coat()
	coat.material_override = cloth.duplicate()
	preload("res://scripts/pelt.gd").over(coat.material_override, true) # its mesh faces inwards, or the bear's fur would grow into him
	add_child(coat)
	for i in 2:
		var m := MeshInstance3D.new()
		m.material_override = cloth
		add_child(m)
		shoulders.append(m)
	for m: Node in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## His coat from the collar to below the hips, with its zero at his eyes. Each row: height, half as wide, half as deep, how far back.
func _coat() -> ArrayMesh:
	const ROWS := [[-0.192, 0.002, 0.002, 0.140], [-0.193, 0.045, 0.040, 0.138], [-0.200, 0.085, 0.066, 0.130], [-0.216, 0.125, 0.084, 0.122], [-0.245, 0.165, 0.098, 0.116], [-0.29, 0.188, 0.108, 0.112], [-0.36, 0.194, 0.116, 0.110], [-0.46, 0.188, 0.118, 0.110], [-0.56, 0.178, 0.116, 0.112], [-0.64, 0.176, 0.122, 0.115], [-0.72, 0.186, 0.130, 0.115], [-0.80, 0.196, 0.138, 0.115], [-0.88, 0.200, 0.142, 0.115], [-0.893, 0.200, 0.142, 0.115], [-0.885, 0.170, 0.115, 0.115]]
	const SIDES := 44
	const EACH_ROW := 5
	var n := FastNoiseLite.new()
	n.seed = 33
	n.frequency = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := (ROWS.size() - 1) * EACH_ROW
	for r in rows + 1:
		var i := mini(r / EACH_ROW, ROWS.size() - 2)
		var t := r / float(EACH_ROW) - i
		var q := []
		for k in 4: # a smooth line through the rows
			q.append(cubic_interpolate(ROWS[i][k], ROWS[i + 1][k], ROWS[maxi(i - 1, 0)][k], ROWS[mini(i + 2, ROWS.size() - 1)][k], t))
		for k in SIDES + 1:
			var a := (k % SIDES) * TAU / SIDES
			var c := cos(a)
			var d := sin(a)
			var fold := (0.5 - absf(n.get_noise_3d(c * 1.3, q[0] * 9.0, d * 1.3)) * 3.0) * 0.007 * smoothstep(-0.2, -0.3, q[0])
			var zip := -0.004 * exp(-pow(angle_difference(a, -PI / 2.0) / 0.035, 2.0)) # the zip down the front
			st.set_smooth_group(0)
			st.set_uv(Vector2(k / float(SIDES) * 3.0, q[0] * -1.2))
			st.add_vertex(Vector3(signf(c) * pow(absf(c), 0.88) * (q[1] + fold + zip), q[0], q[3] + signf(d) * pow(absf(d), 0.88) * (q[2] + fold + zip)))
	for r in rows:
		for k in SIDES:
			var v := r * (SIDES + 1) + k
			for j: int in [v, v + 1, v + SIDES + 1, v + 1, v + SIDES + 2, v + SIDES + 1]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

## The shoulder of the coat: out of the chest, over the joint and a little way down the arm, where it ends in a seam over the sleeve
func _shoulder(joint: Vector3, elbow: Vector3, chest: Vector3) -> ArrayMesh:
	const RINGS := 16
	const SIDES := 26
	var arm := (elbow - joint).normalized()
	var a := joint + arm * 0.115
	var over := joint + Vector3(0, 0.014, 0) + (joint - chest).normalized() * 0.022
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := Vector3.UP
	for i in RINGS:
		var t := i / float(RINGS - 1)
		var p := a.lerp(over, t).lerp(over.lerp(chest, t), t)
		var along := ((over - a) * (1.0 - t) + (chest - over) * t).normalized()
		side = (side - along * side.dot(along)).normalized()
		var other := along.cross(side)
		var wide := lerpf(0.0605, 0.094, smoothstep(0.05, 0.95, t)) - 0.0035 * exp(-pow((t - 0.10) / 0.035, 2.0)) # the stitched seam
		wide *= 0.93 if i == 0 else 1.0
		for k in SIDES + 1:
			var v := (k % SIDES) * TAU / SIDES
			var fold := 0.0028 * sin(v * 3.0 + t * 7.0) * sin(t * PI)
			st.set_smooth_group(0)
			st.set_uv(Vector2(k / float(SIDES), t * 0.4))
			st.add_vertex(p + (side * cos(v) + other * sin(v)) * (wide + fold))
	for i in RINGS - 1:
		for k in SIDES:
			var n := i * (SIDES + 1) + k
			for j: int in [n, n + SIDES + 1, n + 1, n + 1, n + SIDES + 1, n + SIDES + 2]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

## `eye` and `feet` (left, right: where each ankle is), `joints` and `elbows` (of the sleeves) are in this node's space.
func hang(eye: Vector3, feet: Array, joints: Array, elbows: Array, bare: float) -> void:
	coat.position = eye
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		shoulders[i].mesh = _shoulder(joints[i], elbows[i], eye + Vector3(s * 0.062, -0.305, 0.112))
		var side := ".L" if i == 0 else ".R"
		_stand(side, eye + Vector3(s * 0.095, hip, 0.115), feet[i], Vector3(s * knees.x, knees.y, knees.z), -s * 0.16, bare)

## Both leg bones reach for the ankle, the knee goes out to the side, and the boot stays level or hangs
func _stand(side: String, a: Vector3, c: Vector3, pole: Vector3, yaw: float, bare: float) -> void:
	var a0 := _at("upperleg01" + side)
	var b0 := _at("lowerleg01" + side)
	var c0 := _at("foot" + side)
	var l1 := a0.distance_to(b0)
	var l2 := b0.distance_to(c0)
	c = a + (c - a).limit_length((l1 + l2) * 0.985)
	var b := _bend(a, c, l1, l2, pole)
	var pole0 := Vector3(0, 0, 1)
	_place(["upperleg"], side, _move(a0, b0 - a0, pole0, a, b - a, pole))
	_place(["lowerleg"], side, _move(b0, c0 - b0, pole0, b, c - b, pole))
	var turn := Basis(Vector3.UP, PI + yaw) * Basis(Vector3.RIGHT, 0.10 + 0.4 * (bare if side == ".R" else 0.0) - tips[0 if side == ".L" else 1])
	_place(["foot", "toe"], side, Transform3D(turn, c - turn * c0))
