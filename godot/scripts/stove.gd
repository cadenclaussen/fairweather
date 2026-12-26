extends Node3D
## The stove in the trapper's cabin: a barrel on its side with an iron door. This node has the cabin's own space.
## E: he kneels, opens it, puts in two logs from the pile beside it, takes a match from the box on the chopping block,
## strikes it on the iron and lights them, shuts it and gets up. Everything
## he does is in KEYS below, made by _plan(): where his hand is at which second, and how it is closed. It burns down by itself.

const Timber := preload("res://scripts/timber.gd")
const Finds := preload("res://scripts/finds.gd")
const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const Fire := preload("res://scripts/fire.gd")
const HOLE := Vector2(0.135, 0.145) # half the opening
const BAR := 0.009
const LOG := 0.047
const MATCH := 0.0013
const BLOCK := Vector3(0.83, 0.44, 0.92) # the middle of the top of the chopping block, where the trapper left his matches
const HEAD := 0.050 # from his fingers to the head of the match
const WIDE_OPEN := 1.55
const LETS_GO := 0.80 # how far it has swung when he lets go
const NEAR := 0.095 # how far from the end of a log he holds it
const EACH := 3.12 # seconds for one log
const REST := Vector3(0, 0.017, -0.215) # where a log lies when he lets go, from where it ends: half out of the opening, on its lip
const STOPS := -0.036 # how far his palm pushes it, from the front: the last bit it slides by itself
const KNEELS := 1.0 # how high his eyes are
const WARM := 3.2 # metres from it that are as warm as a camp fire
enum {OUT, LIGHTS, BURNS}

const HEAD_ROWS := [[HEAD - 0.005, 0.0012, 0.0012], [HEAD - 0.003, 0.0021, 0.0021], [HEAD, 0.0023, 0.0023], [HEAD + 0.0018, 0.0014, 0.0014], [HEAD + 0.0022, 0.0001, 0.0001]]

var box := Node3D.new() # the matchbox: Z is the way the matches lie
var room: Node3D
var front: Vector3 # the middle of the opening
var door := Node3D.new() # its hinge
var angle := 0.0
var logs: Array[Node3D] = []
var lie := [] # where each log lies on the pile, and in the fire
var stick := Node3D.new() # the match
var spark: OmniLight3D
var fire: Node3D
var glow := OmniLight3D.new()
var slots := StandardMaterial3D.new()
var noise_: AudioStreamPlayer3D
var state := OUT
var clock := 0.0
var man: CharacterBody3D
var hand: Node3D
var sleeve: MeshInstance3D
var open := []
var flat := Vector3.ZERO # the middle of his palm, on the skin, with the hand open
var holds := {} # for each thickness: [where it is in his hand, the closed fingers]
var keys := [] # [second, where his hand is (a Callable), fingers]
var looks := [] # [second, where he kneels, yaw, pitch]
var char_ := StandardMaterial3D.new() # over the logs, as they burn
var done := {} # what has happened
var worst := 0.0 # for the checks

func _init(cabin: Node3D, at: Vector3) -> void:
	room = cabin
	front = at

func _ready() -> void:
	_iron()
	_logs()
	_fire()
	for m: Node in find_children("*", "VisualInstance3D", true, false): # the light of the room
		if m != fire.smoke:
			m.layers |= room.INDOORS
	hand = Hand.new(true)
	hand.ready.connect(_fingers, CONNECT_ONE_SHOT)
	sleeve = Sleeve.new(1)
	sleeve.lean = 0.14
	add_child(hand)
	add_child(sleeve)

func _fingers() -> void:
	open = _pose()
	flat = (hand._at_joint(2, 1) + hand._at_joint(5, 1)) * 0.5 + Vector3(0, 0, 0.022)
	var out := -INF
	for q: Vector3 in hand.points():
		if Vector2(q.y - flat.y, q.z - flat.z).length() < 0.05:
			out = maxf(out, q.dot(hand.palm))
	flat += hand.palm * (out - flat.dot(hand.palm))
	for thick: float in [BAR, LOG, MATCH]:
		for b in open.size():
			hand.skel.set_bone_pose_rotation(b, open[b])
		holds[thick] = [hand.pinch(thick) if thick == MATCH else hand.wrap(thick, 0.1), _pose()]
	hand.hide()
	sleeve.hide.call_deferred()
	(func() -> void:
		for m: Node in hand.find_children("*", "VisualInstance3D", true, false) + [sleeve]:
			m.layers = room.HANDS
		(sleeve.material_override as BaseMaterial3D).albedo_color = room.SLEEVE).call_deferred()

