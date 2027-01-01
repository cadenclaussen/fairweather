extends "res://scripts/scene_hands.gd"
## Wren kills the hurt elk at the cliff on Day 3 (docs/story.md, docs/survival.md). It lies with the light of the fog behind it. He kneels at its right
## shoulder and lays his left hand on it, which goes up and down with its breath. With the right he sets the knife to where the neck meets the
## chest and, when the player presses E, kills it with one thrust. Its breath goes out into the light, its head sinks, and his hand stays.
## This node's space: X along the elk to its head, Y up, Z from it to Wren, and the ground under it at 0. Everything comes from `t`.

const Blood := preload("res://scripts/blood.gd")
const Spill := preload("res://scripts/spill.gd")
const KNEEL := Vector3(0.10, 0.0, 1.00) # his knees
const EYE := Vector3(0.07, 1.06, 0.87)
const LEANS := Vector3(0.25, 1.00, 0.75) # when he uses the knife
const PALM := Vector2(0.24, 0.68) # where his left hand lies: along the elk, and up
const CUT := Vector2(0.47, 0.50) # and where the knife goes in
const DEEP := 0.115 # how far
const BLADE := 0.158 # from the middle of his fist to the point
# seconds after he has knelt
const DOWN := 1.7 # he is on his knees
const RESTS := [1.9, 3.6] # his hand comes, and lies on it
const SHOWS := [8.6, 10.6] # the knife comes to its neck
const WAITS := 11.6 # it waits there for E
const IN := [0.0, 0.30] # the same for after E: the thrust
const OUT := [1.35, 1.95]
const GOES := [2.1, 3.6] # the knife is gone
const SINKS := [3.9, 7.6] # its head
const LAST := 3.0 # its last breath begins
const ENDS := 14.0
var stag: Node3D
var beast: Node3D
var done: Callable # when the picture is dark
var t := -1.0
var held_at := INF # when he pressed E
var walk := 0.0
var path := [] # round the elk: angles and distances
var paced := PackedFloat32Array() # and how long that way is up to each place
var long := 0.0
var on_palm := [] # the places on its skin
var on_cut := []
var knife: Node3D
var said := {}
var steps := 0
var fixed := false # the pictures move it by hand
var rest := Transform3D.IDENTITY # his left hand on the skin
var was_skin := Transform3D.IDENTITY
var into := Vector3.ZERO # the way the blade goes
var inside := 0.0

func _init(w: Node3D, s: Node3D) -> void:
	world = w
	stag = s
	beast = s.beast
	ways = {"knife": [0, func(h: Node3D) -> Transform3D: return h.wrap(0.0135, 0.45)], "rest": [1, _lay]}

func _ready() -> void:
	global_transform = stag.global_transform * Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3.ZERO)
	on_palm = _skin(PALM)
	on_cut = _skin(CUT)
	rest = _rest_at()
	was_skin = _patch(on_palm)
	super()
	var maker: Node3D = preload("res://scripts/snare.gd").new(world, null)
	(maker.bark as StandardMaterial3D).normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	knife = maker.make_knife()
	maker.free()
	knife.transform = grips[0].knife[0]
	hands[0].add_child(knife)
	fill.light_color = Color(1.0, 0.86, 0.62) # the fog lights everything from all sides
	fill.light_energy = 0.35

# ---------- its skin

## The place on it that he sees here: along it, and up
func _skin(p: Vector2) -> Array:
	var best := []
	var least := INF
	for q: Array in stag.spots:
		var k: Array = stag.skin_at(q)
		var at := to_local(k[0])
		if (global_basis.inverse() * (k[1] as Vector3)).z < 0.15:
			continue
		var d := Vector2(at.x, at.y).distance_to(p)
		if d < least:
			least = d
			best = q
	return best

func _patch(q: Array) -> Transform3D:
	var k: Array = stag.skin_at(q)
	var turn: Basis = global_basis.inverse() * (beast.model.global_basis * beast.now[q[2][0]].basis)
	return Transform3D(turn.orthonormalized(), to_local(k[0]))

## Every place of its skin near here, as [where, which way it faces]
func _near(p: Vector3, far: float) -> Array:
	var out := []
	for q: Array in stag.spots:
		var k: Array = stag.skin_at(q)
		var at := to_local(k[0])
		if at.distance_to(p) < far:
			out.append([at, global_basis.inverse() * (k[1] as Vector3)])
	return out

