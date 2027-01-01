extends Node3D
## Wren's two hands and his eyes in a scene (handover.gd, sample.gd). Everything is in the space of this node, and the scene says where each hand holds
## something at every moment: `hold()`, `eyes()` and `show_eyes()`.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
var world: Node3D
var man: CharacterBody3D
var hands: Array[Node3D] = [] # the right one, and the left one
var sleeves: Array[MeshInstance3D] = []
var opened := [] # how the open hands are
var grips := [{}, {}] # by name: [where the thing is in the hand, how the fingers are]
var ways := {} # by name: how to close a hand on it
var eye := Vector3.ZERO # his eyes: where, yaw and pitch, in this node's space
var yaw := 0.0
var pitch := 0.0
var from := []
var breath := 0.0
var fill := OmniLight3D.new()
var worst := {} # for the checks

func _ready() -> void:
	for right: bool in [true, false]:
		var h := Hand.new(right)
		var who := 0 if right else 1
		h.ready.connect(func() -> void:
			opened.append(_pose(h))
			for n: String in ways:
				if ways[n][0] != who:
					continue
				for i in h.skel.get_bone_count():
					h.skel.set_bone_pose_rotation(i, opened[-1][i])
				grips[who][n] = [ways[n][1].call(h), _pose(h)], CONNECT_ONE_SHOT)
		hands.append(h)
		add_child(h)
		var s := Sleeve.new(who)
		s.lean = 0.03 # or its upper end would come into view
		sleeves.append(s)
		add_child(s)
	fill.light_color = Color(0.92, 0.95, 1.0) # a little light back off the snow
	fill.light_energy = 0.6
	fill.omni_range = 1.6
	fill.light_specular = 0.2
	add_child(fill)
	hide_hands()

func _pose(h: Node3D) -> Array:
	return range(h.skel.get_bone_count()).map(func(b: int) -> Quaternion: return h.skel.get_bone_pose_rotation(b))

func hide_hands() -> void:
	for n: Node3D in hands + sleeves + [fill]:
		n.hide()

## He begins: from now on the scene moves him
func take_over(p: CharacterBody3D) -> void:
	man = p
	p.held = true
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	from = [to_local(p.cam.global_position), wrapf(p.rotation.y - global_rotation.y, -PI, PI), p.cam.rotation.x]

## And he goes on by himself, standing here
func let_go() -> void:
	hide_hands()
	man.neck.transform = Transform3D.IDENTITY
	man.held = false
	man.set_physics_process(true)

static func soft(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

static func part(t: float, a: float, b: float) -> float:
	return soft((t - a) / (b - a))

static func mix(a: Transform3D, b: Transform3D, x: float) -> Transform3D:
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), x)), a.origin.lerp(b.origin, x))

## Where something is at this moment: keys are [when, transform], and it rests at each
static func along(keys: Array, t: float) -> Transform3D:
	var i := 0
	while i < keys.size() - 2 and t >= keys[i + 1][0]:
		i += 1
	return mix(keys[i][1], keys[i + 1][1], part(t, keys[i][0], keys[i + 1][0]))

## Keys: [when, where, yaw, pitch]
func eyes(keys: Array, t: float) -> void:
	var i := 0
	while i < keys.size() - 2 and t >= keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var x := part(t, a[0], b[0])
	eye = (a[1] as Vector3).lerp(b[1], x)
	yaw = lerp_angle(a[2], b[2], x)
	pitch = lerpf(a[3], b[3], x)

func show_eyes(ground: float) -> void:
	var p := to_global(eye + Vector3(0, 0.0035 * sin(breath * 2.1), 0))
	man.global_position = Vector3(p.x, global_position.y + ground, p.z)
	man.rotation.y = yaw + global_rotation.y
	man.neck.transform = Transform3D.IDENTITY
	man.cam.position = Vector3(0, p.y - man.global_position.y, 0)
	man.cam.rotation = Vector3(pitch, 0, 0)
	fill.show()
	fill.position = eye + Basis(Vector3.UP, yaw) * Vector3(0, -0.1, 0.1)

## Something seen from his eyes, in this node's space
func seen(t: Transform3D) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), eye) * t

func shoulder(who: int) -> Vector3:
	var lean := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, minf(0.0, pitch) * 0.55)
	return eye + lean * Vector3(0.20 if who == 0 else -0.20, -0.235, -0.01)

## The way a hand lies on something that runs along `up`, past its thumb, with its wrist on the side of `wrist`
static func lies(up: Vector3, wrist: Vector3) -> Basis:
	var y := up.normalized()
	var x := (wrist - y * wrist.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

func hold(who: int, n: String, g: Transform3D, closed: float, pole := Vector3(0.75, -0.75, 0.25)) -> void:
	var h := hands[who]
	h.show()
	sleeves[who].show()
	for b in opened[who].size():
		h.skel.set_bone_pose_rotation(b, (opened[who][b] as Quaternion).slerp(grips[who][n][1][b], closed))
	h.transform = g * (grips[who][n][0] as Transform3D).affine_inverse()
	var side := 1.0 if who == 0 else -1.0
	sleeves[who].follow(h, shoulder(who), Basis(Vector3.UP, yaw) * Vector3(pole.x * side, pole.y, pole.z))

## His hand comes from `far` and closes on something, or lets it go the same way back: `u` is 0 far off and 1 when he holds it.
## It comes in from the side of its palm, and closes only as far as it has room to (measured on the glove's skin).
func take(who: int, n: String, g: Transform3D, far: Transform3D, u: float) -> void:
	var closed := soft((u - 0.55) / 0.45)
	var on: Transform3D = grips[who][n][0]
	var out: Vector3 = g.basis * (Vector3.RIGHT * 0.041 - on.basis.inverse() * hands[who].palm * 0.021)
	var before := g.origin + out * (1.0 - closed)
	var k := soft(u / 0.55)
	g.origin = far.origin.bezier_interpolate(far.origin.lerp(before, 0.3), before + out * 2.6, before, k)
	g.basis = Basis(far.basis.get_rotation_quaternion().slerp(g.basis.get_rotation_quaternion(), soft(u / 0.45)))
	hold(who, n, g, closed)

## Where the thing would be if his hand hung easily here, on the line of his forearm: for a hand that comes into sight or leaves it
func easy(who: int, n: String, wrist: Vector3, roll := 0.6, bent := 0.0) -> Transform3D:
	var h := hands[who]
	var side := 1.0 if who == 0 else -1.0
	var e: Vector3 = h._bend(shoulder(who), wrist, 0.26, 0.26, Basis(Vector3.UP, yaw) * Vector3(side, -0.1, 0.4))
	var way := (wrist - e).normalized()
	var b := Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Basis(Vector3.UP, yaw) * Vector3.FORWARD)
	return Transform3D(b * Basis(Vector3.BACK, roll * side) * Basis(Vector3.RIGHT, bent), wrist) * (grips[who][n][0] as Transform3D)

func away(who: int) -> void:
	hands[who].hide()
	sleeves[who].hide()

func sound(n: String, louder := 0.0, at := Vector3.INF) -> void:
	if world.sound:
		world.sound.play(n, at if at == Vector3.INF else to_global(at), louder)

func say(who: String, what: String) -> void:
	if world.get("cold"):
		world.cold.say.call(who, what)

func cutscene(on: bool) -> void:
	if world.get("hud"):
		world.hud.cutscene(on)
	if world.get("words") is Label:
		world.words.visible = not on