func _pose() -> Array:
	return range(hand.skel.get_bone_count()).map(func(b: int) -> Quaternion: return hand.skel.get_bone_pose_rotation(b))

# ---------- what it is made of

func _iron() -> void:
	var t := Timber.new(room.w, 71)
	t.mask = func(_p: Vector3) -> float: return 0.0
	# the front, with a hole in it
	var n := Vector3.FORWARD
	const PARTS := 48
	for i in PARTS:
		var q := []
		for k: int in [i, i + 1]:
			var a := k * TAU / PARTS + PI / 4.0
			var d := Vector2(cos(a), sin(a))
			var r := minf(HOLE.x / maxf(absf(d.x), 0.001), HOLE.y / maxf(absf(d.y), 0.001))
			q.append([d * minf(r, 0.24), d * 0.252])
		var p := func(v: Vector2, z: float) -> Vector3: return front + Vector3(v.x, v.y, z)
		var uv := func(v: Vector2) -> Vector2: return v * 2.0
		t.quad("iron", [p.call(q[0][0], -0.012), p.call(q[1][0], -0.012), p.call(q[1][1], -0.012), p.call(q[0][1], -0.012)], [n, n, n, n], [uv.call(q[0][0]), uv.call(q[1][0]), uv.call(q[1][1]), uv.call(q[0][1])])
		for e: int in [0, 1]: # its edges
			var way := Vector3(q[0][e].x, q[0][e].y, 0).normalized() * (1.0 if e == 1 else -1.0)
			t.quad("iron", [p.call(q[0][e], -0.012), p.call(q[1][e], -0.012), p.call(q[1][e], 0.02), p.call(q[0][e], 0.02)], [way, way, way, way], [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.05), Vector2(0, 0.05)])
	for y: float in [-0.10, 0.10]: # what the hinges hang on
		t.rod("iron", front + Vector3(HOLE.x + 0.022, y - 0.03, -0.026), front + Vector3(HOLE.x + 0.022, y + 0.03, -0.026), 0.011, -1.0, 8, 0.0, "iron")
	t.finish(self)
	# the door
	door.position = front + Vector3(HOLE.x + 0.022, 0, -0.026)
	add_child(door)
	var d := Timber.new(room.w, 72)
	d.mask = t.mask
	var x := -HOLE.x * 2.0 - 0.036
	d.board("iron", Vector3(x * 0.5 - 0.004, -HOLE.y - 0.018, 0), Vector3(x * 0.5 - 0.004, HOLE.y + 0.018, 0), Vector3.BACK, absf(x), 0.012, 0.0)
	d.rod("iron", handle(-0.085), handle(0.085), BAR, BAR, 10, 0.0, "iron")
	for y: float in [-0.075, 0.075]:
		d.rod("iron", handle(y), Vector3(handle(y).x, y, -0.004), 0.007, -1.0, 8, 0.0, "iron")
	for y: float in [-0.10, 0.10]:
		d.board("iron", Vector3(0.0, y, -0.008), Vector3(-0.10, y, -0.008), Vector3.BACK, 0.035, 0.007, 0.0)
	d.finish(door)
	# the slots that let the air in: the fire shines through them
	slots.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slots.albedo_color = Color.BLACK
	slots.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 4:
		var s := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.010, 0.055, 0.001)
		s.mesh = box
		s.material_override = slots
		s.position = Vector3(-0.105 + k * 0.026 - 0.04, -0.085, -0.0068)
		door.add_child(s)
	# the inside, black with soot
	var soot := StandardMaterial3D.new()
	soot.albedo_color = Color(0.020, 0.012, 0.007)
	soot.roughness = 1.0
	soot.cull_mode = BaseMaterial3D.CULL_DISABLED
	var barrel := Node3D.new()
	barrel.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), front + Vector3(0, 0, 0.014))
	add_child(barrel)
	Finds.turned(barrel, soot, [[0.0, 0.212, 0.212], [0.64, 0.212, 0.212], [0.641, 0.001, 0.001]], 32)
	var ash := StandardMaterial3D.new()
	ash.albedo_color = Color(0.16, 0.15, 0.145)
	ash.roughness = 1.0
	var bed := MeshInstance3D.new()
	var flat := BoxMesh.new()
	flat.size = Vector3(0.34, 0.02, 0.60)
	bed.mesh = flat
	bed.material_override = ash
	bed.position = front + Vector3(0, -0.170, 0.33)
	add_child(bed)

