extends "res://scripts/scene_hands.gd"
## Wren sits down on the bench beside Viktor, finds the note under his hand and reads it (crewman.gd, docs/exploring.md, 8).
## This node has the space of the crewman: they both look along +Z, and Wren sits to his left, at SIT. Everything comes from `t`; `u` is the time since
## he began to sit down, and `v` the time since he folded the note up again, which he does when E is pressed.
## In built.had: "note" is what he carries, and "letter" says that Ines has it.

const Body := preload("res://scripts/climb_body.gd")
const Note := preload("res://scripts/note.gd")
const SIT := 0.67 # how far along the bench
const EYE := Vector3(SIT, 1.035, 0.075) # his eyes when he sits there
const STAND := Vector2(SIT, 0.66) # and where he stands before it
const ANKLES := [Vector3(SIT + 0.125, 0.075, 0.500), Vector3(SIT - 0.120, 0.075, 0.455)] # the left one and the right one
const PACE := 1.35
const READ := 21.6 # when he has it open. It stays open until E is pressed
const ENDS := 13.4 # and how long the rest takes
const STRIP := Vector2(-0.045, 0.093) # where his left hand holds it: on the part that stands out over the flap
const CORNER := Vector2(0.052, -0.066) # where his right hand holds the flap
const TAKES := Vector2(0.052, 0.013) # and where he takes it on Viktor's leg: by its side, near the fold, with his right hand palm up
const TO := Vector2(-0.96, 0.28) # which way his fingers point there
var crewman: Node3D
var note: MeshInstance3D
var body: Node3D = Body.new()
var state := ""
var t := 0.0
var walk := 0.0
var long := 0.0
var way := PackedVector2Array()
var waits := false # it is open, and he reads
var waited := 0.0
var said := {}
var steps := 0
var on_leg := Transform3D.IDENTITY # where the note lies
var bend := 0.0
var knows := false # Ines has told him about Viktor
var knees: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] # the right one, and the left one
var hips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

func _init(c: Node3D) -> void:
	crewman = c
	world = c.world
	ways["lapR"] = [0, func(h: Node3D) -> Transform3D: return h.flat()]
	ways["lapL"] = [1, func(h: Node3D) -> Transform3D: return h.flat()]
	ways["strip"] = [1, func(h: Node3D) -> Transform3D: return h.leaf()]
	ways["flap"] = [0, func(h: Node3D) -> Transform3D: return h.leaf(true)]
	ways["corner"] = [0, func(h: Node3D) -> Transform3D: return h.leaf()]

func _ready() -> void:
	super()
	fill.light_energy = 0.9
	add_child(body)
	body.wear.call_deferred(sleeves[0].material_override)
	body.hide()
	for s in sleeves:
		s.tuck = true
	var mesh: Mesh = crewman.body.mesh
	var n: Transform3D = mesh.get_meta("note")
	bend = mesh.get_meta("curl")
	# it lies with its fold and one corner towards Wren, and its upper part under Viktor's hand
	var away := -n.basis.x # from Wren
	var up := n.basis.y
	on_leg = Transform3D(Basis(away.cross(up), away, up), n.origin - away * Note.RIDGE - away.cross(up).normalized() * 0.036) # a little towards his knee, so that there is room for a hand beside his coat
	note = Note.new()
	add_child(note)
	_lies()

func _lies() -> void:
	note.transform = on_leg
	note.curl = 0.0
	note.over = bend
	note.fold = PI
	note.sag = 0.0
	note.lift = 0.0
	note.show_so()

func _has() -> bool:
	return world.built.had.has("note") or world.built.had.has("letter")

# ---------- what E does here

func ready_for(p: CharacterBody3D) -> bool:
	if state == "sits":
		return waits and waited > 1.2
	if state or _has() or p.held or p.rolling > 0.0 or p.crouched or grips[0].size() < 3 or grips[1].size() < 2:
		return false
	var at := to_local(p.global_position)
	if Vector2(at.x - 0.3, at.z - 0.4).length() > 2.3 or at.z < 0.15 and at.x < 1.30 or absf(at.y) > 0.7:
		return false
	return (-p.cam.global_basis.z).dot((to_global(Vector3(0.1, 0.80, 0.1)) - p.cam.global_position).normalized()) > 0.80

