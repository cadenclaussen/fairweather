extends "res://scripts/at_fire.gd"
## The three share the tinned peaches (docs/exploring.md, 12): he opens the tin with his knife, holds it out to Ines and then to Tomas, who each take a
## slice with the hand that is nearer, and takes one himself. Then it is dark for a moment, and the tin is empty. It gives him back his health.
## In built.had: "peaches" is the tin while he carries it, and "ate" says that they shared it. `t` is the time in the scene, and everything comes from it.

const Her := preload("res://scripts/ines.gd")
const Tin := preload("res://scripts/tin.gd")
const Finds := preload("res://scripts/finds.gd")
const Arm := preload("res://scripts/tomas_arm.gd")
const LeafHand := preload("res://scripts/leaf_hand.gd")
const LONG := 30.4
const GRIP := 0.052 # how high on the tin his hand is
const SEEN := Vector3(-0.045, -0.470, -0.370) # the tin before him while he opens it, from his eyes, turned as he is
const OFFER := Vector3(-0.060, -0.400, -0.460) # and when he holds it out
const TO_HER := Vector3(0.185, 0.690, 0.600) # where that is: in her space
const TO_HIM := Vector3(-0.330, 0.405, 0.560) # and in Tomas's
const CUTS := [3.5, 6.9] # the knife goes round
const LEVER := [7.5, 8.2, 9.0] # it is in at the side, has bent the lid up a little, and has pushed it over
const GRAB := 0.25 # how far round the tin his hand lies
const OPEN := 1.95
const HERS := 10.5 # when her hand leaves her knee
const HIS := 14.6
const OWN := 18.9
const DARK := [22.2, 23.1, 23.7] # it goes dark, the tin is empty, and it gets light
const DOWN := 27.4 # the tin stands in the snow
var tin: Node3D
var knife: Node3D
var tip := 0.205 # from where he holds the knife to its point
var arm: RefCounted # Tomas's
var hers := {} # how her left hand holds a slice
var was := {} # and how it held paper
var turn := 0.0 # how a slice lies between his finger and thumb
const TIPPED := Vector3(-0.16, 0.0, 0.0)
var offers := [] # where the tin is held out to each of them
var in_hand := {} # for each who takes one: where the slice was in the hand when it closed

func _init(w: Node3D, her: Node3D) -> void:
	super(w, her)
	ways["tin"] = [1, func(h: Node3D) -> Transform3D: return h.wrap(Tin.R, 0.05)]
	ways["knife"] = [0, func(h: Node3D) -> Transform3D: return h.wrap(0.0135, 0.20)]
	ways["slice"] = [0, func(h: Node3D) -> Transform3D:
		var g: Transform3D = h.pinch(Tin.THIN)
		var press: Vector3 = g.basis.inverse() * (h._tip(1) - h._tip(2))
		turn = atan2(press.x, press.z)
		return g]

func ready_for(p: CharacterBody3D) -> bool:
	return not state and world.built.had.has("peaches") and _looks(p)

func words(_p: CharacterBody3D) -> String:
	return "Share the peaches"

func use(p: CharacterBody3D) -> void:
	begin(p, "eats")
	ends = LONG
	in_hand = {}
	tin = Tin.new()
	add_child(tin)
	if world.built.had.has("knife"):
		knife = Finds.knife()
		tip = 0.055 + Finds.BLADE
	else:
		var maker: Node3D = preload("res://scripts/snare.gd").new(world, null)
		(maker.bark as StandardMaterial3D).normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
		knife = maker.make_knife()
		maker.free()
		tip = 0.173
	add_child(knife)
	knife.hide()
	arm = Arm.new(world.tomas, Tin.THIN * 2.0)
	hers = ines.pinched(0, true, Tin.THIN * 2.0)
	was = ines.leafs.get(0, {})
	ines.leafs[0] = hers
	world.tomas.player = null # or he looks up at him whenever he is near

func finish() -> void:
	var had: Dictionary = world.built.had
	had.erase("peaches")
	had["ate"] = true
	if world.get("cold"):
		world.cold.health = 1.0
	arm.free_()
	arm = null
	ines.left = 0.0
	if was:
		ines.leafs[0] = was
	knife.queue_free()
	tin.reparent(world.fireside) # it stays where he put it
	world.tomas.player = world.player
	super()

