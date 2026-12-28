extends "res://scripts/scene_hands.gd"
## Wren at the graves (graves.gd, docs/exploring.md, 7): snow covers each name. E takes him round the stones to the head of a grave, where he
## kneels and wipes it off with his glove (board_snow.gd). After the last of the three he looks at the shovel, and understands.
## This node has the space of the graves. Everything comes from `t`, the time since he set out; `walk` is how long he walks first.

const HEAD := Vector2(0.84, 0.43) # where he kneels: beside the middle of a heap, and this far before its board
const HIGH := 0.96 # his eyes when he kneels
const ENDS := 12.6 # from when he kneels down until he stands again
const LAST := 11.4 # how much longer the last one is
const PACE := 1.35
const SAYS := [["Marta.", "Ines wrote home about her."], ["Elias.", "The one who always made the coffee."], ["Jonas.", "He'd only been here since spring."]]
## Each stroke of his hand: from when to when, from where to where on the board, the way his fingers point (0 is to the left, up to PI / 2), and how
## far off the wood his glove stays
const STROKES := [
	[[2.35, 3.45, Vector2(-0.165, 0.008), Vector2(0.225, 0.012), 0.72, 0.0085], [4.20, 5.30, Vector2(-0.170, 0.012), Vector2(0.230, 0.006), 0.66, 0.0], [6.05, 7.35, Vector2(-0.165, -0.022), Vector2(0.220, -0.028), 0.62, 0.0]],
	[[2.35, 3.35, Vector2(-0.160, -0.020), Vector2(0.225, -0.008), 0.62, 0.0070], [4.10, 5.35, Vector2(-0.170, 0.010), Vector2(0.230, 0.006), 0.70, 0.0], [6.10, 7.30, Vector2(-0.165, -0.026), Vector2(0.225, -0.030), 0.64, 0.0]],
	[[2.35, 3.45, Vector2(-0.155, -0.022), Vector2(0.104, -0.020), 1.22, 0.0080], [4.15, 5.25, Vector2(-0.165, -0.014), Vector2(0.110, -0.022), 1.26, 0.0], [6.00, 7.10, Vector2(-0.160, -0.056), Vector2(0.110, -0.058), 1.24, 0.0]]]
var graves: Node3D
var snows: Array[MeshInstance3D] = []
var on := 0
var state := ""
var t := 0.0
var walk := 0.0
var way := PackedVector2Array()
var long := 0.0
var last := false
var said := {}
var steps := 0
var was := Transform3D.IDENTITY # where his hand was a moment ago, in the space of the board
var touched := false

func _init(g: Node3D) -> void:
	graves = g
	world = g.world
	ways["flat"] = [0, func(h: Node3D) -> Transform3D: return h.flat()]

func _ready() -> void:
	super()
	fill.light_energy = 1.3 # the names face away from the sun
	for i in 3:
		var s: MeshInstance3D = preload("res://scripts/board_snow.gd").new(world, 60 + i, 0.146 if i == 2 else 0.303)
		s.transform = graves.boards[i] * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0004))
		s.ground = func(x: float, z: float) -> float: return graves._land(x, z) + graves.snow(x, z) + 0.022
		graves.add_child.call_deferred(s)
		snows.append(s)

func _by(i: int, p: Vector2) -> Vector2:
	return graves._place(i, Vector2(p.x, p.y - graves.ALL[i][2] * 0.5 - 0.20))

func _names() -> Dictionary:
	return world.built.had.get("names", {})

func _pick(p: CharacterBody3D) -> int:
	if state or p.held or p.rolling > 0.0 or p.crouched or grips[0].is_empty():
		return -1
	var best := -1
	var most := 0.62
	for i in 3:
		if _names().has(i):
			continue
		var mid: Vector3 = to_global(graves.boards[i].origin)
		var to: Vector3 = mid - p.cam.global_position
		var facing: float = (-p.cam.global_basis.z).dot(to.normalized())
		var far := Vector2(to.x, to.z).length()
		facing -= 0.07 * maxf(0.0, far - 1.0) # of two behind each other the nearer one
		if far < 3.3 and absf(to.y) < 2.5 and facing > most:
			most = facing
			best = i
	return best

func ready_for(p: CharacterBody3D) -> bool:
	return p.global_position.distance_to(global_position) < 9.0 and _pick(p) >= 0

func words(_p: CharacterBody3D) -> String:
	return "Wipe off the snow"

