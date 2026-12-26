extends Node3D
## Wren climbing the frozen waterfall with the ice pick (docs/exploring.md), and down again. Everything here is in the world's space.
## _look_over() measures the ice along his way, and _plan() picks a place on it for every hold: the pick, his left hand and each
## boot, one row of them for each STRIDE. That is slow, so it is done once and kept in PLAN (tools/icefall/climb.gd). `k` counts the moves he has made, four to a stride: the pick is
## swung, the left boot is kicked in, he pulls himself up with the right boot after him, and the left hand goes up. He can stop or
## turn back after any move, and all but one of his holds are always in the ice.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const Finds := preload("res://scripts/finds.gd")
const Settings := preload("res://scripts/settings.gd")
const PLAN := "res://assets/made/ice_climb.bin"
const KEPT := ["front", "over", "strides", "step", "ground", "picks", "palms", "boots", "eyes"]
const STARTS := Vector3(-791.85, 0, -300.72) # where he stands before it
const LIP := 146.75 # up to here he measures along the wall, and after it along the ledge
const LIP_Z := -298.95
const TOP := 1.75 # how far on to the ledge his feet go
const STRIDE := 0.60 # about
const PICK_UP := 1.42 # how far above his feet the holds are when he hangs still
const HAND_UP := 1.50
const EYE := 1.62
const TALL := 1.66 # his eyes over where he stands, as the player has them
const OFF := 0.47 # his eyes from the ice
const FACING := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)) # he looks south
const GRIP := Vector3(0, -0.13, 0) # his hand on the pick
const POINT := Vector3(0, 0.220, -0.1885) # the end of the pick
const BITE := 0.085 # how deep it goes in: nearly half of the spike
const TIMES := [0.92, 0.42, 0.66, 0.44] # seconds for each move
const SHOULDERS := Vector3(0, -0.24, 0.08) # from his eyes: he bends forwards about them
const HITS := 0.80 # when in its move the pick strikes
const CELL := 0.05
const WIDE := 27 # cells across his way
const LOW := 136.4
const ROWS := 236
const DEEP := 66 # rows on the ledge
const LEDGE_Z := -299.2
enum {AWAY, MOUNTS, CLIMBS, LEAVES}

var world: Node3D
var state := AWAY
var man: CharacterBody3D
var front := PackedFloat32Array() # how far south the ice is: rows upwards, cells from his right to his left
var over := PackedFloat32Array() # how high the ledge is
var looked := 0 # rows measured
var planned := 0
var strides := 0
var step := STRIDE
var ground := 0.0
var picks: Array[Transform3D] = [] # for each stride: the pick in the ice
var palms: Array = [] # [the left hand on the ice, its fingers, which way is out]
var boots: Array = [[], []] # [ankle, how far the toes point up, which way is out]
var eyes: Array[Vector3] = [] # for each k
var k := 0
var way := 0 # the move he is making: 1 up, -1 down, 0 none
var clock := 0.0
var from := []
var body: Node3D = preload("res://scripts/climb_body.gd").new()
var right: Node3D
var left: Node3D
var sleeves: Array = []
var pick: Node3D
var grip := Transform3D.IDENTITY # the pick in his hand
var open := []
var eye := Vector3.ZERO
var eye_v := Vector3.ZERO
var rock := 0.0 # the pick trembles in the ice after a blow: seconds since
var shake := 0.0
var still := 0.0 # seconds since the mouse was moved
var nod := 0.0
var turned := FACING # which way he faces: getting on, he is still turning
var struck := false
var chips: Array[CPUParticles3D] = []
var marks := {}
var rooms := {}
var worst := {"slip": 0.0, "arm": 0.0} # for the checks

func _init(w: Node3D) -> void:
	world = w
	top_level = true
	front.resize(ROWS * WIDE)
	over.resize(DEEP * WIDE)

func _ready() -> void:
	add_child(body)
	pick = Finds.ice_pick()
	add_child(pick)
	pick.hide()
	right = Hand.new(true)
	left = Hand.new(false)
	right.ready.connect(func() -> void: grip = right.wrap(0.0182, 0.16), CONNECT_ONE_SHOT)
	left.ready.connect(func() -> void: open = _pose(left), CONNECT_ONE_SHOT)
	for i in 2:
		var s := Sleeve.new(i)
		s.tuck = true
		s.lean = 0.07
		sleeves.append(s)
		add_child(s)
	add_child(right)
	add_child(left)
	body.wear(sleeves[0].material_override)
	_show(false)
	for m: Node in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).layers = 2 # so that the marks in the ice are not drawn on him
	if FileAccess.file_exists(PLAN):
		var was: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(PLAN))
		for n: String in KEPT:
			if get(n) is Array:
				(get(n) as Array).assign(was[n])
			else:
				set(n, was[n])
		looked = ROWS + DEEP
		planned = strides + 1
	for i in 2:
		chips.append(_chips())
		add_child(chips[i])

func _show(on: bool) -> void:
	for n: Node3D in [body, right, left, sleeves[0], sleeves[1], pick]:
		n.visible = on

func _pose(h: Node3D) -> Array:
	return range(h.skel.get_bone_count()).map(func(b: int) -> Quaternion: return h.skel.get_bone_pose_rotation(b))

# ---------- the ice along his way

## The middle of his way at this height
func _line(y: float) -> float:
	return lerpf(STARTS.x, -792.62, smoothstep(138.0, 146.0, y))

