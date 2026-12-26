extends Node3D
## Something in the cabin that he takes with E: he steps up to it, closes his right hand round it, lifts it free, looks at it
## and puts it away. This node has the cabin's own space. What he has is in `had` of built.gd.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const REACH := 0.95 # seconds until his hand has closed round it
const FREE := 0.40 # and until it is off its place
const SHOW := 0.75 # and before his eyes
const LOOK := 1.5
const AWAY := 0.65
enum {LIES, REACHES, FREES, SHOWS, LOOKS, STOWS, GONE}

var room: Node3D
var name_: String # what it is called in built.had
var label: String
var thing: Node3D
var grip: Transform3D # in the thing: Y along what he holds past his thumb, X back towards his wrist
var thick: float
var slant: float
var stands: Vector3 # where he stands
var off: Vector3 # the way it comes free
var sound_: String
var view: Transform3D # where he holds it to look at it, seen from the eyes
var shows: Transform3D # the grip then
var low: float # how far he bends down to it
var tall := 0.0
var hangs: Vector3 # from his grip to its heavy side, in the thing: it swings down in his hand when he lifts it
var swung := 0.0
var state := LIES
var clock := 0.0
var man: CharacterBody3D
var from := []
var to := []
var hand: Node3D
var sleeve: MeshInstance3D
var inside := Transform3D.IDENTITY # what he holds, in the hand
var open := []
var closed := []
var worst := 0.0 # for the checks: how far the thing has been from his closed hand
var starts := Transform3D.IDENTITY

func _init(cabin: Node3D, n: String, words_: String, what: Node3D, how: Dictionary) -> void:
	room = cabin
	name_ = n
	label = words_
	thing = what
	grip = how.grip
	thick = how.thick
	slant = how.get("slant", 0.22)
	stands = how.stands
	off = how.off
	sound_ = how.sound
	shows = how.shows
	low = how.get("low", 0.0)
	hangs = how.get("hangs", Vector3.ZERO)

func _ready() -> void:
	hand = Hand.new(true)
	hand.ready.connect(_fingers, CONNECT_ONE_SHOT)
	sleeve = Sleeve.new(1)
	sleeve.lean = 0.12
	add_child(hand)
	add_child(sleeve)

func _fingers() -> void:
	open = _pose()
	inside = hand.wrap(thick, slant)
	closed = _pose()
	hand.hide()
	sleeve.hide.call_deferred()
	(func() -> void:
		for m: Node in hand.find_children("*", "VisualInstance3D", true, false) + [sleeve]:
			m.layers = room.HANDS
		(sleeve.material_override as BaseMaterial3D).albedo_color = room.SLEEVE).call_deferred()

func _pose() -> Array:
	return range(hand.skel.get_bone_count()).map(func(b: int) -> Quaternion: return hand.skel.get_bone_pose_rotation(b))

func ready_for(p: CharacterBody3D) -> bool:
	if not room.holds(p.global_position) or state != LIES or p.held or p.rolling > 0.0 or p.crouched or not closed:
		return false
	var at := to_local(p.global_position)
	if absf(at.y - room.FLOOR) > 0.45 or Vector2(at.x - stands.x, at.z - stands.z).length() > 1.15:
		return false
	return (-p.cam.global_basis.z).dot((to_global(thing.transform * grip.origin) - p.cam.global_position).normalized()) > 0.90

func words(_p: CharacterBody3D) -> String:
	return "Take " + label

func use(p: CharacterBody3D) -> void:
	man = p
	p.held = true
	p.velocity = Vector3.ZERO
	if low > 0.0:
		p.set_physics_process(false) # or he would stand up again
	state = REACHES
	clock = 0.0
	from = [to_local(p.global_position), p.rotation.y, p.cam.rotation.x]
	var goal: Vector3 = thing.transform * grip.origin
	tall = p.cam.position.y
	var eye := Vector3(stands.x, to_local(p.cam.global_position).y - low, stands.z)
	var way := goal - eye
	var yaw := atan2(-way.x, -way.z) - 0.16 # a little past it, so that his hand comes from the side
	to = [stands, p.rotation.y + angle_difference(p.rotation.y, yaw), clampf(atan2(way.y, Vector2(way.x, way.z).length()) - 0.06, -0.9 if low == 0.0 else -1.2, 0.5)]

