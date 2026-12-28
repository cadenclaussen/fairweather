extends Node3D
## Ines sitting by the fire, near Tomas (docs/exploring.md). This node stands on the ground in front of her log and she looks along +Z.
## Everything is placed from the outside in: the seat, the boots on the ground, her back, then the arms on her knees or held out to
## the fire, and last her head and eyes. Her braid and the end of her scarf hang by their weight (`_hang()`).

const Roll := preload("res://scripts/roll_body.gd")
const SPINE := ["spine05", "spine04", "spine03", "spine02", "spine01"]
const HIP := Vector3(0, 0.452, 0.0) # where her hips are, over the log
const FEET := [Vector3(0.150, 0.0, 0.415), Vector3(-0.135, 0.0, 0.335)] # her ankles, on the ground
const OUT := [0.26, -0.20] # how far the toes point outwards
const ANKLE := 0.093
var world: Node3D
var her: Node3D = preload("res://scripts/ines.gd").new()
var skel: Skeleton3D
var bind := {}
var aims := Roll.new() # only for its arithmetic
var clock := 0.0
var warm := 0.0 # from 0 to 1: her hands leave her knees and are held out to the fire
var lean := 0.0 # a little further forward, or back
var knees: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hips_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var wrists: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var elbows: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var backs := {} # where each part of her back has carried what hangs on it
# what she looks at, in the world. `sees()` gives the places to choose from.
var sees := func() -> Array: return []
var gaze := Vector3.INF # in a scene: only this
var target := Vector3.INF
var next_look := 0.0
var looks_at := 0
var next_warm := 6.0
var next_shift := 9.0
var warm_to := 0.0
var lean_to := 0.0
var side_to := 0.0
var side := Vector2.ZERO # her weight on one hip or the other, and how fast it moves
var leaning := Vector2.ZERO
var warming := Vector2.ZERO
var turn := Vector2.ZERO # her back, turned to what she looks at
var yaw := Vector2.ZERO # her head
var nod := Vector2.ZERO
var eyes := Vector2.ZERO # yaw and pitch, on top of her head's
var dart := Vector2.ZERO
var next_dart := 0.0
var next_blink := 2.0
var blink := 1.0 # from 0 to 1 through one blink
var mood: Dictionary = preload("res://scripts/ines.gd").CALM
var face := {}
var speaks := 0.0 # seconds that she goes on speaking: her jaw moves, unevenly (the same as Tomas's)
var mouth := 0.0
var rng := RandomNumberGenerator.new()
var chains := [] # the braid and the end of her scarf
# in a scene her right hand does something else than lie on her knee: where its wrist is, the way its fingers and its back point,
# how much of that (`reach`), and how far it has closed round the neck of a bottle (`clasp`)
var reach := 0.0
var clasp := 0.0
var wrist_to := Vector3.ZERO
var fingers_to := Vector3.FORWARD
var back_to := Vector3.UP
var ready_ := {} # her fingers just before they close, and closed
var closed := {}
var front := {} # how far her coat reaches forwards, by place

func _init(w: Node3D = null) -> void:
	world = w

func _ready() -> void:
	add_child(her)
	skel = her.skel
	for m: MeshInstance3D in her.parts.values():
		m.extra_cull_margin = 2.0
		for i in m.skin.get_bind_count():
			bind[String(m.skin.get_bind_name(i))] = m.skin.get_bind_pose(i).affine_inverse()
	aims.skel = skel
	aims.bind = bind
	for i in skel.get_bone_count():
		aims.bones.append(skel.get_bone_name(i))
	_feel_front()
	for first: String in ["scarf1", "braid1"]:
		var c := {"bones": [], "at": [], "was": [], "rest": [], "off": [], "held": 1 if first == "scarf1" else 3} # the braid's upper part lies under the scarf, and stays with it
		var b := skel.find_bone(first)
		while b >= 0:
			c.bones.append(b)
			c.rest.append(bind[skel.get_bone_name(b)].origin)
			var kids := skel.get_bone_children(b)
			b = kids[0] if kids else -1
		var last: Transform3D = bind[skel.get_bone_name(c.bones[-1])]
		c.rest.append(last.origin + last.basis.y.normalized() * (0.10 if first == "scarf1" else 0.17))
		for p: Vector3 in c.rest: # as far off her coat as it was made, and no further
			c.off.append(clampf(p.z - _reach(p), 0.0, 0.011 if first == "scarf1" else 0.017))
		chains.append(c)
	pose()
	for i in 90:
		_hang(1.0 / 60.0)