func words(_p: CharacterBody3D) -> String:
	return "Fold it up" if state else "Sit down beside him"

func use(p: CharacterBody3D) -> void:
	if state:
		waits = false
		return
	take_over(p)
	cutscene(true)
	from[2] = clampf(from[2], -1.2, 1.2)
	knows = world.built.had.has("told")
	_round(Vector2(from[0].x, from[0].z))
	walk = long / PACE + (0.7 if long > 0.12 else 0.0)
	state = "sits"
	t = 0.0
	waits = false
	waited = 0.0
	said = {}
	steps = 0
	if world.sound:
		world.sound.hush = 0.55

## Round the end of the bench, or past his knees and boots
func _round(a: Vector2) -> void:
	var all := PackedVector2Array([a])
	if a.x > 0.9 and a.y < 0.55:
		all.append(Vector2(maxf(1.42, a.x), minf(a.y, 0.0)))
		all.append(Vector2(1.36, 0.52))
	elif a.x < 0.42:
		if a.y < 0.95:
			all.append(Vector2(minf(a.x, -0.55), 0.95))
		all.append(Vector2(0.02, maxf(1.12, minf(a.y, 1.5))))
	all.append(STAND)
	var fine := PackedVector2Array()
	for i in all.size() - 1:
		var many := maxi(1, roundi(all[i].distance_to(all[i + 1]) / 0.05))
		for m in many:
			fine.append(all[i].lerp(all[i + 1], m / float(many)))
	fine.append(STAND)
	for go in 2:
		var out := fine.duplicate()
		for i in fine.size():
			var r := mini(mini(i, fine.size() - 1 - i), 6)
			var sum := Vector2.ZERO
			for m in range(-r, r + 1):
				sum += fine[i + m]
			out[i] = sum / (2.0 * r + 1.0)
		fine = out
	way = fine
	long = 0.0
	for i in way.size() - 1:
		long += way[i].distance_to(way[i + 1])

func _on_way(d: float) -> Vector2:
	for i in way.size() - 1:
		var l := way[i].distance_to(way[i + 1])
		if d <= l:
			return way[i].lerp(way[i + 1], d / maxf(l, 0.0001))
		d -= l
	return way[-1]

func ends() -> float:
	return walk + READ + ENDS

func _process(dt: float) -> void:
	if not state:
		return
	step(dt)
	if t >= ends():
		_end()

func step(dt: float) -> void:
	if t < walk + READ and t + dt >= walk + READ and waited == 0.0:
		waits = true
	if waits:
		t = walk + READ
		waited += dt
	else:
		t += dt
	pose(dt)

func _end() -> void:
	state = ""
	world.built.had["note"] = true
	if world.sound:
		world.sound.hush = 0.0
	cutscene(false)
	body.hide()
	note.hide()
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
	return crewman._land(p.x, p.y) + 0.03

static func _to(a: Vector3, b: Vector3) -> Vector2:
	var d := b - a
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func pose(dt: float) -> void:
	breath += dt
	var u := t - walk
	var v := u - READ
	_eyes_now(u, v)
	show_eyes(_ground(Vector2(eye.x, eye.z)))
	_body_now(u, v)
	_paper(u, v)
	_hands_now(u, v)
	_words(u, v)

func _words(u: float, v: float) -> void:
	var w := walk
	_line(w + 3.0, "So this is where you watched the sun come up." if knows else "You had a good view, whoever you are.")
	_line(w + 6.7, "Viktor." if knows else "How long have you been sitting here?")
	_line(w + 15.9, "It's for Ines.")
	_line(w + READ + 6.0, "She's alive, Viktor.")
	_line(w + READ + 8.6, "I'll tell her where you are.")
	_sound(w + 0.5, "cloth", -2.0)
	_sound(w + 1.7, "creak", -6.0, Vector3(SIT, 0.25, 0.0))
	_sound(w + 9.9, "cloth", -5.0)
	_sound(w + 11.6, "paper", -2.0, on_leg.origin)
	_sound(w + 13.4, "cloth", -7.0)
	_sound(w + 18.4, "paper", 1.0)
	_sound(w + 20.6, "paper", -5.0)
	if v > 0.0:
		_sound(w + READ + 1.4, "paper", 0.0)
		_sound(w + READ + 3.3, "cloth", -3.0)
		_sound(w + READ + ENDS - 2.3, "cloth", -2.0)
		_sound(w + READ + ENDS - 1.9, "creak", -9.0, Vector3(SIT, 0.25, 0.0))
		_sound(w + READ + ENDS - 0.6, "step_snow", -5.0)

