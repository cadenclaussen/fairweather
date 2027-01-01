extends RefCounted
## Tomas's right arm in a scene: it leaves his knee, takes something flat between thumb and finger, and goes back (peaches.gd).
## Otherwise his arms only ever lie as the model was made (tomas.gd).

const Roll := preload("res://scripts/roll_body.gd")
const LeafHand := preload("res://scripts/leaf_hand.gd")
var him: Node3D
var skel: Skeleton3D
var aims := Roll.new() # only for its arithmetic
var how := {}
var before := {} # how his arm lies by itself
var rest := [] # and where its wrist, its fingers and its back are then
var side := Vector3.ZERO # which way his elbow points then
var moved: Array[int] = []
var wrist := Vector3.ZERO
var elbow := Vector3.ZERO

func _init(tomas: Node3D, thick: float) -> void:
	him = tomas
	skel = him.skel
	var skin: Skin = him.faces[0].skin
	aims.skel = skel
	for i in skin.get_bind_count():
		aims.bind[String(skin.get_bind_name(i))] = skin.get_bind_pose(i).affine_inverse()
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		aims.bones.append(n)
		if n.ends_with(".R") and (n.begins_with("upperarm") or n.begins_with("lowerarm") or n.begins_with("wrist") or n.begins_with("metacarpal") or n.begins_with("finger")):
			moved.append(i)
			before[i] = skel.get_bone_pose(i)
	var w := _at("wrist.R")
	var f := _at("finger3-1.R") - w
	rest = [w, f.normalized(), f.cross(_at("finger2-1.R") - _at("finger5-1.R")).normalized()]
	var shoulder := _at("upperarm01.R")
	var way := (w - shoulder).normalized()
	side = _at("lowerarm01.R") - shoulder
	side = (side - way * side.dot(way)).normalized()
	how = LeafHand.learn(aims, 1, true, shoulder, shoulder + Vector3(0.04, -0.09, 0.32), thick)
	put_back()

func free_() -> void:
	put_back()
	aims.dark.free()
	aims.free()

func put_back() -> void:
	for i: int in before:
		skel.set_bone_pose(i, before[i])

static func _square(fingers: Vector3, back: Vector3) -> Basis:
	var y := (back - fingers * back.dot(fingers)).normalized()
	return Basis(fingers, y, fingers.cross(y))

func _at(n: String) -> Vector3:
	return skel.get_bone_global_pose(skel.find_bone(n)).origin

## `u`: 0 on his knee, 1 where `g` says (in his space), as in leaf_hand.gd. `closed`: how far the fingers have come together.
## In between it swings out by `by`, so that it does not go through his leg.
func reach(u: float, g: Transform3D, closed: float, by := Vector3.ZERO, pole := Vector3(-0.85, -0.75, 0.10)) -> void:
	if u <= 0.0:
		put_back()
		return
	var to := LeafHand.for_(how, g)
	for i: int in before: # from the same start each time
		skel.set_bone_pose(i, before[i])
	var shoulder := _at("upperarm01.R")
	var hand: Vector3 = (rest[0] as Vector3).lerp(to[0], u) + by * sin(PI * u)
	var turned := _square(rest[1], rest[2]).slerp(_square(to[1], to[2]), u)
	aims._arm(".R", 1.0, shoulder, hand, turned.x, turned.y, side.slerp(pole.normalized(), smoothstep(0.0, 1.0, u)))
	for b: int in how.closed:
		var was: Quaternion = (before[b] as Transform3D).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(b, was.slerp((how.open[b] as Quaternion).slerp(how.closed[b], closed), u))
	var k := smoothstep(0.0, 0.08, u)
	if k < 1.0: # he lifts it from just how it lay
		for i in moved:
			skel.set_bone_pose_rotation(i, (before[i] as Transform3D).basis.get_rotation_quaternion().slerp(skel.get_bone_pose_rotation(i), k))
	wrist = _at("wrist.R")
	elbow = _at("lowerarm01.R")

func held() -> Transform3D:
	return LeafHand.in_hand(how, aims, 1)