## They shared it earlier (a saved game): the empty tin stands in the snow
func lay_empty(at: Transform3D) -> void:
	tin = Tin.new()
	world.fireside.add_child(tin)
	tin.global_transform = at
	t = LONG
	tin.cut = 1.0
	tin.open = _bent()
	tin.full = 0.0
	for s: Node3D in tin.slices:
		s.hide()

## From his eyes, turned as he is, but level
func before(at: Transform3D) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), eye) * at

## Where his eyes are when the tin is held out to this place in the world, and the way he looks
func _gives(who: Node3D, at: Vector3) -> Array:
	var on := to_local(who.to_global(at))
	var face := to_local(who.global_position)
	var round_ := atan2(-(face.x - HERE.x), -(face.z - HERE.z))
	return [on - Basis(Vector3.UP, round_) * OFFER, round_]

func pose(dt: float) -> void:
	breath += dt
	var a := _gives(ines, TO_HER)
	var b := _gives(world.tomas, TO_HIM)
	var fa := to_see(a[0], ines.eyes_at())
	var fb := to_see(b[0], tomas_eyes())
	var c := to_see(HERE, ines.eyes_at())
	var d := to_see(HERE, tomas_eyes())
	var low := Vector3(-0.04, 0.66, -0.10)
	eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, 0.0, -0.72], [9.3, HERE, 0.0, -0.74], [10.9, a[0], a[1], -0.34], [12.5, a[0], a[1], -0.40], [13.7, a[0], fa.x, fa.y - 0.06], [14.2, a[0], fa.x, fa.y - 0.06], [15.7, b[0], b[1], -0.36], [16.7, b[0], b[1], -0.40], [17.8, b[0], fb.x, fb.y - 0.06], [18.3, b[0], fb.x, fb.y - 0.06],
		[19.6, HERE, 0.0, -0.62], [20.5, HERE, 0.0, -0.60], [21.6, HERE, 0.1, -0.22], [23.0, HERE, c.x * 0.94, c.y - 0.05], [25.6, HERE, c.x * 0.94, c.y - 0.05], [26.8, low, 0.25, -0.95], [27.6, low, 0.25, -0.95], [28.6, HERE, d.x * 0.94, d.y - 0.04], [LONG - 1.2, HERE, d.x * 0.94, d.y - 0.04], [LONG, stands_up(), d.x * 0.7, -0.12]], t)
	show_eyes(0.0)
	offers = []
	for to: Array in [a, b]:
		offers.append(Transform3D(Basis(Vector3.UP, to[1]), to[0]) * Transform3D(Basis.from_euler(TIPPED), OFFER))
	_tin()
	_knife()
	_her(dt)
	_him()
	_own()
	_people()
	_speak()

# ---------- the tin, in his left hand

func _tin() -> void:
	var out := part(t, 9.3, 10.9) * (1.0 - part(t, 18.3, 19.6)) # held out to one and then to the other
	var at := before(Transform3D(Basis.from_euler(Vector3(0.10, 0.0, -0.05).lerp(TIPPED, out)), SEEN.lerp(OFFER, out) + Vector3(0, 0.0015 * sin(breath * 2.1), 0)))
	var gone := seen(Transform3D(Basis.from_euler(Vector3(0.3, 0.2, 0.3)), Vector3(-0.24, -0.86, -0.16)))
	at = mix(gone, at, part(t, 0.9, 2.2))
	# the knife pushes it down a little each time
	at.origin.y -= 0.004 * _push()
	var spot := Vector3(-0.30, 0, -0.44)
	var down := Transform3D(Basis(Vector3.UP, 0.4), spot + Vector3.UP * (ground(spot) - 0.012))
	if t > 25.6:
		at = mix(at, down.translated(Vector3.UP * 0.05), part(t, 25.7, DOWN - 0.25))
		at = mix(at, down, part(t, DOWN - 0.45, DOWN))
	tin.transform = at
	tin.visible = t > 0.9
	tin.cut = clampf(_round(), 0.0, 1.0)
	tin.open = _bent()
	tin.full = 1.0 if t < DARK[1] else 0.0
	var g := at * Transform3D(lies(Vector3.UP, Vector3(-0.66, -0.12, 0.74).rotated(Vector3.UP, GRAB)), Vector3(0, GRIP, 0))
	if t < 0.9 or t > DOWN + 1.5:
		away(1)
	elif t < DOWN:
		hold(1, "tin", g, 1.0, Vector3(0.75, -0.75, 0.25))
	else:
		take(1, "tin", g, before(Transform3D(lies(Vector3(0.15, 0.1, -1.0), Vector3(0.0, 1.0, 0.15)), Vector3(-0.27, -0.76, -0.14))), 1.0 - clampf((t - DOWN - 0.05) / 1.4, 0.0, 1.0))