func _physics_process(_dt: float) -> void:
	if planned > strides and strides > 0:
		set_physics_process(false)
		return
	if not world.player or world.player.global_position.distance_to(Vector3(STARTS.x, 140, STARTS.z)) > 70.0:
		return
	if looked < ROWS + DEEP:
		for i in 5:
			_look_over()
	else:
		_plan()

func _ray(a: Vector3, b: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.exclude = [world.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if hit else b

func _look_over() -> void:
	if looked >= ROWS + DEEP:
		return
	for i in WIDE:
		var off := (i - WIDE / 2) * CELL
		if looked < ROWS:
			var y := LOW + looked * CELL
			front[looked * WIDE + i] = _ray(Vector3(_line(y) + off, y, -304.5), Vector3(_line(y) + off, y, -294.0)).z
		else:
			var z := LEDGE_Z + (looked - ROWS) * CELL
			over[(looked - ROWS) * WIDE + i] = _ray(Vector3(_line(150.0) + off, 149.3, z), Vector3(_line(150.0) + off, 144.0, z)).y
	looked += 1

func _read(t: PackedFloat32Array, rows: int, off: float, row: float) -> float:
	var x := clampf(off / CELL + WIDE / 2, 0.0, WIDE - 1.001)
	var y := clampf(row, 0.0, rows - 1.001)
	var a := int(y) * WIDE + int(x)
	return lerpf(lerpf(t[a], t[a + 1], x - int(x)), lerpf(t[a + WIDE], t[a + WIDE + 1], x - int(x)), y - int(y))

## A place on the ice: so far to his left of his way, and so far up it, over the edge and on along the ledge
func _on(off: float, a: float) -> Vector3:
	if a <= LIP:
		return Vector3(_line(a) + off, a, _read(front, ROWS, off, (a - LOW) / CELL))
	var z := LIP_Z + a - LIP
	return Vector3(_line(150.0) + off, _read(over, DEEP, off, (z - LEDGE_Z) / CELL), z)

## How far south the wall is at this height, also right under the edge
func _wall(off: float, y: float) -> float:
	return _read(front, ROWS, off, (y - LOW) / CELL)

func _smooth(off: float, a: float) -> Vector3:
	var p := Vector3.ZERO
	for i in 5:
		for j in 5:
			p += _on(off + (i - 2) * 0.05, a + (j - 2) * 0.05)
	return p / 25.0

## Which way the ice looks here, without its small lumps, never far from the way the wall or the ledge looks
func _out(off: float, a: float) -> Vector3:
	var up := _smooth(off, a + 0.12) - _smooth(off, a - 0.12)
	var side := _smooth(off + 0.10, a) - _smooth(off - 0.10, a)
	var n := side.cross(up).normalized()
	n = -n if n.dot(Vector3(0, 0.5, -1)) < 0.0 else n
	return n.lerp(Vector3.UP if a > LIP else Vector3.FORWARD, 0.35).normalized()

## How far this place lies behind the ice around it: between two columns he finds no hold
func _sunk(off: float, a: float) -> float:
	var most := 0.0
	var p := _on(off, a)
	var flat := a > LIP
	for i in 5:
		for j in 5:
			var q := _on(off + (i - 2) * 0.05, a + (j - 2) * 0.05)
			most = maxf(most, q.y - p.y if flat else p.z - q.z)
	return most

func _along(n: Vector3) -> Vector3: # up the ice
	var t := Vector3(0, 0.75, 0.66)
	return (t - n * t.dot(n)).normalized()

## Measures and plans it all again, whatever is kept
func plan() -> void:
	for n: Array in [picks, palms, boots[0], boots[1], eyes]:
		n.clear()
	rooms.clear()
	looked = 0
	planned = 0
	strides = 0
	while looked < ROWS + DEEP:
		_look_over()
	while strides == 0 or planned <= strides:
		_plan()

func keep() -> void:
	var out := {}
	for n: String in KEPT:
		out[n] = get(n)
	var f := FileAccess.open(PLAN, FileAccess.WRITE)
	f.store_buffer(var_to_bytes(out))
	f.close()

# ---------- his holds

func _plan() -> void:
	if strides == 0:
		ground = _ray(STARTS + Vector3(0, 141, 0), STARTS + Vector3(0, 130, 0)).y
		strides = roundi((LIP + TOP - ground) / STRIDE)
		step = (LIP + TOP - ground) / strides
	var n := planned
	planned += 1
	if n > strides:
		return
	var f := ground + step * n
	picks.append(_bite(_near(f + PICK_UP)))
	palms.append(_palm(_near(f + HAND_UP)))
	for i in 2:
		boots[i].append(_boot(i, f - 0.10 * i if n > 0 else f, n))
	if n == strides:
		for j in strides * 4 + 1:
			eyes.append(_eye(j))
		_lean_in()
## How much too deep in the ice this place is for his arm
func _far(off: float, a: float) -> float:
	if a > LIP:
		return 0.0
	var at := roundi(a / CELL)
	if not rooms.has(at):
		rooms[at] = _room(at * CELL, 0.0, 0.0)
	return maxf(0.0, _on(off, a).z - rooms[at] - 0.18)

## Over the edge he does not reach so far: he leans on his arms there
func _near(a: float) -> float:
	var past := a - LIP
	return a if past < 0.0 else LIP + maxf(0.05, maxf(past * 0.6 - 0.05, past - 0.61))

## The pick in the ice, about this far up: where its shaft lies clear of every bulge
func _bite(a: float) -> Transform3D:
	var best := INF
	var out := Transform3D.IDENTITY
	for i in 7:
		for j in 5:
			var off := -0.18 + (i - 3) * 0.03
			var up := a + (j - 2) * 0.035
			var n := _out(off, up)
			var p := _on(off, up)
			p -= n * _clear(p, n)
			var t := _along(n)
			for lean in 9:
				var tilt := lean * 0.04
				var y := t.rotated(t.cross(n).normalized(), -tilt)
				var z := (n - y * n.dot(y)).normalized()
				var b := Basis(y.cross(z), y, z)
				var at := Transform3D(b, p - n * BITE - b * POINT)
				var in_way := 0.0
				for d in 13: # down the shaft, and more room where his hand is
					var s := 0.22 - d * 0.045
					var need := 0.055 if absf(s - GRIP.y) < 0.07 else 0.022
					var on := at * Vector3(0, s, 0)
					in_way = maxf(in_way, need - _clear(on, n))
				var bad := maxf(0.0, in_way) * 60.0 + tilt + absf(off + 0.18) * 1.5 + absf(up - a) * 1.5 + _sunk(off, up) * 3.0 + absf(n.x) * 0.5 + _far(off, up) * 12.0
				if bad < best:
					best = bad
					out = at
	return out

## How far this place is out of the ice, this way
func _clear(p: Vector3, n: Vector3) -> float:
	return (p - _ray(p + n * 0.5, p - n * 0.5)).dot(n)

## His left hand flat on the ice, each finger bent until it touches
func _palm(a: float) -> Array:
	var best := INF
	var spot := Vector2.ZERO
	for i in 7:
		for j in 7:
			var q := Vector2(0.23 + (i - 3) * 0.035, a + (j - 3) * 0.05)
			var n := _out(q.x, q.y)
			var mid := _on(q.x, q.y)
			var rough := 0.0
			for u in 5:
				for v in 6:
					rough = maxf(rough, absf((_on(q.x + (u - 2) * 0.022, q.y + (v - 1) * 0.035) - mid).dot(n)))
			var bad := _far(q.x, q.y) * 12.0 + _sunk(q.x, q.y) * 3.0 + rough * 30.0 + absf(n.x) * 0.8 - n.y * 0.25 + absf(q.x - 0.23) + absf(q.y - a)
			if bad < best:
				best = bad
				spot = q
	var out := _out(spot.x, spot.y)
	var fingers := _along(out).rotated(out, 0.16)
	var at := Transform3D(Basis(-out, (-fingers).cross(-out), -fingers), _on(spot.x, spot.y) - fingers * 0.07)
	# the ice under it, seen from the hand: a small grid of its own
	var fine := PackedFloat32Array()
	const G := 15
	for i in G:
		for j in G:
			var p := at * Vector3(0, (i - G / 2) * 0.018, 0.05 - j * 0.018)
			fine.append((_ray(p + out * 0.35, p - out * 0.25) - p).dot(out))
	var high := func(y: float, z: float) -> float:
		var u := clampf(y / 0.018 + G / 2, 0.0, G - 1.001)
		var v := clampf((0.05 - z) / 0.018, 0.0, G - 1.001)
		var c := int(u) * G + int(v)
		return lerpf(lerpf(fine[c], fine[c + 1], v - int(v)), lerpf(fine[c + G], fine[c + G + 1], v - int(v)), u - int(u))
	var lift := -INF
	for i in 5:
		for j in 6:
			lift = maxf(lift, high.call((i - 2) * 0.018, 0.01 - j * 0.020))
	at.origin += out * (lift + 0.0225)
	var up := lift + 0.0225
	for turn in 4: # the fingers bend down to it, and whatever part of the glove is in the ice lifts the hand out
		for b in open.size():
			left.skel.set_bone_pose_rotation(b, open[b])
		# in rest_on() Y is up from what he touches
		left.rest_on(func(q: Vector3) -> float: return maxf(high.call(q.x, q.z), up - 0.0225 - 0.010), # no deeper, or a finger with nothing under it curls into a claw
			 Transform3D(Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), Vector3(0, up, 0)), 0.55)
		left.transform = at
		var least := INF
		var skin: PackedVector3Array = left.points()
		for i in range(0, skin.size(), 3):
			least = minf(least, _clear(left.transform * skin[i], out))
		if least > -0.007 and least < 0.002:
			break
		at.origin -= out * (least + 0.004)
		up -= least + 0.004
	return [at, _pose(left), out]

## Where an ankle is when the boot stands in the ice at this height, or on the ledge
func _boot(i: int, a: float, n: int) -> Array:
	var side := 0.125 if i == 0 else -0.125
	if n == 0:
		var p := STARTS + Vector3(side, 0, 0.02 - 0.05 * i)
		p.y = _ray(p + Vector3(0, 141, 0), p + Vector3(0, 130, 0)).y
		return [p + Vector3(0, body.ANKLE, 0), 0.0, Vector3.FORWARD]
	if a > LIP + 0.10: # the first step over the edge is a short one, and the others share what is left
		var there := LIP + maxf(0.30, TOP - (LIP + TOP - a) * 1.18)
		var where := there
		var off := side
		for u in 7:
			for v in 5:
				var s := side + (u - 3) * 0.03
				var w := there + (v - 2) * 0.05
				if _sunk(s, w) + absf(s - side) * 0.5 < _sunk(off, where) + absf(off - side) * 0.5:
					off = s
					where = w
		var p := _on(off, where)
		for u in 3: # the whole sole stays on top of it
			p.y = maxf(p.y, maxf(_on(off + (u - 1) * 0.04, where).y, _on(off + (u - 1) * 0.04, where + 0.08).y - 0.03))
		var q := _smooth(off, where + 0.15)
		return [p + Vector3(0, body.ANKLE, 0), atan2(q.y - p.y, q.z - p.z), Vector3(0, 0.8, -0.6)]
	var best := INF
	var out := []
	for u in 5:
		for v in 7:
			var off := side + (u - 2) * 0.03
			var up := a + (v - 3) * 0.03
			var toe := INF
			for j in 4:
				toe = minf(toe, _wall(off, up + j * 0.03))
			var shin := INF
			for j in 8:
				shin = minf(shin, _wall(off, up + 0.14 + j * 0.05) + 0.10)
			var under := _wall(off, up - 0.05) # a little ledge is best
			var bad := maxf(0.0, toe - shin) * 20.0 + (under - toe) * 2.0 + absf(off - side) + absf(up - a)
			if bad < best:
				best = bad
				out = [Vector3(_line(up) + off, up + body.ANKLE, toe - TOE), 0.0, Vector3.FORWARD]
	return out

const TOE := 0.200 # from the ankle to the ice, with the end of the boot in it

## Where the holds are after `j` moves: the strides of the pick, the left boot, the right boot and the left hand
func _held(j: int) -> Array:
	var n := j / 4
	var m := j % 4
	return [n + (1 if m > 0 else 0), n + (1 if m > 1 else 0), n + (1 if m > 2 else 0), n]

## Where his eyes are after `j` moves
func _eye(j: int) -> Vector3:
	var h := _held(j)
	var f: float = ground + step * (j / 4 + [0.0, 0.07, 0.17, 0.92][j % 4])
	var hold: Vector3 = picks[h[0]] * GRIP
	var palm: Vector3 = palms[h[3]][0].origin
	var y := minf(f + EYE, minf(hold.y, palm.y) + 0.70 + 0.14 * smoothstep(strides * 4 - 14, strides * 4 - 9, j) + 0.17 * smoothstep(strides * 4 - 8, strides * 4 - 3, j)) # on the ledge he holds himself up on his arms
	var z := _room(y, OFF, 0.25)
	z = minf(z, (boots[0][h[1]][0].z + boots[1][h[2]][0].z) * 0.5 + 0.42)
	z = minf(z, minf(hold.z, palm.z) - 0.27)
	if j == 0:
		z = STARTS.z + 0.02
	return Vector3(_line(y) + [0.0, 0.03, 0.0, -0.035][j % 4], y, z)

# ---------- getting on and off

func _end(p: CharacterBody3D) -> int:
	if state != AWAY or p.held or p.rolling > 0.0 or p.crouched or eyes.is_empty():
		return 0
	var at := p.global_position
	var flat := Vector2(at.x, at.z)
	if absf(at.y - ground) < 1.1 and flat.distance_to(Vector2(STARTS.x, STARTS.z)) < 1.3:
		return -1 if _looks(p, Vector3(STARTS.x, ground + 1.6, -299.8)) else 0
	var top := _top()
	if absf(at.y - top.y) < 0.9 and flat.distance_to(Vector2(top.x, top.z)) < 1.25: # towards the edge, looking out or down
		return 1 if _looks(p, Vector3(top.x, top.y + 0.2, LIP_Z - 1.6)) else 0
	return 0

func _looks(p: CharacterBody3D, to: Vector3) -> bool:
	return (-p.cam.global_basis.z).dot((to - p.cam.global_position).normalized()) > 0.60

## He leans towards a hold that is far away, as near to the ice as he can come, and moves on evenly
func _lean_in() -> void:
	const ARM := 0.66
	for turn in 14:
		for j in range(1, eyes.size()):
			var h := _held(j)
			for side: float in [-1.0, 1.0]:
				var to: Vector3 = (palms[h[3]][0] as Transform3D).origin if side < 0.0 else picks[h[0]] * GRIP
				var d := to - (eyes[j] + FACING * Vector3(0.21 * side, -0.24, 0.05))
				var lean := d.normalized() * maxf(0.0, d.length() - ARM) * 0.5
				if j > strides * 4 - 16: # over the edge only forwards
					lean = Vector3(0, 0, clampf(d.z, 0.0, maxf(0.0, d.length() - ARM - 0.17 * smoothstep(strides * 4 - 8, strides * 4 - 3, j)) * 0.5)) # and no further than over his hand
				eyes[j] += lean
			eyes[j].z = minf(eyes[j].z, _room(eyes[j].y, 0.33, 0.20))
		if turn < 11:
			var was := eyes.duplicate()
			for j in range(2, eyes.size() - 1):
				eyes[j].z = lerpf(eyes[j].z, (was[j - 1].z + was[j + 1].z) * 0.5, 0.5)

## How far south his eyes can be at this height, with his head and his coat so far from the ice
func _room(y: float, head: float, coat: float) -> float:
	var z := INF
	for i in 5:
		for d in 21:
			z = minf(z, _read(front, ROWS, (i - 2) * 0.10, (y + 0.28 - d * 0.05 - LOW) / CELL) - (head if d < 11 else coat))
	return z

## How far each arm has to reach after `j` moves
func reach(j: int) -> Array:
	var h := _held(j)
	return [(palms[h[3]][0] as Transform3D).origin.distance_to(eyes[j] + FACING * Vector3(-0.21, -0.24, 0.05)), (picks[h[0]] * GRIP).distance_to(eyes[j] + FACING * Vector3(0.21, -0.24, 0.05))]

## Where he stands on the ledge
func _top() -> Vector3:
	var z: float = maxf(eyes[-1].z, (boots[0][-1][0].z + boots[1][-1][0].z) * 0.5 + 0.10)
	return Vector3(eyes[-1].x, _read(over, DEEP, eyes[-1].x - _line(150.0), (z - LEDGE_Z) / CELL), z)

func ready_for(p: CharacterBody3D) -> bool:
	return world.built.had.has("pick") and _end(p) != 0

## He stands before it without the pick
func bare(p: CharacterBody3D) -> bool:
	return not world.built.had.has("pick") and _end(p) == -1

func words(p: CharacterBody3D) -> String:
	return "Climb down" if _end(p) > 0 else "Climb the ice"

func use(p: CharacterBody3D) -> void:
	var end := _end(p)
	if end == 0:
		return
	man = p
	p.held = true
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	k = 0 if end < 0 else strides * 4
	state = MOUNTS
	way = 0
	clock = 0.0
	struck = false
	rock = 9.0
	still = 9.0
	nod = 0.0
	from = [p.global_position + Vector3(0, TALL, 0), p.rotation.y, p.cam.rotation.x]
	eye = from[0]
	eye_v = Vector3.ZERO

func _unhandled_input(e: InputEvent) -> void:
	if state == CLIMBS and e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		still = 0.0
		man.rotation.y = PI + clampf(angle_difference(PI, man.rotation.y - e.relative.x * Settings.turn()), -1.3, 1.3)
		man.cam.rotation.x = clampf(man.cam.rotation.x - e.relative.y * Settings.turn(), -1.2, 1.35)

func _free() -> void:
	state = AWAY
	_show(false)
	man.cam.rotation.z = 0.0
	man.velocity = Vector3.ZERO
	man.held = false
	man.set_physics_process(true)
	if world.sound:
		world.sound.gale = 0.0

# ---------- the moves

const ON := 1.75 # seconds to get on: he steps up, swings the pick in and lays his hand on the ice
const STANDS := 0.75 # of them until he stands there
const OFFS := 1.15

func _process(dt: float) -> void:
	if state == AWAY:
		return
	clock += dt
	rock += dt
	shake = move_toward(shake, 0.0, dt * 4.0)
	match state:
		MOUNTS:
			_mounts()
		CLIMBS:
			_climbs(dt)
		LEAVES:
			_leaves()
	if state == AWAY:
		return
	if world.sound:
		world.sound.gale = 0.24 * smoothstep(140.0, 148.0, eye.y)

func _soft(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)

func _mounts() -> void:
	var t := _soft(clock / STANDS)
	var h := _held(k)
	var to := eyes[k]
	eye = (from[0] as Vector3).lerp(to, t)
	man.rotation.y = from[1] + angle_difference(from[1], PI) * t
	turned = Basis(Vector3.UP, man.rotation.y) if t < 1.0 else FACING
	man.cam.rotation.x = lerpf(from[2], -0.02 if k == 0 else -0.80, t)
	_stand_at()
	var u := clampf((clock - 0.30) / 1.10, 0.0, 1.0)
	_pick(_swing(_away(true), picks[h[0]], u, 1.0, Vector3.ZERO), u)
	if u >= HITS and not struck:
		_hit(picks[h[0]])
	var v := _soft((clock - 1.0) / 0.70)
	_palm_at(_away(false).interpolate_with(palms[h[3]][0], v), palms[h[3]], v, 0.05)
	_body(smoothstep(0.1 if k == 0 else 0.6, STANDS if k == 0 else 1.0, clock), [boots[0][h[1]], boots[1][h[2]]])
	if clock >= ON:
		state = CLIMBS
		clock = 0.0
		eye_v = Vector3.ZERO

func _leaves() -> void:
	var h := _held(k)
	var t := _soft(clock / OFFS)
	if k > 0 and still > 0.8: # and up again as he stands
		var up := get_process_delta_time()
		man.cam.rotation.x = lerpf(man.cam.rotation.x, maxf(man.cam.rotation.x, -0.25), 1.0 - exp(-up * 3.0 * t))
	var end := _top() if k > 0 else Vector3(STARTS.x, ground, eyes[0].z)
	if not from[2]:
		from[2] = _settled(end)
	end = from[2]
	eye = ((from[0] as Vector3) + (from[1] as Vector3) * (1.0 - exp(-clock * 9.0)) / 9.0).lerp(end + Vector3(0, TALL, 0), t)
	_stand_at()
	var a := picks[h[0]]
	var u := clampf(clock / 0.95, 0.0, 1.0)
	_pick(_goes(a, _away(true), smoothstep(0.12, 1.0, u), a.basis.z, _loose(a, u / 0.16)), 1.0)
	var v := _soft(clock / 0.7)
	_palm_at((palms[h[3]][0] as Transform3D).interpolate_with(_away(false), v), palms[h[3]], 1.0 - v, 0.05)
	_body(1.0 - smoothstep(0.2, 0.9, clock), [boots[0][h[1]], boots[1][h[2]]])
	if clock >= OFFS:
		man.global_position = end
		_free()

## Just where he will stand there when he walks again
func _settled(p: Vector3) -> Vector3:
	var was := man.global_position
	man.global_position = p + Vector3.UP * 0.5
	var c := man.move_and_collide(Vector3.DOWN * 1.0, true)
	var out := man.global_position + (c.get_travel() if c else Vector3.DOWN * 0.5)
	man.global_position = was
	return out

## Out of sight, low at his side: the pick, or his left hand
func _away(mine: bool) -> Transform3D:
	if mine:
		return Transform3D(turned * Basis(Vector3.RIGHT, -0.5), eye + turned * Vector3(0.30, -0.78, -0.10))
	return Transform3D(turned * Basis(Vector3.RIGHT, 0.5), eye + turned * Vector3(-0.24, -0.72, -0.10))

func _climbs(dt: float) -> void:
	if way == 0:
		_choose()
		if state != CLIMBS:
			_leaves()
			return
	var m := 0 if way == 0 else (k if way > 0 else k - 1)
	var t := 0.0
	if way != 0:
		t = clock / _time(m)
		if t >= 1.0:
			_finish(m)
			k += way
			var spare := clock - _time(m)
			way = 0
			_choose()
			if state != CLIMBS:
				clock = 0.0
				_leaves()
				return
			clock = spare
			m = 0 if way == 0 else (k if way > 0 else k - 1)
			t = clock / _time(m) if way != 0 else 0.0
	var h := _held(k)
	var to := eyes[k]
	if way != 0:
		to = to.lerp(eyes[k + way], _soft(t))
	# he follows his arms a little late, and never stops short
	const STIFF := 11.0
	var pull := (to - eye) * STIFF * STIFF - eye_v * 2.0 * STIFF
	for i in 4:
		pull = (to - eye) * STIFF * STIFF - eye_v * 2.0 * STIFF
		eye_v += pull * dt / 4.0
		eye += eye_v * dt / 4.0
	_stand_at()
	# over the edge he looks down at the ledge, if the player does not look elsewhere
	still += dt
	var edge := way != 0 and k > strides * 4 - 22 and still > 0.8
	nod = move_toward(nod, 1.0 if edge else 0.0, dt * 1.5)
	if edge:
		var gaze := lerpf(-0.42, -0.80, smoothstep(strides * 4 - 15, strides * 4 - 6, k)) # at his hands, wherever they are under him
		if k > strides * 4 - 14 or way < 0:
			man.cam.rotation.x = lerpf(man.cam.rotation.x, gaze if way < 0 else minf(man.cam.rotation.x, gaze), 1.0 - exp(-dt * 1.6 * nod))
	var a: Transform3D = picks[h[0]]
	var hand: Array = palms[h[3]]
	var feet := [boots[0][h[1]], boots[1][h[2]]]
	var hold := _trembles(a)
	var laid: Transform3D = hand[0]
	var flat := 1.0
	if way != 0:
		var n := m / 4
		match m % 4:
			0:
				var b := picks[n + 1] if way > 0 else picks[n]
				hold = _swing(a, b, t, 1.0 if way > 0 else 0.45, a.basis.z)
				if t >= HITS and not struck:
					_hit(b)
				if t >= HITS:
					hold = _trembles(b)
			1, 2:
				var i := m % 4 - 1
				var u := t if i == 0 else clampf((t - 0.22) / 0.78, 0.0, 1.0)
				feet[i] = _steps(boots[i][n if way > 0 else n + 1], boots[i][n + 1 if way > 0 else n], u)
				if u >= 0.86 and not struck:
					struck = true
					_kicked(boots[i][n + 1 if way > 0 else n], way > 0)
			3:
				var b: Array = palms[n + 1] if way > 0 else palms[n]
				var u := _soft(t)
				laid = _goes(hand[0], b[0], u, hand[2], hand[0])
				laid.origin += (hand[2] as Vector3).lerp(b[2], u) * 0.055 * sin(PI * u)
				flat = 1.0 - sin(PI * clampf(t, 0.0, 1.0)) * 0.9
				if t > 0.5:
					hand = b
				if t > 0.85 and not struck:
					struck = true
					_sound("cloth", -7.0)
	_pick(hold, 1.0)
	_palm_at(laid, hand, flat, 0.0)
	_body(1.0, feet)

## How long a move takes: a long step takes longer
func _time(m: int) -> float:
	var out: float = TIMES[m % 4] / clampf(man.pace, 0.6, 1.0)
	if m % 4 in [1, 2]:
		var row: Array = boots[m % 4 - 1]
		out *= clampf((row[m / 4][0] as Vector3).distance_to(row[m / 4 + 1][0]) / STRIDE, 1.0, 2.2)
		if row[m / 4][2].y < 0.5 and row[m / 4 + 1][2].y > 0.5:
			out *= 1.6 # over the edge
	return out

## The next move, from what he presses
func _choose() -> void:
	var up := Settings.down("forward")
	var down := Settings.down("back")
	way = 0
	clock = 0.0
	struck = false
	if up == down:
		return
	if up and k < strides * 4:
		way = 1
	elif down and k > 0:
		way = -1
	else:
		state = LEAVES
		from = [eye, eye_v, null]

func _finish(m: int) -> void:
	if m % 4 == 0 and not struck: # a slow picture must not swallow the blow
		_hit(picks[m / 4 + (1 if way > 0 else 0)])

## From one place to another with an even turn, first the way it comes free
func _goes(a: Transform3D, b: Transform3D, u: float, out: Vector3, start: Transform3D) -> Transform3D:
	var pa := start * GRIP
	var pb := b * GRIP
	var at := pa.bezier_interpolate(pa + out * 0.20, pb.lerp(pa, 0.25) + out * 0.10, pb, u)
	var turn := Basis(start.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), smoothstep(0.12, 1.0, u)))
	return Transform3D(turn, at - turn * GRIP)

