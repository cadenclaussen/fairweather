extends Node3D
## Wren in the hot spring (spring.gd). He walks in with his clothes on: no key is needed. The deeper the water the slower he goes,
## it warms him (`bath` in cold.gd), and he comes out wet. If he crouches he sinks in up to his neck.
## He sees himself: each boot stands still on the ground until it takes its next step, his hands hang at his sides, and rise with
## the water as soon as it reaches them, to lie on it. The water shows rings wherever he stirs it.
## Everything here is measured from his feet: this node goes where he goes, but does not turn.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const Pelt := preload("res://scripts/pelt.gd")
const ANKLE := 0.102 # how high it is above the sole
const HIP := -0.73 # from his eyes: higher than on the ladder, or his knees would be bent when he stands
const APART := 0.105 # how far each foot is from the middle
const REACH := 0.485 # how far a hand may be from its shoulder: the arm is never quite straight
const NEAR := 2.2 # metres from the water: here his body begins to be there
const RINGS := 10
const CLOSE := 0.18 # sideways: how near the second foot comes to the first
const ASIDE := 0.62 # sideways he is slower
const NECK := 0.20 # how far his eyes stay above the water when he sinks in
const DRIPS := 45.0 # seconds that water runs from him

var world: Node3D
var spring: Node3D
var man: CharacterBody3D
var body: Node3D = preload("res://scripts/wade_body.gd").new()
var hands: Array[Node3D] = []
var sleeves: Array = []
var loose := [] # for each hand its fingers when it hangs, and when it lies on the water
var cloths: Array[ShaderMaterial] = [] # coat, left sleeve, right sleeve, trousers, boots
var gloves: Array[ShaderMaterial] = []
var furs := [] # the bear's fur on the coat, the sleeves and the shoulders
var depth := 0.0 # how deep he stands in it
var level := -INF # how high the water is here, in the world
var yaw := 0.0 # which way his body faces. It follows his eyes a little later
var turning := 0.0
var turns := false
var sunk := 0.0 # on a slope his feet are lower than he stands on level ground
var feet := [] # for each foot: where it stands (in the world), how far it is on its way (1: it stands), from where, for how long, its turn and that at the start
var air := 0.0 # seconds without ground under him
var fell := 0.0 # how fast he came down
var held_at := [Vector3.ZERO, Vector3.ZERO] # where each hand is, from his eyes, before his body turns
var rings := PackedVector4Array()
var ring_y := PackedFloat32Array()
var next_ring := 0
var since := 0.0
var clock := 0.0
var marked := -1.66 # how high the water has reached on him, from his eyes
var cuffs := [0.0, 0.0] # and on each sleeve, from the hand
var wet := 0.0 # how wet he looks
var out := 1000.0 # seconds since he left the water
var was_low := false
var drops: Array[CPUParticles3D] = []
var next_drops := 0
var falling: CPUParticles3D # what runs off him afterwards
var next_drip := 1.0
var pause := 0.0
var pours := true
var worst := {"slip": 0.0, "step": 0.0, "hand": 0.0, "arm": 0.0} # for the checks

func _init(w: Node3D) -> void:
	world = w
	spring = w.spring
	top_level = true

