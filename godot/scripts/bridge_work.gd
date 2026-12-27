extends Node3D
## He mends the rope bridge (bridge.gd): ties the ice pick to the climbing rope, lets it down over the edge, catches the loose side of the deck
## with it, hauls that up hand over hand until the whole bridge comes level, and takes the rope round the post. The knots follow in the dark, and
## then he hangs what is left over the post. This node has the bridge's space. `t` is the time in the scene, and everything he does comes from it;
## only the loose end of the rope moves by itself.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const Finds := preload("res://scripts/finds.gd")
const ROPE := 0.0055
const GAP := 1.573 # the pick comes through between the first two planks
const LIP := Vector2(-0.078, -1.072) # the edge of the landing the rope runs over: y, z
const TIE := Vector3(0, -0.215, 0.026) # on the pick: where the rope leaves its knot
const BEAK := Vector3(0, 0.246, -0.078) # on the pick: where the rope of the bridge lies when it is caught
const POST := Vector3(-0.7871, 1.405, 0.4104) # the middle of the post where the rope goes round
const ROUND := 0.1085 # how far from that the middle of the rope is
# when each part begins
const OUT := 2.4 # he crouches over the edge
const DOWN := 2.8
const CATCH := 4.8
const CAUGHT := 6.2
const BACK := 8.0 # he stands behind the sill and pulls
const PULLS := [1.40, 1.45, 1.60]
const STROKES := [0.27, 0.31, 0.24]
const TURN := 1.45 # from the last pull until the rope lies on the post
const HALVES := [0.95, 0.90, 0.90, 0.95] # each hand takes it half way round
const HOLDS := 0.75
const DARK := 0.55
const COIL := 2.65
const REST := 0.475 # how steep the coil hangs
const LOOK := 1.9
var hauled := 0.0 # when the last pull ends
var wound := 0.0
var dark := 0.0 # when the screen is black
var hung := 0.0
var ends := 0.0
var bridge: Node3D
var world: Node3D
var man: CharacterBody3D
var state := "" # "", "works", "waits"
var t := 0.0
var asked := false
var hands: Array[Node3D] = [] # right, left
var sleeves: Array[MeshInstance3D] = []
var opened := []
var shut := []
var grips: Array[Transform3D] = []
var fat := [] # his fingers round the coil
var fat_grips: Array[Transform3D] = []
var pick: Node3D
var line := MeshInstance3D.new()
var tail: Array[Vector3] = [] # the loose end, from his hand to the snow
var tail_was: Array[Vector3] = []
var from := [] # his eyes when he began: where, yaw, pitch
var eye := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var pulls := [] # what each hand does in each pull: [where it takes the rope, where it ends, how much rope is before it]
var played := {}
var worst := {} # for the check
var breath := 0.0
var fill := OmniLight3D.new()

func _init(b: Node3D) -> void:
	bridge = b
	world = b.world

func _ready() -> void:
	for right: bool in [true, false]:
		var h := Hand.new(right)
		h.ready.connect(func() -> void:
			opened.append(_pose(h))
			fat_grips.append(h.wrap(0.0215, 0.12))
			fat.append(_pose(h))
			for i in h.skel.get_bone_count():
				h.skel.set_bone_pose_rotation(i, opened[-1][i])
			grips.append(h.wrap(0.0075, 0.16))
			shut.append(_pose(h)), CONNECT_ONE_SHOT)
		hands.append(h)
		add_child(h)
		var s := Sleeve.new(0 if right else 1)
		s.lean = 0.16
		sleeves.append(s)
		add_child(s)
	pick = Finds.ice_pick()
	var t_: RefCounted = bridge._mats(75, false)
	t_.mask = func(_p: Vector3) -> float: return 0.0
	for q: Array in [[-0.232, 0.0195, 5.0], [-0.283, 0.0195, 3.0]]: # the knot
		t_.turns(Vector3(0, q[0], 0), Vector3.UP, q[1], ROPE, q[2], "climbing")
	t_.rope([Vector3(0.012, -0.262, 0.021), Vector3(0.004, -0.248, 0.031), Vector3(-0.006, -0.235, 0.031), Vector3(-0.012, -0.222, 0.022)], ROPE, "climbing")
	t_.finish(pick)
	add_child(pick)
	line.material_override = bridge.coil.mesh.surface_get_material(0) if bridge.coil.mesh.surface_get_material(0) else bridge.coil.get_active_material(0)
	add_child(line)
	fill.light_color = Color(0.92, 0.95, 1.0) # a little light back off the snow
	fill.light_energy = 0.7
	fill.omni_range = 1.8
	fill.light_specular = 0.2
	add_child(fill)
	_hide()

func _pose(h: Node3D) -> Array:
	return range(h.skel.get_bone_count()).map(func(b: int) -> Quaternion: return h.skel.get_bone_pose_rotation(b))