func use(p: CharacterBody3D) -> void:
	on = _pick(p)
	take_over(p)
	cutscene(true)
	from[2] = clampf(from[2], -1.2, 1.2)
	var a := Vector2(from[0].x, from[0].z)
	way = _round(a, _by(on, HEAD))
	long = 0.0
	for i in way.size() - 1:
		long += way[i].distance_to(way[i + 1])
	walk = long / PACE + (0.7 if long > 0.15 else 0.0)
	last = _names().size() == 2
	state = "wipes"
	t = 0.0
	said = {}
	steps = 0
	touched = false
	if world.sound:
		world.sound.hush = 0.65

# ---------- the way round the stones

const ASIDE := 0.80 # how far off the middle of a heap he passes

func _heap_free(a: Vector2, b: Vector2, slack := 0.0) -> bool:
	for i in 3:
		var g: Array = graves.ALL[i]
		var half := Vector2(ASIDE - 0.03 - slack, g[2] * 0.5 + 0.52 - slack)
		var p: Vector2 = (a - g[0]).rotated(g[1])
		var q: Vector2 = (b - g[0]).rotated(g[1])
		for k in 25:
			var c := p.lerp(q, k / 24.0).abs()
			if c.x < half.x and c.y < half.y:
				return false
	for k in 25:
		if a.lerp(b, k / 24.0).distance_to(graves.SHOVEL) < 0.40 - slack:
			return false
	return true

func _round(a: Vector2, b: Vector2) -> PackedVector2Array:
	var spots: Array[Vector2] = [a, b]
	for i in 3:
		var g: Array = graves.ALL[i]
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			spots.append(graves._place(i, c * Vector2(ASIDE + 0.04, g[2] * 0.5 + 0.68)))
	var n := spots.size()
	var far := PackedFloat32Array()
	var by := PackedInt32Array()
	var done := PackedByteArray()
	far.resize(n)
	far.fill(INF)
	by.resize(n)
	by.fill(-1)
	done.resize(n)
	far[0] = 0.0
	for go in n:
		var at := -1
		for i in n:
			if not done[i] and far[i] < INF and (at < 0 or far[i] < far[at]):
				at = i
		if at < 0 or at == 1:
			break
		done[at] = 1
		for i in n:
			# he may stand close to the stones already, so the way out of there is not so strict
			if not done[i] and _heap_free(spots[at], spots[i], 0.22 if at == 0 else 0.0):
				var d := far[at] + spots[at].distance_to(spots[i])
				if d < far[i]:
					far[i] = d
					by[i] = at
	var out := PackedVector2Array([b])
	var k := by[1]
	while k >= 0:
		out.insert(0, spots[k])
		k = by[k]
	if out.size() == 1:
		out.insert(0, a)
	# no corners: each place on the way becomes the middle of what lies round it
	var fine := PackedVector2Array()
	for i in out.size() - 1:
		var many := maxi(1, roundi(out[i].distance_to(out[i + 1]) / 0.05))
		for m in many:
			fine.append(out[i].lerp(out[i + 1], m / float(many)))
	fine.append(out[-1])
	for go in 2:
		out = fine.duplicate()
		for i in fine.size():
			var r := mini(mini(i, fine.size() - 1 - i), 6)
			var all := Vector2.ZERO
			for m in range(-r, r + 1):
				all += fine[i + m]
			out[i] = all / (2.0 * r + 1.0)
		fine = out
	return out

func _on_way(d: float) -> Vector2:
	for i in way.size() - 1:
		var l := way[i].distance_to(way[i + 1])
		if d <= l:
			return way[i].lerp(way[i + 1], d / maxf(l, 0.0001))
		d -= l
	return way[-1]

# ---------- the scene

func ends() -> float:
	return walk + ENDS + (LAST if last else 0.0)

func _process(dt: float) -> void:
	if not state:
		return
	t += dt
	pose(dt)
	if t >= ends():
		state = ""
		if not world.built.had.has("names"):
			world.built.had["names"] = {}
		world.built.had["names"][on] = true
		if world.sound:
			world.sound.hush = 0.0
		cutscene(false)
		let_go()

func _once(what: String, when: float) -> bool:
	if t < when or said.has(what):
		return false
	said[what] = true
	return true

func _line(when: float, what: String) -> void:
	if _once(what, when):
		say("Wren", what)

func _sound(when: float, n: String, louder := 0.0, at := Vector3.INF) -> void:
	if _once("%s %.2f" % [n, when], when):
		sound(n, louder, at)

func _ground(p: Vector2) -> float:
	return graves._land(p.x, p.y) + 0.05