func _ready() -> void:
	man = world.player
	yaw = man.rotation.y
	add_child(body)
	for i in 2:
		var s := Sleeve.new(i)
		s.tuck = true
		s.lean = 0.05
		sleeves.append(s)
		var h := Hand.new(i == 1)
		h.ready.connect(_fingers.bind(i, h), CONNECT_ONE_SHOT)
		hands.append(h)
		loose.append([])
		add_child(s)
		add_child(h)
		feet.append({"at": Vector3.ZERO, "go": 1.0, "from": Vector3.ZERO, "long": 0.4, "yaw": yaw, "was": yaw, "lift": 0.1, "wet": false, "aside": 0})
	body.wear(sleeves[0].material_override)
	body.hip = HIP
	cloths.append(_cloth(sleeves[0].material_override))
	body.coat.material_override = cloths[0]
	cloths[0].set_shader_parameter("hem", -0.035) # the coat's mesh faces inwards
	cloths[0].set_shader_parameter("sides", 9.0)
	var upper := _cloth(sleeves[0].material_override)
	upper.set_shader_parameter("sides", 9.0)
	for i in 2:
		body.shoulders[i].material_override = upper
		cloths.append(_cloth(sleeves[i].material_override))
	for m: MeshInstance3D in body.legs:
		cloths.append(_cloth(m.material_override))
		m.material_override = cloths[-1]
	cloths.append(upper)
	for m: Node in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in RINGS:
		rings.append(Vector4.ZERO)
		ring_y.append(-1000.0)
	for i in 3:
		drops.append(_drops())
		add_child(drops[i])
	falling = _drops()
	falling.one_shot = false
	falling.explosiveness = 0.0
	falling.amount = 14
	falling.lifetime = 0.42
	falling.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	falling.emission_box_extents = Vector3(0.20, 0.02, 0.15)
	falling.initial_velocity_min = 0.0
	falling.initial_velocity_max = 0.1
	falling.spread = 180.0
	add_child(falling)
	_show(false)