func _hide() -> void:
	for n: Node3D in hands + sleeves + [pick, line, fill]:
		n.hide()

# ---------- what E does here

func ready_for(p: CharacterBody3D) -> bool:
	if state == "waits":
		return true
	return state == "" and world.built.had.has("rope") and _before(p)

## He stands before it without a rope
func bare(p: CharacterBody3D) -> bool:
	return state == "" and not world.built.had.has("rope") and _before(p)

func _before(p: CharacterBody3D) -> bool:
	if bridge.whole or p.held or p.rolling > 0.0 or p.crouched or grips.size() < 2:
		return false
	var at := to_local(p.global_position)
	return absf(at.x) < 1.0 and at.z > -1.2 and at.z < 2.6 and absf(at.y) < 0.6 and -p.global_basis.z.z < -0.5

func words(_p: CharacterBody3D) -> String:
	return "Pull" if state == "waits" else "Mend the bridge"

func use(p: CharacterBody3D) -> void:
	if state == "waits":
		state = "works"
		return
	start(p)
	if world.get("hud"):
		world.hud.cutscene(true)
	if world.get("words") is Label:
		world.words.hide()

func start(p: CharacterBody3D) -> void:
	man = p
	p.held = true
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	state = "works"
	t = 0.0
	played = {}
	from = [to_local(p.cam.global_position), wrapf(p.rotation.y, -PI, PI), p.cam.rotation.x]
	bridge.whole = false
	_plan()
	tail.clear()

## What each pull does is worked out before he begins, so that the last one brings the bridge just level
func _plan() -> void:
	hauled = BACK
	for s: float in PULLS:
		hauled += s
	wound = hauled + TURN
	for s: float in HALVES:
		wound += s
	dark = wound + HOLDS + DARK
	hung = dark + COIL
	ends = hung + LOOK
	var low := 0.4
	var high := 1.8
	for i in 24:
		var k := (low + high) * 0.5
		if _pulls(k) < 1.0:
			low = k
		else:
			high = k
	_pulls(high)
	bridge.mend = 0.0

func _pulls(k: float) -> float:
	pulls = []
	var m := 0.0
	var hand := _haul_hold(0)
	var rope := _far(m, hand) # how much rope there is from the pick to that hand
	for i in PULLS.size():
		var who := i % 2 # the right hand pulls first
		# it takes the rope where it comes up to the other
		var bend := _corner(_tie(m), hand)
		var way := (bend - hand).normalized()
		var at: Vector3 = hand + way * maxf(0.160, STROKES[i] * k)
		rope -= at.distance_to(hand)
		var to := _haul_near(who)
		to = at + (to - at).normalized() * STROKES[i] * k
		pulls.append([at, to, rope, m])
		m = _mend_for(rope, to)
		pulls[i].append(m)
		hand = to
	return m + (0.0 if m < 1.0 else rope * 0.0)

## Where he first holds it with his left hand, and where a pulling hand ends
func _haul_hold(_i: int) -> Vector3:
	return Vector3(-0.20, 1.05, 0.09)

func _haul_near(who: int) -> Vector3:
	return Vector3([-0.045, -0.235][who], 1.125, 0.20)

# ---------- the rope

## Where the pick is when it has caught, with the rope pulled towards this place
func _caught(m: float, to: Vector3) -> Transform3D:
	bridge.mend = m
	var at: Vector3 = bridge.spot(GAP, -bridge.HALF, 0.0)
	var up := (at - to).normalized() # its head is down
	for i in 3:
		var b := _pick_basis(up)
		var o := at - b * BEAK
		var tie := o + b * TIE
		up = (tie - _corner(tie, to)).normalized()
	var turn := _pick_basis(up)
	return Transform3D(turn, at - turn * BEAK)

func _pick_basis(up: Vector3) -> Basis:
	var beak := Vector3(1, 0, 0)
	beak = (beak - up * beak.dot(up)).normalized()
	return Basis(up.cross(-beak), up, -beak)

func _tie(m: float) -> Vector3:
	return _caught(m, _haul_hold(0)) * TIE

## Where the rope goes over the edge of the landing on its way to his hand. If it does not touch it this lies on the straight line.
func _corner(tie: Vector3, hand: Vector3) -> Vector3:
	var f := clampf((LIP.y - tie.z) / (hand.z - tie.z), 0.0, 1.0) if hand.z > LIP.y else 1.0
	var p := tie.lerp(hand, f)
	if f >= 1.0:
		return p
	var lifted := maxf(0.0, LIP.x - p.y)
	return p + Vector3(0, lifted * (1.0 - smoothstep(0.37, 0.50, absf(p.x))), 0)