func _exit_tree() -> void:
	if is_instance_valid(aims):
		aims.dark.free()
		aims.free()

static func about(on: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis, angle)
	return Transform3D(b, on - b * on)

## How high the ground is there, from her zero
func ground(x: float, z: float) -> float:
	if not world:
		return 0.0
	var p := global_transform * Vector3(x, 0, z)
	return world.height(p.x, p.z) - global_position.y

func pose() -> void:
	var breath := sin(clock * 1.5)
	var hips: Vector3 = (aims._at("upperleg01.L") + aims._at("upperleg01.R")) * 0.5
	# her hips tip back a little on the log, and her back curves forwards over her knees
	var at := Transform3D(Basis.IDENTITY, HIP - hips) * about(hips, Vector3.RIGHT, -0.10 + 0.3 * leaning.x) * about(hips, Vector3.BACK, 0.4 * side.x)
	var m := at
	for n: String in SPINE:
		m = m * about(aims._at(n), Vector3.RIGHT, (0.42 + leaning.x + 0.05 * warming.x + 0.012 * breath) / 5.0) * about(aims._at(n), Vector3.UP, turn.x / 5.0) * about(aims._at(n), Vector3.BACK, -0.55 * side.x / 5.0)
		backs[n] = m
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		if bind.has(n):
			var lower := n.contains("leg") or n.begins_with("foot") or n.begins_with("toe") or n.begins_with("pelvis") or n == "root"
			skel.set_bone_global_pose(i, (at if lower else backs.get(n, m)) * (bind[n] as Transform3D))
	for i in 2:
		var which: String = [".L", ".R"][i]
		var s := 1.0 - 2.0 * i
		var f: Vector3 = FEET[i]
		var on := Vector3(f.x, ground(f.x, f.z + 0.05) + ANKLE, f.z)
		var hip := at * aims._at("upperleg01" + which)
		hips_at[i] = hip
		aims._leg(which, hip, on, Vector3(s * 0.22, 1.0, 0.6))
		aims._place(["foot", "toe"], which, Transform3D(Basis(Vector3.UP, OUT[i]), on) * Transform3D(Basis.IDENTITY, -aims._at("foot" + which)))
		knees[i] = skel.get_bone_global_pose(skel.find_bone("lowerleg01" + which)).origin
		_arm_of(i, which, s, m)
	_head(m)

func _arm_of(i: int, which: String, s: float, m: Transform3D) -> void:
	var shoulder := m * aims._at("upperarm01" + which)
	# her wrists lie on her knees and the hands hang down between them
	var rest := knees[i] + Vector3(-s * 0.016, 0.080, 0.004)
	var fingers := Vector3(-s * 0.50, -0.50, 0.70).normalized()
	var back := Vector3(s * 0.14, 0.86, 0.46)
	# or they are held out with the palms to the warmth, never quite still
	var out := Vector3(s * (0.112 + 0.010 * sin(clock * 0.61 + i)), 0.660 + 0.010 * sin(clock * 0.83 + i * 1.3), 0.470 + 0.012 * sin(clock * 0.47 + i * 2.0))
	var k := clampf(warming.x, 0.0, 1.0)
	var hand := rest.lerp(out, k) + Vector3(s * 0.02, 0.045, 0.02) * sin(PI * k)
	fingers = fingers.slerp(Vector3(-s * 0.20, 0.62 + 0.08 * sin(clock * 0.55 + i), 0.76).normalized(), k)
	back = back.lerp(Vector3(s * 0.14, 0.74, -0.60), k)
	if i == 1 and reach > 0.0:
		hand = hand.lerp(wrist_to, reach)
		fingers = fingers.slerp(fingers_to, reach)
		back = back.lerp(back_to, reach)
	if i == 0 and left > 0.0:
		hand = hand.lerp(left_to, left)
		fingers = fingers.slerp(left_fingers, left)
		back = back.lerp(left_back, left)
	var pole := Vector3(s * 0.85, -0.55, -0.35)
	if by_leaf: # her elbow hangs down when she holds paper before her
		pole = pole.lerp(Vector3(s * 0.42, -1.0, -0.20), left if i == 0 else reach)
	aims._arm(which, -s, shoulder, hand, fingers, back, pole)
	elbows[i] = skel.get_bone_global_pose(skel.find_bone("lowerarm01" + which)).origin
	wrists[i] = skel.get_bone_global_pose(skel.find_bone("wrist" + which)).origin
	_fingers(which, fingers, -back, k)
	if leafs.has(i) and (i == 0 or by_leaf) and (left if i == 0 else reach) > 0.0:
		var how: Dictionary = leafs[i]
		for b: int in how.closed:
			skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b).slerp((how.open[b] as Quaternion).slerp(how.closed[b], left_clasp if i == 0 else clasp), left if i == 0 else reach))
	elif i == 1 and reach > 0.0 and closed:
		for b: int in closed:
			skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b).slerp((ready_[b] as Quaternion).slerp(closed[b], clasp), reach))

