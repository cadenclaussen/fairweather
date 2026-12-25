extends Node3D
## Wren holds up Ines's scarf in front of him (race.gd): his right hand closed round it, and the cloth hanging from it (scarf.gd).
## It hangs on the camera. `up` brings it into view, from 0 to 1.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const Scarf := preload("res://scripts/scarf.gd")
const HIGH := 1.75 # scarf.gd counts from its ground: this far below his eyes
const SHOW := Vector3(0.215, -0.125, -0.72)
const AWAY := Vector3(0.30, -0.62, -0.26)
var up := 0.0
var cloth: MeshInstance3D
var hand: Node3D
var sleeve: Sleeve
var grip := Transform3D.IDENTITY
var clock := 0.0

func _init(wool: Material) -> void:
	cloth = Scarf.new(wool)
	cloth.round_fist = 0.036

func _ready() -> void:
	hand = Hand.new(true)
	add_child(hand)
	grip = hand.hold(0.017, 0.0)
	sleeve = Sleeve.new(1)
	add_child(sleeve)
	cloth.position.y = -HIGH
	add_child(cloth)
	for m: Node in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# it starts out hanging from his fist, below the view
	var fist := _fist()
	for i in cloth.COUNT:
		cloth.p[i] = fist.origin + Vector3(0.02 * signf(i - cloth.grip), -absf(i - cloth.grip) * cloth.STEP, 0.0)
	cloth.old = cloth.p.duplicate()
	cloth.grab = 1.0
	cloth.awake = true
	_process(0.0)

func _turned() -> Basis:
	var z := -Vector3(-0.42, 0.05, -0.90).normalized()
	var x := Vector3(0.62, 0.78, 0.10)
	x = (x - z * x.dot(z)).normalized()
	return Basis(x, z.cross(x), z)

func _fist() -> Transform3D:
	var at := AWAY.lerp(SHOW, smoothstep(0.0, 1.0, up)) + Vector3(sin(clock * 1.7), sin(clock * 1.3 + 1.0), 0.0) * 0.0022
	return Transform3D(_turned(), at + Vector3.UP * HIGH)

func _process(dt: float) -> void:
	clock += dt
	var at := _fist()
	cloth.fist = at * Transform3D(grip.basis, Vector3.ZERO)
	hand.transform = Transform3D(at.basis, at.origin - Vector3.UP * HIGH - at.basis * grip.origin)
	sleeve.follow(hand, Vector3(0.22, -0.26, 0.10), Vector3(0.80, -0.65, 0.25))