func _far(m: float, hand: Vector3) -> float:
	var tie := _caught(m, hand) * TIE
	var c := _corner(tie, hand)
	return tie.distance_to(c) + c.distance_to(hand)

## How level the deck must be for this much rope to reach his hand
func _mend_for(rope: float, hand: Vector3) -> float:
	var low := 0.0
	var high := 1.0
	if _far(1.0, hand) > rope:
		return 1.0
	for i in 18:
		var m := (low + high) * 0.5
		if _far(m, hand) > rope:
			low = m
		else:
			high = m
	return (low + high) * 0.5

func _soft(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

func _part(a: float, b: float) -> float:
	return _soft((t - a) / (b - a))

# ---------- his eyes

func _eyes() -> void:
	var beats := 1.0 - _part(BACK - 1.0, BACK) if t < BACK else 1.0
	var keys := [ # when, where, yaw, pitch
		[0.0, from[0], from[1], from[2]],
		[OUT, Vector3(-0.02, 0.76, -1.06), 0.10, -1.02],
		[CAUGHT, Vector3(-0.03, 0.72, -1.08), 0.13, -1.05],
		[BACK - 0.15, Vector3(-0.13, 1.52, 0.42), -0.05, -0.63],
		[hauled, Vector3(-0.15, 1.53, 0.45), 0.02, -0.60],
		[hauled + TURN - 0.1, Vector3(-0.33, 1.69, 0.46), 1.60, -0.52],
		[dark, Vector3(-0.33, 1.69, 0.46), 1.60, -0.53],
		[dark + 0.001, Vector3(-0.14, 1.63, 0.44), 1.60, -0.42],
		[hung, Vector3(-0.12, 1.63, 0.46), 1.58, -0.36],
		[ends, Vector3(0.0, 1.68, 0.80), 0.0, -0.20]]
	var i := 0
	while i < keys.size() - 2 and t >= keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var x := _soft((t - a[0]) / (b[0] - a[0]))
	eye = (a[1] as Vector3).lerp(b[1], x)
	yaw = lerp_angle(a[2], b[2], x)
	pitch = lerpf(a[3], b[3], x)
	if i == 0: # on his way he does not walk through the post, and he looks where he goes before he bends down
		eye.y = lerpf(a[1].y, b[1].y, _part(OUT * 0.40, OUT))
		pitch = lerpf(a[3], b[3], _part(OUT * 0.30, OUT))
		eye.y += 0.018 * sin(t * 7.5) * (1.0 - x) * smoothstep(0.0, 0.3, x)
	if i == 2: # up first, then back
		eye.y = lerpf(a[1].y, b[1].y, _part(a[0], lerpf(a[0], b[0], 0.8)))
		pitch = lerpf(a[3], b[3], _part(lerpf(a[0], b[0], 0.1), b[0]))
	if t > BACK and t < hauled: # he throws his weight back with every pull
		var at: float = t - BACK
		for k in PULLS.size():
			if at < PULLS[k]:
				var x_: float = at / PULLS[k]
				var much := smoothstep(0.18, 0.80, x_) * (1.0 - smoothstep(0.80, 1.0, x_))
				eye += Vector3(0.012 * (1.0 if k % 2 == 0 else -1.0), -0.030, 0.060) * much
				pitch += 0.030 * much
				yaw += 0.018 * (1.0 if k % 2 else -1.0) * much
				break
			at -= PULLS[k]
	eye.y += 0.0035 * sin(breath * 2.1) * beats

func _show() -> void:
	var p := to_global(eye)
	var feet := clampf(eye.y - 1.66, -0.12, 0.09)
	man.global_position = to_global(Vector3(eye.x, feet, eye.z))
	man.rotation.y = yaw
	man.neck.transform = Transform3D.IDENTITY
	man.cam.position = Vector3(0, p.y - man.global_position.y, 0)
	man.cam.rotation = Vector3(pitch, 0, 0)

# ---------- his hands

func _shoulder(who: int) -> Vector3:
	var lean := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, minf(0.0, pitch) * 0.55)
	return eye + lean * Vector3(0.20 if who == 0 else -0.20, -0.235, -0.01)

## The way a hand lies on a rope that runs along `along`, past its thumb, with its wrist on the side of `wrist`
func _lies(along: Vector3, wrist: Vector3) -> Basis:
	var y := along.normalized()
	var x := (wrist - y * wrist.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

func _hand(who: int, g: Transform3D, closed: float, coil := false) -> void:
	var h := hands[who]
	h.show()
	sleeves[who].show()
	var to: Array = fat[who] if coil else shut[who]
	for b in opened[who].size():
		h.skel.set_bone_pose_rotation(b, (opened[who][b] as Quaternion).slerp(to[b], closed))
	h.transform = g * (fat_grips[who] if coil else grips[who]).affine_inverse()
	var side := 1.0 if who == 0 else -1.0
	sleeves[who].lean = 0.03 # or its upper end would come into view
	sleeves[who].follow(h, _shoulder(who), Basis(Vector3.UP, yaw) * Vector3(0.75 * side, -0.75, 0.25).lerp(Vector3(0.80 * side, -0.85, 0.10), smoothstep(hauled, hauled + 1.0, t)))

func _mix(a: Transform3D, b: Transform3D, x: float) -> Transform3D:
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), x)), a.origin.lerp(b.origin, x))

