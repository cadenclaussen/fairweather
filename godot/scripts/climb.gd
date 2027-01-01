extends Node3D
## The ladder of the lookout tower, and Wren going up and down it. This node has the tower's own space.
## Everything follows from `s`, how far up the ladder his feet are, in metres: which rung each hand holds, how far it has gone to
## the next and how he leans. So he can stop, turn back and go on anywhere, and a hand is always on a rung or on its way to one.
## His left hand takes the even rungs and his right the odd ones. One rung breaks under his foot, the first time (WEAK).

const Timber := preload("res://scripts/timber.gd")
const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const Settings := preload("res://scripts/settings.gd")
const FIRST := 0.55 # how far up the lowest rung is, and from one to the next
const EACH := 0.30
const THICK := 0.0195
const OFF := 0.43 # how far his body is from the ladder
const HIGH := 1.76 # how far above his feet a hand takes hold
const SPEED := 0.72
const MOVES := 0.55 # when in its turn a hand lets go: until then it holds
const WEAK := 29 # an odd rung, so that only his right hand ever takes it: the half on that side stays
const DROP := 0.22 # how far he falls when it breaks
const ON := 0.75 # seconds to take hold, and to step off at the bottom
const OVER := 1.7 # seconds from the ladder on to the deck
const STANDS := 0.26 # how far above `s` a boot is put down. With this each foot moves together with the other side's hand
enum {AWAY, MOUNTS, CLIMBS, LEAVES, OUT, IN} # OUT: through the hatch on to the deck, IN: back on to the ladder

var tower: Node3D
var foot: Vector3
var up: Vector3
var back: Vector3 # from the ladder towards him
var long: float
var rungs: int
var low := 0.0 # the least and the most `s`
var high := 0.0
var state := AWAY
var s := 0.0
var speed := 0.0
var clock := 0.0
var fall := 0.0 # how far he hangs below where he should be
var broke := -1.0 # seconds since it broke, below zero while it has not
var man: CharacterBody3D
var from := [] # where he stood and looked when he began
var hands := [] # left, right: [hand, sleeve, the rung in his hand, open fingers, closed fingers]
var body: Node3D = preload("res://scripts/climb_body.gd").new() # what he sees of himself
var weak: Array[Node3D] = [] # the half that stays, and the half that falls
var spin := Vector3.ZERO
var falls := Vector3.ZERO
var holding := [0, 0] # for the sounds
var worst := 0.0 # for the checks: how far a closed hand has been from its rung

func _init(t: Node3D, a: Vector3, b: Vector3) -> void:
	tower = t
	foot = a
	up = (b - a).normalized()
	back = Vector3(0, -up.z, up.y) * -1.0
	long = a.distance_to(b)
	rungs = int((long - 0.12 - FIRST) / EACH) + 1
	# where his feet are on the ground, and as high as the hands still find rungs
	low = 0.2
	while _at(low).y < t._ground(_at(low).x, _at(low).z):
		low += 0.02
	high = FIRST + EACH * (rungs - 1 + 0.05) - HIGH # any further and a hand would go for a rung that is not there
	var made := Timber.new(t.w, 61)
	var mid := rung(WEAK)
	for half: Array in [[-0.275, 0.035], [0.030, 0.275]]:
		var n := Node3D.new()
		n.position = mid + Vector3(-0.275 if half[0] < 0.0 else 0.15, 0, 0)
		add_child(n)
		weak.append(n)
		made.rod("pole", Vector3(half[0], 0, 0) + mid - n.position, Vector3(half[1], 0, 0) + mid - n.position, THICK, THICK, 8, 0.0, "pole")
		made.finish(n)

func rung(i: int) -> Vector3:
	return foot + up * (FIRST + EACH * i)

## His feet when he has climbed this far
func _at(d: float) -> Vector3:
	return foot + up * d + back * OFF

