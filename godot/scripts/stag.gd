extends Node3D
## The hurt elk of Day 3 (docs/story.md). The wolves have been at it: it bleeds on its left side and hardly puts one front foot down. It goes along elk_trail.gd
## and rests at STOPS. When Wren comes near it limps on, into the fog, until it stands at the cliff. There it can go no further, and
## lies down. Its body is beast.gd, and how it dies is mercy.gd. He finds it by what it leaves behind. Who creeps up on it can cut it with
## his knife (it is in the group "foes" of knife.gd): then it runs, and bleeds more. That never kills it before the cliff.

signal seen(stop: int) # he has come near enough for it to go on, or at the last stop to lie down
const Beast := preload("res://scripts/beast.gd")
const Spill := preload("res://scripts/spill.gd")
const Breath := preload("res://scripts/breath.gd")
const STOPS := [131.0, 212.0, 289.0, -1.0] # metres along the trail. The last one is from its end
const NEAR := [19.0, 18.0, 17.0, 11.5] # how near it lets him come: a shape in the fog
const CREPT := 3.8 # and when he crouches: near enough to rush at it
const LIMPS := 3.3 # metres a second: faster than he walks, so it is soon out of sight
const BOLTS := 6.2 # when he runs at it, or has cut it
const HEARD := 11.0 # metres: its breath is not heard from further off
enum {STANDS, LOOKS, GOES, LIES, DEAD}
var w: Node3D
var trail: Node3D
var beast: Beast
var body: StaticBody3D
var breath := Breath.new()
var state := STANDS
var stop := 0
var s := 0.0 # where it is on the trail
var t := 0.0
var speed := 0.0
var every := 1.0 # seconds from one breath to the next
var puff := 1.0 # seconds to its next breath
var blows := 0.0 # seconds left of the one that shows
var side := 0.0 # which feet came down last, for the sound
var feet := [0.0, 0.0, 0.0, 0.0]
var cuts := PackedVector4Array()
var spots := [] # its skin: where, which way it faces, and its bones
var ways_ := PackedVector4Array()
var outs := PackedVector3Array()
var flinch := 0.0 # when the knife goes in
var away := false # it does not look at him any more
var hits := [] # what his knife did: which spot of its skin, which way the cut runs, and where on the trail
var runs := 0.0 # seconds left that it runs from a cut
var drip := 0.0
var nth := 0 # its breaths
var calm := 0.0 # in the last scene its breath grows slow

func _init(world: Node3D, way: Node3D) -> void:
	w = world
	trail = way
	beast = Beast.new("elk", w, 1.06, true)
	body = StaticBody3D.new() # he cannot walk through it
	var c := CollisionShape3D.new()
	var s_ := CapsuleShape3D.new()
	s_.radius = 0.36
	s_.height = 2.1
	c.shape = s_
	c.rotation.x = PI * 0.5
	body.add_child(c)
	add_child(body)

func _ready() -> void:
	add_child(beast)
	add_child(breath)
	breath.top_level = true
	breath.mat.render_priority = 110 # after the fog, which would cover it
	# the low sun shines through it: lit like other breath it has the very colour of the fog, and nobody sees it
	var pm: ParticleProcessMaterial = breath.process_material
	var c := Color(2.6, 2.75, 3.0)
	(pm.color_ramp as GradientTexture1D).use_hdr = true
	(pm.color_ramp as GradientTexture1D).gradient.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.17), Color(c, 0.085), Color(c, 0.0)])
	pm.scale_min = 0.24
	pm.scale_max = 0.58
	put(0)
	_hurt()
	for m in beast.fur():
		m.set_shader_parameter("dull", 0.9)
	beast.coats[beast.get_meta("coat")][3].set_shader_parameter("almond", 1.0)

## It has got to this stop
func put(at: int) -> void:
	stop = at
	s = _stop(at)
	state = STANDS
	t = 0.0
	trail.grow(s)
	trail.rested(s)
	_stand(atan2(-trail.ahead(s).x, -trail.ahead(s).y))
	beast.land()