# ---------- a sheet of paper in her hands (note.gd): the thumb on one side of it and the fingers on the other

var left := 0.0 # the same as `reach`, `wrist_to`, `fingers_to`, `back_to` and `clasp`, for her left hand, which only ever holds paper
var left_to := Vector3.ZERO
var left_fingers := Vector3.FORWARD
var left_back := Vector3.UP
var left_clasp := 0.0
var by_leaf := false # her right hand holds paper now, and no bottle
var leafs := {} # for each hand: how its fingers are, and where the sheet is in it

## Works out once how a hand holds a sheet. With `two` only the first finger is behind it, and the others are bent into the palm.
func learn_leaf(i: int, two: bool) -> void:
	var which: String = [".L", ".R"][i]
	var s := 1.0 - 2.0 * i
	var fingers := Vector3(-s * 0.80, 0.25, 0.45).normalized()
	var back := Vector3(s * 0.2, -0.2, 1.0)
	back = (back - fingers * back.dot(fingers)).normalized()
	aims._arm(which, -s, backs["spine01"] * aims._at("upperarm01" + which), Vector3(s * 0.12, 0.80, 0.40), fingers, back, Vector3(s * 0.85, -0.55, -0.35))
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
	var to := on + n * (FLESH + 0.0006)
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
	leafs[i] = how
	pose()

## Where her wrist, her fingers and the back of her hand must be to hold a sheet there: `g` as held() of note.gd gives it, in this node's space
func for_leaf(i: int, g: Transform3D) -> Array:
	var w: Transform3D = g * (leafs[i].held as Transform3D).affine_inverse()
	return [w * (leafs[i].wrist as Vector3), w.basis * (leafs[i].fingers as Vector3), w.basis * (leafs[i].back as Vector3)]

## And where a sheet in that hand is now
func leaf_in(i: int) -> Transform3D:
	var which: String = [".L", ".R"][i]
	return skel.get_bone_global_pose(skel.find_bone("wrist" + which)) * (bind["wrist" + which] as Transform3D).affine_inverse() * (leafs[i].held as Transform3D)

# ---------- a bottle in her right hand (bottle.gd). It is held by its neck, upright when her thumb is up

const Bottle := preload("res://scripts/bottle.gd")
const NECK := 0.170 # how high on the bottle the middle of her hand is
const OUTWARDS := Vector2(0.090, 0.043) # from her wrist to the middle of the bottle: along her fingers, and out of her palm
const FLESH := 0.0078

## Where her wrist, her fingers and the back of her hand must be to hold a bottle that stands like this. `ahead` is roughly the way her fingers point.
static func for_bottle(g: Transform3D, ahead: Vector3) -> Array:
	var up := g.basis.y.normalized()
	var f := (ahead - up * ahead.dot(up)).normalized()
	var palm := up.cross(f)
	return [g * Vector3(0, NECK, 0) - f * OUTWARDS.x - palm * OUTWARDS.y, f, -palm]