## The yaw and pitch that look from here to there
static func _to(a: Vector3, b: Vector3) -> Vector2:
	var d := b - a
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func pose(dt: float) -> void:
	breath += dt
	var u := t - walk # since he began to kneel
	_eyes_now(u)
	show_eyes(_ground(Vector2(eye.x, eye.z)))
	_wipe(u, dt)
	_line(walk + 7.9, SAYS[on][0])
	_line(walk + 10.1, SAYS[on][1])
	_sound(walk + 0.35, "cloth", -2.0)
	_sound(walk + 1.05, "step_snow", -3.0)
	_sound(walk + 1.8, "cloth", -7.0)
	for q: Array in STROKES[on]:
		_sound(walk + q[0] + 0.08, "snow_wipe", -3.0 if q[5] > 0.0 else 0.0, graves.boards[on].origin)
		_sound(walk + q[1] - 0.10, "snow_drop", 0.0, graves.boards[on].origin + Vector3(0, -0.4, 0.15))
	_sound(walk + ENDS - 1.35, "cloth", -2.0)
	_sound(walk + ENDS - 0.75, "step_snow", -5.0)
	if last:
		_line(walk + ENDS + 2.6, "There's only one shovel.")
		_line(walk + ENDS + 6.2, "She did this on her own. And she never said a word.")

func _eyes_now(u: float) -> void:
	var board: Vector3 = graves.boards[on].origin
	var head: Vector2 = _by(on, HEAD)
	var stands := Vector3(head.x, _ground(head) + 1.66, head.y)
	# while he walks he looks where he goes, and then at the board
	var gone := long * soft_walk(clampf(t / maxf(walk, 0.01), 0.0, 1.0))
	var at := _on_way(gone)
	var walks := Vector3(at.x, _ground(at) + 1.66, at.y)
	walks.y = lerpf(from[0].y, walks.y, soft(t / 0.6))
	walks.y += 0.021 * sin(gone / 0.70 * TAU) * sin(PI * clampf(t / maxf(walk, 0.01), 0.0, 1.0))
	if floori(gone / 0.70 + 0.25) > steps and u < 0.0:
		steps += 1
		sound("step_snow", -1.0)
	var low := graves.boards[on] * Vector3(0.10, -0.01, 0.0) as Vector3
	var hand := _hand_on(u)
	var bends := _by(on, HEAD + Vector2(-0.42 - (0.16 if on == 2 else 0.0) + 0.46 * hand.x, -0.01)) # he leans over the stones, and with his hand
	var kneels := Vector3(bends.x, _ground(head) + HIGH, bends.y)
	var down := part(u, 0.0, 1.55)
	eye = walks.lerp(kneels, down)
	eye.y -= 0.02 * sin(PI * part(u, 1.1, 2.1)) # his knee gives in the snow
	# his head follows his hand a little
	var follows: Vector3 = graves.boards[on] * Vector3(lerpf(0.02, hand.x, 0.30), -0.012, 0.0)
	# and he bends closer to read it
	var reads := part(u, 7.5, 8.8) * (1.0 - part(u, 10.4, 11.4))
	eye = eye.lerp(graves.boards[on] * Vector3(0.10, 0.10, 0.36), 0.42 * reads)
	var look := _to(eye, low.lerp(follows, part(u, -0.8, 1.0)))
	var turn := soft(t / clampf(walk * 0.8, 1.1, 1.8))
	yaw = lerp_angle(from[1], look.x, turn)
	pitch = lerpf(from[2], look.y, turn)
	# he bows his head for a moment
	pitch -= 0.13 * part(u, 8.8, 9.7) * (1.0 - part(u, 10.6, 11.5))
	# up again
	var up := part(u, ENDS - 1.5, ENDS)
	eye = eye.lerp(stands, up)
	if last:
		var spade := Vector3(graves.SHOVEL.x, _ground(graves.SHOVEL) + 0.80, graves.SHOVEL.y)
		var to := _to(stands, spade)
		var third := _to(stands, graves.boards[2].origin + Vector3(0, -0.45, 0.8))
		var first := _to(stands, graves.boards[0].origin + Vector3(0, -0.45, 0.8))
		var turned := part(u, ENDS + 0.1, ENDS + 1.9)
		var back := part(u, ENDS + 5.0, ENDS + 9.2) # and over the graves, one after the other
		yaw = lerp_angle(yaw, to.x, turned)
		pitch = lerpf(pitch, to.y, turned)
		var over := part(u, ENDS + 4.4, ENDS + 6.0)
		var there := Vector2(lerp_angle(third.x, first.x, back), lerpf(third.y, first.y, back))
		yaw = lerp_angle(yaw, there.x, over)
		pitch = lerpf(pitch, there.y, over)