# ---------- the knife: in at the lid, round it in six pushes, and then the lid is bent up with it

func _stroke() -> float:
	return clampf((t - CUTS[0]) / (CUTS[1] - CUTS[0]), 0.0, 1.0) * 6.0

func _round() -> float:
	var s := _stroke()
	return (floorf(s) + soft((fmod(s, 1.0) - 0.15) / 0.85)) / 6.0 if s < 6.0 else 1.0

func _push() -> float:
	return pow(sin(PI * fmod(_stroke(), 1.0)), 2.0) if t > CUTS[0] and t < CUTS[1] else 0.0

const PIVOT := Vector3(Tin.LID + 0.001, Tin.LEVEL + 0.003, 0.0)
const DEEP := 0.046
## The lever: how the knife leans (0 is flat, and its handle low below that)
func _leans() -> float:
	return lerpf(lerpf(1.15, 0.27, part(t, LEVER[0], LEVER[1])), 0.55, part(t, LEVER[1], LEVER[2]))

static func _handle(lean: float) -> Vector3: # which way the handle points from the blade
	return Vector3(cos(lean), sin(lean), 0.22).normalized()

func _bent() -> float:
	if t < LEVER[0]:
		return 0.0
	var on := PIVOT - _handle(lerpf(1.15, 0.27, part(t, LEVER[0], LEVER[1]))) * DEEP
	var up := maxf(0.0, atan2(on.y - Tin.LEVEL + 0.003, on.x - Tin.HINGE - 0.005))
	return lerpf(up, OPEN, part(t, LEVER[1] - 0.05, LEVER[2])) - 0.07 * part(t, LEVER[2], LEVER[2] + 0.4)

## Where the knife is on the tin: its point, which way its handle goes, and its edge
func _blade(point: Vector3, handle: Vector3, edge: Vector3) -> Transform3D:
	var y := -handle
	var e := (edge - y * edge.dot(y)).normalized()
	return Transform3D(Basis(-e, y, (-e).cross(y)), point - y * tip)

func _knife() -> void:
	var gone := seen(Transform3D(Basis.from_euler(Vector3(2.3, 0.2, 0.5)), Vector3(0.34, -0.72, -0.18)))
	knife.visible = t > 2.1 and t < LEVER[2] + 1.0
	if not knife.visible:
		if t < OWN - 0.2:
			away(0)
		return
	var up := Vector3(0.54, 0.76, 0.36).normalized()
	var around := func(a: float, deep: float) -> Transform3D:
		return _blade(Tin.on_cut(a) - up * deep, up, Vector3(-sin(a), 0, cos(a)))
	var k: Transform3D
	if t < CUTS[1]:
		var a := lerpf(Tin.FROM, Tin.TO, _round())
		var deep := lerpf(-0.045, 0.016, part(t, 3.15, CUTS[0])) + 0.016 * _push()
		k = tin.transform * (around.call(a, deep) as Transform3D)
		if t < 3.2:
			k = mix(gone, k, part(t, 2.1, 3.2))
	elif t < LEVER[0]:
		var x := part(t, CUTS[1], LEVER[0])
		k = mix(around.call(Tin.TO, 0.016), _blade(PIVOT - _handle(1.15) * DEEP, _handle(1.15), Vector3(0, 0, 1)), x)
		k.origin += up * 0.075 * pow(sin(PI * x), 1.0) # out, over, and in again
		k = tin.transform * k
	else:
		var lean := _leans()
		var h := _handle(lean)
		var on := PIVOT - h * DEEP
		var under := Tin.bent(Vector3(Tin.HINGE + 0.050, Tin.LEVEL, 0), _bent()) + Vector3(sin(_bent()), -cos(_bent()), 0) * 0.004
		k = _blade(on.lerp(under, part(t, LEVER[1], LEVER[1] + 0.35)), h, Vector3(0, 0, 1))
		k.origin += h * 0.10 * part(t, LEVER[2], LEVER[2] + 0.45)
		k = mix(tin.transform * k, gone, part(t, LEVER[2] + 0.15, LEVER[2] + 1.0))
	knife.transform = k
	var flat := smoothstep(0.9, 0.0, asin(clampf(-k.basis.y.y, -1.0, 1.0))) # his palm turns up, and his elbow comes in under it
	var wrist := Basis(Vector3.UP, yaw) * Vector3(0.42, -0.42, 0.80).lerp(Vector3(0.44, -0.52, 0.74), flat)
	hold(0, "knife", Transform3D(lies(-k.basis.y, wrist), k.origin), 1.0, Vector3(0.95, -0.55, 0.15).lerp(Vector3(0.25, -1.0, 0.35), flat))