## His own space: X right, Y up, Z back, from his eyes
func _mine(v: Vector3) -> Vector3:
	return eye + Basis(Vector3.UP, yaw) * v

func _on_rope(who: int, at: Vector3, up: Vector3) -> Transform3D:
	var side := 1.0 if who == 0 else -1.0
	return Transform3D(_lies(up, Basis(Vector3.UP, yaw) * Vector3(0.50 * side, -0.42, 0.75)), at)

# ---------- the scene

func pose() -> void:
	_eyes()
	var pts: Array[Vector3] = []
	fill.position = eye + Basis(Vector3.UP, yaw) * Vector3(0, -0.1, 0.1)
	if t < dark:
		if t < BACK:
			_fish(pts)
		elif t < hauled:
			_haul(pts)
		else:
			_wind(pts)
		_draw(pts)
		bridge.coil.visible = false
	else:
		if not bridge.whole:
			bridge.whole = true
			pick.hide()
			line.hide()
		_hang()
	_show()

## He lets the pick down, swings it under the loose rope of the deck and draws it up until it holds
func _fish(pts: Array[Vector3]) -> void:
	bridge.mend = 0.0
	var caught := _part(CATCH + 0.75, CAUGHT - 0.15)
	var back := _part(CAUGHT, BACK - 0.05)
	# his hands: low before him on the way, then out over the edge, and at last where he pulls
	var out := Vector3(-0.10, 0.14 + 0.045 * _part(DOWN - 0.3, DOWN) + 0.05 * caught, -1.50)
	var low := _mine(Vector3(0.12, -0.62, -0.30))
	var right := low.lerp(out, _part(OUT * 0.45, OUT + 0.25))
	var hook: Transform3D = _caught(0.0, right)
	# the pick hangs from his hand
	var drop := lerpf(0.10, 1.0, _part(DOWN, CATCH - 0.15))
	var free: float = right.distance_to(hook * TIE)
	var deep := free * drop + 0.09 * _part(DOWN + 0.4, CATCH) * (1.0 - caught)
	var side := lerpf(-0.14, 0.0, _part(CATCH - 0.1, CATCH + 0.7))
	var swing := 0.055 * sin((t - DOWN) * 3.9) * _part(DOWN, DOWN + 0.6) * (1.0 - _part(CATCH - 0.5, CATCH + 0.4))
	var tie := hook * TIE
	var toward := (tie - right).normalized()
	toward = Vector3(0, -1, 0).lerp(toward, _part(CATCH - 0.3, CATCH + 0.7)).normalized()
	var at := right + toward * deep + Vector3(side * drop + swing * 0.6, 0, swing)
	var up := (at - right).normalized()
	var twist := Basis(up, 1.3 * (1.0 - _part(DOWN + 0.2, CATCH + 0.1)) + 0.25 * sin(t * 2.3) * (1.0 - _part(CATCH - 0.4, CATCH + 0.3)))
	var turn := twist * _pick_basis(up)
	var hangs := Transform3D(turn, at - turn * TIE)
	pick.transform = _mix(hangs, hook, _part(CATCH + 0.55, CAUGHT - 0.25))
	if back > 0.0:
		# back to where he pulls: the rope runs through his hands
		var to := _haul_hold(0)
		right = right.lerp(pulls[0][0], _part(CAUGHT - 0.1, BACK - 0.35)) + Vector3(0, 0.10, 0.0) * sin(back * PI)
		pick.transform = _caught(0.0, right)
	pick.show()
	var start := pick.transform * TIE
	var c := _corner(start, right)
	pts.append_array([start, c, right])
	var up_rope := (right - c).normalized() if c.distance_to(right) > 0.05 else (right - start).normalized()
	# the left hand holds it nearer to him
	var left := right + (up_rope * 0.05 + (_mine(Vector3(-0.17, -0.40, -0.12)) - right).normalized() * 0.21).lerp(up_rope * 0.20, _part(CAUGHT + 0.2, BACK - 0.1))
	left = left.lerp(_haul_hold(0), _part(CAUGHT + 0.5, BACK - 0.05))
	pts.append(left)
	var give := 0.012 * sin((t - DOWN) * 9.0) * _part(DOWN, DOWN + 0.3) * (1.0 - _part(CATCH - 0.5, CATCH))
	var loosen := 0.10 * (_part(DOWN - 0.1, DOWN + 0.2) * (1.0 - _part(CATCH - 0.35, CATCH - 0.1)) + _part(CAUGHT, CAUGHT + 0.3) * (1.0 - _part(BACK - 0.3, BACK - 0.05)))
	_hand(0, _on_rope(0, right + up_rope * give, up_rope), 1.0 - loosen)
	_hand(1, _on_rope(1, left - up_rope * give, (left - right).normalized()), 1.0 - loosen)
	_play("cloth", 0.2)
	_play("cloth", OUT * 0.6)
	_play("ropes", DOWN)
	_play("rope", CAUGHT - 0.30, 0.0, pick.position)
	_play("wood", CAUGHT - 0.32, -8.0, pick.position)
	_play("step_wood", CAUGHT + 0.6)
	_play("step_wood", CAUGHT + 1.15)

