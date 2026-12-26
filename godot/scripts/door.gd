extends Node3D
## The door of the trapper's cabin. This node is its hinge: X runs along the shut door, Y up, and it swings in towards +Z.
## E opens it with his hand on the handle (use()): from outside he pushes it, from inside he pulls it and steps back out of its way.
## It shuts by itself behind him, never while he stands where it swings.

const Timber := preload("res://scripts/timber.gd")
const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const TALL := 1.93
const OPEN := 1.62 # radians
const BAR := 0.014 # half as thick as the handles
const OFF := 0.078 # how far they stand off the middle of the door: room for his fingers
const REACH := 0.55 # seconds until his hand has closed round the handle
const HOLDS := 0.40 # how far it has swung when he lets go, in radians
const LEAVE := 0.45 # seconds until his hand is gone again
const WAITS := 0.9 # seconds it stands open once he is through, and if he does not go through
const WAITS_LONG := 5.0
enum {SHUT, REACHING, OPENING, STANDS, SHUTTING}

var cabin: Node3D
var wide: float
var state := SHUT
var angle := 0.0
var speed := 0.0
var clock := 0.0
var inside := false # which side he opened it from
var man: CharacterBody3D
var leaf := CollisionShape3D.new()
var arms := [] # for each side, outside first: [hand, sleeve, handle in his hand, open fingers, closed fingers]
var let_go := -1.0 # seconds since he let go, below zero while he has not
var steps := [] # where he stands and looks when he starts, when he has it, and when it swings
var times := 0 # it has been opened, for the checks

func _init(c: Node3D, w: float) -> void:
	cabin = c
	wide = w
	var d := Timber.new(c.w, 31)
	d.mask = func(_p: Vector3) -> float: return 0.0
	for k in 4:
		d.board("board", Vector3((k + 0.5) * wide / 4.0, 0.02, 0), Vector3((k + 0.5) * wide / 4.0, TALL, 0), Vector3.BACK, wide / 4.0 - 0.006, 0.038)
	for y: float in [0.32, 1.60]:
		d.board("board", Vector3(0.05, y, 0.034), Vector3(wide - 0.05, y, 0.034), Vector3.BACK, 0.13, 0.03)
	d.board("board", Vector3(0.10, 0.42, 0.034), Vector3(wide - 0.10, 1.50, 0.034), Vector3.BACK, 0.12, 0.028)
	for y: float in [0.32, 1.60]: # iron straps outside
		d.board("iron", Vector3(0.0, y, -0.024), Vector3(0.55, y, -0.024), Vector3.BACK, 0.05, 0.008, 0.0)
	for s: float in [-1.0, 1.0]: # a handle on each side
		var h := _handle(s > 0.0)
		d.rod("pole", h - Vector3(0, 0.14, 0), h + Vector3(0, 0.14, 0), BAR, BAR, 10, 0.0)
		for y: float in [-0.115, 0.115]:
			d.rod("pole", h + Vector3(0, y, 0), Vector3(h.x, h.y + y, s * 0.012), 0.012, -1.0, 8, 0.0, "")
	d.finish(self)
	var body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, TALL, 0.06)
	leaf.shape = box
	leaf.position = Vector3(wide * 0.5, TALL * 0.5, 0)
	body.add_child(leaf)
	add_child(body)

func _ready() -> void:
	for i in 2: # from outside the handle is by his left hand, from inside by his right
		var h: Node3D = Hand.new(i == 1)
		cabin.add_child.call_deferred(h)
		h.ready.connect(_fingers.bind(i, h), CONNECT_ONE_SHOT)
		arms.append([h, Sleeve.new(i), Transform3D.IDENTITY, [], []])
		cabin.add_child.call_deferred(arms[i][1])