# ---------- each takes a slice

## When a hand that leaves at `t0` is where: over the slice, on it, closed, and at the mouth
const OVER := 1.15
const AT := 1.50
const SHUT := 1.80
const UP := 2.35
const MOUTH := 3.25
const IN := 3.60
const BACK := 4.95

## The slice as the hand must hold it, in the space of `who`. `side`: 1 for a left hand and -1 for a right one. `mouth`: where it is, with Z out of the face.
func _slice(n: int, t0: float, who: Node3D, side: float, mouth: Transform3D) -> Transform3D:
	var into := who.global_transform.affine_inverse() * global_transform
	var there := into * tin.transform * Tin.stands(Tin.STANDS[n])
	if t < t0 + AT: # the hand goes to where the tin will be, and does not follow it on its way
		there = mix(into * (offers[n] as Transform3D) * Tin.stands(Tin.STANDS[n]), there, part(t, t0 + OVER - 0.1, t0 + AT))
	var over := there.translated_local(Vector3(0, -0.065, 0.010))
	if t < t0 + SHUT + 0.1:
		in_hand["from %d" % n] = there # it was taken here, whatever he does with the tin afterwards
	var took: Transform3D = in_hand["from %d" % n]
	var y := Vector3(-side * 0.70, 0.26, -0.66).normalized()
	var z := Vector3(-side * 0.10, -0.75, -0.66)
	z = (z - y * z.dot(y)).normalized()
	var eat := mouth * Transform3D(Basis(y.cross(z), y, z), -y * lerpf(Tin.LONG - Tin.TOP + 0.004, 0.018, part(t, t0 + MOUTH, t0 + IN)))
	var lifted := took.translated(Vector3(0, 0.085, 0))
	lifted = mix(lifted, eat, 0.22)
	if t < t0 + AT + 0.01:
		return mix(over, there, part(t, t0 + OVER - 0.1, t0 + AT))
	if t < t0 + UP:
		return mix(took, lifted, part(t, t0 + SHUT + 0.02, t0 + UP + 0.25))
	return mix(mix(took, lifted, part(t, t0 + SHUT + 0.02, t0 + UP + 0.25)), eat, part(t, t0 + UP - 0.15, t0 + MOUTH))

func _clasp(t0: float) -> float:
	return part(t, t0 + AT - 0.05, t0 + SHUT) * (1.0 - 0.6 * part(t, t0 + IN, t0 + IN + 0.3))

func _out(t0: float) -> float:
	return part(t, t0 - 0.35, t0 + OVER + 0.05) * (1.0 - part(t, t0 + IN + 0.05, t0 + BACK))

## The slice goes with the hand that holds it, and into the mouth
func _carry(n: int, t0: float, now: Transform3D) -> void:
	var s: Node3D = tin.slices[n]
	if t < t0 + SHUT:
		if s.get_parent() != tin:
			s.reparent(tin)
		return
	if s.get_parent() == tin:
		s.reparent(self)
		in_hand[n] = s.global_transform
	s.global_transform = mix(in_hand[n], now, part(t, t0 + SHUT, t0 + SHUT + 0.2))
	s.scale = Vector3(1, 1, 1) * (1.0 - 0.9 * part(t, t0 + IN - 0.08, t0 + IN + 0.08))
	s.visible = t < t0 + IN + 0.07