func _ready() -> void:
	add_child(body)
	for i in 2:
		var h: Node3D = Hand.new(i == 1)
		h.ready.connect(_fingers.bind(i, h), CONNECT_ONE_SHOT)
		hands.append([h, Sleeve.new(i), Transform3D.IDENTITY, [], []])
		hands[i][1].tuck = true
		hands[i][1].lean = 0.06 # or the end of the sleeve is seen when he hangs by it
		add_child.call_deferred(h)
		add_child.call_deferred(hands[i][1])
	body.wear(hands[0][1].material_override)
	body.hide()

func _fingers(i: int, h: Node3D) -> void:
	hands[i][3] = _pose(h)
	hands[i][2] = h.wrap(THICK, 0.1)
	hands[i][4] = _pose(h)
	h.hide()
	hands[i][1].hide()

func _pose(h: Node3D) -> Array:
	return range(h.skel.get_bone_count()).map(func(b: int) -> Quaternion: return h.skel.get_bone_pose_rotation(b))

## Which end of the ladder he can take it from: -1 the ground, 1 the deck, 0 neither
func _end(p: CharacterBody3D) -> int:
	if state != AWAY or p.held or p.rolling > 0.0 or p.crouched or hands.size() < 2 or not hands[1][4]:
		return 0
	var at := to_local(p.global_position)
	var b := _at(low)
	if absf(at.y - b.y) < 0.9 and Vector2(at.x - b.x, at.z - b.z).length() < 1.0:
		return -1 if _looks(p, rung(4)) else 0
	if maxf(absf(at.x), absf(at.z)) < tower.CAB + 0.1: # the wall of the room is between them
		return 0
	var h: Vector2 = tower.HATCH.get_center()
	if absf(at.y - tower.DECK) < 0.3 and Vector2(at.x, at.z).distance_to(h) < 1.45:
		return 1 if _looks(p, Vector3(h.x, tower.DECK + 0.3, h.y)) else 0
	return 0

func _looks(p: CharacterBody3D, to: Vector3) -> bool:
	return (-p.cam.global_basis.z).dot((to_global(to) - p.cam.global_position).normalized()) > 0.60

func ready_for(p: CharacterBody3D) -> bool:
	return _end(p) != 0

func words(p: CharacterBody3D) -> String:
	return "Climb down" if _end(p) > 0 else "Climb the ladder"

func use(p: CharacterBody3D) -> void:
	var end := _end(p)
	if end == 0:
		return
	man = p
	p.held = true
	p.velocity = Vector3.ZERO
	p.set_physics_process(false) # nothing pushes or pulls him but this
	state = MOUNTS if end < 0 else IN
	s = _rest(low + 0.10, 1.0) if end < 0 else high
	clock = 0.0
	speed = 0.0
	from = [to_local(p.global_position), p.rotation.y, p.cam.rotation.x]
	holding = [_hold(0)[0], _hold(1)[0]]

## The rung the hand `i` holds or leaves, how far it is on its way two rungs up (0 to 1), and where in its turn it is
func _hold(i: int) -> Array:
	var turn := (s + HIGH - FIRST - EACH * i) / (EACH * 2.0)
	var n := floorf(turn)
	return [int(n) * 2 + i, clampf((turn - n - MOVES) / (1.0 - MOVES), 0.0, 1.0), turn - n]

## The nearest place this way where both hands hold a rung
func _rest(d: float, way: float) -> float:
	var turn := (d + HIGH - FIRST) / (EACH * 2.0)
	# the left moves from MOVES to 1, and the right half a turn from that: between them both hold, twice in every turn
	var mid := (MOVES - 0.5) * 0.5
	var best := INF
	for k in range(-1, 3):
		for m: float in [mid, mid + 0.5]:
			var to := floorf(turn) + k + m
			if (to - turn) * way >= -0.001 and absf(to - turn) < absf(best - turn):
				best = to
	return clampf(best * EACH * 2.0 - HIGH + FIRST, low, high)

