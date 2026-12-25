extends Node3D
## Wren's two hands when he finds Ines's scarf (crossing.gd): the left tips the crate back, the right closes on the scarf,
## draws it out and lifts it, and the left takes its weight. As in kill.gd, the things lead and the arms follow.
## This node lies on the ground under the crate, turned as it is: X to his right, Y up, and he kneels on the Z side.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const EYE := Vector3(0.0, 0.80, 0.80)
const AT := Vector3(-0.02, 0.06, 0.26)
const SEEN := Vector3(-0.03, 0.44, 0.34) # what he looks at once he holds it up
const FOV := 52.0
const DEEP := 0.52 # the crate, from front to back
const HIGH := 0.46
const SHOW := Vector3(0.115, 0.545, 0.43)
const LAP := Vector3(-0.150, 0.455, 0.46)
var crate: Node3D
var scarf: MeshInstance3D
var stood := Transform3D.IDENTITY # the crate, before
var left: Node3D
var right: Node3D
var sleeves: Array[Sleeve] = []
var grip := Transform3D.IDENTITY # where the cloth runs through his fist
var open := {} # how the fingers lie, open and closed
var closed := {}
var lay := Vector3.ZERO # where the scarf lies that he takes hold of
var clock := 0.0
# what the scene moves, each from 0 to 1
var push := 0.0 # the left hand comes to the crate
var tip := 0.0
var reach := 0.0
var close := 0.0
var lift := 0.0
var cradle := 0.0
var away := 0.0

func _init(the_crate: Node3D, the_scarf: MeshInstance3D) -> void:
	crate = the_crate
	scarf = the_scarf

func _ready() -> void:
	stood = crate.transform
	left = Hand.new(false)
	right = Hand.new(true)
	add_child(left)
	add_child(right)
	left.drape([[-0.10, 0.05, 0.15], [0.06, 0.16, 0.12], [0.08, 0.18, 0.14], [0.10, 0.20, 0.15], [0.12, 0.22, 0.16]], 0.5)
	var first := _bones()
	right.drape([[-0.25, 0.05, 0.20], [0.25, 0.35, 0.22], [0.28, 0.38, 0.24], [0.30, 0.40, 0.25], [0.32, 0.42, 0.26]], 0.8)
	open = _bones()
	_pose(first, first, 0.0)
	grip = right.hold(0.017, 0.0)
	closed = _bones()
	for i in 2:
		sleeves.append(Sleeve.new(i))
		sleeves[i].lean = 0.10
		add_child(sleeves[i])
	for m: Node in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lay = scarf.p[scarf.grip]
	_place()

func _bones() -> Dictionary:
	var out := {}
	for i in right.skel.get_bone_count():
		if right.skel.get_bone_name(i).begins_with("finger"):
			out[i] = right.skel.get_bone_pose(i)
	return out

func _pose(a: Dictionary, b: Dictionary, t: float) -> void:
	for i: int in a:
		right.skel.set_bone_pose(i, (a[i] as Transform3D).interpolate_with(b[i], t))

func _process(dt: float) -> void:
	clock += dt
	_place()

## Which way a hand is turned
func _turned(fingers: Vector3, palm: Vector3, is_right: bool) -> Basis:
	var z := -fingers.normalized()
	var x := -palm if is_right else palm
	x = (x - z * x.dot(z)).normalized()
	return Basis(x, z.cross(x), z)

func _ease(t: float) -> float:
	return smoothstep(0.0, 1.0, t)

func _place() -> void:
	var shake := Vector3(sin(clock * 1.7), sin(clock * 1.3 + 1.0), sin(clock * 1.1 + 2.0)) * 0.0022
	# the crate tips back over its far edge
	var over := Basis(Vector3.RIGHT, -0.31 * _ease(tip))
	var edge := Vector3(0, 0, -DEEP / 2.0)
	var tipped := Transform3D(over, edge - over * edge)
	crate.transform = stood * tipped
	# the left hand: flat on its near edge, and later under the scarf
	var on := tipped * Transform3D(_turned(Vector3(0.12, -0.05, -1.0), Vector3.DOWN, false), Vector3(-0.27, HIGH + 0.024, DEEP / 2.0 + 0.045))
	var off := Transform3D(_turned(Vector3(0.2, -0.3, -1.0), Vector3(0.4, -1, 0), false), Vector3(-0.42, 0.20, 0.98))
	var l := off.interpolate_with(on, _ease(push))
	l.origin.y += 0.07 * sin(_ease(push) * PI)
	if cradle > 0.0:
		var c := _ease(cradle)
		var lap := Transform3D(_turned(Vector3(0.45, 0.10, -1.0), Vector3(0.10, 1.0, 0.15), false), Vector3.ZERO)
		# from below to where the cloth hangs, and then up with it
		var cloth: Vector3 = scarf.palm
		lap.origin = cloth + shake - lap.basis * Vector3(0.026, 0.0, -0.080)
		l = off.interpolate_with(lap, _ease(clampf(cradle / 0.55, 0.0, 1.0)))
		scarf.rests = smoothstep(0.45, 0.60, cradle)
		var free: Vector3 = scarf.p[scarf.under]
		scarf.palm = free if cradle < 0.45 else scarf.palm.lerp(LAP.lerp(Vector3(-0.22, 0.10, 0.95), _ease(away)), 0.10 + 0.9 * _ease(away))
		l.origin.y -= 0.05 * (1.0 - c)
	left.visible = push > 0.0 or cradle > 0.0
	# the right hand leads the scarf
	var down := _turned(Vector3(-0.18, -0.52, -0.85), Vector3(-0.10, -0.90, 0.45), true)
	var up := _turned(Vector3(-0.42, 0.05, -0.90), Vector3(-0.62, -0.78, -0.10), true)
	var r := _ease(reach)
	var u := _ease(lift)
	var take := lay + Vector3.UP * lerpf(0.045, 0.030, _ease(close))
	var at := Vector3(0.34, 0.16, 1.00).lerp(take, r) + Vector3.UP * 0.09 * sin(r * PI)
	if lift > 0.0: # towards him first, out from under the crate, and then up
		at = take.bezier_interpolate(take + Vector3(0.03, 0.05, 0.16), SHOW + Vector3(0.0, -0.22, 0.08), SHOW, u)
	at = at.lerp(Vector3(0.30, 0.10, 0.98), _ease(away)) + shake * u
	var turn := Basis(down.get_rotation_quaternion().slerp(up.get_rotation_quaternion(), smoothstep(0.25, 1.0, u)))
	_pose(open, closed, _ease(close))
	right.visible = reach > 0.0
	scarf.fist = Transform3D(turn, at) * Transform3D(grip.basis, Vector3.ZERO)
	scarf.grab = smoothstep(0.45, 1.0, close)
	var wrist := at - turn * grip.origin
	for i in 2:
		sleeves[i].visible = [left, right][i].visible
	if left.visible:
		left.transform = l
		sleeves[0].follow(left, EYE + Vector3(-0.22, -0.26, 0.10), Vector3(-0.80, -0.65, 0.25))
	if right.visible:
		right.transform = Transform3D(turn, wrist)
		sleeves[1].follow(right, EYE + Vector3(0.22, -0.26, 0.10), Vector3(0.80, -0.65, 0.25))