func _bites(t0: float) -> float:
	var eats := 0.42 * part(t, t0 + MOUTH - 0.45, t0 + MOUTH) * (1.0 - part(t, t0 + IN, t0 + IN + 0.22))
	var chews := clampf((t - t0 - IN - 0.25) / 0.3, 0.0, 1.0) * clampf((t0 + IN + 2.4 - t) / 0.5, 0.0, 1.0)
	return eats + chews * 0.085 * (0.5 - 0.5 * cos((t - t0 - IN) * 9.0))

static var SKIN := Transform3D(Basis.IDENTITY, Vector3(0, 0, -Tin.THIN)) # the slice's middle, and where the finger touches it

func _her(dt: float) -> void:
	var m: Transform3D = ines.global_transform.affine_inverse() * ines.mouth_at() * Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.014, 0.004))
	var g := _slice(0, HERS, ines, 1.0, m)
	var to := LeafHand.for_(hers, g * SKIN)
	ines.left = _out(HERS)
	ines.left_to = to[0] + Vector3(0.02, 0.07, 0.03) * sin(PI * ines.left)
	ines.left_fingers = to[1]
	ines.left_back = to[2]
	ines.left_clasp = _clasp(HERS)
	ines.lean_to = 0.10 * part(t, HERS - 0.2, HERS + 1.2) * (1.0 - part(t, HERS + 2.0, HERS + 3.2))
	ines.bite = _bites(HERS)
	var s: Vector3 = tin.global_position + Vector3.UP * 0.12
	if t < 2.2 or t > HERS + IN and t < HIS:
		ines.gaze = man.cam.global_position
	elif t < HERS + MOUTH - 0.9:
		ines.gaze = s
	elif t < HERS + IN:
		ines.gaze = ines.to_global(Vector3(0.35, 0.80, 2.0))
	elif t < HIS + IN + 1.6:
		ines.gaze = tomas_eyes()
	else:
		ines.gaze = fire_at() if t > 21.0 and t < 23.6 or t > 27.0 and t < 28.4 else man.cam.global_position
	ines.mood = Her.CALM if t < 2.2 or t > 4.5 and t < HERS else (Her.SMILE if t > HERS + IN + 0.4 and t < HERS + IN + 3.0 else Her.KIND)
	ines.live(dt)
	_carry(0, HERS, ines.global_transform * LeafHand.in_hand(hers, ines.aims, 0) * SKIN.affine_inverse())

func tomas_mouth() -> Transform3D:
	var h: Node3D = world.tomas
	var skel: Skeleton3D = h.skel
	var l: Vector3 = skel.get_bone_global_pose(h.rest["eye_L"][0]).origin
	var r: Vector3 = skel.get_bone_global_pose(h.rest["eye_R"][0]).origin
	var b: Basis = (skel.get_bone_global_pose(h.rest["head"][0]).basis * (arm.aims.bind[skel.get_bone_name(h.rest["head"][0])] as Transform3D).basis.inverse()).orthonormalized()
	return Transform3D(b, (l + r) * 0.5 + b * Vector3(0, -0.078, 0.016))

func _him() -> void:
	var tomas: Node3D = world.tomas
	var g := _slice(1, HIS, tomas, -1.0, tomas_mouth())
	arm.reach(_out(HIS), g * SKIN, _clasp(HIS), Vector3(-0.05, 0.05, 0.03), Vector3(-0.90, 0.15, -0.10).lerp(Vector3(-0.95, -0.55, 0.10), part(t, HIS + UP, HIS + MOUTH)))
	tomas.bite = _bites(HIS)
	_carry(1, HIS, tomas.global_transform * arm.held() * SKIN.affine_inverse())