## Hand over hand
func _haul(pts: Array[Vector3]) -> void:
	var at: float = t - BACK
	var k := 0
	while k < PULLS.size() - 1 and at >= PULLS[k]:
		at -= PULLS[k]
		k += 1
	var x: float = at / PULLS[k]
	var who := k % 2
	var other := 1 - who
	var p: Array = pulls[k]
	var held: Vector3 = _haul_hold(0) if k == 0 else pulls[k - 1][1] # the other hand, until it lets go
	# it takes hold, pulls, and stands still while the other one comes
	var goes := _soft((x - 0.16) / 0.64)
	var mine: Vector3 = (p[0] as Vector3).lerp(p[1], goes)
	bridge.mend = lerpf(p[3], p[4], 0.0)
	var m := _mend_for(p[2], mine) if goes > 0.0 else float(p[3])
	pick.transform = _caught(m, mine)
	bridge.shiver = 0.05 * sin(x * PI) * (1.0 if k < 2 else 0.6)
	bridge._tell("shiver", bridge.shiver)
	bridge._tell("beat", t * 5.0)
	bridge.beat = t * 5.0
	var start := pick.transform * TIE
	var c := _corner(start, mine)
	var up := (mine - c).normalized()
	pts.append_array([start, c, mine])
	_hand(who, _on_rope(who, mine, up), 1.0)
	# the other opens, goes round the outside and takes the rope further down
	var last := k == PULLS.size() - 1
	var next: Vector3 = _wait() if last else pulls[k + 1][0]
	var off := smoothstep(0.10, 0.24, x)
	var side := Basis(Vector3.UP, yaw) * Vector3(1.0 if other == 0 else -1.0, 0, 0)
	var move := _soft((x - 0.20) / 0.62)
	var spot := held.lerp(next, move) + side * 0.105 * sin(clampf((x - 0.16) / 0.72, 0.0, 1.0) * PI) + Vector3(0, -0.035, 0.02) * sin(move * PI)
	if x < 0.16:
		pts.append(held) # both hold it
	else:
		var loose := mine + up * 0.11 + Vector3(0.02, -0.03, 0.02)
		pts.append(held.lerp(loose, _soft((x - 0.16) / 0.25)))
	_hand(other, _on_rope(other, spot, up), 1.0 - 0.70 * off * (1.0 if last else 1.0 - smoothstep(0.84, 1.0, x)))
	var when := BACK
	for i in k:
		when += PULLS[i]
	_play("rope", when + 0.22, 0.0, start)
	_play("creak", when + 0.30, 9.0 + 2.0 * k, Vector3(0.3, -1, -8.0 - 6.0 * k))
	_play("cloth", when + 0.16)
	if k in [1, 2]:
		_play("rustle", when + 0.6, -6.0, Vector3(0, -2, -5.0 * k)) # snow and dust fall off the planks
	if k == 2:
		_play("wood", when + 1.0, -6.0, Vector3(-0.3, -0.6, -3))

func _wait() -> Vector3:
	return Vector3(-0.235, 1.03, 0.06)

## Round the post: angle 0 is on his side of it, and it goes on by his left hand
func _spot(a: float, r: float, y: float) -> Vector3:
	return Vector3(POST.x + cos(a) * r, POST.y + y, POST.z + sin(a) * r)