## Where a bottle in her hand is now, in this node's space
func bottle_in_hand() -> Transform3D:
	var w := skel.get_bone_global_pose(skel.find_bone("wrist.R")) * (bind["wrist.R"] as Transform3D).affine_inverse()
	return w * held_so

var held_so := Transform3D.IDENTITY

## Works out once how her fingers close round the neck: each bends until it touches, and the thumb goes round the other side
func learn_clasp() -> void:
	var g := Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.62, 0.42))
	var a := for_bottle(g, Vector3(0.1, 0, 1))
	aims._arm(".R", 1.0, backs["spine01"] * aims._at("upperarm01.R"), a[0], a[1], a[2], Vector3(-0.85, -0.55, -0.35))
	var w := skel.get_bone_global_pose(skel.find_bone("wrist.R")) * (bind["wrist.R"] as Transform3D).affine_inverse()
	var is_at := w * aims._at("wrist.R")
	g.origin += is_at - (a[0] as Vector3) # had it been out of reach
	held_so = w.affine_inverse() * g
	var palm: Vector3 = -a[2]
	var bone := func(f: int, j: int) -> int: return skel.find_bone("finger%d-%d.R" % [f, j])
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
	var gap := func(p: Vector3) -> float: # from the skin of the bottle
		var q := g.affine_inverse() * p
		var out := Vector2(q.x, q.z).length()
		var near := INF
		for dy: float in [-0.006, 0.0, 0.006]: # a finger is as high as it is thick
			near = minf(near, out - Bottle.wide(q.y + dy))
		return near
	var forward: Vector3 = a[1]
	for f in range(2, 6):
		var d := ((at.call(f, 2) as Vector3) - (at.call(f, 1) as Vector3)).normalized()
		var flat := (forward + (d - forward * d.dot(forward)) * 0.25).normalized()
		spin.call(f, 1, d.cross(flat), d.angle_to(flat))
	var half := {}
	for f in range(2, 6):
		for j in range(1, 4):
			var turned := 0.0
			while turned < [1.40, 1.60, 1.05][j - 1]:
				spin.call(f, j, forward.cross(palm), 0.02)
				turned += 0.02
				var least := INF
				for k in range(j, 4):
					for u: float in [0.35, 0.7, 1.0]:
						least = minf(least, gap.call((at.call(f, k) as Vector3).lerp(end.call(f, k), u)))
				if least < FLESH:
					spin.call(f, j, forward.cross(palm), -0.02)
					break
	var to := g * Vector3(0, NECK + 0.010, 0) + (palm * 0.80 - forward * 0.62).normalized() * (Bottle.LID + FLESH + 0.0015)
	for go in 60:
		for j: int in [3, 2, 1]:
			var on: Vector3 = at.call(1, j)
			var now := ((end.call(1, 3) as Vector3) - on).normalized()
			var want := (to - on).normalized()
			if now.angle_to(want) > 0.002:
				spin.call(1, j, now.cross(want), minf(now.angle_to(want) * [0.5, 0.35, 0.2][j - 1], 0.08))
	for f in range(1, 6):
		for j in range(1, 4):
			var b: int = bone.call(f, j)
			closed[b] = skel.get_bone_pose_rotation(b)
			var rest := (skel.get_bone_global_rest(skel.get_bone_parent(b)).basis.get_rotation_quaternion().inverse() * skel.get_bone_global_rest(b).basis.get_rotation_quaternion())
			ready_[b] = rest.slerp(closed[b], 0.38)
	pose()