func handle(y := 0.0) -> Vector3:
	return Vector3(-HOLE.x * 2.0 + 0.012, y, -0.062)

func _logs() -> void:
	var t := Timber.new(room.w, 73)
	t.mask = func(_p: Vector3) -> float: return 0.0
	for k in 3: # in the hollows on top of the pile
		var z := -0.10 + (5.5 - k * 2.0) * 0.115
		var n := Node3D.new()
		# its own space: Y along it, away from the end he takes, and zero where he holds it
		n.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(room.X - room.R - 0.63 + NEAR, room.FLOOR + 0.527, z))
		add_child(n)
		var one := Timber.new(room.w, 80 + k)
		one.mask = t.mask
		one.rod("bark", Vector3(0, -NEAR, 0), Vector3(0, 0.44 - NEAR, 0), LOG, LOG * 0.95, 11, 0.5)
		one.finish(n)
		logs.append(n)
		var side := -1.0 if k == 0 else 1.0
		lie.append([n.transform, Transform3D(Basis(Vector3(0, 0.0, 1), 0.0) * Basis(Vector3(side, 0, 0), Vector3(0, 0, 1), Vector3(0, -side, 0)), front + Vector3(side * 0.058, -0.112, 0.03 + NEAR))])
	char_.albedo_color = Color(0.01, 0.008, 0.007, 0.0)
	char_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	char_.roughness = 1.0
	for k in 2:
		for m: Node in logs[k].find_children("*", "MeshInstance3D", true, false):
			m.material_overlay = char_
	# the match: Y along it past his thumb
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.72, 0.58, 0.38)
	Finds.turned(stick, wood, [[-0.012, 0.0001, 0.0001], [-0.012, MATCH, MATCH], [HEAD, MATCH, MATCH], [HEAD, 0.0001, 0.0001]], 6)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.42, 0.06, 0.04)
	red.roughness = 0.9
	Finds.turned(stick, red, HEAD_ROWS, 8)
	var tip := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.024, 0.046)
	q.center_offset = Vector3(0, 0.017, 0)
	tip.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flame.gdshader")
	m.set_shader_parameter("sheet", load("res://assets/effects/flame.webp"))
	m.set_shader_parameter("speed", 1.6)
	m.set_shader_parameter("heat", 0.8)
	tip.material_override = m
	tip.name = "flame"
	tip.position = Vector3(0, HEAD - 0.002, 0)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stick.add_child(tip)
	spark = OmniLight3D.new()
	spark.position = Vector3(0, HEAD + 0.03, 0)
	spark.light_color = Color("ffb060")
	spark.omni_range = 2.2
	spark.light_volumetric_fog_energy = 0.0
	stick.add_child(spark)
	add_child(stick)
	spark.light_energy = 0.0
	tip.hide()
	_box(red, wood)
	stick.transform = _lies()