func _wind(pts: Array[Vector3]) -> void:
	bridge.mend = 1.0
	bridge._tell("shiver", 0.05 * exp(-(t - hauled) * 1.2) * sin((t - hauled) * 4.0))
	pick.transform = _caught(1.0, POST + Vector3(ROUND, 0, 0))
	var start := pick.transform * TIE
	var first := 0.15 # where it touches the post
	var touch := _spot(first, ROUND, 0.0)
	var up := (touch - start).normalized()
	var at := t - hauled
	if at < TURN:
		# his right hand holds the pull while he turns to the post, and the left takes the end past it
		var x := _soft(at / (TURN - 0.12))
		var goal := _grip(1, first, 0.20)
		var right_from: Vector3 = pulls[-1][1]
		var right := right_from.lerp(_spot(first, ROUND, 0.0) - up * 0.23 + Vector3(0.012, 0, 0), x)
		var c := _corner(start, right)
		pts.append_array([start, c, right])
		var lies := _on_rope(0, right, (right - c).normalized())
		var turned := Transform3D(_lies(up, Vector3(0.75, -0.3, -0.15)), right)
		_hand(0, _mix(lies, turned, x), 1.0)
		var left := (_wait() as Vector3).lerp(goal.origin, _soft((at - 0.10) / (TURN - 0.25)))
		var takes := _soft(at / 0.30)
		# it reaches for the end behind his right hand, and lays it on the post
		var tail_at := right + up * 0.165 + Vector3(0.02, -0.01, 0.02)
		left = left.lerp(tail_at, sin(clampf(at / (TURN * 0.62), 0.0, 1.0) * PI) * 0.75)
		if at > TURN * 0.35:
			var on := _soft((at - TURN * 0.62) / (TURN * 0.36))
			var mid := right + (touch - right) * on
			if on > 0.02:
				pts.append(mid)
		pts.append((right + up * 0.11 + Vector3(0.02, -0.03, 0.02)).lerp(left, _soft(at / 0.40)))
		var l0 := _on_rope(1, left, up)
		_hand(1, _mix(l0, Transform3D(goal.basis, left), _soft((at - 0.35) / (TURN - 0.5))), 1.0 - 0.7 * (1.0 - takes * smoothstep(0.30, 0.55, at)))
		_play("cloth", hauled + 0.3)
		_play("rope", hauled + TURN - 0.15, -3.0, POST)
		return
	at -= TURN
	var k := 0
	while k < HALVES.size() - 1 and at >= HALVES[k]:
		at -= HALVES[k]
		k += 1
	var x := clampf(at / HALVES[k], 0.0, 1.0)
	var who := 1 - k % 2 # the left hand begins
	var other := 1 - who
	var span := _run(k, x)
	var lead := _grip(who, span.x, span.y)
	# the hand that has just let go, and the one that waits for the rope
	var begins := k * PI
	var turned: float = span.x
	pts.append(start)
	var into := _run(k, 0.0)
	var gave := _soft(x / 0.20) if k > 0 else 1.0
	var n := maxi(1, ceili((turned - first) / 0.22))
	for i in n + 1:
		var a := lerpf(first, turned, i / float(n))
		pts.append(_spot(a, ROUND, _climb(a)))
	if gave < 1.0: # both still hold it
		var gone := _run(k - 1, 1.0)
		var stay := _grip(other, gone.x, gone.y).origin
		var straight: Vector3 = _spot(turned, ROUND, _climb(turned)).lerp(lead.origin, 0.5)
		pts.append(stay.lerp(straight, gave))
	if t > wound: # one last tug, with both hands
		lead.origin += Vector3(0.022, -0.012, -0.010) * sin(clampf((t - wound) / 0.6, 0.0, 1.0) * PI)
	pts.append(lead.origin)
	_hand(who, lead, 1.0)
	# from where it let go, out round its own side and to where it takes the rope again
	var gone := _run(k - 1, 1.0) if k > 0 else Vector2(first, 0.0)
	var a_: Transform3D = _grip(other, gone.x, gone.y) if k > 0 else Transform3D(_lies(up, Vector3(0.75, -0.3, -0.15)), touch - up * 0.23 + Vector3(0.012, 0, 0))
	var next := _run(k + 1, 0.0)
	var b_: Transform3D = _grip(other, next.x, next.y)
	var move := _soft((x - 0.14) / 0.72)
	var g := _mix(a_, b_, move)
	var side := -1.0 if other == 0 else 1.0
	g.origin += Vector3(0.10, -0.03, side * 0.17) * sin(move * PI)
	if t > wound:
		g.origin += Vector3(0.022, -0.012, 0.016) * sin(clampf((t - wound) / 0.6, 0.0, 1.0) * PI)
	var passes := _soft((x - 0.80) / 0.20)
	if passes > 0.0: # the end goes from one hand to the other
		pts.append(lead.origin.lerp(g.origin, passes))
	_hand(other, g, 1.0 - 0.7 * smoothstep(0.02, 0.18, x) * (1.0 - smoothstep(0.86, 1.0, x)))
	var when := hauled + TURN
	for i in k:
		when += HALVES[i]
	_play("rope", when + 0.35, -6.0, POST)
	_play("cloth", when + 0.1, -3.0)
	_play("creak", wound + 0.1, 8.0, POST)

func _climb(a: float) -> float: # each turn lies on the one before
	return ROPE * 2.05 * maxf(0.0, a - 0.6) / TAU