## The model's fingers are spread wide. They close up beside each other and bend a little, the small one the most.
func _fingers(which: String, along: Vector3, palm: Vector3, open: float) -> void:
	palm = (palm - along * palm.dot(along)).normalized()
	for f in range(2, 6):
		var joints: Array[int] = []
		var poses: Array[Transform3D] = []
		for j in range(1, 4):
			joints.append(skel.find_bone("finger%d-%d%s" % [f, j, which]))
			poses.append(skel.get_bone_global_pose(joints[-1]))
		var points := (poses[1].origin - poses[0].origin).normalized()
		var flat := (points - palm * points.dot(palm)).normalized()
		var together := Basis.IDENTITY.slerp(Basis(Quaternion(flat, along)), lerpf(0.72, 0.50, open))
		var axis := (together * flat).cross(palm).normalized()
		var alive := 0.03 * sin(clock * (0.5 + 0.13 * f) + f * 1.7)
		var bends := [lerpf(0.20 + 0.055 * f, 0.02 + 0.02 * f, open) + alive, lerpf(0.26 + 0.05 * f, 0.05 + 0.03 * f, open) + alive, lerpf(0.18, 0.06, open)]
		# it lies on her leg: it bends until it touches it, and no further
		var most := 1.0
		if _into_leg(which, _finger(poses, axis, bends, together, 1.0)):
			var less := -0.6
			for go in 9:
				var half := (less + most) * 0.5
				if _into_leg(which, _finger(poses, axis, bends, together, half)):
					most = half
				else:
					less = half
			most = less
		var at := _finger(poses, axis, bends, together, most)
		for j in 3:
			skel.set_bone_global_pose(joints[j], at[j])
	# the thumb comes in towards the forefinger
	var t := skel.find_bone("finger1-1" + which)
	var at := skel.get_bone_global_pose(t)
	var way := (skel.get_bone_global_pose(skel.find_bone("finger1-3" + which)).origin - at.origin).normalized()
	at.basis = Basis.IDENTITY.slerp(Basis(Quaternion(way, along)), 0.34) * at.basis
	skel.set_bone_global_pose(t, at)