## A chopping block, and on it the box, half open, with one match lying on the lid
func _box(red: Material, wood: Material) -> void:
	var t := Timber.new(room.w, 75)
	t.mask = func(_p: Vector3) -> float: return 0.0
	t.rod("bark", Vector3(BLOCK.x, room.FLOOR - 0.01, BLOCK.z), BLOCK, 0.128, 0.120, 18, 0.3)
	t.finish(self)
	box.transform = Transform3D(Basis(Vector3.UP, atan2(0.5, 0.87)), BLOCK + Vector3(0.01, 0.0005, -0.01))
	add_child(box)
	var card := StandardMaterial3D.new()
	card.albedo_color = Color(0.36, 0.27, 0.17)
	card.roughness = 1.0
	var slab := func(size: Vector3, at: Vector3, m: Material) -> void:
		var i := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		i.mesh = b
		i.material_override = m
		i.position = at
		box.add_child(i)
	const LID := Vector3(0.058, 0.020, 0.070)
	slab.call(Vector3(LID.x, 0.001, LID.z), Vector3(0, LID.y - 0.0005, 0), card)
	slab.call(Vector3(LID.x, 0.001, LID.z), Vector3(0, 0.0005, 0), card)
	for s: float in [-1.0, 1.0]:
		slab.call(Vector3(0.001, LID.y, LID.z), Vector3(s * (LID.x - 0.001) * 0.5, LID.y * 0.5, 0), card)
		slab.call(Vector3(0.001, 0.015, 0.066), Vector3(s * 0.0265, 0.009, 0.030), card) # the tray, pushed out
	slab.call(Vector3(0.053, 0.001, 0.066), Vector3(0, 0.0018, 0.030), card)
	slab.call(Vector3(0.053, 0.015, 0.001), Vector3(0, 0.009, 0.0625), card)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://assets/textures/match_label.png")
	paper.roughness = 0.9
	var l := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(LID.x, LID.z)
	l.mesh = flat
	l.material_override = paper
	l.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, LID.y + 0.0003, 0)) # he reads it from the front
	box.add_child(l)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 30:
		var one := Node3D.new()
		one.transform = Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.0225 + (k % 10) * 0.005 + rng.randf_range(-0.0006, 0.0006), 0.0045 + floori(k / 10.0) * 0.0036, 0.006 + rng.randf_range(-0.002, 0.002)))
		Finds.turned(one, wood, [[-0.012, MATCH, MATCH], [HEAD, MATCH, MATCH]], 6)
		Finds.turned(one, red, HEAD_ROWS, 8)
		box.add_child(one)

## Where the loose match lies: its end sticks out over the edge of the lid, towards him
func _lies() -> Transform3D:
	var y := box.basis.z
	return _grip(Vector3(-0.3, 0.85, -0.45), y, box.transform * Vector3(-0.012, 0.0204 + MATCH, -0.040))

func _fire() -> void:
	fire = Fire.new(room.w)
	add_child(fire)
	fire.position = front + Vector3(0, -0.165, 0.30) # it puts itself at the camp when it is added
	fire.scale = Vector3.ONE * 0.44
	fire.get_child(0).hide() # the ring of stones
	for m: ShaderMaterial in fire.hot:
		m.set_shader_parameter("middle", global_transform * fire.position)
	fire.sparks.hide()
	fire.light.light_energy = 0.0
	fire.light.light_cull_mask = 0 # the light of it is `glow`: this one would shine through the iron
	fire.light.shadow_enabled = false
	# its smoke goes up the pipe
	fire.remove_child(fire.smoke)
	add_child(fire.smoke)
	fire.smoke.position = Vector3(room.PIPE.x, room.RIDGE - room.PIPE.x * room.PITCH + 1.06, room.PIPE.y)
	fire.smoke.scale = Vector3.ONE * 0.75
	# seen from afar by day: thicker and paler than over the camp fire
	(fire.smoke.process_material as ParticleProcessMaterial).color_ramp = fire._ramp([[0.0, Color(0.72, 0.72, 0.74, 0.0)], [0.05, Color(0.72, 0.72, 0.74, 0.75)], [0.45, Color(0.76, 0.77, 0.80, 0.42)], [1.0, Color(0.8, 0.8, 0.83, 0.0)]])
	fire.set_process(false)
	_heat(0.0)
	glow.position = front + Vector3(-0.02, 0.0, -0.10)
	glow.omni_range = 6.5
	glow.light_energy = 0.0
	glow.shadow_enabled = true
	glow.shadow_blur = 2.0
	glow.light_volumetric_fog_energy = 0.0
	glow.light_specular = 0.12
	add_child(glow)

func _heat(to: float) -> void:
	fire.set_heat(to)
	for p: Node3D in fire.pieces: # his logs burn, not the branches of a camp fire
		p.hide()
	fire.smoke_mat.set_shader_parameter("amount", 1.0 * smoothstep(0.0, 0.1, to)) # against the sky by day
	room.w.ground_mat.set_shader_parameter("fire_heat", smoothstep(0.1, 1.0, room.w.fire.used))

## How much of its warmth reaches this place, from 0 to 1. The walls hold it in, so it warms the whole room.
func warmth(at: Vector3) -> float:
	var p := to_local(at)
	if absf(p.x) > room.X or absf(p.z) > room.Z or p.y < -0.5 or p.y > 2.5:
		return 0.0
	return fire.heat * lerpf(1.0, 0.7, smoothstep(WARM - 1.5, WARM + 1.0, p.distance_to(front)))

# ---------- what he does