func _stop(i: int) -> float:
	return STOPS[i] if STOPS[i] > 0.0 else trail.long + STOPS[i]

func _stand(yaw: float) -> void:
	var p: Vector2 = trail.at(s)
	position = Vector3(p.x, w._soil(p.x, p.y), p.y)
	rotation.y = yaw

func last() -> bool:
	return stop == STOPS.size() - 1

## It has lain down already: a saved game
func lie() -> void:
	put(STOPS.size() - 1)
	state = LIES
	t = 9.0
	beast.want.lie = 1.0

## It lies, and can be reached
func still() -> bool:
	return state == LIES and t > 3.2

## How near he feels: crouching makes him seem further, and running nearer
func feels() -> float:
	var p: CharacterBody3D = w.player
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	return Vector2(p.position.x - position.x, p.position.z - position.z).length() * (1.3 if p.crouched and last() else NEAR[stop] / CREPT if p.crouched else 1.0) / (1.35 if v > 3.0 else 1.0)

func _process(dt: float) -> void:
	t += dt
	var p: CharacterBody3D = w.player
	var far := p.global_position.distance_to(global_position)
	runs -= dt
	if (far < 13.0 and state < LIES) != is_in_group("foes"):
		if is_in_group("foes"):
			remove_from_group("foes")
		else:
			add_to_group("foes")
	match state:
		STANDS:
			speed = 0.0
			beast.want.lame = 0.55
			beast.want.low = 0.35 + 0.25 * sin(t * 0.5)
			beast.want.alarm = 0.0
			beast.look = Vector3.INF
			if t > 1.0 and feels() < NEAR[stop] and not (w.day_one and w.day_one.busy):
				state = LOOKS
				t = 0.0
		LOOKS: # its head comes up, and for a moment they look at each other
			beast.want.low = 0.0
			beast.want.alarm = 1.0
			beast.want.lame = 0.35
			beast.look = p.cam.global_position
			if t > (1.7 if feels() > 7.0 else 0.7):
				_leave()
		GOES:
			beast.want.alarm = 0.25 if runs < 0.0 else 1.0
			beast.want.lame = 0.6 if runs < 0.0 else 0.35
			beast.look = Vector3.INF
			var left := _stop(stop) - s
			var quick := lerpf(BOLTS, LIMPS, smoothstep(5.0, 12.0, far))
			if runs > 0.0:
				quick = BOLTS
			speed = move_toward(speed, quick * smoothstep(0.0, 1.8 + speed * 0.5, left + 0.25), dt * (7.0 if quick > 4.5 else 2.6))
			_drip(dt)
			s += speed * dt
			trail.grow(s - 1.0)
			var on: Vector2 = trail.ahead(s + 0.6)
			_stand(rotate_toward(rotation.y, atan2(-on.x, -on.y), dt * 1.6))
			if left < 0.12:
				state = STANDS
				t = 0.0
				trail.grow(s)
				trail.rested(s)
		LIES:
			beast.want.alarm = 0.3 * (1.0 - calm)
			beast.want.lame = 0.0
			beast.want.lie = smoothstep(0.5, 2.6, t)
			beast.want.low = 0.0
			beast.look = p.cam.global_position if far < 9.0 and not away else Vector3.INF
	body.position = Vector3(0, lerpf(1.0, 0.45, beast.want.lie), 0)
	if state == DEAD:
		for n: String in beast.want:
			beast.want[n] = 1.0 if n == "lie" else 0.0
		beast.want.alarm = flinch
		beast.look = Vector3.INF
		beast.droop = beast.droop - 0.16 * flinch
	beast.live(dt, far)
	if state == DEAD:
		beast.droop += 0.16 * flinch
	if state != DEAD:
		_breathe(dt, far)
		_steps(far)

## It goes on, or lies down if there is nowhere to go
func _leave() -> void:
	t = 0.0
	if last():
		state = LIES
	else:
		stop += 1
		state = GOES
	seen.emit(stop)

# ---------- what knife.gd asks of anything it can hit