func _finger(poses: Array[Transform3D], axis: Vector3, bends: Array, together: Basis, much: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var bent := Transform3D.IDENTITY
	for j in 3:
		var b := Basis(axis, bends[j] * much)
		if j == 0:
			b = b * together
		var on := bent * poses[j].origin
		bent = Transform3D(b, on - b * on) * bent
		out.append(bent * poses[j])
	return out

func _into_leg(which: String, finger: Array[Transform3D]) -> bool:
	var i := 0 if which == ".L" else 1
	var ankle := skel.get_bone_global_pose(skel.find_bone("foot" + which)).origin
	for p: Vector3 in [finger[1].origin, finger[2].origin, finger[2] * Vector3(0, 0.018, 0)]:
		for limb: Array in [[hips_at[i], knees[i], 0.080, 0.062], [knees[i], ankle, 0.062, 0.050]]:
			var d: Vector3 = limb[1] - limb[0]
			var t := clampf((p - limb[0]).dot(d) / d.length_squared(), 0.0, 1.0)
			if p.distance_to(limb[0] + d * t) < lerpf(limb[2], limb[3], t) + 0.008:
				return true
	return false

## Neck and head share the turn, and the eyes do the rest
func _head(m: Transform3D) -> void:
	var up := m.basis.y
	var across := m.basis.x
	for q: Array in [["neck01", 0.30, 0.35], ["head", 0.70, 0.65]]:
		var i := skel.find_bone(q[0])
		var at := skel.get_bone_global_pose(i)
		at.basis = Basis(up, yaw.x * q[1]) * Basis(across, -nod.x * q[2]) * at.basis
		skel.set_bone_global_pose(i, at)
	var head := skel.get_bone_global_pose(skel.find_bone("head")).basis * (bind["head"] as Transform3D).basis.inverse()
	for e: String in ["eye.L", "eye.R"]:
		var i := skel.find_bone(e)
		var at := skel.get_bone_global_pose(i)
		at.basis = Basis(head.y.normalized(), eyes.x) * Basis(head.x.normalized(), -eyes.y) * at.basis
		skel.set_bone_global_pose(i, at)

## Moves towards `to` without a jerk at the start or the end: x is where it is, y how fast it goes
static func ease_to(v: Vector2, to: float, quick: float, dt: float) -> Vector2:
	var x := v.x - to
	var f := exp(-quick * dt)
	var c := v.y + quick * x
	return Vector2(to + (x + c * dt) * f, (v.y - quick * c * dt) * f)

## One moment of her sitting there
func live(dt: float) -> void:
	dt = minf(dt, 0.1)
	clock += dt
	next_warm -= dt
	if next_warm < 0.0: # she holds her hands to the fire for a while
		warm_to = 1.0 - warm_to
		next_warm = rng.randf_range(7.0, 12.0) if warm_to > 0.5 else rng.randf_range(12.0, 26.0)
	next_shift -= dt
	if next_shift < 0.0:
		next_shift = rng.randf_range(8.0, 19.0)
		lean_to = rng.randf_range(-0.09, 0.07)
		side_to = rng.randf_range(-0.09, 0.09)
	warming = ease_to(warming, warm_to, 3.2, dt)
	leaning = ease_to(leaning, lean_to, 1.7, dt)
	side = ease_to(side, side_to, 1.5, dt)
	_look(dt)
	pose()
	for k in 2:
		_hang(dt * 0.5)
	_face(dt)

func _look(dt: float) -> void:
	next_look -= dt
	var places: Array = sees.call()
	if looks_at >= places.size(): # Wren has gone again
		looks_at = 0
	if next_look < 0.0 and places:
		# mostly the fire, which is the first; each has how likely it is
		var all := 0.0
		for p: Array in places:
			all += p[1]
		var pick := rng.randf() * all
		for i in places.size():
			pick -= places[i][1]
			if pick <= 0.0:
				looks_at = i
				break
		next_look = rng.randf_range(2.6, 6.5)
	var to: Vector3 = global_transform.affine_inverse() * (gaze if gaze != Vector3.INF else (places[mini(looks_at, places.size() - 1)][0] if places else global_transform * Vector3(0, 0.35, 2.7)))
	var eye := Vector3(0, 1.14, 0.26)
	var d: Vector3 = to - eye
	var want := Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	want.x = clampf(want.x, -1.45, 1.45)
	turn = ease_to(turn, want.x * 0.24, 1.8, dt)
	var over: float = want.x - turn.x
	yaw = ease_to(yaw, clampf(over * 0.80, -0.95, 0.95), 4.2, dt)
	# her back leans forwards, so looking straight ahead already means lifting her head
	var bow: float = 0.32 + leaning.x * 1.3
	nod = ease_to(nod, clampf((want.y + bow) * 0.72, -0.35, 0.60), 4.2, dt)
	next_dart -= dt
	if next_dart < 0.0: # the eyes are never still
		next_dart = rng.randf_range(0.35, 1.7)
		dart = Vector2(rng.randf_range(-0.045, 0.045), rng.randf_range(-0.03, 0.03))
	var aim := Vector2(clampf(over - yaw.x, -0.42, 0.42), clampf(want.y + bow - nod.x, -0.38, 0.28)) + dart
	eyes = eyes.lerp(aim, 1.0 - exp(-dt * 26.0))

## In the world: where her eyes are, and where her breath leaves her, with -Z pointing out of her mouth
func eyes_at() -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone("eye.L")).origin.lerp(skel.get_bone_global_pose(skel.find_bone("eye.R")).origin, 0.5)

func mouth_at() -> Transform3D:
	var h := skel.get_bone_global_pose(skel.find_bone("head"))
	var b := h.basis * (bind["head"] as Transform3D).basis.inverse()
	return skel.global_transform * Transform3D(b.orthonormalized() * Basis(Vector3.UP, PI), h * ((bind["head"] as Transform3D).affine_inverse() * Vector3(0, 1.498, 0.165)))

func _face(dt: float) -> void:
	next_blink -= dt
	if next_blink < 0.0:
		next_blink = rng.randf_range(1.9, 5.6)
		blink = 0.0
	blink = minf(1.0, blink + dt / 0.24)
	var shut := sin(PI * pow(blink, 0.7)) if blink < 1.0 else 0.0
	for n: String in mood:
		face[n] = lerpf(face.get(n, 0.0), mood[n], 1.0 - exp(-dt * 3.0))
	her.express(face)
	speaks = maxf(0.0, speaks - dt)
	mouth = lerpf(mouth, absf(sin(clock * 9.0) * sin(clock * 5.3 + 1.0)) * 0.26 if speaks > 0.0 else 0.0, 1.0 - exp(-dt * 16.0))
	her.express({"jawOpen": mouth})
	# the lids go down with the eyes
	var low := clampf(-eyes.y * 0.75, 0.0, 0.34)
	her.express({"eyeBlinkLeft": maxf(shut, low), "eyeBlinkRight": maxf(shut, low)})