## His left hand comes from his side, and lies forward and a little towards its head
func _rest_at() -> Transform3D:
	var mid := _patch(on_palm).origin
	var up := Vector3.ZERO
	for q: Array in _near(mid, 0.14):
		up += q[1]
	up = up.normalized()
	var fingers := Vector3(0.80, 0.34, -0.48)
	fingers = (fingers - up * fingers.dot(up)).normalized()
	var b := Basis(-up, (-fingers).cross(-up), -fingers).orthonormalized()
	return Transform3D(b, mid - fingers * 0.085 + up * 0.058)

## The fingers bend until they lie on its coat
func _lay(h: Node3D) -> Transform3D:
	var patch := _near(rest.origin - rest.basis.z * 0.09, 0.24)
	var up := -rest.basis.x
	var high := func(p: Vector3) -> float:
		var all := 0.0
		var sum := 0.0
		for q: Array in patch:
			var d: Vector3 = p - q[0]
			var off := d - up * d.dot(up)
			var k := exp(-off.length_squared() / 0.0022)
			# the plane of that place, there
			sum += k * ((q[0] as Vector3).dot(up) - off.dot(q[1]) / maxf(0.35, (q[1] as Vector3).dot(up)))
			all += k
		return sum / maxf(all, 0.00001) + 0.014 # the hair under his hand
	# rest_on() wants Y up off the thing
	var turn := Basis(Vector3.UP.cross(up).normalized(), up, Vector3.UP.cross(up).normalized().cross(up)).transposed()
	h.rest_on(func(p: Vector3) -> float: return high.call(turn.inverse() * p), Transform3D(turn, Vector3.ZERO) * rest, 0.55)
	return Transform3D.IDENTITY

# ---------- the scene

func begin(p: CharacterBody3D) -> void:
	take_over(p)
	cutscene(true)
	from[2] = clampf(from[2], -1.2, 1.2)
	_way_round(Vector2(from[0].x, from[0].z))
	t = 0.0
	if world.sound:
		world.sound.hush = 0.8

## He never walks through it: he goes round on an oval, and then up to its shoulder
func _way_round(a: Vector2) -> void:
	var q := Vector2(a.x / 1.7, a.y)
	var z := Vector2(KNEEL.x / 1.7, KNEEL.z)
	path = [q.angle(), q.length(), q.angle() + wrapf(z.angle() - q.angle(), -PI, PI), z.length()]
	long = 0.0
	paced = PackedFloat32Array([0.0])
	var last := _on_way(0.0)
	for i in range(1, 65):
		var next := _on_way(i / 64.0)
		long += last.distance_to(next)
		paced.append(long)
		last = next
	walk = long / 1.15 + (0.6 if long > 0.15 else 0.0)

func _on_way(x: float) -> Vector2:
	var a := lerpf(path[0], path[2], smoothstep(0.0, 0.92, x))
	var r := lerpf(path[1], path[3], x)
	var turns := clampf(absf(path[2] - path[0]) / 0.7, 0.0, 1.0)
	r = maxf(r, 1.35 * turns * smoothstep(0.0, 0.2, x) * smoothstep(1.0, 0.8, x))
	return Vector2(cos(a) * r * 1.7, sin(a) * r)

## The part of the way that is so many metres long
func _paces(far: float) -> float:
	for i in paced.size() - 1:
		if far <= paced[i + 1]:
			return (i + (far - paced[i]) / maxf(paced[i + 1] - paced[i], 0.0001)) / (paced.size() - 1.0)
	return 1.0

func _process(dt: float) -> void:
	if t < 0.0 or fixed:
		return
	t += dt
	pose(dt)

func _once(what: String, when: float) -> bool:
	if u < when or said.has(what):
		return false
	said[what] = true
	return true

var u := 0.0 # seconds since he began to kneel, which stop while the knife waits

## Seconds since he pressed E, and below zero before
func after() -> float:
	return t - held_at

func pose(dt: float) -> void:
	breath += dt
	u = t - walk
	if u > WAITS and held_at == INF:
		if _once("asks", WAITS):
			_ask()
	var a := after()
	stag.calm = part(u, RESTS[1], RESTS[1] + 4.0)
	if u > RESTS[1] + 2.6: # it looks away from him, into the light
		stag.away = true
	_eyes_now(a)
	var on := to_global(Vector3(eye.x, 0, minf(eye.z, 3.0)))
	show_eyes(world.at(on.x, on.z).y - global_position.y)
	_left(a)
	_right(a)
	_press_down()
	if _once("kneels", 0.3):
		sound("cloth", -1.0)
	if _once("rests", RESTS[1] - 0.25):
		sound("cloth", -9.0)
	if _once("easy", RESTS[1] + 0.9):
		say("Wren", "Easy... easy.")
	if _once("sorry", RESTS[1] + 4.3):
		say("Wren", "I'm sorry.")
	if _once("knife", SHOWS[0] + 0.5):
		sound("knife", -4.0)
	if a > -INF:
		_dies(a, dt)