## He works the pick loose: it rocks about its point
func _loose(a: Transform3D, u: float) -> Transform3D:
	var tip := a * POINT
	var turn := Basis(a.basis.x, -0.085 * sin(PI * clampf(u, 0.0, 1.0)))
	return Transform3D(turn * a.basis, tip + turn * (a.origin - tip))

func _trembles(a: Transform3D) -> Transform3D:
	var tip := a * POINT
	var turn := Basis(a.basis.x, 0.020 * exp(-rock * 13.0) * sin(rock * 95.0))
	return Transform3D(turn * a.basis, tip + turn * (a.origin - tip))

## The pick from one hold to the next: out of the ice, back over his shoulder, and in. `t` is 0 to 1, and it strikes at HITS.
func _swing(a: Transform3D, b: Transform3D, t: float, high: float, out: Vector3) -> Transform3D:
	const FREE := 0.15
	const BACK := 0.52
	var top := Transform3D(turned * Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, lerpf(0.42, 0.95, high)), Vector3.ZERO)
	var by := eye + turned * Vector3(0.27, lerpf(-0.24, 0.0, high), lerpf(-0.30, -0.24, high))
	top.origin = by - top.basis * GRIP
	if out and t < FREE:
		return _loose(a, t / FREE)
	if t < BACK:
		return _goes(a, top, _soft((t - FREE) / (BACK - FREE)) if out else _soft(t / BACK), out, a)
	var u := clampf((t - BACK) / (HITS - BACK), 0.0, 1.0)
	u = u * u * (1.35 - 0.35 * u) # faster and faster, and stopped by the ice
	var pb := b * GRIP
	var at := by.bezier_interpolate(by + Vector3(0, 0.05, 0.02), pb + b.basis.z * 0.16 + b.basis.y * 0.03, pb, u)
	var turn := Basis(top.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u))
	return Transform3D(turn, at - turn * GRIP)