# ---------- his eyes

func _eyes_now(u: float, v: float) -> void:
	var up := Vector3(STAND.x, _ground(STAND) + 1.66, STAND.y)
	var gone := long * preload("res://scripts/names.gd").soft_walk(clampf(t / maxf(walk, 0.01), 0.0, 1.0))
	var at := _on_way(gone)
	var walks := Vector3(at.x, _ground(at) + 1.66, at.y)
	walks.y = lerpf(from[0].y, walks.y, soft(t / 0.6))
	walks.y += 0.021 * sin(gone / 0.70 * TAU) * sin(PI * clampf(t / maxf(walk, 0.01), 0.0, 1.0))
	if floori(gone / 0.70 + 0.25) > steps and u < 0.0:
		steps += 1
		sound("step_snow", -1.0)
	# down on the bench: first a little forwards, as one does, and then back
	var down := part(u, 0.35, 2.15)
	var low := part(u, 0.35, 1.95)
	eye = walks.lerp(EYE, down)
	eye.y = lerpf(walks.y, EYE.y, low) - 0.012 * sin(PI * part(u, 1.6, 2.5))
	eye.z += 0.10 * sin(PI * down)
	var face := Vector3(-0.02, 0.97, 0.14)
	var paper := on_leg * Vector3(0, 0.05, 0)
	var a := _to(walks, face)
	var turn := soft(t / clampf(walk * 0.8, 1.0, 1.8))
	yaw = lerp_angle(from[1], a.x, turn)
	pitch = lerpf(from[2], a.y, turn)
	# he turns his back to the bench, by way of him
	var out := Vector2(PI - 0.20, -0.07)
	yaw = lerpf(wrapf(yaw, -0.5 * PI, 1.5 * PI), out.x, part(u, 0.1, 2.0))
	pitch = lerpf(pitch, out.y, part(u, 0.1, 1.9))
	pitch -= 0.16 * sin(PI * part(u, 0.3, 2.3))
	var b := _to(EYE, face)
	var c := _to(EYE, paper)
	var him := part(u, 5.1, 6.4)
	yaw = lerpf(yaw, b.x, him)
	pitch = lerpf(pitch, b.y, him)
	var hand := part(u, 8.7, 9.8)
	yaw = lerpf(yaw, c.x - 0.04, hand)
	pitch = lerpf(pitch, c.y + 0.06, hand)
	eye += Vector3(-0.085, -0.045, 0.030) * part(u, 9.4, 10.8) * (1.0 - part(u, 13.4, 15.2)) # he leans over to it
	var reads := part(u, 13.3, 15.3)
	yaw = lerpf(yaw, PI - 0.02, reads)
	pitch = lerpf(pitch, -0.40, reads)
	# the lines, from the top to the bottom, over and over a little
	pitch -= 0.035 * sin(waited * 0.45) * part(waited, 0.0, 2.0) * (1.0 - part(v, 0.0, 1.0))
	if v <= 0.0:
		return
	var off := part(v, 2.9, 4.4)
	yaw = lerpf(yaw, PI - 0.16, off)
	pitch = lerpf(pitch, -0.05, off)
	var again := part(v, 4.9, 6.2) * (1.0 - part(v, ENDS - 3.6, ENDS - 2.2))
	yaw = lerpf(yaw, b.x, again)
	pitch = lerpf(pitch, b.y, again)
	pitch -= 0.10 * part(v, 7.6, 8.4) * (1.0 - part(v, 9.4, 10.3))
	var stands := part(v, ENDS - 2.4, ENDS - 0.1)
	eye = eye.lerp(up, stands)
	eye.y = lerpf(eye.y, up.y, part(v, ENDS - 2.1, ENDS - 0.1) - stands) if stands < 1.0 else up.y
	eye.z += 0.12 * sin(PI * part(v, ENDS - 2.5, ENDS - 0.4))
	pitch -= 0.20 * sin(PI * part(v, ENDS - 2.6, ENDS - 0.2))