## The hand is closed round the handle once, and both ways of holding the fingers are kept
func _fingers(i: int, h: Node3D) -> void:
	arms[i][3] = _pose(h)
	arms[i][2] = h.wrap(BAR, 0.05)
	arms[i][4] = _pose(h)
	h.hide()
	arms[i][1].hide()
	for m: Node in h.find_children("*", "VisualInstance3D", true, false) + [arms[i][1]]:
		m.layers = cabin.HANDS if i == 1 else 1 | cabin.HANDS
	if i == 1:
		(arms[i][1].material_override as BaseMaterial3D).albedo_color = cabin.SLEEVE

func _pose(h: Node3D) -> Array:
	return range(h.skel.get_bone_count()).map(func(b: int) -> Quaternion: return h.skel.get_bone_pose_rotation(b))

func _handle(from_inside: bool) -> Vector3:
	return Vector3(wide - 0.09, 1.13, OFF if from_inside else -OFF)

## Where a man's feet are, seen from the shut door
func _feet(p: Node3D) -> Vector3:
	return cabin.to_local(p.global_position) - position

func ready_for(p: CharacterBody3D) -> bool:
	if state != SHUT or p.held or p.rolling > 0.0 or p.crouched or not arms or not arms[1][4]:
		return false
	var at := _feet(p)
	if absf(at.y) > 0.6 or at.x < -0.35 or at.x > wide + 0.45 or absf(at.z) < 0.30 or absf(at.z) > 1.75:
		return false
	var eye: Vector3 = p.cam.global_position
	var to: Vector3 = to_global(Vector3(wide * 0.6, 1.2, 0)) - eye
	return (-p.cam.global_basis.z).dot(to.normalized()) > 0.72

func words(_p: CharacterBody3D) -> String:
	return "Open the door"

func use(p: CharacterBody3D) -> void:
	man = p
	inside = _feet(p).z > 0.0
	state = REACHING
	clock = 0.0
	speed = 0.0
	let_go = -1.0
	times += 1
	p.held = true
	p.velocity = Vector3.ZERO
	var from := _feet(p)
	var way := 1.0 if inside else -1.0
	# where he stands to take the handle, and where he is when he lets go: a step in after it, or back out of its way
	var there := Vector3(0.62 if inside else 0.50, 0, way * 0.60)
	var after := Vector3(1.18, 0, 1.16) if inside else Vector3(0.45, 0, -0.24)
	var yaw := 0.0 if inside else PI
	yaw += -0.10 if inside else 0.10 # a little towards the handle
	yaw = p.rotation.y + angle_difference(p.rotation.y, yaw)
	steps = [[from, p.rotation.y, p.cam.rotation.x], [there, yaw, -0.36], [after, yaw + (0.35 if inside else 0.0), -0.30]]

func _process(dt: float) -> void:
	if state == SHUT and let_go < 0.0:
		return
	clock += dt
	var near := man != null and _in_the_way(_feet(man))
	match state:
		REACHING:
			_stand(steps[0], steps[1], smoothstep(0.0, REACH, clock))
			if clock >= REACH:
				state = OPENING
				clock = 0.0
				_sound("click", 2.0)
				_sound("creak", 9.0)
		OPENING:
			var before := angle
			angle = OPEN * _swing(clock / 1.35)
			speed = (angle - before) / maxf(dt, 0.0001)
			if man.held:
				_stand(steps[1], steps[2], smoothstep(0.05, 0.75, clock) if inside else smoothstep(0.0, 0.66, clock))
				if clock >= 0.75:
					man.held = false
			if angle >= HOLDS and let_go < 0.0:
				let_go = 0.0
			if clock >= 1.35:
				state = STANDS
				clock = 0.0
		STANDS:
			var through := (_feet(man).z > 0.0) != inside
			if near:
				clock = minf(clock, 0.0 if through else WAITS_LONG - WAITS)
			elif clock > (WAITS if through else WAITS_LONG):
				state = SHUTTING
				speed = 0.0
				_sound("creak", 7.0)
		SHUTTING:
			# it gathers speed, and slows a little before it meets the post. If he comes back it opens again.
			var want := (2.6 if near else -minf(1.7, 0.45 + angle * 1.6))
			if near and angle > OPEN - 0.5:
				want = (OPEN - angle) * 5.0
			speed = move_toward(speed, want, dt * (9.0 if near else 2.2))
			angle = clampf(angle + speed * dt, 0.0, OPEN)
			if near and angle > OPEN - 0.02:
				state = STANDS
				clock = 0.0
			elif angle <= 0.0:
				state = SHUT
				speed = 0.0
				_sound("wood", 0.0)
				_sound("click", 0.0)
	rotation.y = -angle
	# it is only solid while it stands still, and never closes on him
	leaf.disabled = state in [OPENING, SHUTTING] or state == STANDS and near
	_arm(dt)