## A boot from one hold to the next: back off the ice, and the toes kicked in at the end
func _steps(a: Array, b: Array, u: float) -> Array:
	var rises: bool = (b[2] as Vector3).y > 0.5
	if rises != ((a[2] as Vector3).y > 0.5): # over the edge: up past the corner first and then forwards, and down the same way
		var s := smoothstep(0.0, 0.9, u)
		s = s if rises else 1.0 - s
		var low: Vector3 = a[0] if rises else b[0]
		var high: Vector3 = b[0] if rises else a[0]
		var corner := Vector3((low.x + high.x) * 0.5, high.y + 0.33, low.z - 0.16)
		var at := low.lerp(corner, s).lerp(corner.lerp(high, s), s)
		return [at, lerpf(a[1], b[1], smoothstep(0.0, 0.9, u)) + 0.15 * sin(PI * s), b[2]]
	var go := smoothstep(0.0, 0.72, u)
	var p := (a[0] as Vector3).lerp(b[0], go)
	var off := smoothstep(0.0, 0.34, u) * (1.0 - pow(smoothstep(0.62, 0.86, u), 1.6))
	p += ((a[2] as Vector3).lerp(b[2], go)).normalized() * (0.06 if rises else 0.15) * off
	return [p, lerpf(a[1], b[1], go) + 0.22 * off, b[2]]