func ready_for(p: CharacterBody3D) -> bool:
	if not room.holds(p.global_position) or state != OUT or p.held or p.rolling > 0.0 or p.crouched or not holds.has(MATCH):
		return false
	var at := to_local(p.global_position)
	if absf(at.y - room.FLOOR) > 0.4 or Vector2(at.x - front.x, at.z - front.z).length() > 1.7 or at.z > front.z:
		return false
	return (-p.cam.global_basis.z).dot((to_global(front) - p.cam.global_position).normalized()) > 0.86

func words(_p: CharacterBody3D) -> String:
	return "Light the stove"

func use(p: CharacterBody3D) -> void:
	man = p
	state = LIGHTS
	clock = 0.0
	done = {}
	p.held = true
	p.velocity = Vector3.ZERO
	p._crouch(true)
	p.lying = KNEELS # slower than he crouches
	char_.albedo_color.a = 0.0
	for k in 2: # new wood, if it has burned before
		logs[k].transform = lie[k][0]
		logs[k].show()
	stick.transform = _lies()
	stick.show()
	_plan(to_local(p.global_position), p.rotation.y, p.cam.rotation.x)

func _grip(x: Vector3, y: Vector3, at: Vector3) -> Transform3D:
	y = y.normalized()
	x = (x - y * x.dot(y)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)