## The place on it that is nearest to him. His arm and the blade reach about 1.6 m, and knife.gd counts 2.4 for the middle of a wolf
func middle() -> Vector3:
	var at: Vector3 = w.player.global_position
	var k := clampf(to_local(at).z, -0.95, 0.85)
	var q := to_global(Vector3(0, 1.1, k))
	return q + Vector3(q.x - at.x, 0, q.z - at.z).normalized() * 0.6

func flying() -> bool:
	return false

func open() -> bool:
	return false

func cut_by(_power: float, _deep: bool) -> void:
	var eye: Vector3 = w.player.cam.global_position
	var side: Vector3 = w.player.global_basis.x
	var ahead: Vector3 = -w.player.global_basis.z
	# where the blade went: the skin nearest to a line from his chest
	var from := eye + Vector3.DOWN * 0.22
	var best := 0
	var least := INF
	for i in range(0, spots.size(), 3):
		var k: Array = skin_at(spots[i])
		if k[1].dot(ahead) > -0.25:
			continue
		var v: Vector3 = k[0] - from
		var along := v.dot(ahead)
		var score := (v - ahead * along).length() * 3.0 + along
		if score < least:
			least = score
			best = i
	var now: Array = skin_at(spots[best])
	var m: Basis = (beast.model.global_basis * beast.now[spots[best][2][0]].basis).inverse()
	hits.append([best, (m * (-side + Vector3.DOWN * 0.25)).normalized(), s])
	_scar(hits.size() - 1)
	trail.bled.append(s)
	Spill.of(w).burst(now[0], -side, now[1], false)
	w.sound.play("elk_snort", nose(), 2.0)
	runs = 7.0
	speed = maxf(speed, 2.0)
	if state != GOES:
		_leave()

## Such a cut stays on it. There is room for the last three
func _scar(i: int) -> void:
	var q: Array = spots[hits[i][0]]
	var out: Vector3 = q[1]
	var along: Vector3 = ((hits[i][1] as Vector3) - out * out.dot(hits[i][1])).normalized()
	var n := 4 + i % 4
	cuts[n] = Vector4(q[0].x * 212.77, q[0].y * 212.77, q[0].z * 212.77, 0.85)
	ways_[n] = Vector4(along.x, along.y, along.z, 15.0)
	outs[n] = out
	_wounds()

func _wounds() -> void:
	for m in beast.fur():
		m.set_shader_parameter("cuts", cuts)
		m.set_shader_parameter("ways", ways_)
		m.set_shader_parameter("outs", outs)

## For a saved game
func scars(had: Array) -> void:
	hits = had.duplicate(true)
	for i in hits.size():
		_scar(i)

func _drip(dt: float) -> void:
	drip -= dt
	if hits and drip < 0.0:
		drip = 0.10 if runs > 0.0 else 0.5
		Spill.of(w).drip(skin_at(spots[hits[-1][0]])[0], global_basis.z * -speed * 0.6)

## Its breath shows in the cold, and is heard close by
func _breathe(dt: float, far: float) -> void:
	puff -= dt
	blows -= dt
	# its ribs go up as it breathes in (the first 0.9 s of the sound) and fall as it breathes out
	var since := every - puff
	beast.chest = lerpf(-1.0, 1.0, smoothstep(0.0, 0.95, since)) if since < 1.0 else lerpf(1.0, -1.0, smoothstep(1.0, 2.1, since))
	if puff < 0.0:
		puff = lerpf(2.7 if state != GOES else 2.1, 4.2, calm) + randf_range(0.0, 0.3)
		every = puff
		nth += 1
		get_tree().create_timer(0.95, false).timeout.connect(_blow)
	breath.set_process(false)
	breath.emitting = blows > 0.0 and far < 30.0
	breath.mat.set_shader_parameter("amount", 2.6 * smoothstep(17.0, 6.0, far) * (1.0 - 0.8 * smoothstep(0.5, 2.5, speed))) # running, it would leave single puffs behind
	point_breath()

func _blow() -> void:
	blows = 0.75
	# not every one, except under his hand
	if state != DEAD and w.sound and w.player.global_position.distance_to(global_position) < HEARD and (nth % 2 == 0 or state == LIES):
		w.sound.play("elk_breath", nose(), -3.0 * calm)