# ---------- his body, as he sees it when he looks down

func _body_now(u: float, v: float) -> void:
	body.visible = u > 0.55 and v < ENDS - 0.5
	var sits := part(u, 0.35, 2.05) * (1.0 - part(v, ENDS - 2.4, ENDS - 0.2))
	var way_ := lerpf(yaw, PI, STAYS * part(u, 1.0, 2.1) * (1.0 - part(v, ENDS - 2.0, ENDS)))
	var lean := lerpf(0.10, -0.02, sits) - 0.10 * (eye.x - SIT)
	var b := Basis(Vector3.UP, way_)
	body.transform = Transform3D(b, Vector3.ZERO)
	var to: Transform3D = body.transform.affine_inverse()
	body.knees = Vector3(0.16, 1.0, -0.75)
	var chest := eye + b.z * lean * 0.3
	body.hip = lerpf(-0.80, -0.690, sits)
	var hip_z := 0.115
	for i in 2:
		var s := 1.0 if i == 0 else -1.0 # the right one is first here
		hips[i] = chest + b * Vector3(s * 0.095, body.hip, hip_z)
		var pole := (b * Vector3(s * body.knees.x, body.knees.y, body.knees.z)).lerp(Vector3(-0.04 * s, 1.0, 0.75), sits) # his knees stay before him when he turns to the side
		knees[i] = body._bend(hips[i], ANKLES[1 - i], _leg_long(0), _leg_long(1), pole)
	var joints := []
	var elbows := []
	for who in [1, 0]:
		joints.append(to * (sleeves[who].root if sleeves[who].visible else shoulder(who)))
		elbows.append(to * (sleeves[who].elbow if sleeves[who].visible else shoulder(who) + Vector3(0, -0.28, 0)))
	body.hang(to * chest, [to * ANKLES[0], to * ANKLES[1]], joints, elbows, 0.0)

func _leg_long(k: int) -> float:
	return body._at("upperleg01.L").distance_to(body._at("lowerleg01.L")) if k == 0 else body._at("lowerleg01.L").distance_to(body._at("foot.L"))

## A hand flat on his leg
func _lap(who: int) -> Transform3D:
	var a := hips[who]
	var b := knees[who]
	var along := (b - a).normalized()
	var s := -1.0 if who == 0 else 1.0
	var out := (Vector3.UP - along * along.y).normalized().rotated(along, 0.10 * s)
	var far := 0.72 if who == 0 else 0.84 # well out towards his knees, or his wrists would have to bend too much
	var p := a.lerp(b, far) + out * (0.089 - 0.021 * (far - 0.50))
	var fingers := (along + out.cross(along) * (0.12 if who == 0 else -0.10)).normalized()
	return Transform3D(Basis(-fingers, (-out).cross(-fingers), -out), p)

const STAYS := 0.30 # his back turns too, but not as far as his head
func shoulder(who: int) -> Vector3:
	var sits := part(t - walk, 1.0, 2.1) * (1.0 - part(t - walk - READ, ENDS - 2.0, ENDS))
	var turned := lerpf(yaw, PI, STAYS * sits)
	return eye + Basis(Vector3.UP, turned) * Vector3(0.185 if who == 0 else -0.185, -0.250, 0.055)

# ---------- the note