func _plan(from: Vector3, yaw: float, pitch: float) -> void:
	var s := Vector3(1.14, 0, 0.44)
	var ahead := yaw + angle_difference(yaw, atan2(-(front.x - s.x), -(front.z - s.z)))
	var pile := ahead + 1.02 # to his left
	looks = [[0.0, from, yaw, pitch], [1.0, s, ahead, -0.42], [2.30, s, ahead, -0.42]]
	keys = []
	var key := func(t: float, where: Callable, how: Array) -> void: keys.append([t, where, how])
	var bar: Array = holds[BAR][1]
	var wood: Array = holds[LOG][1]
	var pinch: Array = holds[MATCH][1]
	var on_bar := func(away: float, most := INF) -> Callable: return func() -> Transform3D:
		var g := Transform3D(Basis(Vector3.UP, -minf(angle, most)), door.position) * _grip(Vector3(-0.35, -0.25, -1), Vector3.UP, handle())
		return Transform3D(g.basis, g.origin + g.basis.x * away) * (holds[BAR][0] as Transform3D).affine_inverse()
	key.call(0.55, _low, open)
	key.call(1.20, on_bar.call(0.07), open)
	key.call(1.50, on_bar.call(0.0), bar)
	key.call(1.97, on_bar.call(0.0), bar) # it swings
	key.call(2.20, on_bar.call(0.08, LETS_GO), open)
	var t := 2.35
	for k in 2:
		var a: Transform3D = lie[k][0]
		var b: Transform3D = lie[k][1]
		var from_pile := _grip(Vector3(-0.35, 0.80, 0.60), Vector3.RIGHT, a.origin)
		var in_fire := _grip(Vector3(-0.55, 0.45, 0), Vector3.BACK, b.origin)
		var h: Transform3D = (holds[LOG][0] as Transform3D).affine_inverse()
		var at := func(g: Transform3D, move: Vector3) -> Callable: return func() -> Transform3D: return Transform3D(g.basis, g.origin + move) * h
		looks.append([t + 0.65, s, pile, -0.62])
		looks.append([t + 1.05, s, pile, -0.62])
		looks.append([t + 1.80, s, ahead, -0.46])
		looks.append([t + 2.60, s, ahead, -0.46])
		looks.append([t + 2.92, s + (front - s).normalized() * Vector3(1, 0, 1) * 0.09, ahead, -0.46]) # he leans on it
		key.call(t + 0.62, at.call(from_pile, from_pile.basis.x * 0.07 - Vector3(0.05, 0, 0)), open)
		key.call(t + 0.92, at.call(from_pile, Vector3.ZERO), wood)
		key.call(t + 1.15, at.call(from_pile, Vector3(-0.10, 0.13, 0.02)), wood)
		key.call(t + 1.72, at.call(in_fire, REST + Vector3(front.x - b.origin.x, 0.09, -0.36)), wood)
		key.call(t + 2.14, at.call(in_fire, REST), wood)
		key.call(t + 2.30, at.call(in_fire, REST + in_fire.basis.x * 0.05), open)
		# he pushes the end of it with his palm, and stays outside the iron
		var push := func(z: float) -> Callable: return func() -> Transform3D:
			var turn := _palm()
			return Transform3D(turn, Vector3(b.origin.x - 0.020 * k, b.origin.y + 0.012, front.z + z) - turn * flat)
		key.call(t + 2.54, push.call(b.origin.z - front.z + REST.z - NEAR - 0.03), open)
		key.call(t + 2.62, push.call(b.origin.z - front.z + REST.z - NEAR), open)
		key.call(t + 2.90, push.call(STOPS), open)
		key.call(t + EACH, push.call(-0.15), open)
		t += EACH
		looks.append([t, s, ahead, -0.46])
	# the match: from the box, along the iron, and in
	t += 0.55
	var to_box := atan2(-(BLOCK.x - s.x), -(BLOCK.z - s.z))
	to_box = lerpf(ahead, ahead + angle_difference(ahead, to_box), 0.75)
	looks.append([t, s, to_box, -0.66])
	looks.append([t + 0.40, s, to_box, -0.66])
	looks.append([t + 0.95, s, ahead, -0.46])
	var held := func(g: Callable) -> Callable: return func() -> Transform3D: return (g.call() as Transform3D) * (holds[MATCH][0] as Transform3D).affine_inverse()
	var scrape := func(up: float, off: float) -> Callable: return func() -> Transform3D:
		var y := Vector3(0.30, 0.42, 0.86).normalized()
		return _grip(Vector3(-0.50, -0.45, -0.74), y, front + Vector3(-0.188 + up * 0.10, up, -0.0145 - off) - y * (HEAD + 0.001))
	var above := func() -> Transform3D: return _lies().translated(Vector3(-0.02, 0.05, -0.03))
	var before := func() -> Transform3D: return _grip(Vector3(-0.50, -0.40, -0.76), Vector3(0.30, 0.80, 0.50), front + Vector3(-0.12, -0.02, -0.14))
	var within := func() -> Transform3D: return _grip(Vector3(-0.35, 0.10, -0.94), Vector3(0.42, -0.45, 0.79), front + Vector3(-0.030, -0.028, 0.030))
	var loose := range(open.size()).map(func(b: int) -> Quaternion: return (pinch[b] as Quaternion).slerp(open[b], 0.28))
	key.call(t - 0.02, held.call(above), loose)
	key.call(t + 0.24, held.call(_lies), loose)
	key.call(t + 0.36, held.call(_lies), pinch)
	key.call(t + 0.58, held.call(above), pinch)
	key.call(t + 0.98, held.call(scrape.call(-0.045, 0.004)), pinch)
	key.call(t + 1.06, held.call(scrape.call(-0.045, 0.0)), pinch)
	key.call(t + 1.22, held.call(scrape.call(0.065, 0.0)), pinch)
	key.call(t + 1.48, held.call(before), pinch)
	key.call(t + 1.62, held.call(before), pinch)
	key.call(t + 2.10, held.call(within), pinch)
	key.call(t + 3.00, held.call(within), pinch)
	key.call(t + 3.45, _low, pinch)
	# he watches it catch, and shuts the door
	key.call(t + 5.20, _low, open)
	key.call(t + 5.75, on_bar.call(0.07), open)
	key.call(t + 6.00, on_bar.call(0.0), bar)
	key.call(t + 6.75, on_bar.call(0.0), bar)
	key.call(t + 6.95, on_bar.call(0.07), open)
	key.call(t + 7.45, _low, open)
	var over := s + Vector3(0.20, 0, 0.12)
	looks.append([t + 5.25, s, ahead, -0.46])
	looks.append([t + 5.85, over, ahead, -0.46])
	looks.append([t + 6.1, over, ahead, -0.46])
	looks.append([t + 6.9, s, ahead, -0.44])
	looks.append([t + 7.6, s + Vector3(0, 0, -0.12), ahead, -0.30])
	done.start = t

func _eyes() -> Transform3D:
	return global_transform.affine_inverse() * man.cam.global_transform

## His open hand against something in front of him: the fingers up, and leaning away a little
func _palm() -> Basis:
	var z := Vector3(-0.30, -0.90, -0.32).normalized() # back to the wrist
	var x := (Vector3.FORWARD - z * Vector3.FORWARD.dot(z)).normalized()
	return Basis(x, z.cross(x), z)