## The same cloth, but it can get wet
func _cloth(from: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wet_cloth.gdshader")
	m.set_shader_parameter("colour", from.albedo_color)
	m.set_shader_parameter("picture", from.albedo_texture)
	m.set_shader_parameter("bumps", from.normal_texture)
	m.set_shader_parameter("bumpy", from.normal_scale)
	m.set_shader_parameter("rough", from.roughness)
	m.set_shader_parameter("laid", from.uv1_scale)
	return m

func _fingers(i: int, h: Node3D) -> void:
	var open := _pose(h)
	h.drape([[0.25, 0.25, 0.20], [0.30, 0.42, 0.26], [0.36, 0.48, 0.30], [0.42, 0.52, 0.32], [0.46, 0.55, 0.34]], 0.15)
	h._reach(1, h._at_joint(2, 2) + h.palm * 0.024, 60) # the thumb along the first finger
	loose[i].append(_pose(h))
	for b in open.size():
		h.skel.set_bone_pose_rotation(b, open[b])
	h.drape([[0.12, 0.16, 0.12], [0.04, 0.12, 0.10], [0.07, 0.15, 0.12], [0.10, 0.18, 0.13], [0.12, 0.21, 0.15]], 0.40)
	h._reach(1, h._at_joint(2, 1).lerp(h._at_joint(2, 2), 0.55) + h.palm * 0.012 + Vector3(0, 0.024, 0), 60) # and beside it, not away from it
	loose[i].append(_pose(h))
	for m: MeshInstance3D in h.arms:
		if m.visible:
			var g: BaseMaterial3D = m.material_override
			var c := _cloth(g)
			c.set_shader_parameter("sides", g.uv1_scale.x)
			c.set_shader_parameter("thick", g.grow_amount)
			m.material_override = c
			gloves.append(c)

func _pose(h: Node3D) -> Array:
	return range(h.skel.get_bone_count()).map(func(b: int) -> Quaternion: return h.skel.get_bone_pose_rotation(b))

func _show(on: bool) -> void:
	for n: Node3D in [body, hands[0], hands[1], sleeves[0], sleeves[1]]:
		n.visible = on
	if on:
		for i in 2:
			sleeves[i].material_override = cloths[i + 1]
		_fur()

## The bear's fur, if he wears it (pelt.gd): his own layers of it, because these get wet
func _fur() -> void:
	if Pelt.worn and furs.is_empty():
		for v: Vector2 in [Vector2(220, 540), Vector2(230, 250), Vector2(230, 250), Vector2(330, 430)]: # coat, sleeves, shoulders
			furs.append(Pelt.make(v, -1.0 if furs.is_empty() else 1.0)) # the coat's mesh faces inwards
	for i in furs.size():
		cloths[[0, 1, 2, -1][i]].next_pass = furs[i][0] if Pelt.worn else null

# ---------- the ground and the water

func _ground(p: Vector3) -> float:
	return world.height(p.x, p.z)

## How far it is to the water, and how high it stands there
func _water(p: Vector3) -> Vector2:
	if not spring.has(p.x, p.z):
		return Vector2(99.0, -INF)
	return spring.wet[spring._at(Vector2(p.x, p.z))]

## How deep the water is over the ground here: nothing beside it
func deep_at(p: Vector3) -> float:
	var w := _water(p)
	return maxf(0.0, w.y - _ground(p)) if w.x < 0.05 else 0.0

func _physics_process(dt: float) -> void:
	var p := man.global_position
	var w := _water(p)
	var now := deep_at(p)
	if now > 0.0:
		if absf(w.y - level) > 0.05: # into another pool
			level = w.y
			depth = minf(depth, now)
	depth = move_toward(depth, now, dt * 2.6)
	if depth <= 0.0:
		level = -INF
	man.water = depth
	man.aside = lerpf(lerpf(ASIDE, 0.85, smoothstep(0.3, 1.0, depth)), 1.0, smoothstep(0.4, NEAR, w.x)) if w.x < NEAR else 1.0
	if man.is_on_floor():
		if air > 0.12 and depth > 0.1 and fell > 1.6: # he has dropped into it
			_splash(p, minf(1.0, fell / 4.0), 26)
			_sound("splash", 3.0)
		air = 0.0
		fell = 0.0
	else:
		air += dt
		fell = maxf(fell, -man.velocity.y)
	# a round thing on a slope stands higher than two feet do
	var over := clampf(p.y - _ground(p), 0.0, 0.14) if w.x < NEAR and man.is_on_floor() else 0.0
	sunk = lerpf(sunk, over, 1.0 - exp(-dt * 7.0))
	man.sunk = sunk

func _process(dt: float) -> void:
	clock += dt
	var p := man.global_position
	var far := _water(p).x
	_soak(dt)
	_ripple(dt)
	_sound_of(dt)
	var may: bool = not man.held and man.rolling <= 0.0
	var unseen: bool = man.cam.rotation.x > -0.30 # looking ahead he sees nothing of himself, so that nothing appears or goes before his eyes
	if not body.visible:
		if not may or far > NEAR or not (unseen or far < 0.3):
			return
		_show(true)
		yaw = man.rotation.y
		for i in 2:
			_plant(i, p)
			held_at[i] = _hang(i)
	elif not may or far > NEAR + 0.3 and unseen or far > 8.0:
		_show(false)
		falling.emitting = false
		return
	global_position = p
	_turn(dt)
	for i in 2:
		_step(i, dt)
	_pose_body()
	for i in 2:
		_arm(i, dt)
	var to: Transform3D = body.transform.affine_inverse()
	var eye := _eye()
	body.hang(to * eye, [to * _ankle(0), to * _ankle(1)], [to * (sleeves[0].root as Vector3), to * (sleeves[1].root as Vector3)], [to * (sleeves[0].elbow as Vector3), to * (sleeves[1].elbow as Vector3)], 0.0)

## His eyes, without the shaking of his head
func _eye() -> Vector3:
	return Vector3(0, man.eyes - sunk, 0)

# ---------- his feet

func _turn(dt: float) -> void:
	var off := angle_difference(yaw, man.rotation.y)
	var speed := Vector2(man.velocity.x, man.velocity.z).length()
	if absf(off) > 0.42 or speed > 0.25:
		turns = true
	elif absf(off) < 0.04:
		turns = false
	var want := off * 7.5 if turns else 0.0
	turning = lerpf(turning, want, 1.0 - exp(-dt * 11.0))
	yaw += turning * dt
	yaw = man.rotation.y - clampf(angle_difference(yaw, man.rotation.y), -0.8, 0.8)

func _facing() -> Basis:
	return Basis(Vector3.UP, yaw)

func _speed() -> Vector3:
	return Vector3(man.velocity.x, 0, man.velocity.z)

## Where this foot wants to stand, if he goes on like this for so many seconds
func _home(i: int, ahead: float) -> Vector3:
	var s := -1.0 if i == 0 else 1.0
	var low := smoothstep(1.55, 1.05, man.eyes) # crouched, his feet are further apart and in front of him
	var b := Basis(Vector3.UP, yaw + clampf(turning * ahead, -0.5, 0.5))
	return man.global_position + b * Vector3(s * lerpf(APART, 0.15, low), 0, lerpf(0.045 - s * 0.03, -0.20, low)) + (_speed() * ahead).limit_length(0.36)

## Which way he steps sideways: -1 left, 1 right, 0 if he walks
func _aside() -> int:
	var v := _facing().inverse() * _speed()
	return int(signf(v.x)) if absf(v.x) > 0.04 and absf(v.x) > 0.8 * absf(v.z) else 0

## Sideways the leading foot goes out, and the other one comes up beside it: they never cross. Where this one lands.
func _beside(i: int, d: int, left: float) -> Vector3:
	var b := _facing()
	var v := b.inverse() * _speed()
	var s := -1.0 if i == 0 else 1.0
	if s * d < 0.0: # the second one
		var first: Vector3 = feet[1 - i].at
		var by := b.inverse() * (first - man.global_position)
		return man.global_position + b * Vector3(by.x - v.x * left - d * CLOSE, 0, 0.05) + _speed() * left
	var out := CLOSE * 0.5 + minf(absf(v.x) * feet[i].long, 0.27)
	return man.global_position + _speed() * left + b * Vector3(d * out, 0, 0.02)

func _plant(i: int, _p: Vector3) -> void:
	var f: Dictionary = feet[i]
	f.at = _home(i, 0.0)
	f.at.y = _ground(f.at)
	f.go = 1.0
	f.yaw = yaw
	f.wet = deep_at(f.at) > 0.03

func _step(i: int, dt: float) -> void:
	var f: Dictionary = feet[i]
	var other: Dictionary = feet[1 - i]
	var speed := _speed().length()
	var d := _aside()
	if f.go >= 1.0 and d != 0: # sideways, in turns: the leading foot first
		var by := _facing().inverse() * ((f.at as Vector3) - (other.at as Vector3))
		var s := -1.0 if i == 0 else 1.0
		var wide := by.x * s # how far they are apart now
		var mine := wide < CLOSE + 0.09 if s * d > 0.0 else wide >= CLOSE + 0.09
		if other.go < 1.0 or not mine:
			return
		f.from = f.at
		f.was = f.yaw
		f.go = 0.0
		f.aside = d
		f.long = clampf(0.25 / maxf(speed, 0.1), 0.21, 0.45 if depth > 0.5 else 0.30)
		f.lift = 0.05
		if depth > 0.03:
			_pushed(i, speed)
	elif f.go >= 1.0: # it stands. Is it its turn?
		var home := _home(i, 0.0)
		var off := Vector2(f.at.x - home.x, f.at.z - home.z).length()
		var theirs := _home(1 - i, 0.0)
		var off2 := Vector2(other.at.x - theirs.x, other.at.z - theirs.z).length()
		var round_ := absf(angle_difference(f.yaw, yaw))
		var most := lerpf(0.09, 0.17, smoothstep(0.1, 0.7, speed))
		var free: bool = other.go >= 1.0 and (off >= off2 or round_ > 0.45) or other.go > 0.5 and speed > 1.5 or off > 0.85
		if not free or off < most and round_ < 0.42:
			return
		# with the speed in it: a foot in front of him has just been put there
		if speed > 0.2 and off < 0.5 and (f.at - home).dot(_speed()) > 0.0 and round_ < 0.42:
			return
		f.from = f.at
		f.was = f.yaw
		f.go = 0.0
		f.aside = 0
		f.long = clampf(0.64 - 0.15 * speed + 0.10 * smoothstep(0.2, 0.9, depth), 0.24, 0.68)
		if off > 0.85:
			f.long = 0.28
		f.lift = lerpf(0.05, 0.10, smoothstep(0.2, 1.0, speed))
		if depth > 0.03:
			_pushed(i, speed)
	f.go = minf(1.0, f.go + dt / f.long)
	var left: float = (1.0 - f.go) * f.long
	var to := _home(i, left + f.long * 0.55)
	if f.aside != 0:
		to = _beside(i, f.aside, left)
	# never across the other foot
	var b := _facing()
	var from_other := b.inverse() * (to - (other.at as Vector3))
	var side := -1.0 if i == 0 else 1.0
	to += b * Vector3(side * maxf(0.0, 0.13 - from_other.x * side), 0, 0)
	to.y = _ground(to)
	var t: float = f.go
	var glide := lerpf(t * t * (3.0 - 2.0 * t), t * t * t * (t * (t * 6.0 - 15.0) + 10.0), 0.25) # it begins and ends softly
	var was: Vector3 = f.at
	var from: Vector3 = f.from
	f.at = from.lerp(to, glide)
	# over whatever lies between
	var over := 0.0 # onto a step the foot rises first, and then goes forwards
	for k in [0.25, 0.4, 0.55, 0.7, 0.85]:
		over = maxf(over, _ground(from.lerp(to, k)) - lerpf(from.y, to.y, k))
	f.at.y = maxf(lerpf(from.y, to.y, glide) + (f.lift + over * 1.25) * pow(sin(PI * pow(t, 0.8)), 1.2), _ground(f.at))
	f.yaw = f.was + angle_difference(f.was, yaw) * glide
	if air > 0.15: # he falls: his legs hang under him
		f.at.y = maxf(f.at.y, man.global_position.y - 0.12)
	worst.step = maxf(worst.step, was.distance_to(f.at) / maxf(dt, 0.001))
	if f.go >= 1.0:
		f.at.y = _ground(f.at)
		_landed(i, speed)
	var under: bool = deep_at(f.at) > 0.02 and _water(f.at).y > f.at.y + 0.02
	if under != f.wet: # it comes through the skin of the water
		f.wet = under
		var hard := clampf(0.45 + speed * 0.4, 0.0, 1.0)
		if under:
			_splash(f.at, hard, 9 + int(9.0 * hard))
			_sound("splash", lerpf(-9.0, -2.0, hard))
		else:
			ring(f.at, hard * 0.6)

## Where the ankle is, from his feet
func _ankle(i: int) -> Vector3:
	var f: Dictionary = feet[i]
	var up := _lean(f.at)
	var flat := 1.0 - sin(PI * f.go) if f.go < 1.0 else 1.0
	var fore := Basis(Vector3.UP, f.yaw) * Vector3.FORWARD
	up = Vector3.UP.lerp(up, flat).normalized()
	var b := Basis.looking_at((fore - up * fore.dot(up)).normalized(), up)
	# the heel leaves the ground first, and the toes come up before it lands
	var tip := 0.0
	if f.go < 1.0:
		tip = (-0.42 * sin(PI * clampf(f.go * 2.0, 0.0, 1.0)) + 0.16 * sin(PI * clampf(f.go * 2.0 - 1.0, 0.0, 1.0))) * smoothstep(0.1, 0.6, _speed().length())
	b = b * Basis(Vector3.RIGHT, tip)
	body.soles[i] = body.transform.basis.inverse() * b
	return (f.at as Vector3) - man.global_position + up * ANKLE

## Which way the ground faces under a boot
func _lean(p: Vector3) -> Vector3:
	const D := 0.09
	var n := Vector3(_ground(p - Vector3(D, 0, 0)) - _ground(p + Vector3(D, 0, 0)), D * 2.0, _ground(p - Vector3(0, 0, D)) - _ground(p + Vector3(0, 0, D)))
	n.x = clampf(n.x, -D * 1.6, D * 1.6)
	n.z = clampf(n.z, -D * 1.6, D * 1.6)
	return n.normalized()

func _pose_body() -> void:
	var low := smoothstep(1.55, 1.05, man.eyes)
	var turn := _facing()
	body.transform = Transform3D(turn, _eye() + turn * Vector3(0, -1.64, 0.10)) # the model's hips where his are
	# crouched the coat lies in folds, and his thighs come out under it
	var k := lerpf(1.0, 0.80, low)
	body.coat.scale = Vector3(lerpf(1.0, 1.05, low), k, lerpf(1.0, 1.05, low))
	body.knees = Vector3(lerpf(0.14, 0.40, low), lerpf(0.25, 0.8, low), -1.0)

# ---------- his arms

## The shoulder, from his eyes, before his body turns
func _joint(i: int) -> Vector3:
	return Vector3(-0.21 if i == 0 else 0.21, -0.24, 0.07)

func _hang(i: int) -> Vector3:
	return Vector3(-0.285 if i == 0 else 0.285, -0.70, 0.045)

func _arm(i: int, dt: float) -> void:
	var s := -1.0 if i == 0 else 1.0
	var eye := _eye()
	var b := _facing()
	var speed := b.inverse() * _speed()
	var up: float = level - man.global_position.y - eye.y if depth > 0.02 else -INF # the water, from his eyes
	var afloat := smoothstep(-0.94, -0.66, up)
	# walking, each arm swings with the other side's foot
	var ahead := b.inverse() * ((feet[1 - i].at as Vector3) - (feet[i].at as Vector3))
	var swing := clampf(-ahead.z, -0.5, 0.5)
	var to := _hang(i) + Vector3(0, 0.02 * absf(swing), -0.34 * swing)
	if afloat > 0.0:
		var t := clock + i * 2.3
		var lie := Vector3(s * (0.33 + 0.035 * sin(t * 0.83)), minf(up, -0.20) - 0.058 + 0.005 * sin(t * 1.7), 0.0)
		# as far forward as his arm lets it. It trails behind when he walks, and pushes the water back in turn
		var on := lie - _joint(i)
		var room := sqrt(maxf(0.004, REACH * REACH - on.x * on.x - on.y * on.y)) * 0.93
		lie.z = _joint(i).z - minf(room, 0.40) + 0.03 * sin(t * 0.61 + 1.0) - 0.16 * swing + 0.05 * clampf(-speed.z, -1.0, 1.0)
		lie.x += clampf(speed.x, -1.0, 1.0) * -0.04 + clampf(turning, -2.0, 2.0) * 0.03
		to = to.lerp(lie, afloat)
		to.y = maxf(to.y, lerpf(to.y, up - 0.063, afloat)) if up < -0.20 else to.y
	var from := _joint(i)
	to = from + (to - from).limit_length(REACH)
	var was: Vector3 = held_at[i]
	held_at[i] = was.lerp(to, 1.0 - exp(-dt * lerpf(13.0, 6.0, afloat)))
	held_at[i].y = lerpf(was.y, to.y, 1.0 - exp(-dt * 13.0))
	if up > -INF and afloat > 0.5: # but it never sinks as the water rises round him
		held_at[i].y = maxf(held_at[i].y, minf(up, -0.20) - 0.085)
	held_at[i] = from + ((held_at[i] as Vector3) - from).limit_length(REACH)
	worst.hand = maxf(worst.hand, was.distance_to(held_at[i]) / maxf(dt, 0.001))
	# hanging: the fingers down, the palm to his leg. On the water: forwards and a little out, the palm down
	var down := _hold(Vector3(s * 0.04, -1.0, -0.22 - 0.5 * swing), Vector3(-s, 0.05, 0.12), i)
	var flat := _hold(Vector3(s * (0.10 + 0.10 * sin(clock * 0.7 + i)), 0.035, -1.0), Vector3(-s * 0.10, -1.0, 0.0), i)
	var turned := Basis(down.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), afloat))
	var h := hands[i]
	h.transform = Transform3D(b * turned, eye + b * (held_at[i] as Vector3))
	for k in loose[i][0].size():
		h.skel.set_bone_pose_rotation(k, (loose[i][0][k] as Quaternion).slerp(loose[i][1][k], afloat))
	var pole := Vector3(s * 0.35, -0.2, 1.0).lerp(Vector3(s * 0.9, -0.65, 0.45), afloat)
	sleeves[i].follow(h, eye + b * from, b * pole)
	worst.arm = maxf(worst.arm, (h.position as Vector3).distance_to(sleeves[i].root))
	# how far up the sleeve the water has come
	if up > -INF:
		var line := level - man.global_position.y
		var a: Vector3 = h.position
		var e: Vector3 = sleeves[i].elbow
		var r: Vector3 = sleeves[i].root
		var much := 0.0
		for k in 13:
			var q := a.lerp(e, k / 6.0) if k <= 6 else e.lerp(r, (k - 6) / 6.0)
			if q.y < line + 0.03:
				much = k / 12.0 + 0.05
		cuffs[i] = maxf(cuffs[i], much)
	if afloat > 0.7 and Engine.get_process_frames() % 40 == i * 20 and _speed().length() > 0.3:
		ring(man.global_position + h.position, 0.3)