# ---------- what is seen and heard of it

func _stand_at() -> void:
	var bob := 0.004 * sin(shake * 40.0) * shake * Settings.sway()
	man.global_position = eye - Vector3(0, TALL - bob, 0)
	man.cam.rotation.z = -0.010 * shake * sin(shake * 23.0) * Settings.sway()

func _pick(at: Transform3D, _shut: float) -> void:
	pick.show()
	right.show()
	sleeves[1].show()
	pick.transform = at
	var x := (Vector3(0.10, 0, 1) - Vector3.UP * 0.0).normalized()
	right.transform = at * Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), GRIP) * grip.affine_inverse()
	sleeves[1].follow(right, eye + turned * Vector3(0.21, -0.24, 0.05), turned * Vector3(0.8, -0.7, 0.35))
	worst.arm = maxf(worst.arm, right.position.distance_to(eye + FACING * Vector3(0.21, -0.24, 0.05)) if state == CLIMBS else 0.0)

func _palm_at(at: Transform3D, hold: Array, flat: float, lift: float) -> void:
	left.show()
	sleeves[0].show()
	at.origin += (hold[2] as Vector3) * lift * sin(PI * flat)
	left.transform = at
	for b in open.size():
		left.skel.set_bone_pose_rotation(b, (open[b] as Quaternion).slerp(hold[1][b], flat))
	sleeves[0].follow(left, eye + turned * Vector3(-0.21, -0.24, 0.05), turned * Vector3(-0.8, -0.7, 0.35))
	worst.arm = maxf(worst.arm, left.position.distance_to(eye + FACING * Vector3(-0.21, -0.24, 0.05)) if state == CLIMBS else 0.0)