func _low() -> Transform3D:
	var flat := Transform3D(global_basis.inverse() * man.global_basis, _eyes().origin)
	return flat * Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.24, -0.66, -0.12))

func _soft(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)

func _once(what: String, at: float) -> bool:
	if clock < at or done.has(what):
		return false
	done[what] = true
	return true

func _process(dt: float) -> void:
	if state == LIGHTS:
		clock += dt
		_act()
	if fire.heat > 0.0 or state == BURNS:
		_burn(dt)

func _act() -> void:
	var t: float = done.start
	# the door
	if clock < t:
		angle = WIDE_OPEN * _soft((clock - 1.50) / 0.95)
	else:
		angle = WIDE_OPEN * (1.0 - _soft((clock - t - 5.95) / 0.80))
	door.rotation.y = -angle
	# he kneels, and looks where his hand goes
	for i in looks.size():
		if clock <= looks[i][0] or i == looks.size() - 1:
			var a: Array = looks[maxi(i - 1, 0)]
			var b: Array = looks[i]
			var u := _soft((clock - a[0]) / maxf(b[0] - a[0], 0.01))
			var at := to_global((a[1] as Vector3).lerp(b[1], u))
			man.global_position.x = at.x
			man.global_position.z = at.z
			man.rotation.y = lerpf(a[2], b[2], u)
			man.cam.rotation.x = lerpf(a[3], b[3], u)
			break
	# his hand
	var h: Transform3D = _low()
	var pose: Array = open
	for i in keys.size():
		if clock <= keys[i][0] or i == keys.size() - 1:
			var a: Array = keys[maxi(i - 1, 0)]
			var b: Array = keys[i]
			var u := smoothstep(0.0, 1.0, (clock - a[0]) / maxf(b[0] - a[0], 0.01)) if i > 0 else 1.0
			var p: Transform3D = a[1].call()
			var q: Transform3D = b[1].call()
			h = Transform3D(Basis(p.basis.get_rotation_quaternion().slerp(q.basis.get_rotation_quaternion(), u)), p.origin.lerp(q.origin, u))
			for k in open.size():
				hand.skel.set_bone_pose_rotation(k, (a[2][k] as Quaternion).slerp(b[2][k], u))
			break
	hand.transform = h
	var there: bool = clock > 0.55 and clock < keys[-1][0] and not (clock > t + 3.45 and clock < t + 5.20)
	hand.visible = there
	sleeve.visible = there
	if there:
		var eye := _eyes().origin
		var facing := global_basis.inverse() * man.global_basis
		sleeve.follow(hand, eye + facing * Vector3(0.21, -0.24, 0.06), facing * Vector3(0.7, -0.75, 0.15))
	# what is in it
	for k in 2:
		var from := 2.35 + EACH * k
		var last: Transform3D = lie[k][1]
		if clock >= from + 0.92 and clock < from + 2.14:
			var g: Transform3D = h * (holds[LOG][0] as Transform3D)
			if not done.has("log%d" % k): # how it lies in his hand stays the same
				done["log%d" % k] = g.affine_inverse() * (lie[k][0] as Transform3D)
			logs[k].transform = g * (done["log%d" % k] as Transform3D)
		elif clock >= from + 2.14 and clock < from + 2.90:
			var z := maxf(REST.z, (h * flat).z + NEAR - last.origin.z) if clock > from + 2.54 else REST.z
			logs[k].transform = logs[k].transform.interpolate_with(Transform3D(last.basis, last.origin + Vector3(0, REST.y, z)), 0.35 if clock < from + 2.5 else 1.0)
		elif clock >= from + 2.90 and clock < from + 3.4: # it slides the last bit, and drops off the lip
			var z := front.z + STOPS + NEAR - last.origin.z
			logs[k].transform = Transform3D(last.basis, last.origin + Vector3(0, REST.y * (1.0 - smoothstep(3.0, 3.10, clock - from)), z * pow(1.0 - clampf((clock - from - 2.90) / 0.22, 0.0, 1.0), 2.0)))
		if _once("up%d" % k, from + 0.90):
			_sound("wood", -4.0, logs[k].position)
		if _once("in%d" % k, from + 3.02):
			_sound("wood", 0.0, front)
	stick.visible = clock < t + 3.40
	if clock >= t + 0.30 and stick.visible:
		stick.transform = h * (holds[MATCH][0] as Transform3D)
		var lit := smoothstep(t + 1.12, t + 1.24, clock) * (1.0 - smoothstep(t + 3.0, t + 3.25, clock))
		var flash := 1.0 + 1.2 * exp(-pow((clock - t - 1.26) / 0.10, 2.0))
		var flame := stick.get_node("flame") as MeshInstance3D
		flame.visible = lit > 0.02
		flame.scale = Vector3.ONE * lit * lerpf(1.0, flash, 0.5)
		flame.global_basis = Basis.from_scale(flame.scale) # it always burns upwards
		(flame.material_override as ShaderMaterial).set_shader_parameter("clock", clock)
		(flame.material_override as ShaderMaterial).set_shader_parameter("power", 0.95 / room.w.env.tonemap_exposure)
		spark.light_energy = 0.7 * lit * flash
	if _once("hinge", 1.55):
		_sound("creak", 5.0, front)
		_sound("metal", 0.0, front)
	if _once("strike", t + 1.08):
		_sound("catch", -8.0, stick.position)
	if _once("caught", t + 2.35):
		fire.lay(0)
		fire.fuel = fire.MOST
		_heat(0.02)
		_sound("catch", -2.0, front)
	if _once("shuts", t + 6.05):
		_sound("creak", 3.0, front)
	if _once("shut", t + 6.72):
		_sound("metal", 4.0, front)
	if _once("rises", keys[-1][0] - 0.35):
		man._crouch(false)
		man.lying = man.TALL - man.EYES
	if clock > keys[-1][0] + 0.75:
		man.lying = 0.0
		hand.hide()
		sleeve.hide()
		man.held = false
		state = BURNS