func _hold(fingers: Vector3, palm: Vector3, i: int) -> Basis:
	var z := -fingers.normalized()
	var x := -palm if i == 1 else palm
	x = (x - z * x.dot(z)).normalized()
	return Basis(x, z.cross(x), z)

# ---------- wet

func _soak(dt: float) -> void:
	var cold: Node = world.get("cold")
	var up: float = level - man.global_position.y - (man.eyes - sunk) if depth > 0.03 else -INF
	if depth > 0.03:
		out = 0.0
		marked = maxf(marked, up)
		wet = maxf(wet, clampf((up + 1.62) / 1.0, 0.0, 1.0))
	else:
		out += dt
	if cold:
		cold.bath = smoothstep(-1.45, -0.75, up) if depth > 0.03 else 0.0
		cold.wet = maxf(cold.wet, wet) if depth > 0.03 else cold.wet
		if depth <= 0.0:
			wet = minf(wet, cold.wet)
	if wet <= 0.001 and marked > -1.66:
		marked = -1.66
		cuffs = [0.0, 0.0]
	if not body.visible:
		return
	var eye: float = man.global_position.y + man.eyes - sunk
	for i in cloths.size():
		var m := cloths[i]
		m.set_shader_parameter("soaked", smoothstep(0.0, 0.25, wet))
		if i in [1, 2]:
			m.set_shader_parameter("cuff", cuffs[i - 1])
		else:
			m.set_shader_parameter("line", eye + marked)
	var hand_wet := smoothstep(0.0, 0.25, wet) if maxf(cuffs[0], cuffs[1]) > 0.0 else 0.0
	for m in gloves:
		m.set_shader_parameter("soaked", hand_wet)
	for m: ShaderMaterial in cloths + gloves:
		m.set_shader_parameter("water", level if depth > 0.02 else -1000.0)
	for i in furs.size():
		for m: ShaderMaterial in furs[i]:
			m.set_shader_parameter("soaked", smoothstep(0.0, 0.25, wet))
			m.set_shader_parameter("water", level if depth > 0.02 else -1000.0)
			if i in [1, 2]:
				m.set_shader_parameter("cuff", cuffs[i - 1])
			else:
				m.set_shader_parameter("line", eye + marked)
	# it runs off him: first in strings, then drop by drop
	var runs := wet > 0.05 and out > 0.05 and out < DRIPS and marked > -1.3
	falling.emitting = runs
	if runs:
		falling.global_position = Vector3(man.global_position.x, eye - 0.90, man.global_position.z) + _facing() * Vector3(0, 0, 0.115)
		pause -= dt
		if pause <= 0.0: # and more and more seldom
			pause = 0.14
			pours = randf() < clampf(exp(-out / 10.0), 0.10, 1.0)
		falling.emitting = pours