func _body(there: float, feet: Array) -> void:
	body.visible = there > 0.01
	if not body.visible:
		return
	var away := (1.0 - there) * Vector3(0, -0.5, -0.5)
	var upright := Transform3D(FACING, eye + Vector3(0, -1.64, -0.10) + away) # his hips are the model's own: the tops of his legs hang on them
	# the lower he is over his feet, the more he bends forwards, with his hips behind him
	var bend := 1.35 * smoothstep(1.30, 0.70, eye.y - ((feet[0][0] as Vector3).y + (feet[1][0] as Vector3).y) * 0.5)
	var about := eye + away + FACING * SHOULDERS
	var turn := FACING * Basis(Vector3.RIGHT, -bend) * FACING.inverse()
	body.transform = Transform3D(turn, about - turn * about) * upright
	var to: Transform3D = body.transform.affine_inverse()
	body.tips = [feet[0][1] - bend, feet[1][1] - bend]
	body.knees = Basis(Vector3.RIGHT, bend) * Vector3(0.75, 0.15 + 0.6 * bend, -0.75)
	body.hang(upright.affine_inverse() * (eye + away), [to * (feet[0][0] + away), to * (feet[1][0] + away)], [to * (sleeves[0].root as Vector3), to * (sleeves[1].root as Vector3)], [to * (sleeves[0].elbow as Vector3), to * (sleeves[1].elbow as Vector3)], 0.0)

