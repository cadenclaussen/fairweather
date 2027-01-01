extends RefCounted
## How a bare hand of Ines or Tomas holds something flat between the thumb and the first finger, and where the hand must be for it.
## `aims` is the arithmetic of roll_body.gd with their skeleton. `i` is 0 for the left hand and 1 for the right.

const FLESH := 0.0078 # from a finger's bones to its skin

## Works it out once: {"closed", "open": how the fingers are, "held": where the thing is in the hand, "fingers", "back", "wrist"}. With `two` only the first finger is behind it.
## In `held` Y goes on into the thing, away from the hand, and Z out of it on the thumb's side. It lies on the finger, and is this thick.
## The arm is left where it was put: the caller poses it again.
static func learn(aims: Node3D, i: int, two: bool, shoulder: Vector3, to_: Vector3, thick: float) -> Dictionary:
	var skel: Skeleton3D = aims.skel
	var bind: Dictionary = aims.bind
	var which: String = [".L", ".R"][i]
	var s := 1.0 - 2.0 * i
	var fingers := Vector3(-s * 0.80, 0.25, 0.45).normalized()
	var back := Vector3(s * 0.2, -0.2, 1.0)
	back = (back - fingers * back.dot(fingers)).normalized()
	aims._arm(which, -s, shoulder, to_, fingers, back, Vector3(s * 0.85, -0.55, -0.35))
	var w := skel.get_bone_global_pose(skel.find_bone("wrist" + which)) * (bind["wrist" + which] as Transform3D).affine_inverse()
	var bone := func(f: int, j: int) -> int: return skel.find_bone("finger%d-%d%s" % [f, j, which])
	var at := func(f: int, j: int) -> Vector3: return skel.get_bone_global_pose(bone.call(f, j)).origin
	var tips := {}
	for f in range(1, 6):
		var last := skel.get_bone_global_pose(bone.call(f, 3))
		tips[f] = last.affine_inverse() * (last.origin + (last.origin - (at.call(f, 2) as Vector3)) * 0.85)
	var end := func(f: int, j: int) -> Vector3: return at.call(f, j + 1) if j < 3 else skel.get_bone_global_pose(bone.call(f, 3)) * (tips[f] as Vector3)
	var spin := func(f: int, j: int, axis: Vector3, angle: float) -> void:
		var q := skel.get_bone_global_pose(bone.call(f, j))
		q.basis = Basis(axis.normalized(), angle) * q.basis
		skel.set_bone_global_pose(bone.call(f, j), q)
	var palm := -back
	var axis := fingers.cross(palm)
	for f in range(2, 6):
		var d := ((at.call(f, 2) as Vector3) - (at.call(f, 1) as Vector3)).normalized()
		var flat := (fingers + (d - fingers * d.dot(fingers)) * 0.12 - palm * 0.0).normalized()
		spin.call(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			spin.call(f, j, axis, ([0.40, 0.22, 0.08] if f == 2 or not two else [1.15, 1.25, 0.60])[j - 1])
	var way := ((end.call(2, 3) as Vector3) - (at.call(2, 2) as Vector3)).normalized()
	var across := ((at.call(2, 1) as Vector3) - (at.call(5, 1) as Vector3)).normalized()
	var n := way.cross(across).normalized()
	if n.dot(palm - fingers) < 0.0:
		n = -n
	var most := -INF
	for f in ([2] if two else [2, 3, 4, 5]):
		for p: Vector3 in [at.call(f, 3), end.call(f, 3)]:
			most = maxf(most, p.dot(n))
	var on := (at.call(2, 3) as Vector3).lerp(end.call(2, 3), 0.45)
	on += n * (most + FLESH - on.dot(n)) - across * (0.0 if two else 0.005)
	var to := on + n * (FLESH + thick)
	for go in 60:
		for j: int in [3, 2, 1]:
			var from: Vector3 = at.call(1, j)
			var now := ((end.call(1, 3) as Vector3) - from).normalized()
			var want := (to - from).normalized()
			if now.angle_to(want) > 0.002:
				spin.call(1, j, now.cross(want), minf(now.angle_to(want) * [0.5, 0.35, 0.2][j - 1], 0.08))
	var how := {"closed": {}, "open": {}, "held": w.affine_inverse() * Transform3D(Basis(way.cross(n), way, n), on), "fingers": w.basis.inverse() * fingers, "back": w.basis.inverse() * back, "wrist": aims._at("wrist" + which)}
	for f in range(1, 6):
		for j in range(1, 4):
			var b: int = bone.call(f, j)
			how.closed[b] = skel.get_bone_pose_rotation(b)
			var rest := (skel.get_bone_global_rest(skel.get_bone_parent(b)).basis.get_rotation_quaternion().inverse() * skel.get_bone_global_rest(b).basis.get_rotation_quaternion())
			how.open[b] = rest.slerp(how.closed[b], 0.45)
	return how

## Where the wrist, the fingers and the back of the hand must be to hold it there: `g` is where the thing is, as `held` says
static func for_(how: Dictionary, g: Transform3D) -> Array:
	var w: Transform3D = g * (how.held as Transform3D).affine_inverse()
	return [w * (how.wrist as Vector3), w.basis * (how.fingers as Vector3), w.basis * (how.back as Vector3)]

## And where it is now
static func in_hand(how: Dictionary, aims: Node3D, i: int) -> Transform3D:
	var which: String = [".L", ".R"][i]
	var skel: Skeleton3D = aims.skel
	return skel.get_bone_global_pose(skel.find_bone("wrist" + which)) * (aims.bind["wrist" + which] as Transform3D).affine_inverse() * (how.held as Transform3D)