func _sound_of(dt: float) -> void:
	next_drip -= dt
	if next_drip <= 0.0 and wet > 0.05 and out > 0.2 and out < DRIPS:
		next_drip = randf_range(0.25, 0.6) * lerpf(1.0, 5.0, smoothstep(0.0, DRIPS, out))
		_sound("drip", -4.0 - out * 0.15)
	var low: bool = man.crouched and depth > 0.35
	if low != was_low:
		was_low = low
		_sound("soak" if low else "wade", 0.0)
		ring(man.global_position, 0.8)

func _sound(n: String, louder: float) -> void:
	if world.sound:
		world.sound.play(n, man.global_position + Vector3(0, maxf(depth, 0.1), 0) - man.global_basis.z * 0.2, louder)

# ---------- what he does to the water

## A ring that spreads from here
func ring(p: Vector3, strong: float) -> void:
	var w := _water(p)
	if w.x > 0.05:
		return
	rings[next_ring] = Vector4(p.x, p.z, 0.0, strong)
	ring_y[next_ring] = w.y
	next_ring = (next_ring + 1) % RINGS

func _pushed(i: int, speed: float) -> void:
	var f: Dictionary = feet[i]
	ring(f.at + _speed().normalized() * 0.15, clampf(0.25 + speed * 0.5, 0.0, 0.9) * (0.8 if depth > 0.3 else 0.5))
	if depth > 0.12:
		_sound("wade", lerpf(-10.0, -1.0, clampf(speed / 1.2, 0.0, 1.0)) - 2.0 * smoothstep(0.7, 1.1, depth))