func _own() -> void:
	if t < OWN - 0.2:
		_carry(2, OWN, Transform3D.IDENTITY)
		return
	if t > OWN + 3.6:
		away(0)
		(tin.slices[2] as Node3D).hide()
		return
	var there: Transform3D = tin.transform * Tin.stands(Tin.STANDS[2])
	if t < OWN + 1.2:
		in_hand["own"] = there
	var took: Transform3D = in_hand["own"]
	var y := Vector3(-0.66, 0.30, 0.68).normalized()
	var z := Vector3(0.1, -0.45, 0.90)
	z = (z - y * z.dot(y)).normalized()
	var eat := seen(Transform3D(Basis(y.cross(z), y, z), Vector3(0.045, -0.095, -0.150)))
	var below := Vector3(0.30, -0.72, -0.20)
	var far := Transform3D(eat.basis, before(Transform3D(Basis.IDENTITY, below)).origin)
	var g := mix(Transform3D(there.basis, far.origin), there.translated_local(Vector3(0, -0.060, 0.012)), part(t, OWN - 0.2, OWN + 0.75))
	g = mix(g, there if t < OWN + 1.2 else took, part(t, OWN + 0.6, OWN + 1.0))
	g = mix(g, took.translated(Vector3(0, 0.07, 0)), part(t, OWN + 1.25, OWN + 1.75))
	g = mix(g, eat, part(t, OWN + 1.5, OWN + 2.45))
	g = mix(g, far, part(t, OWN + 2.7, OWN + 3.6))
	hold(0, "slice", g * Transform3D(Basis(Vector3.UP, -turn), Vector3.ZERO), (0.5 + 0.5 * part(t, OWN + 0.9, OWN + 1.2)) * (1.0 - 0.5 * part(t, OWN + 2.5, OWN + 2.8)), Vector3(0.85, -0.65, 0.15))
	var s: Node3D = tin.slices[2]
	if t > OWN + 1.2:
		if s.get_parent() == tin:
			s.reparent(self)
		s.transform = g
		s.visible = t < OWN + 2.55

# ---------- where they look, and what is said

func _people() -> void:
	var h: Node3D = world.tomas
	var him: Vector3 = man.cam.global_position
	if t > HIS - 0.3 and t < HIS + UP:
		h.gaze = tin.global_position + Vector3.UP * 0.12
	elif t > HIS and t < HIS + IN + 0.6:
		h.gaze = h.to_global(Vector3(-0.45, 0.60, 2.0))
	elif t > HERS + 1.6 and t < HERS + IN:
		h.gaze = ines.eyes_at()
	elif t > 3.4 and t < 5.0 or t > 6.6 and t < 8.0:
		h.gaze = tin.global_position
	elif t > 21.4 and t < 24.6:
		h.gaze = fire_at()
	elif t > 24.6 and t < 26.6:
		h.gaze = ines.eyes_at()
	else:
		h.gaze = him
	h.talking = t < tomas_until

func _speak() -> void:
	line(0.5, "Wren", "I brought something.")
	line(2.3, "Ines", "Are those peaches?")
	line(5.0, "Tomas", "That tin is older than you are.")
	line(7.6, "Wren", "You don't have to have any.")
	line(9.8, "Tomas", "I didn't say that.")
	line(HERS + IN + 0.9, "Ines", "Oh, that's good.")
	line(HIS + IN + 1.3, "Tomas", "I take it back.")
	line(24.2, "Ines", "I'd forgotten what sweet tastes like.")
	line(28.0, "Tomas", "Next time, breakfast is on me.")
	heard(0.4, "cloth", -2.0)
	heard(1.1, "cloth", -5.0)
	heard(2.2, "knife")
	heard(CUTS[0] - 0.03, "metal", 3.0)
	for i in range(1, 6):
		heard(lerpf(CUTS[0], CUTS[1], (i + 0.35) / 6.0), "metal" if i % 2 else "click", -3.0 + (i % 3))
	heard(LEVER[0] + 0.30, "metal", 0.0)
	heard(LEVER[1] + 0.25, "metal", -5.0)
	heard(LEVER[2] + 0.5, "cloth", -4.0)
	heard(HERS + 0.1, "cloth", -7.0, to_local(ines.global_position))
	heard(HERS + SHUT, "squelch", -7.0, tin.position)
	heard(HERS + IN + 0.3, "chew", -4.0, to_local(ines.global_position) + Vector3.UP)
	heard(HIS + 0.1, "cloth", -7.0, to_local(world.tomas.global_position))
	heard(HIS + SHUT, "squelch", -7.0, tin.position)
	heard(HIS + IN + 0.3, "chew", -4.0, to_local(world.tomas.global_position) + Vector3.UP)
	heard(OWN + 1.1, "squelch", -4.0)
	heard(OWN + 2.7, "chew")
	heard(26.0, "cloth", -4.0)
	heard(DOWN - 0.05, "step_snow", -4.0)
	heard(LONG - 1.1, "cloth")
	if world.get("hud"):
		if once("dark", DARK[0]):
			world.hud.fade(1.0, 0.8)
		if once("light", DARK[2]):
			world.hud.fade(0.0, 1.0)