## How far forwards her coat reaches at each place on her front, in the standing model
func _feel_front() -> void:
	var v: PackedVector3Array = her.parts["jacket"].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in v:
		if absf(p.x) < 0.2 and p.z > 0.0:
			var c := Vector2i(floori(p.x / 0.03), floori(p.y / 0.03))
			front[c] = maxf(front.get(c, 0.0), p.z)

func _reach(p: Vector3) -> float:
	var c := Vector2i(floori(p.x / 0.03), floori(p.y / 0.03))
	return maxf(front.get(c, 0.0), maxf(front.get(c + Vector2i(1, 0), 0.0), front.get(c - Vector2i(1, 0), 0.0)))

## Hangs the braid and the end of the scarf from her chest. They fall by their weight, and lie on her coat and her legs.
func _hang(dt: float) -> void:
	var top: Transform3D = backs["spine01"]
	for c: Dictionary in chains:
		var n: int = c.rest.size()
		if not c.at:
			for p: Vector3 in c.rest:
				c.at.append(global_transform * (top * p))
			c.was = c.at.duplicate()
		var here := global_transform.affine_inverse()
		var p: Array[Vector3] = []
		for i in n:
			var now: Vector3 = here * (c.at[i] as Vector3)
			var before: Vector3 = here * (c.was[i] as Vector3)
			p.append(now + (now - before) * exp(-dt * 5.5) + Vector3.DOWN * 9.8 * dt * dt)
			c.was[i] = c.at[i]
		for go in 4:
			for i: int in c.held:
				p[i] = top * (c.rest[i] as Vector3)
			for i in range(c.held, n):
				var far: float = (c.rest[i] as Vector3).distance_to(c.rest[i - 1])
				var way := (p[i] - p[i - 1]).normalized()
				# it is thick: it does not fold sharply
				var before: Vector3 = (p[i - 1] - p[i - 2]).normalized() if i > 1 else (top.basis * ((c.rest[1] as Vector3) - c.rest[0])).normalized()
				var bend := way.angle_to(before)
				if bend > 0.62:
					way = before.slerp(way, 0.62 / bend)
				p[i] = p[i - 1] + way * far
				p[i] = _outside(p[i], c.off[i])
		for i in n:
			c.at[i] = global_transform * p[i]
		for i in n - 1:
			var name_ := skel.get_bone_name(c.bones[i])
			var was: Vector3 = (top.basis * ((c.rest[i + 1] as Vector3) - c.rest[i])).normalized()
			var b := Basis(Quaternion(was, (p[i + 1] - p[i]).normalized())) * top.basis
			skel.set_bone_global_pose(c.bones[i], Transform3D(b, p[i] - b * (c.rest[i] as Vector3)) * (bind[name_] as Transform3D))

## Out of her coat and her legs
func _outside(p: Vector3, thick: float) -> Vector3:
	for n: String in ["spine01", "spine02", "spine03", "spine04", "spine05"]:
		var b: Transform3D = backs[n]
		var q := p * b # the same as its inverse times p, as nothing is scaled
		if q.y > aims._at(n).y - 0.02 or n == "spine05": # this part of her back is the one behind it
			var most := _reach(q)
			if most > 0.0 and q.z < most + thick:
				q.z = most + thick
				p = b * q
			break
	for i in 2:
		for limb: Array in [[hips_at[i], knees[i], 0.086, 0.070], [wrists[i], elbows[i], 0.040, 0.062]]:
			var a: Vector3 = limb[0]
			var d: Vector3 = limb[1] - a
			var t := clampf((p - a).dot(d) / d.length_squared(), 0.0, 1.0)
			var on := a + d * t
			var r: float = lerpf(limb[2], limb[3], t) + thick
			if p.distance_to(on) < r:
				p = on + (p - on).normalized() * r
	return p

func _process(dt: float) -> void:
	live(dt)