## He sets out and stops softly, and walks evenly in between
static func soft_walk(x: float) -> float:
	const E := 0.22
	var v := 1.0 / (1.0 - E)
	if x < E:
		return v * x * x / (2.0 * E)
	if x > 1.0 - E:
		return 1.0 - v * (1.0 - x) * (1.0 - x) / (2.0 * E)
	return v * (x - E * 0.5)

## Where his hand is on the board: along it, up it, and how far off it
func _hand_on(u: float) -> Vector3:
	var all: Array = STROKES[on]
	var first: Array = all[0]
	if u <= first[0]:
		return Vector3(first[2].x, first[2].y, first[5])
	for i in all.size():
		var q: Array = all[i]
		if u <= q[1]:
			var x := _stroke((u - q[0]) / (q[1] - q[0]))
			var p := (q[2] as Vector2).lerp(q[3], x) + Vector2(0, 0.010 * sin(TAU * 2.0 * x))
			return Vector3(p.x, p.y, q[5])
		if i < all.size() - 1 and u < all[i + 1][0]: # lifted, and back to the other end
			var r: Array = all[i + 1]
			var x := part(u, q[1], r[0])
			var p := (q[3] as Vector2).lerp(r[2], x)
			return Vector3(p.x, p.y, lerpf(q[5], r[5], x) + 0.062 * pow(sin(PI * x), 0.8) if x > 0.0 and x < 1.0 else r[5])
	var e: Array = all[-1]
	return Vector3(e[3].x, e[3].y, e[5])

static func _stroke(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## His wrist turns a little during each stroke, so that what one finger leaves the next one takes
func _angle(u: float) -> float:
	var all: Array = STROKES[on]
	for q: Array in all:
		if u >= q[0] and u <= q[1]:
			return q[4] + 0.25 * sin(TAU * 1.5 * _stroke((u - q[0]) / (q[1] - q[0]))) * sin(PI * (u - q[0]) / (q[1] - q[0]))
	for i in all.size() - 1:
		if u < all[i + 1][0]:
			return lerpf(all[i][4], all[i + 1][4], part(u, all[i][1], all[i + 1][0]))
	return all[-1][4]

## His hand flat on the board, in the space of the board: `a` is how steep his fingers point up
static func _flat(p: Vector3, a: float) -> Transform3D:
	var x := Vector3(cos(a), -sin(a), 0)
	return Transform3D(Basis(x, Vector3.FORWARD.cross(x), Vector3.FORWARD), p)

func _wipe(u: float, dt: float) -> void:
	var all: Array = STROKES[on]
	var starts: float = all[0][0]
	var done: float = all[-1][1]
	var comes := part(u, starts - 1.15, starts)
	var goes := part(u, done + 0.02, done + 1.05)
	if comes <= 0.0 or goes >= 1.0:
		away(0)
		touched = false
		return
	var b: Transform3D = graves.boards[on]
	var p := _hand_on(u)
	var a := _angle(u)
	var g := b * _flat(p, a)
	# it comes from below, out of his sight, and goes the same way: first straight off the board
	var off := 1.0 - comes if u < starts else goes
	if off > 0.0:
		var rest := seen(Transform3D(Basis.IDENTITY, Vector3(0.30, -0.66, -0.16))).origin
		var clear := g.origin + b.basis.z * 0.10
		var k := off
		var o := g.origin.bezier_interpolate(clear, clear.lerp(rest, 0.45), rest, k)
		var far := seen(Transform3D(lies(Vector3(-0.75, 0.35, -0.55), Vector3(0.15, -0.55, 0.80)), Vector3.ZERO)).basis
		g = Transform3D(Basis(g.basis.get_rotation_quaternion().slerp(far.get_rotation_quaternion(), smoothstep(0.12, 0.95, k))), o)
	hold(0, "flat", g, 1.0 - 0.45 * smoothstep(0.1, 0.7, off), Vector3(0.80, -0.70, 0.30))
	# the snow gives way wherever his glove is, from one moment to the next
	var is_at := b.affine_inverse() * g
	if touched:
		var v := Vector2(is_at.origin.x - was.origin.x, is_at.origin.y - was.origin.y) / maxf(dt, 0.001)
		var many := clampi(ceili(is_at.origin.distance_to(was.origin) / 0.004), 1, 12)
		for i in many:
			snows[on].wipe(was.interpolate_with(is_at, (i + 1.0) / many), hands[0].under, v)
	was = is_at
	touched = true