func _reading() -> Transform3D:
	var closer := part(t - walk, 19.6, READ)
	var alive := Vector3(0.0012 * sin(breath * 1.3), 0.0016 * sin(breath * 2.1 + 0.6), 0.0)
	var g := Transform3D(Basis.from_euler(Vector3(-0.10 + 0.006 * sin(breath * 0.9), 0.03, 0.015 + 0.006 * sin(breath * 0.7))), Vector3(0.0, -0.030 + 0.022 * closer, -0.340 + 0.092 * closer) + alive)
	var kept := [yaw, pitch, eye] # it stays where he holds it, and does not go with every small turn of his head
	yaw = PI - 0.02
	pitch = -0.40
	eye = EYE
	var out := seen(g)
	yaw = kept[0]
	pitch = kept[1]
	eye = kept[2]
	return out

func _paper(u: float, v: float) -> void:
	note.visible = v < 4.0
	if u < 11.45:
		_lies()
		note.lift = (bend + LIFTED) * part(u, 10.75, 11.1) # his fingers slip under the corner
		note.show_so()
		return
	# towards him, flat over the leg, until it is out from under the hand, and then up and round in front of him
	var drawn := 0.080 * part(u, 11.45, 12.75)
	var n := on_leg.basis.z.normalized()
	var y := on_leg.basis.y.normalized()
	var g := on_leg.translated(-y * drawn - n * 0.0015 * sin(PI * part(u, 11.45, 12.4)))
	var free := part(u, 12.45, 15.1)
	var to := _reading()
	var o := g.origin.bezier_interpolate(g.origin + n * 0.12 - y * 0.03, to.origin + Vector3(-0.09, -0.10, 0.02), to.origin, free)
	g = Transform3D(Basis(g.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), part(u, 12.65, 15.0))), o)
	var flat := part(u, 12.7, 14.0)
	var left := maxf(0.0, 0.040 - drawn) / 0.040
	note.curl = 0.35 * flat
	note.over = bend * left * left
	note.lift = note.over + (1.0 - flat) * LIFTED
	# the flap: it springs open a little, is brought down, and falls the last part by itself
	var fold := lerpf(PI, Note.REST, part(u, 13.0, 14.0))
	fold = lerpf(fold, 1.02, part(u, 18.15, 19.35))
	if u > 19.35:
		var s := u - 19.35
		fold = Note.FLAT + (1.02 - Note.FLAT) * exp(-s * 5.5) * cos(s * 8.0)
	note.sag = 2.4 * sin(PI * part(u, 18.15, 19.5))
	if v > 0.0:
		fold = lerpf(Note.FLAT, PI - 0.03, part(v, 1.38, 2.48))
		note.sag = -2.4 * sin(PI * part(v, 1.36, 2.5))
		var away_ := part(v, 2.75, 3.95)
		if away_ > 0.0: # into his coat
			var b := Basis(Vector3.UP, PI)
			var pocket := Transform3D(b * Basis.from_euler(Vector3(-0.35, -0.50, 0.10)), EYE + b * Vector3(0.05, -0.40, -0.07))
			g = Transform3D(Basis(g.basis.get_rotation_quaternion().slerp(pocket.basis.get_rotation_quaternion(), away_)), g.origin.bezier_interpolate(g.origin + Vector3(0, -0.10, 0.02), pocket.origin + Vector3(0, 0.02, 0.16), pocket.origin, away_))
	note.fold = fold
	note.transform = g
	note.show_so()

# ---------- his hands

## One smooth way from one hold to another: each is [name of the grip, where, how far closed], and `by` are places it goes through, with how far along
func _goes(who: int, a: Array, by: Array, b: Array, x: float) -> void:
	var all := [[0.0, a]]
	all.append_array(by)
	all.append([1.0, b])
	x = clampf(x, 0.0, 1.0)
	var i := 0
	while i < all.size() - 2 and x >= all[i + 1][0]:
		i += 1
	var q := [all[maxi(i - 1, 0)], all[i], all[i + 1], all[mini(i + 2, all.size() - 1)]]
	var ts := q.map(func(k: Array) -> Transform3D: return (k[1][1] as Transform3D) * (grips[who][k[1][0]][0] as Transform3D).affine_inverse())
	var f: float = (x - q[1][0]) / (q[2][0] - q[1][0])
	var at := (ts[1].origin as Vector3).cubic_interpolate_in_time(ts[2].origin, ts[0].origin, ts[3].origin, f, q[2][0] - q[1][0], q[0][0] - q[1][0], q[3][0] - q[1][0])
	var turn := (ts[1].basis.get_rotation_quaternion() as Quaternion).slerp(ts[2].basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, f) if all.size() == 2 else f)
	var h := hands[who]
	h.show()
	sleeves[who].show()
	for n in opened[who].size():
		var one := (opened[who][n] as Quaternion).slerp(grips[who][q[1][1][0]][1][n], q[1][1][2])
		var two := (opened[who][n] as Quaternion).slerp(grips[who][q[2][1][0]][1][n], q[2][1][2])
		h.skel.set_bone_pose_rotation(n, one.slerp(two, f))
	h.transform = Transform3D(Basis(turn), at)
	_sleeve(who)