## E, as in every scene of the story
func _ask() -> void:
	if world.get("day_one"):
		await world.day_one.press("Use the knife")
		held_at = t
	elif not fixed:
		held_at = t

func _if(a: float, what: String, when: float) -> bool:
	if a < when or said.has(what):
		return false
	said[what] = true
	return true

func _dies(a: float, _dt: float) -> void:
	var cut := _patch(on_cut).origin
	if _if(a, "cut", 0.10):
		sound("cut", 0.0, cut)
	if _if(a, "start", 0.16):
		stag.state = stag.DEAD
		stag.breath.emitting = false
	# it starts when the blade goes in, and then the strength goes out of it
	var hit := smoothstep(0.08, 0.28, a) * (1.0 - smoothstep(0.35, 1.7, a))
	stag.flinch = hit
	beast.droop = part(a, SINKS[0], SINKS[1]) - 0.0
	beast.lids = smoothstep(SINKS[0] + 1.4, SINKS[1] + 0.4, a)
	# one more breath in, and a long one out
	if a > 0.16:
		beast.chest = lerpf(lerpf(-0.2, 0.9, smoothstep(0.1, 0.5, a)), -0.1, smoothstep(0.8, 2.0, a))
		beast.chest = lerpf(beast.chest, 1.0, smoothstep(LAST, LAST + 1.4, a))
		beast.chest = lerpf(beast.chest, -1.25, part(a, LAST + 1.75, LAST + 4.6))
	if _if(a, "last", LAST):
		sound("elk_last", 0.0, to_local(stag.nose()))
	stag.breath.emitting = a > LAST + 1.75 and a < LAST + 4.0
	stag.breath.mat.set_shader_parameter("amount", 3.4 - 3.4 * smoothstep(LAST + 2.6, LAST + 4.0, a))
	stag.point_breath()
	stag.bleed(on_cut, smoothstep(OUT[0], OUT[0] + 2.2, a))
	if _if(a, "blood", OUT[0] + 0.5):
		Blood.glove(hands[0], hands[0].transform * Vector3(0, 0, -0.10), 0.07, 0.75)
	if _if(a, "pool", OUT[1] + 1.0):
		var p := to_global(Vector3(cut.x + 0.06, 0, cut.z + 0.10))
		Spill.of(world).pool(world.at(p.x, p.z), 0.42)
	if _if(a, "thanks", SINKS[1] + 1.0):
		say("Wren", "...Thank you.")
	if _if(a, "ends", ENDS - 3.0):
		if done:
			done.call()

func _eyes_now(a: float) -> void:
	var x := clampf(t / maxf(walk, 0.01), 0.0, 1.0)
	var gone := x * x * (3.0 - 2.0 * x)
	var at := _on_way(_paces(gone * long))
	var g := to_global(Vector3(at.x, 0, at.y))
	var walks := Vector3(at.x, world.at(g.x, g.z).y - global_position.y + 1.66, at.y)
	walks.y = lerpf(from[0].y, walks.y, soft(t / 0.5))
	var paces := floori(gone * long / 0.68)
	walks.y += 0.02 * sin(gone * long / 0.68 * TAU) * sin(PI * x)
	if paces > steps and x < 1.0:
		steps = paces
		sound("step_grass", -3.0)
	var leans := part(u, SHOWS[0] - 1.0, SHOWS[0] + 1.0) * (1.0 - 0.45 * part(a, GOES[0], GOES[1] + 1.0))
	eye = walks.lerp(EYE, part(u, 0.0, DOWN))
	eye.y -= 0.018 * sin(PI * part(u, DOWN - 0.45, DOWN + 0.55))
	eye = eye.lerp(LEANS, leans)
	eye += Vector3(0.05, -0.04, -0.07) * smoothstep(0.0, 0.25, a) * (1.0 - smoothstep(0.5, 1.8, a)) # his weight behind it
	# he looks where he goes, at its eye, at his hand, at the knife, and at the end at its head again
	var head := to_local(beast.where("head")) + Vector3(0.10, -0.02, 0.0)
	var hand := _patch(on_palm).origin
	var cut := _patch(on_cut).origin
	var look := Vector3(0.30, 0.66, 0.1)
	look = look.lerp(hand.lerp(head, 0.32), part(u, 1.5, 3.2))
	look = look.lerp(head.lerp(hand, 0.38), part(u, 4.6, 6.4))
	look = look.lerp(cut.lerp(hand, 0.30), part(u, SHOWS[0] - 0.3, SHOWS[1] - 0.2))
	look = look.lerp(head.lerp(hand, 0.36), part(a, OUT[1] - 0.2, OUT[1] + 2.0))
	var d := look - eye
	var turn := soft(t / clampf(walk * 0.9, 0.9, 1.6))
	yaw = lerp_angle(from[1], atan2(-d.x, -d.z), turn)
	pitch = lerpf(from[2], atan2(d.y, Vector2(d.x, d.z).length()), turn)
	pitch -= 0.10 * part(a, SINKS[1] + 1.0, SINKS[1] + 2.6) # he bows his head