func _landed(_i: int, speed: float) -> void:
	if depth <= 0.03 and speed > 0.4 and world.sound and _water(man.global_position).x < 0.0:
		_sound("wade", -10.0)

func _ripple(dt: float) -> void:
	for i in RINGS:
		var r := rings[i]
		if r.w > 0.0:
			r.z += dt
			if r.z > 5.0:
				r.w = 0.0
			rings[i] = r
	since += dt
	if depth > 0.15 and since > 2.3: # he breathes, and the water never lies quite still round him
		since = 0.0
		ring(man.global_position, 0.13)
	spring.water.set_shader_parameter("stir", rings)
	spring.water.set_shader_parameter("stir_y", ring_y)

func _splash(p: Vector3, hard: float, many: int) -> void:
	ring(p, 0.35 + 0.65 * hard)
	var c := drops[next_drops]
	next_drops = (next_drops + 1) % drops.size()
	var w := _water(p)
	c.global_position = Vector3(p.x, w.y + 0.01, p.z)
	c.direction = Vector3(0, 1, 0) + _speed() * 0.45
	c.initial_velocity_max = 0.8 + 1.3 * hard
	c.amount = many
	c.restart()

func _drops() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.0038
	ball.height = 0.011
	ball.radial_segments = 6
	ball.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.80, 0.90, 0.92, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic_specular = 0.8
	ball.material = m
	c.mesh = ball
	c.local_coords = false
	c.emitting = false
	c.one_shot = true
	c.explosiveness = 0.9
	c.lifetime = 0.55
	c.spread = 42.0
	c.initial_velocity_min = 0.35
	c.initial_velocity_max = 1.6
	c.gravity = Vector3(0, -9.8, 0)
	c.scale_amount_min = 0.35
	c.scale_amount_max = 1.2
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.07
	c.top_level = true
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c