## How far the rope lies on the post, and how much of it is free to the hand, in half turn k
func _run(k: int, x: float) -> Vector2:
	var e := _soft((x - 0.06) / 0.90) # the hand goes from a third of a quarter past the middle to as far before it on the other side
	var a := lerpf(k * PI - 0.38, (k + 1) * PI - 1.62, e)
	if k == 0:
		a = lerpf(0.15, PI - 1.62, e)
	return Vector2(a, lerpf(0.20 if k == 0 else 0.185, 0.165, e))

## A hand on the rope where it comes off the post here
func _grip(who: int, a: float, free: float) -> Transform3D:
	var way := Vector3(-sin(a), 0, cos(a))
	var at := _spot(a, ROUND, _climb(a) + 0.004) + way * free
	var h := fposmod(a + atan2(free, ROUND), TAU) # where the hand is
	var before := cos(h) # before the post his forearm comes up from below, behind it from his side of it
	var wrist := Vector3(0.65 + 0.15 * absf(before), -0.62 + 0.40 * smoothstep(0.2, -0.9, before), lerpf(0.25, 0.75, smoothstep(0.2, -0.9, before)) * sin(h)).normalized()
	return Transform3D(_lies(-way if who == 1 else way, wrist), at)

## The rest of the rope goes over the post
func _hang() -> void:
	var at := t - dark
	var c: MeshInstance3D = bridge.coil
	c.visible = true
	var rest := hung_at()
	# up before him, over the top of the post, down round it, and the last bit it falls by itself
	var low := _mine(Vector3(0.0, -0.42, -0.30))
	var over := POST + Vector3(-0.205, 0.245, 0.0)
	var loose := POST + Vector3(-0.150, 0.105, 0.0)
	var o := low.lerp(over, _soft((at - 0.30) / 0.90))
	o.y = lerpf(low.y, over.y, _soft((at + 0.15) / 0.95))
	var tips := lerpf(0.10, 1.05, _soft((at - 0.25) / 0.90))
	var down := _soft((at - 1.12) / 0.62)
	o = o.lerp(loose, down)
	tips = lerpf(tips, 0.80, down)
	var falls := clampf((at - 1.86) / 0.17, 0.0, 1.0)
	falls = falls * falls + 0.05 * sin(clampf((at - 2.03) / 0.16, 0.0, 1.0) * PI) * -1.0
	o = o.lerp(rest.origin, falls)
	tips = lerpf(tips, REST, falls)
	var g := Transform3D(Basis(Vector3.BACK, tips), o)
	c.transform = g
	var lets := smoothstep(1.66, 1.88, at)
	var away := _soft((at - 1.72) / 1.0)
	for who in 2:
		var side := -1.0 if who == 0 else 1.0
		var a := 1.95 * side # how far round the ring he holds it
		var p: Vector3 = bridge.ring(a)
		var way: Vector3 = (bridge.ring(a - 0.05 * side) - bridge.ring(a + 0.05 * side)).normalized() # up the rope
		var on := Transform3D(_lies(g.basis * way, Vector3(0.9, -0.35, side * 0.50)), g * p)
		on.origin += Vector3(0.05, -0.02, side * 0.10) * smoothstep(0.0, 0.35, away)
		var gone := Transform3D(on.basis, _mine(Vector3(-side * 0.24, -0.75, -0.12)))
		if at < COIL:
			_hand(who, _mix(on, gone, away), 1.0 - 0.85 * lets, true)
		else:
			hands[who].hide()
			sleeves[who].hide()
	_play("cloth", dark + 0.2)
	_play("rope", dark + 1.95, -2.0, POST)
	_play("cloth", dark + 2.2)
	_play("creak", hung + 0.5, 6.0, Vector3(0, -2, -20))

## How the coil hangs on the post: behind it on the top turns, before it down to the old ones
static func hung_at() -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, REST), POST + Vector3(-0.123, 0.062, -0.004))

func _play(n: String, when: float, louder := 0.0, at := Vector3.INF) -> void:
	var key := "%s %.2f" % [n, when]
	if played.has(key) or t < when or t > when + 0.2:
		return
	played[key] = true
	if world.sound and world.sound.takes.has(n):
		world.sound.play(n, to_global(at) if at != Vector3.INF else at, louder)

# ---------- the rope he holds