## It lies on its shoulder, and goes where the skin goes
func _left(a: float) -> void:
	var x := part(u, RESTS[0], RESTS[1])
	if x <= 0.0:
		away(1)
		return
	var g := _patch(on_palm) * was_skin.affine_inverse() * rest
	var off := 1.0 - x
	if off > 0.0:
		var low := seen(Transform3D(Basis.IDENTITY, Vector3(-0.34, -0.62, -0.20))).origin
		var clear := g.origin - g.basis.x * 0.13
		g.origin = g.origin.bezier_interpolate(clear, clear.lerp(low, 0.4), low, off)
		var hangs := seen(Transform3D(lies(Vector3(0.75, 0.45, -0.45), Vector3(-0.10, -0.55, 0.80)), Vector3.ZERO)).basis
		g.basis = Basis(g.basis.get_rotation_quaternion().slerp(hangs.get_rotation_quaternion(), 0.6 * smoothstep(0.15, 1.0, off)))
	# a thumb's width of stroking, twice
	hold(1, "rest", g, 1.0 - 0.5 * smoothstep(0.05, 0.6, off), Vector3(0.75, -0.75, 0.30))

## The knife: from his belt to its neck, in, out, and away
func _right(a: float) -> void:
	var comes := part(u, SHOWS[0], SHOWS[1])
	var goes := part(a, GOES[0], GOES[1])
	if comes <= 0.0 or goes >= 1.0:
		away(0)
		inside = 0.0
		return
	var k: Array = stag.skin_at(on_cut)
	var cut := to_local(k[0])
	if into == Vector3.ZERO:
		into = Vector3(-0.82, -0.28, -0.50).normalized()
	var deep := smoothstep(IN[0], IN[1], a) * (1.0 - part(a, OUT[0], OUT[1]))
	inside = deep
	var point := cut + into * lerpf(-0.022, DEEP, deep)
	point += Vector3(sin(breath * 9.1), sin(breath * 11.3 + 1.0), sin(breath * 7.7 + 2.0)) * 0.0007 * (1.0 - deep)
	point -= into * 0.035 * smoothstep(-0.0, 0.10, a) * (1.0 - smoothstep(0.10, 0.2, a)) # drawn back a little first
	var edge := Vector3(0.1, -0.75, -0.60) # the edge is down and away from him, the way his forearm points
	edge = (edge - into * edge.dot(into)).normalized()
	var b := Basis(-edge, into, (-edge).cross(into))
	var g := Transform3D(b, point - into * BLADE)
	var off := maxf(1.0 - comes, goes)
	if off > 0.0:
		var low := seen(Transform3D(Basis.IDENTITY, Vector3(0.36, -0.64, -0.22))).origin
		var back := g.origin - into * 0.16
		g.origin = g.origin.bezier_interpolate(back, back.lerp(low, 0.45), low, off)
		var hangs := seen(Transform3D(Basis.IDENTITY, Vector3.ZERO)).basis * Basis.looking_at(Vector3(-0.25, 0.1, -1)) * Basis(Vector3.RIGHT, -PI * 0.5)
		var hq := Basis(hangs.x, hangs.y, hangs.z).get_rotation_quaternion()
		g.basis = Basis(g.basis.get_rotation_quaternion().slerp(hq, 0.30 * smoothstep(0.2, 1.0, off)))
	hold(0, "knife", g, 1.0, Vector3(0.95, -0.30, 0.30))

func _press_down() -> void:
	var start: Array[Vector4] = []
	var end: Array[Vector3] = []
	for h: Node3D in [hands[1], hands[0]]:
		var p := h.to_global(Vector3(0, 0, -0.01))
		start.append(Vector4(p.x, p.y, p.z, 1.0 if h.visible and h == hands[1] else 0.0))
		end.append(h.to_global(Vector3(0, 0, -0.15)))
	for m in beast.fur():
		m.set_shader_parameter("press_from", start)
		m.set_shader_parameter("press_to", end)