func _sleeve(who: int) -> void:
	var s := 1.0 if who == 0 else -1.0
	var pole := Basis(Vector3.UP, PI) * Vector3(0.80 * s, -0.72, 0.42)
	if who == 0: # beside Viktor he keeps it in, or it would be in his coat
		var u := t - walk
		pole.x += 0.55 * part(u, 9.6, 10.5) * (1.0 - part(u, 14.2, 15.4))
	# the elbow gives way a little to where the forearm would run on straight behind the hand, but it never comes up in front of him
	var root := shoulder(who)
	var h := hands[who].transform
	var behind := h.origin + h.basis.z.normalized() * 0.26 - (root + h.origin) * 0.5
	behind.y = minf(behind.y, 0.0)
	pole = pole.normalized() + behind.limit_length(0.25) * EASY
	sleeves[who].follow(hands[who], root, pole)

const EASY := 2.4
func _keeps(who: int, n: String, g: Transform3D, closed := 1.0) -> void:
	_goes(who, [n, g, closed], [], [n, g, closed], 0.0)

func _hands_now(u: float, v: float) -> void:
	if u < 0.9 or v > ENDS - 0.9:
		away(0)
		away(1)
		return
	var laps := [_lap(0), _lap(1)]
	var low := [] # hanging at his sides, out of his sight
	for who in 2:
		var s := 1.0 if who == 0 else -1.0
		var b := Basis(Vector3.UP, yaw)
		low.append(["lapR" if who == 0 else "lapL", Transform3D(b * lies(Vector3(-s * 0.5, 0.2, -0.8), Vector3(0.1 * s, 0.9, 0.3)), eye + b * Vector3(s * 0.33, -0.72, 0.06)), 0.4])
	var round_ := [] # on the way between his sides and his legs they go over and round them
	for who in 2:
		round_.append(["lapR" if who == 0 else "lapL", laps[who].translated(Vector3(-0.15 if who == 0 else 0.15, 0.12, -0.02)), 0.4])
	var lap_r := ["lapR", laps[0], 1.0]
	var lap_l := ["lapL", laps[1], 1.0]
	var strip: Transform3D = note.transform * note.held(STRIP, Vector2(1, 0))
	var bent: float = note.lift
	if u < 11.45: # his hand goes to where the corner will be when it is lifted
		note.lift = bend + LIFTED
	var take: Transform3D = note.transform * note.held(TAKES, TO)
	note.lift = bent
	var behind: Transform3D = note.transform * note.held(CORNER, Vector2(-1, 0.8 * (1.0 - clampf(note.fold / PI, 0.0, 1.0))).normalized(), true) # his hand comes from below when the page is open, and turns with the flap
	var corner: Transform3D = note.transform * note.held(Vector2(0.052, -0.052), Vector2(-1.0, 0.0))
	# --- the left one: it takes the note over when it is before him, and keeps the same hold on it until it is in his coat
	if u < 14.7:
		_goes(1, low[1], [[0.55, round_[1]]], lap_l, part(u, 1.1, 2.4))
	elif u < 16.2:
		_goes(1, lap_l, [[0.45, ["lapL", laps[1].translated(Vector3(0.10, 0.13, 0.06)), 0.4]], [0.80, ["strip", strip.translated_local(Vector3(0.0, -0.050, 0.004)), 0.45]]], ["strip", strip, 1.0], part(u, 14.7, 16.1))
	elif v < 3.95:
		_keeps(1, "strip", strip)
	else:
		_goes(1, ["strip", strip, 1.0], [[0.22, ["strip", strip.translated(Vector3(0.05, -0.01, 0.09)), 0.5]], [0.66, ["lapL", laps[1].translated(Vector3(0.03, 0.12, 0.02)), 0.5]]], lap_l, part(v, 3.95, 5.4))
	# --- the right one: it brings the flap down and holds the corner, and brings it up again
	var clear := func(g: Transform3D, y: float, z: float) -> Transform3D: return g.translated_local(Vector3(0.0, y, z))
	# half a turn of the hand, from the fingers behind the page to the fingers before it, goes by way of the palm down
	var over := func(a: Transform3D, b: Transform3D) -> Transform3D:
		var y := -note.transform.basis.x.normalized()
		var z := -note.transform.basis.y.normalized()
		return Transform3D(Basis(y.cross(z), y, z), (a.origin + b.origin) * 0.5 - y * 0.055)
	if u < 9.6:
		_goes(0, low[0], [[0.55, round_[0]]], lap_r, part(u, 1.1, 2.4))
	elif u < 11.45:
		var before := take.translated_local(Vector3(0.0, -0.050, 0.012)).translated(Vector3(0.035, 0.015, 0.0))
		_goes(0, lap_r, [[0.40, ["lapR", laps[0].translated(Vector3(-0.08, 0.13, 0.03)), 0.4]], [0.78, ["corner", before, 0.45]]], ["corner", take, 1.0], part(u, 9.6, 11.35))
	elif u < 16.35:
		_keeps(0, "corner", take)
	elif u < 18.15:
		_goes(0, ["corner", take, 1.0], [[0.25, ["corner", clear.call(take, -0.045, 0.012), 0.45]], [0.50, ["flap", over.call(take, behind), 0.4]], [0.75, ["flap", clear.call(behind, -0.050, 0.004), 0.50]]], ["flap", behind, 1.0], part(u, 16.35, 18.05))
	elif u < 19.35:
		_keeps(0, "flap", behind)
		let_from = behind
	elif u < 21.2:
		var off: Transform3D = clear.call(let_from, -0.060, 0.010)
		_goes(0, ["flap", let_from, 1.0], [[0.24, ["flap", off, 0.45]], [0.47, ["corner", over.call(let_from, corner), 0.4]], [0.70, ["corner", clear.call(corner, -0.075, 0.035), 0.40]], [0.84, ["corner", clear.call(corner, -0.035, 0.008), 0.60]]], ["corner", corner, 1.0], part(u, 19.35, 21.2))
	elif v <= 0.0:
		_keeps(0, "corner", corner)
	elif v < 1.35:
		_goes(0, ["corner", corner, 1.0], [[0.18, ["corner", clear.call(corner, -0.035, 0.008), 0.55]], [0.50, ["flap", over.call(corner, behind), 0.4]], [0.80, ["flap", clear.call(behind, -0.042, 0.005), 0.45]]], ["flap", behind, 1.0], part(v, 0.0, 1.32))
	elif v < 2.55:
		_keeps(0, "flap", behind)
		let_from = behind
	else:
		_goes(0, ["flap", let_from, 1.0], [[0.25, ["flap", clear.call(let_from, -0.055, 0.010), 0.45]], [0.68, ["lapR", laps[0].translated(Vector3(-0.05, 0.13, 0.08)), 0.5]]], lap_r, part(v, 2.55, 4.0))
		if v > ENDS - 2.4:
			_goes(0, lap_r, [[0.45, round_[0]]], low[0], part(v, ENDS - 2.4, ENDS - 1.2))
	if v > ENDS - 2.4:
		_goes(1, lap_l, [[0.45, round_[1]]], low[1], part(v, ENDS - 2.4, ENDS - 1.2))

const LIFTED := 3.2 # how far its near side bends up where he holds it
var let_from := Transform3D.IDENTITY # where his hand let go of the flap