func _process(dt: float) -> void:
	if state == LIES or state == GONE:
		return
	clock += dt
	var goal: Transform3D = thing.transform * grip if state == REACHES else Transform3D.IDENTITY
	var seen: Transform3D = man.cam.global_transform
	seen = global_transform.affine_inverse() * seen
	var under := Transform3D(shows.basis, Vector3(0.24, -0.70, -0.22))
	match state:
		REACHES:
			var t := smoothstep(0.0, 0.8, clock / REACH)
			_stand(from, to, t)
			man.cam.position.y = tall - low * t
			var there := smoothstep(0.0, 0.70, clock / REACH)
			var beside := smoothstep(0.52, 0.86, clock / REACH)
			var g := goal
			g.origin += (g.basis.x * 0.085 - g.basis * (inside.basis.inverse() * hand.palm) * 0.035) * (1.0 - beside)
			var up: Transform3D = seen * under
			g = Transform3D(Basis(up.basis.get_rotation_quaternion().slerp(g.basis.get_rotation_quaternion(), smoothstep(0.1, 0.8, there))), up.origin.lerp(g.origin, there))
			_hand(g, smoothstep(0.76, 1.0, clock / REACH))
			if clock >= REACH:
				_next(FREES)
				starts = thing.transform * grip
				_sound(sound_, 0.0)
		FREES:
			var g := starts
			g.origin += off * smoothstep(0.0, 1.0, clock / FREE)
			_hold(g)
			if clock >= FREE:
				_next(SHOWS)
				starts = seen.affine_inverse() * g
				from = [to_local(man.global_position), man.rotation.y, man.cam.rotation.x]
				to = [from[0] + Basis(Vector3.UP, from[1]) * Vector3(0, 0, 0.16), from[1], -0.10]
				_sound("cloth", 0.0)
		SHOWS:
			var t := _soft(clock / SHOW)
			_stand(from, to, t)
			man.cam.position.y = tall - low * (1.0 - t)
			swung = smoothstep(0.15, 0.95, clock / SHOW)
			_hold(_seen(man) * _between(starts, shows, t))
			if clock >= SHOW:
				_next(LOOKS)
		LOOKS:
			# he turns it a little in the light
			var turn := sin(clock / LOOK * PI) * 0.30
			var g := shows
			g.basis = Basis(Vector3.UP, turn * 0.8) * Basis(Vector3.RIGHT, -turn * 0.25) * g.basis
			_hold(seen * g)
			if clock >= LOOK:
				_next(STOWS)
				_sound("cloth", 2.0)
		STOWS:
			_hold(seen * _between(shows, under, _soft(clock / AWAY)))
			if clock >= AWAY:
				state = GONE
				hand.hide()
				sleeve.hide()
				thing.hide()
				man.held = false
				man.set_physics_process(true)
				room.w.built.had[name_] = true

func _next(to_: int) -> void:
	state = to_
	clock = 0.0

func _seen(p: CharacterBody3D) -> Transform3D:
	return global_transform.affine_inverse() * p.cam.global_transform

func _soft(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)

func _between(a: Transform3D, b: Transform3D, t: float) -> Transform3D:
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), t)), a.origin.lerp(b.origin, t))

func _stand(a: Array, b: Array, t: float) -> void:
	var at := to_global((a[0] as Vector3).lerp(b[0], t))
	man.global_position.x = at.x
	man.global_position.z = at.z
	man.rotation.y = lerpf(a[1], b[1], t)
	man.cam.rotation.x = lerpf(a[2], b[2], t)

func _hold(g: Transform3D) -> void:
	thing.transform = g * grip.affine_inverse()
	if hangs and swung > 0.0:
		var axis := g.basis.y.normalized()
		var now := thing.basis * hangs
		now -= axis * now.dot(axis)
		var down := Vector3.DOWN - axis * Vector3.DOWN.dot(axis)
		var turn := Basis(axis, now.signed_angle_to(down, axis) * swung)
		thing.transform = Transform3D(turn * thing.basis, g.origin + turn * (thing.position - g.origin))
		var m := (thing as MeshInstance3D).material_override as ShaderMaterial
		m.set_shader_parameter("hang", swung)
		m.set_shader_parameter("down", thing.basis.inverse() * Vector3.DOWN)
	_hand(g, 1.0)

func _hand(g: Transform3D, shut: float) -> void:
	hand.show()
	sleeve.show()
	for b in open.size():
		hand.skel.set_bone_pose_rotation(b, (open[b] as Quaternion).slerp(closed[b], shut))
	hand.transform = g * inside.affine_inverse()
	var eye := to_local(man.cam.global_position)
	var facing := global_basis.inverse() * man.global_basis
	var bent := Basis(Vector3.RIGHT, minf(0.0, man.cam.rotation.x) * 0.75) if low > 0.0 else Basis.IDENTITY # his shoulders lean with him
	sleeve.follow(hand, eye + facing * (bent * Vector3(0.21, -0.24, 0.06)), facing * Vector3(0.65, -0.8, 0.2))
	if shut >= 1.0:
		worst = maxf(worst, (hand.transform * inside).origin.distance_to(thing.transform * grip.origin) if state in [FREES, LOOKS] and clock > 0.05 else 0.0)

func _sound(n: String, louder: float) -> void:
	if room.w.sound:
		room.w.sound.play(n, to_global(thing.position), louder)