## Through these points and out of the last one, down to the snow. Each corner is a little round.
func _draw(pts: Array[Vector3]) -> void:
	line.show()
	fill.show()
	var path := PackedVector3Array()
	for i in pts.size():
		var p := pts[i]
		if i == 0 or i == pts.size() - 1 or p.distance_to(pts[i - 1]) < 0.02 or p.distance_to(pts[i + 1]) < 0.02:
			path.append(p)
			continue
		var r := minf(0.012, minf(p.distance_to(pts[i - 1]), p.distance_to(pts[i + 1])) * 0.45)
		var a := p.move_toward(pts[i - 1], r)
		var b := p.move_toward(pts[i + 1], r)
		for k in 5:
			var f := k / 4.0
			path.append(a.lerp(p, f).lerp(p.lerp(b, f), f))
	var before := path[path.size() - 2]
	_swing(pts[-1], (pts[-1] - before).normalized())
	var loose := PackedVector3Array(tail)
	for again in 2: # rounder
		var finer := PackedVector3Array([loose[0]])
		for i in loose.size() - 1:
			finer.append(loose[i].lerp(loose[i + 1], 0.25))
			finer.append(loose[i].lerp(loose[i + 1], 0.75))
		loose = finer
	for i in range(1, loose.size()):
		path.append(loose[i])
	line.mesh = _tube(path)

const LINKS := 26
## The loose end: a chain of small weights
func _swing(top: Vector3, way: Vector3) -> void:
	var foot := Vector3(-0.42, -0.10, 0.75)
	if tail.is_empty():
		for i in LINKS:
			var f := i / float(LINKS - 1)
			tail.append(top.lerp(foot, f) - Vector3(0, 0.3 * sin(f * PI), 0))
		tail_was = tail.duplicate()
		for i in 60:
			_chain(top, way, foot)
	_chain(top, way, foot)

func _chain(top: Vector3, way: Vector3, foot: Vector3) -> void:
	var long := maxf(1.55, top.distance_to(foot) * 1.10) / (LINKS - 1)
	for i in range(1, LINKS):
		var p := tail[i]
		tail[i] = p + (p - tail_was[i]) * 0.955 + Vector3(0, -9.8 / 3600.0, 0)
		tail_was[i] = p
	for n in 14:
		tail[0] = top
		tail[1] = tail[1].lerp(top + way * long, 0.25) # it comes straight out of his hand
		tail[LINKS - 1] = foot
		for i in LINKS - 1:
			var d := tail[i + 1] - tail[i]
			var fix := d * (0.5 * (1.0 - long / maxf(d.length(), 0.0001)))
			tail[i] += fix
			tail[i + 1] -= fix
		for i in range(1, LINKS):
			# on the boards of the landing, and out of his coat
			var p := tail[i]
			if absf(p.x) < 0.41 and p.z > -1.07 and p.z < 0.5:
				p.y = maxf(p.y, bridge._boards(-p.z) + ROPE)
			elif p.z > 0.1:
				p.y = maxf(p.y, -0.115)
			tail[i] = p
	tail[0] = top

func _tube(path: PackedVector3Array) -> ArrayMesh:
	const SIDES := 8
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var g := PackedFloat32Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var u := Vector3.ZERO
	var run := 0.0
	for i in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			u = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		else:
			run += path[i].distance_to(path[i - 1])
		u = (u - way * u.dot(way)).normalized()
		var w := way.cross(u)
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			var o := u * cos(a) + w * sin(a)
			v.append(path[i] + o * ROPE)
			n.append(o)
			var side := w * cos(a) - u * sin(a)
			g.append_array([side.x, side.y, side.z, 1.0])
			uv.append(Vector2(k / float(SIDES), run))
			if i and k < SIDES:
				var q := i * (SIDES + 1) + k
				index.append_array([q - SIDES - 1, q, q - SIDES, q - SIDES, q, q + 1])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = v
	all[Mesh.ARRAY_NORMAL] = n
	all[Mesh.ARRAY_TANGENT] = g
	all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return out

# ---------- the clock

func _process(dt: float) -> void:
	if state == "":
		return
	breath += dt
	var was := t
	if state == "works":
		t += minf(dt, 0.05)
	if was < BACK and t >= BACK and not asked:
		t = BACK - 0.0001
		asked = true
		state = "waits"
	step_dark(was)
	pose()
	if t >= ends:
		finish()

func step_dark(was: float) -> void:
	if not world.get("hud"):
		return
	if was < dark - DARK and t >= dark - DARK:
		world.hud.fade(1.0, DARK * 0.9)
	elif was < dark and t >= dark:
		world.hud.fade(0.0, 0.7)

func finish() -> void:
	state = ""
	asked = false
	_hide()
	bridge.coil.transform = hung_at()
	bridge.whole = true
	world.built.had.erase("rope")
	man.eyes = man.TALL - man.EYES
	man.cam.position = Vector3(0, man.eyes, 0)
	man.global_position = to_global(Vector3(eye.x, eye.y - man.eyes, eye.z))
	man.velocity = Vector3.ZERO
	man.set_physics_process(true)
	man.held = false
	if world.get("hud"):
		world.hud.cutscene(false)
	if world.get("words") is Label:
		world.words.show()