func _unhandled_input(e: InputEvent) -> void:
	# he can look round while he hangs there, but not behind him
	if state == CLIMBS and e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		man.rotation.y = PI + clampf(angle_difference(PI, man.rotation.y - e.relative.x * Settings.turn()), -1.3, 1.3)
		man.cam.rotation.x = clampf(man.cam.rotation.x - e.relative.y * Settings.turn(), -1.2, 1.35)

func _process(dt: float) -> void:
	_falling(dt)
	if state == AWAY:
		return
	clock += dt
	var there := 1.0 # how far his hands are from out of sight to the rungs
	var here := _at(s)
	match state:
		MOUNTS:
			var t := smoothstep(0.0, ON, clock)
			here = (from[0] as Vector3).lerp(here, t)
			there = smoothstep(ON * 0.15, ON, clock)
			_look(t)
			if clock >= ON:
				state = CLIMBS
				_sound("wood", -9.0)
		CLIMBS:
			_climb(dt)
			here = _at(s)
			here.x += 0.022 * sin(TAU * (s + HIGH - FIRST) / (EACH * 2.0)) * Settings.sway() # from hand to hand
		LEAVES:
			var t := smoothstep(0.0, ON, clock)
			here.y = lerpf(here.y, tower._ground(here.x, here.z), t)
			there = 1.0 - smoothstep(0.0, ON * 0.8, clock)
			if clock >= ON:
				_free()
		OUT, IN:
			var t := clampf(clock / OVER, 0.0, 1.0)
			if state == IN:
				t = 1.0 - t
			here = _over(t)
			there = 1.0 - smoothstep(0.42, 0.68, t)
			if state == IN and clock < 0.6: # from where he stood
				here = (from[0] as Vector3).lerp(here, smoothstep(0.0, 0.6, clock))
			if state == IN:
				_look(smoothstep(0.0, OVER * 0.6, clock))
			else:
				man.rotation.y = lerpf(from[1], PI + 0.95, smoothstep(0.35, 1.0, t))
				man.cam.rotation.x = lerpf(from[2], -0.12, smoothstep(0.1, 0.9, t))
			if clock >= OVER:
				if state == IN:
					state = CLIMBS
				else:
					_free()
	if state == AWAY:
		return
	here -= up * fall
	man.global_position = to_global(here)
	for i in 2:
		_hand(i, there)
	_body(there)
	if tower.w.sound: # the wind is stronger up here
		tower.w.sound.gale = 0.30 * smoothstep(3.0, tower.DECK, here.y)

## Out through the hatch: up the last steps, and to the side on to the boards
func _over(t: float) -> Vector3:
	var a := _at(high)
	var b := Vector3(0.06, tower.DECK + 0.10, a.z)
	var c := Vector3(0.98, tower.DECK + 0.02, a.z + 0.05)
	var rise := smoothstep(0.0, 0.62, t)
	return Vector3(lerpf(0.0, c.x, smoothstep(0.42, 1.0, t)), lerpf(a.y, b.y, rise) - 0.08 * smoothstep(0.7, 1.0, t), lerpf(a.z, c.z, t))

func _look(t: float) -> void:
	man.rotation.y = from[1] + angle_difference(from[1], PI) * t
	man.cam.rotation.x = lerpf(from[2], 0.10 if state == MOUNTS else -0.35, t)

func _free() -> void:
	state = AWAY
	body.hide()
	for h: Array in hands:
		h[0].hide()
		h[1].hide()
	man.velocity = Vector3.ZERO
	man.held = false
	man.set_physics_process(true)