func _hit(b: Transform3D) -> void:
	struck = true
	rock = 0.0
	shake = 1.0
	var p := b * POINT + b.basis.z * BITE
	_burst(chips[0], p, b.basis.z, 26)
	_mark(p, b.basis.z, 0.19)
	_sound("ice_pick", 0.0)

func _kicked(b: Array, hard: bool) -> void:
	if (b[2] as Vector3).y > 0.5 or k + way <= 1 and not hard: # on the snow
		_sound("step_snow", 2.0)
		return
	var p := (b[0] as Vector3) + Vector3(0, -0.06, TOE - 0.02)
	shake = maxf(shake, 0.45 if hard else 0.2)
	_burst(chips[1], p, b[2], 14 if hard else 6)
	_mark(p, b[2], 0.20)
	_sound("ice_kick", 0.0 if hard else -5.0)

func _sound(n: String, louder: float) -> void:
	if world.sound:
		world.sound.play(n, eye + Vector3(0, -0.2, 0.3), louder)

func _burst(c: CPUParticles3D, p: Vector3, out: Vector3, many: int) -> void:
	c.position = p + out * 0.02
	c.direction = out + Vector3(0, 0.25, 0)
	c.amount = many
	c.restart()

## Splinters of ice
func _chips() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var m := PrismMesh.new()
	m.size = Vector3(0.010, 0.014, 0.004)
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.80, 0.90, 0.95)
	ice.roughness = 0.15
	m.material = ice
	c.mesh = m
	c.emitting = false
	c.one_shot = true
	c.explosiveness = 0.95
	c.lifetime = 1.1
	c.spread = 55.0
	c.initial_velocity_min = 0.5
	c.initial_velocity_max = 2.1
	c.gravity = Vector3(0, -9.8, 0)
	c.angle_min = -180.0
	c.angle_max = 180.0
	c.angular_velocity_min = -500.0
	c.angular_velocity_max = 500.0
	c.particle_flag_rotate_y = true
	c.scale_amount_min = 0.25
	c.scale_amount_max = 1.2
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c