## The fire grows on the logs, burns, and burns down
func _burn(dt: float) -> void:
	if fire.fuel <= 0.0 and fire.heat <= 0.0:
		return
	fire.clock += dt
	fire.fuel = maxf(0.0, fire.fuel - dt / fire.BRANCH)
	var to: float = fire._most_heat()
	_heat(minf(to, fire.heat + dt / 6.0 * lerpf(0.65, 1.7, fire.heat)) if fire.heat < to else maxf(to, fire.heat - dt * 0.022))
	for f: MeshInstance3D in fire.flames:
		(f.material_override as ShaderMaterial).set_shader_parameter("clock", fire.clock)
		(f.material_override as ShaderMaterial).set_shader_parameter("power", 0.95 / room.w.env.tonemap_exposure)
	for m: ShaderMaterial in fire.hot:
		m.set_shader_parameter("clock", fire.clock)
	char_.albedo_color.a = maxf(char_.albedo_color.a, 0.85 * smoothstep(0.15, 1.0, fire.heat))
	var swell: float = fire.waver.get_noise_1d(fire.clock * 1.3)
	var flutter: float = fire.waver.get_noise_1d(100.0 + fire.clock * 6.5)
	var strong := smoothstep(0.02, 1.0, fire.heat)
	var shows := smoothstep(0.0, 1.2, angle)
	glow.position.z = front.z - lerpf(0.30, 0.12, shows)
	glow.light_energy = 2.4 * strong * (1.0 + swell * 0.24 + flutter * 0.20) * lerpf(0.30, 1.0, shows)
	glow.light_color = Color("ff7a2c").lerp(Color("ff9647"), clampf(strong + swell * 0.4, 0.0, 1.0))
	slots.albedo_color = Color(3.2, 0.95, 0.18) * strong * (1.0 + flutter * 0.35) / room.w.env.tonemap_exposure * 0.6
	if not noise_ and room.w.sound:
		noise_ = room.w.sound._place(2.0, 20.0)
		var s: AudioStreamOggVorbis = load("res://assets/sound/crackle.ogg").duplicate()
		s.loop = true
		noise_.stream = s
		noise_.position = front
		add_child(noise_)
		noise_.play()
	if noise_:
		noise_.volume_linear = maxf(0.001, 0.5 * strong * lerpf(0.55, 1.0, shows))
	if fire.fuel <= 0.0 and fire.heat <= 0.0:
		state = OUT
		stick.transform = _lies()
		stick.show()
		logs[0].hide()
		logs[1].hide()

func _sound(n: String, louder: float, at: Vector3) -> void:
	if room.w.sound:
		room.w.sound.play(n, to_global(at), louder)