func _climb(dt: float) -> void:
	if broke >= 0.0 and broke < 1.5: # he hangs by his hands, and finds the next rung with his foot
		speed = 0.0
		return
	var way := (1.0 if Settings.down("forward") else 0.0) - (1.0 if Settings.down("back") else 0.0)
	var to := s + way
	if way == 0.0 and (_hold(0)[1] > 0.0 or _hold(1)[1] > 0.0): # he finishes the move, and stops where both hands hold
		to = _rest(s, signf(speed) if absf(speed) > 0.02 else 1.0)
	# he pulls himself up in strokes, one for each hand
	var stroke := 0.72 + 0.42 * (0.5 - 0.5 * cos(TAU * (s + HIGH - FIRST) / EACH))
	var want: float = clampf((to - s) * 5.0, -1.0, 1.0) * SPEED * stroke * man.pace
	speed = move_toward(speed, want, dt * 3.5)
	var before := s
	s = clampf(s + speed * dt, low, high)
	for i in 2: # a soft knock as each hand comes down on its rung
		var now := _hold(i)
		var on: int = now[0] + (2 if now[1] > 0.93 else 0)
		if on != holding[i]:
			holding[i] = on
			_sound("wood", -13.0)
	var step := (rung(WEAK) - foot).dot(up)
	if broke < 0.0 and before < step + 0.05 and s >= step + 0.05:
		broke = 0.0
		speed = 0.0
		_sound("snap", 6.0)
		_sound("branch", 0.0)
		falls = back * 0.5
		spin = Vector3(1.6, 0.4, 2.3)
	if s >= high - 0.001 and way > 0.0:
		state = OUT
		clock = 0.0
		from = [_at(s), man.rotation.y, man.cam.rotation.x]
		from[1] = PI + angle_difference(PI, from[1])
	elif s <= low + 0.001 and way < 0.0:
		state = LEAVES
		clock = 0.0

## The rung breaks: one half drops away, the other stays, and so does he, by his hands
func _falling(dt: float) -> void:
	if broke < 0.0:
		return
	broke += dt
	fall = 0.0
	if broke < 1.6:
		var down := minf(broke / 0.16, 1.0)
		var dip := down * down * (1.0 + 0.16 * exp(-maxf(0.0, broke - 0.16) * 9.0) * sin(maxf(0.0, broke - 0.16) * 24.0))
		fall = DROP * dip * (1.0 - smoothstep(0.65, 1.5, broke))
	weak[0].rotation.z = -0.05 * smoothstep(0.0, 0.06, broke)
	if weak[1].visible:
		falls += Vector3.DOWN * 9.8 * dt
		weak[1].position += falls * dt
		weak[1].rotation += spin * 3.0 * dt
		if weak[1].position.y < tower._ground(weak[1].position.x, weak[1].position.z) - 0.1:
			weak[1].hide() # into the snow

## It broke earlier (a saved game)
func was_broken() -> void:
	broke = 60.0
	weak[0].rotation.z = -0.05
	weak[1].hide()

func _sound(n: String, louder: float) -> void:
	if tower.w.sound:
		tower.w.sound.play(n, man.cam.global_position + Vector3(0, -0.4, 0), louder)

## Where the ankle of this foot is, as _hold() is for the hands: the left foot takes the even rungs. Below the lowest it is on the ground.
func _foot(i: int) -> Vector3:
	var turn := (s + STANDS - FIRST - EACH * i) / (EACH * 2.0)
	var n := floorf(turn)
	var go := clampf((turn - n - MOVES) / (1.0 - MOVES), 0.0, 1.0)
	var side := 1.0 if i == 0 else -1.0 # he faces the tower: his right is -x
	var on := []
	for k: int in [int(n) * 2 + i, int(n) * 2 + i + 2]:
		var p: Vector3 = rung(k) + Vector3(side * 0.115, THICK + body.ANKLE, 0) + Vector3(0, 0, -1) * body.SOLE
		if k < 0:
			p = _at(low) + Vector3(side * 0.12, 0, 0.05)
			p.y = tower._ground(p.x, p.z) + body.ANKLE - 0.03
		elif k == WEAK and broke >= 0.0 and broke < 60.0 and state == CLIMBS and s < (rung(WEAK) - foot).dot(up) + 0.3: # it hangs where the rung was
			p += (Vector3.DOWN * 0.20 + back * 0.10) * smoothstep(0.0, 0.2, broke)
		on.append(p)
	return (on[0] as Vector3).lerp(on[1], smoothstep(0.05, 0.92, go)) + back * 0.13 * sin(PI * go) + Vector3(0, 0.05 * sin(PI * go), 0)