static var bruise: ImageTexture
## Where something hit the ice it is white, with cracks around it
func _mark(p: Vector3, out: Vector3, wide: float) -> void:
	var key := Vector3i((p * 25.0).round())
	if marks.has(key):
		return
	if not bruise:
		bruise = _drawn()
	var d := Decal.new()
	d.texture_albedo = bruise
	d.cull_mask = 1
	d.size = Vector3(wide, 0.10, wide)
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	var x := out.cross(Vector3(0.3, 0.7, 0.6)).normalized()
	d.transform = Transform3D(Basis(x, out, x.cross(out)) * Basis(Vector3.UP, hash(key) % 628 * 0.01), p)
	add_child(d)
	marks[key] = d

func _drawn() -> ImageTexture:
	const S := 128
	var im := Image.create(S, S, true, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rays := range(11).map(func(i: int) -> Vector3: return Vector3((i + rng.randf_range(-0.3, 0.3)) * TAU / 11.0, rng.randf_range(0.45, 0.95), rng.randf_range(-0.5, 0.5)))
	var n := FastNoiseLite.new()
	n.frequency = 0.07
	for y in S:
		for x in S:
			var q := Vector2(x - S / 2 + 0.5, y - S / 2 + 0.5) / (S / 2)
			var r := q.length()
			var a := smoothstep(0.34, 0.05, r + n.get_noise_2d(x, y) * 0.16) * 0.85
			for w: Vector3 in rays:
				var off := absf(angle_difference(q.angle(), w.x + w.z * r * 0.6)) * r
				a = maxf(a, smoothstep(0.022, 0.0, off) * smoothstep(w.y, w.y * 0.3, r) * 0.65)
			im.set_pixel(x, y, Color(0.80, 0.87, 0.90, a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