## Slow to start, for it is heavy and stiff with frost, and slow at the end
func _swing(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)

## Whether he stands where it swings, or in the doorway
func _in_the_way(p: Vector3) -> bool:
	if p.z >= 0.0:
		return Vector2(p.x, p.z).length() < wide + 0.42 and p.x > -0.35
	return p.z > -0.55 and p.x > -0.3 and p.x < wide + 0.3

func _stand(a: Array, b: Array, t: float) -> void:
	var at: Vector3 = cabin.to_global(position + (a[0] as Vector3).lerp(b[0], t))
	man.global_position.x = at.x
	man.global_position.z = at.z
	man.rotation.y = lerpf(a[1], b[1], t)
	man.cam.rotation.x = lerpf(a[2], b[2], t)

func _sound(n: String, louder: float) -> void:
	if cabin.w.sound:
		cabin.w.sound.play(n, to_global(Vector3(wide * 0.5, 1.0, 0)), louder)

## His hand: up from below to beside the handle, round it, along with it, and away again
func _arm(dt: float) -> void:
	var i := 1 if inside else 0
	var hand: Node3D = arms[i][0]
	var sleeve: Node3D = arms[i][1]
	if let_go >= 0.0:
		let_go += dt
		if let_go > LEAVE or state == SHUT:
			let_go = -1.0 if state == SHUT else LEAVE + 1.0
			hand.hide()
			sleeve.hide()
			return
	var there := smoothstep(0.0, 0.72, clock / REACH) if state == REACHING else 1.0
	var beside := smoothstep(0.55, 0.88, clock / REACH) if state == REACHING else 1.0
	var shut := smoothstep(0.70, 1.0, clock / REACH) if state == REACHING else 1.0
	if let_go >= 0.0:
		var t := let_go / LEAVE
		shut = 1.0 - smoothstep(0.0, 0.30, t)
		beside = 1.0 - smoothstep(0.12, 0.45, t)
		there = 1.0 - smoothstep(0.25, 1.0, t)
	for b in arms[i][3].size():
		hand.skel.set_bone_pose_rotation(b, (arms[i][3][b] as Quaternion).slerp(arms[i][4][b], shut))
	# the handle in the space of the door: X from it towards his wrist, Y up along it past the thumb
	var way := 1.0 if inside else -1.0
	var x := Vector3(0.45, 0, way).normalized()
	var grip := transform * Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), _handle(inside)) * (arms[i][2] as Transform3D).affine_inverse()
	var eye: Vector3 = cabin.to_local(man.cam.global_position)
	var facing := cabin.global_basis.inverse() * man.global_basis
	var s := 1.0 if inside else -1.0
	grip.origin += grip.basis * -hand.palm * 0.05 * (1.0 - beside)
	var low := eye + facing * Vector3(s * 0.24, -0.62, -0.10)
	grip.origin = low.lerp(grip.origin, there) + Vector3.UP * 0.04 * sin(there * PI)
	hand.transform = grip
	hand.visible = there > 0.01
	sleeve.visible = hand.visible
	sleeve.follow(hand, eye + facing * Vector3(s * 0.20, -0.22, 0.06), facing * Vector3(s * 0.6, -0.8, 0.2))