func _body(there: float) -> void:
	body.visible = there > 0.01
	if not body.visible:
		return
	# his chest stays towards the ladder. Getting on and off, it comes from below and behind him, as his hands do
	var eye := to_local(man.cam.global_position)
	var away := (1.0 - there) * (back * 0.5 + Vector3.DOWN * 0.5)
	body.transform = Transform3D(Basis(Vector3.UP, PI), eye + Vector3(0, -1.64, -0.10) + away) # with the model's hips where his are
	var to: Transform3D = body.transform.affine_inverse()
	body.hang(to * (eye + away), [to * (_foot(0) + away), to * (_foot(1) + away)], [to * (hands[0][1].root as Vector3), to * (hands[1][1].root as Vector3)], [to * (hands[0][1].elbow as Vector3), to * (hands[1][1].elbow as Vector3)], smoothstep(0.0, 0.2, broke) * (1.0 - smoothstep(1.0, 1.6, broke)) if broke >= 0.0 else 0.0)

func _hand(i: int, there: float) -> void:
	var hand: Node3D = hands[i][0]
	var sleeve: Node3D = hands[i][1]
	hand.visible = there > 0.01
	sleeve.visible = hand.visible
	if not hand.visible:
		return
	var now := _hold(i)
	var go: float = now[1]
	var side := -1.0 if i == 1 else 1.0 # he faces the tower: his right is -x
	# off the rung and open, up past the next one, and down on to the one after it
	var a := rung(now[0])
	var b := rung(now[0] + 2)
	var bar := a.lerp(b, smoothstep(0.12, 0.88, go))
	var off := sin(PI * smoothstep(0.0, 1.0, go))
	var shut := 1.0 - smoothstep(0.0, 0.22, go) + smoothstep(0.80, 1.0, go)
	shut = minf(shut, smoothstep(0.70, 1.0, there))
	bar += back * 0.085 * pow(off, 0.6) + up * 0.02 * off
	bar.x = side * 0.135
	if now[0] == WEAK and go < 0.05 and broke >= 0.0:
		bar.y -= 0.007 # it sags
	var x := (Vector3.DOWN * 0.80 + back * 0.62 + Vector3(side * 0.10, 0, 0)).normalized()
	var y := Vector3(-side, 0, 0)
	y = (y - x * y.dot(x)).normalized()
	var at := Transform3D(Basis(x, y, x.cross(y)), bar) * (hands[i][2] as Transform3D).affine_inverse()
	var eye := to_local(man.cam.global_position)
	var facing := Basis(Vector3.UP, PI) # his chest stays towards the ladder when he looks round
	at.origin += back * 0.05 * (1.0 - smoothstep(0.6, 0.95, there))
	at.origin = (eye + facing * Vector3(-side * 0.22, -0.68, -0.12)).lerp(at.origin, smoothstep(0.0, 0.85, there))
	hand.transform = at
	for k in hands[i][3].size():
		hand.skel.set_bone_pose_rotation(k, (hands[i][3][k] as Quaternion).slerp(hands[i][4][k], shut))
	sleeve.follow(hand, eye + facing * Vector3(-side * 0.21, -0.24, 0.05), facing * Vector3(-side * 0.8, -0.7, 0.35))
	if there >= 1.0 and shut >= 1.0:
		var held: Vector3 = hand.transform * (hands[i][2] as Transform3D).origin
		var r := rung(now[0] if go < 0.5 else now[0] + 2)
		if broke >= 0.0 and (now[0] if go < 0.5 else now[0] + 2) == WEAK:
			r.y -= 0.007
		worst = maxf(worst, Vector2(held.y - r.y, held.z - r.z).length())