func point_breath() -> void:
	breath.global_position = nose()
	var down := (beast.model.global_basis * beast.now[beast.spine[-1]].basis * Vector3(0, -0.35, 1.0)).normalized()
	breath.look_at(breath.global_position + down)

func nose() -> Vector3:
	var m: Array = beast.body.mesh.get_meta("nose")
	return beast.model.global_transform * beast.now[beast.spine[-1]] * Vector3(0, m[1], m[2])

func _steps(far: float) -> void:
	for i in 4:
		if feet[i] > 0.5 and beast.stepping[i] <= 0.0 and far < 60.0 and speed > 0.3:
			w.sound.play("elk_step", beast.paws[i], 2.0 if i != 0 else -5.0)
		feet[i] = beast.stepping[i]

# ---------- its skin

## What the wolves did: three bites on its left flank and haunch. Then the skin is known for the last scene.
func _hurt() -> void:
	var a := beast.body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var much: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in range(0, points.size(), 2):
		if points[i].y > beast.size * 0.7:
			spots.append([points[i], a[Mesh.ARRAY_NORMAL][i], joints.slice(i * 4, i * 4 + 4), much.slice(i * 4, i * 4 + 4)])
	var ways := ways_
	cuts.resize(8)
	ways.resize(8)
	outs.resize(8)
	outs.fill(Vector3.UP)
	var haunch: Vector3 = beast.at[beast.legs[2][0]]
	var n := 0
	for q: Array in [[Vector3(1, 0.10, 0.10), Vector3(0.1, -1.0, 0.35), 24.0], [Vector3(1, -0.02, 0.24), Vector3(0.0, -1.0, 0.6), 17.0], [Vector3(1, 0.02, 0.52), Vector3(0.2, -0.8, -0.5), 15.0]]:
		var k := find(haunch * Vector3(0, 1, 1) + q[0] * Vector3(0.6, 1, 1), Vector3.LEFT)
		var out: Vector3 = k[1]
		var along: Vector3 = ((q[1] as Vector3) - out * out.dot(q[1])).normalized()
		cuts[n] = Vector4(k[0].x * 212.77, k[0].y * 212.77, k[0].z * 212.77, [0.95, 0.7, 0.6][n])
		ways[n] = Vector4(along.x, along.y, along.z, q[2])
		outs[n] = out
		n += 1
	for m in beast.fur():
		m.set_shader_parameter("cuts", cuts)
		m.set_shader_parameter("ways", ways)
		m.set_shader_parameter("outs", outs)

## The wound of the knife, `flows` from 0 to 1
func bleed(q: Array, flows: float) -> void:
	if flows <= 0.0:
		return
	var out: Vector3 = q[1]
	var along := (Vector3(0, -1, 0.25) - out * out.dot(Vector3(0, -1, 0.25))).normalized()
	cuts[3] = Vector4(q[0].x * 212.77, q[0].y * 212.77, q[0].z * 212.77, flows)
	ways_[3] = Vector4(along.x, along.y, along.z, 7.0)
	outs[3] = out
	_wounds()

## The place on its skin that this line meets first, on the standing animal (its left is +X and its head +Z)
func find(from: Vector3, way: Vector3) -> Array:
	var best := []
	var least := INF
	for q: Array in spots:
		var d: Vector3 = q[0] - from
		var along := d.dot(way)
		var off := (d - way * along).length()
		if (q[1] as Vector3).dot(way) > -0.2:
			continue
		var score := off * 4.0 + along
		if score < least:
			least = score
			best = q
	return best

## Where such a place is now in the world, and which way the skin faces there
func skin_at(q: Array) -> Array:
	var p := Vector3.ZERO
	var out := Vector3.ZERO
	for k in 4:
		var m: Transform3D = beast.now[q[2][k]]
		p += m * (q[0] as Vector3) * q[3][k]
		out += m.basis * (q[1] as Vector3) * q[3][k]
	return [beast.model.global_transform * p, (beast.model.global_basis * out).normalized()]
