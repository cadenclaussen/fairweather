extends "res://scripts/scene_hands.gd"
## A scene in which Wren crouches between Ines and Tomas, his back to the fire: peaches.gd and chat.gd. This node stands on the snow there and looks
## along -Z at the middle between them: Ines is on his left and Tomas on his right, both about as far as two arms reach.

const OFF := 0.72 # how far before the line from one to the other
const HERE := Vector3(0, 1.00, 0) # his eyes when he crouches
const NEAR := 2.0
var ines: Node3D
var state := ""
var t := 0.0
var ends := 0.0
var said := {}
var tomas_until := 0.0

func _init(w: Node3D, her: Node3D) -> void:
	world = w
	ines = her

func _ready() -> void:
	super()
	var a: Vector3 = world.tomas.global_position
	var b: Vector3 = ines.global_position
	var way := (b - a) * Vector3(1, 0, 1)
	var out := way.cross(Vector3.UP).normalized()
	var mid := (a + b) * 0.5
	if out.dot(Vector3(world.FIRE.x, mid.y, world.FIRE.y) - mid) < 0.0:
		out = -out
	var p := mid + out * OFF
	global_position = Vector3(p.x, world.height(p.x, p.z), p.z)
	global_rotation.y = atan2(out.x, out.z)

## Whether he is here and looks at one of them
func _looks(p: CharacterBody3D) -> bool:
	if world.fireside.busy() or p.held or p.rolling > 0.0 or p.crouched or ways and grips[0].is_empty():
		return false
	var at := to_local(p.global_position)
	if Vector2(at.x, at.z).length() > NEAR or at.z < -0.55:
		return false
	var way: Vector3 = -p.cam.global_basis.z
	return way.dot((ines.eyes_at() - p.cam.global_position).normalized()) > 0.88 or way.dot((tomas_eyes() - p.cam.global_position).normalized()) > 0.88

func begin(p: CharacterBody3D, what: String) -> void:
	state = what
	t = 0.0
	said = {}
	tomas_until = 0.0
	take_over(p)
	from[2] = clampf(from[2], -1.2, 1.2)
	cutscene(true)
	ines.warm_to = 0.0
	ines.next_warm = 99.0
	ines.next_shift = 99.0
	ines.side_to = 0.0
	ines.lean_to = 0.0

func finish() -> void:
	state = ""
	ines.gaze = Vector3.INF
	ines.bite = 0.0
	ines.next_warm = 8.0
	ines.next_shift = 6.0
	world.tomas.bite = 0.0
	world.tomas.talking = false
	world.tomas.gaze = Vector3.ZERO
	cutscene(false)
	let_go()

func _process(dt: float) -> void:
	if not state:
		return
	t += dt
	pose(dt)
	if t >= ends:
		finish()

func pose(_dt: float) -> void:
	pass

func once(what: String, when: float) -> bool:
	if t < when or said.has(what):
		return false
	said[what] = true
	return true

func line(when: float, who: String, what: String) -> void:
	if once(what, when):
		say(who, what)
		var long := 0.35 + what.length() * 0.055
		if who == "Ines":
			ines.speaks = long
		elif who == "Tomas":
			tomas_until = t + long

func heard(when: float, n: String, louder := 0.0, at := Vector3.INF) -> void:
	if once("%s %.2f" % [n, when], when):
		sound(n, louder, at)

## Yaw and pitch from `at` to something in the world
func to_see(at: Vector3, what: Vector3) -> Vector2:
	var d := to_local(what) - at
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func tomas_eyes() -> Vector3:
	var h: Node3D = world.tomas
	return h.skel.global_transform * h.skel.get_bone_global_pose(h.rest["head"][0]).origin + Vector3.UP * 0.05

func fire_at() -> Vector3:
	return Vector3(world.FIRE.x, world.height(world.FIRE.x, world.FIRE.y) + 0.28, world.FIRE.y)

func ground(at: Vector3) -> float:
	var p := to_global(at)
	return world.height(p.x, p.z) - global_position.y

func stands_up() -> Vector3:
	var at := Vector3(0.02, 0, 0.18)
	return at + Vector3.UP * (1.66 + ground(at))
