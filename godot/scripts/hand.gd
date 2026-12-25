extends "res://scripts/arms.gd"
## One gloved hand of Wren's, on its own, for scenes seen close up (kill.gd).
## The wrist is at zero, the fingers point along -Z and the thumb is up (Y). The palm faces -X on the right hand, X on the left.

const FAT := 0.0092 # half as thick as a finger in its glove
var side := ".R"
var s := 1.0
var palm := Vector3.LEFT

func _init(right := true) -> void:
	side = ".R" if right else ".L"
	s = 1.0 if right else -1.0
	palm = Vector3.LEFT * s

func _ready() -> void:
	super()
	for m in arms:
		if m.visible: # not the jacket
			_one_side(m)
	_arm(side, s, Vector3(0, 0, 0.45), Vector3.ZERO, Vector3.FORWARD, -palm)
	for m in arms:
		var g := m.material_override as BaseMaterial3D
		g.albedo_color = Color(0.50, 0.57, 0.60)
		g.grow = true # thick leather: no nails show through
		g.grow_amount = 0.0021
		g.normal_scale = 2.2
		g.roughness = 0.72

## Takes the other hand out of the mesh
func _one_side(m: MeshInstance3D) -> void:
	var a := m.mesh.surface_get_arrays(0)
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := b.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var to := PackedInt32Array()
	var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var mine := PackedByteArray() # which bones are this hand's
	for i in m.skin.get_bind_count():
		mine.append(1 if String(m.skin.get_bind_name(i)).ends_with(side) else 0)
	for t in range(0, from.size(), 3):
		var most := 0
		for k in each:
			if w[from[t] * each + k] > w[from[t] * each + most]:
				most = k
		if mine[b[from[t] * each + most]]:
			to.append_array([from[t], from[t + 1], from[t + 2]])
	a[Mesh.ARRAY_INDEX] = to
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.mesh = out

func _at_joint(f: int, j: int) -> Vector3:
	return skel.get_bone_global_pose(skel.find_bone("finger%d-%d%s" % [f, j, side])).origin

## The end of a finger: as far again past its last joint, nearly
func _tip(f: int) -> Vector3:
	var a := _at_joint(f, 3)
	return a + skel.get_bone_global_pose(skel.find_bone("finger%d-3%s" % [f, side])).basis.orthonormalized() * (tips[f] as Vector3)

var tips := {}
func _measure() -> void:
	for f in range(1, 6):
		var b := skel.get_bone_global_pose(skel.find_bone("finger%d-3%s" % [f, side])).basis.orthonormalized()
		tips[f] = b.inverse() * ((_at_joint(f, 3) - _at_joint(f, 2)) * (0.75 if f == 1 else 0.95))

func _spin(f: int, j: int, axis: Vector3, angle: float) -> void:
	var i := skel.find_bone("finger%d-%d%s" % [f, j, side])
	var at := skel.get_bone_global_pose(i)
	at.basis = Basis(axis.normalized(), angle) * at.basis
	skel.set_bone_global_pose(i, at) # the later joints are carried along

func _end(f: int, j: int) -> Vector3:
	return _at_joint(f, j + 1) if j < 3 else _tip(f)

func _far(p: Vector3, on: Vector3, along: Vector3) -> float:
	return (p - on).cross(along).length()

## Closes the fingers round a handle this thick, each joint until it touches, and lays the thumb along it.
## Returns where the handle is: Y runs along it past the thumb, and -X is the way the knuckles face.
## `slant` turns it in the palm, from straight across (0) towards the forearm, as a knife is held to cut.
func hold(thick: float, slant := 0.0) -> Transform3D:
	_measure()
	var a := _at_joint(2, 1)
	var b := _at_joint(5, 1)
	var along := (a - b).normalized().rotated(Vector3.LEFT, slant)
	var on := (a * 0.6 + b * 0.4) + palm * (0.0125 + thick) + Vector3.BACK * (0.006 + slant * 0.012)
	var touch := thick + FAT
	for f in range(2, 6):
		# side by side first
		var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
		var flat := (d - along * d.dot(along) * 0.85).normalized()
		_spin(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			var most: float = [1.45, 1.75, 1.15][j - 1]
			var turned := 0.0
			while turned < most:
				var from := _at_joint(f, j)
				var to := _end(f, j)
				var near := minf(_far(to, on, along), _far(from.lerp(to, 0.6), on, along))
				if near <= touch and turned > 0.2:
					break
				_spin(f, j, (along * 0.6 + (a - b).normalized() * 0.4) * s, 0.03)
				turned += 0.03
	# the thumb
	_reach(1, on + along * 0.047 + (Vector3.BACK * 0.75 + Vector3.UP * slant * 0.5 + palm * 0.65).normalized() * touch, 40)
	return Transform3D(_handle(along), on)

func _handle(along: Vector3) -> Basis:
	var x := (Vector3.BACK - along * along.z).normalized()
	return Basis(x, along, x.cross(along))

## Bends a finger's joints little by little until its end is here
func _reach(f: int, to: Vector3, times: int) -> void:
	for t in times:
		for j in [3, 2, 1]:
			var from := _at_joint(f, j)
			var now := (_tip(f) - from).normalized()
			var want := (to - from).normalized()
			var angle := now.angle_to(want)
			if angle > 0.002:
				_spin(f, j, now.cross(want), minf(angle * [0.5, 0.35, 0.2][j - 1], 0.08))

## Lays the hand over something round: every finger bends a little, one more than the next
func drape(bends: Array, spread := 0.0) -> void:
	_measure()
	var across := (_at_joint(2, 1) - _at_joint(5, 1)).normalized()
	for f in range(2, 6):
		var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
		var flat := (d - across * d.dot(across) * (1.0 - spread)).normalized()
		_spin(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			_spin(f, j, across * s, bends[f - 1][j - 1])
	for j in range(1, 4):
		_spin(1, j, across * s, bends[0][j - 1])

## Rests the hand on something that is not flat: every finger bends, joint by joint, until it touches. `high` gives how high
## the thing is over a place, and `into` turns this hand's space into the space of that. Call it once, from the open hand.
func rest_on(high: Callable, into: Transform3D, spread := 0.9) -> void:
	_measure()
	var across := (_at_joint(2, 1) - _at_joint(5, 1)).normalized()
	var clear := func(p: Vector3) -> float:
		var q := into * p
		return q.y - high.call(q) - FAT
	for f in range(1, 6):
		if f > 1: # side by side first
			var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
			var flat := (d - across * d.dot(across) * (1.0 - spread)).normalized()
			_spin(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			_spin(f, j, across * s, [-0.45, -0.10, -0.05][j - 1]) # lifted, and then down
			for k in 60:
				if minf(clear.call(_end(f, j)), clear.call(_at_joint(f, j).lerp(_end(f, j), 0.5))) < 0.0015 or k * 0.025 > [1.0, 0.75, 0.55][j - 1]:
					break
				_spin(f, j, across * s, 0.025)
