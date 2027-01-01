extends Node3D
## The body of a four-legged wild animal: its coat, its skeleton and every move it can make. What it wants to do is up to
## others (critter.gd, bear.gd): they move this node about, which faces -Z, and set `want`. The rest follows from that.
## The models are made by tools/animals (usage in make.sh), and stand along +Z in metres. Every joint starts unturned.
## Moves: standing and breathing, looking about, walking, trotting, galloping or bounding with each paw set down and left there,
## eating off the ground, sitting up, eating from its hands, washing its face, scratching, shaking, lying down, crouching,
## flicking tail and ears, blinking, climbing a trunk (`cling`), and dying (`fallen`).

const DIR := "res://assets/models/animals/%s.res"
const LEGS := ["front_%s_l", "front_%s_r", "back_%s_l", "back_%s_r"]
const PARTS := ["up", "low", "foot", "paw"]
const WALK := [0.25, 0.75, 0.0, 0.5] # when in its stride each leg begins its step
const TROT := [0.0, 0.5, 0.5, 0.0]
const AMBLE := [0.21, 0.71, 0.0, 0.5] # a bear never trots: it walks faster and faster in the same order, and then canters (Shine 2017)
const GALLOP := [0.58, 0.46, 0.12, 0.0]
const BOUND := [0.50, 0.44, 0.04, 0.0]
# bounds: it only ever hops. sits: how far it tips up, and how much its hips sink, in parts of its leg. tail: how the tail is held
# at rest, running and when it is alarmed, as an angle for its first and last joint (0 straight back, 1.57 up). NAN is as it was made.
# heavy: it moves its weight about as a bear does, and never trots. gallops: how brisk it is when that begins, and when it is one
const KINDS := {
	"bear": {"shells": 18, "heavy": true, "gallops": [1.05, 1.40], "sits": [1.38, 0.06], "tail": [NAN, NAN, NAN], "nods": 0.6, "gloss": 0.55},
	"old_bear": {"shells": 18, "heavy": true, "gallops": [1.05, 1.40], "sits": [1.38, 0.06], "tail": [NAN, NAN, NAN], "nods": 0.6, "gloss": 0.30, "old": 1.0},
	"squirrel": {"shells": 13, "bounds": true, "sits": [0.95, 0.12], "tail": [NAN, [0.5, -0.1], [1.9, 0.7]], "nods": 0.4},
	"chipmunk": {"shells": 12, "bounds": true, "sits": [0.95, 0.10], "tail": [[0.1, 0.5], [1.35, 1.6], [1.2, 1.7]], "nods": 0.4},
	"ermine": {"shells": 12, "bounds": true, "sits": [1.15, 0.0], "tail": [NAN, [0.1, 0.0], [0.5, 0.6]], "nods": 0.6},
	"marmot": {"shells": 13, "sits": [1.10, 0.0], "tail": [NAN, [0.1, 0.1], [0.5, 0.7]], "nods": 0.6},
	"hare": {"shells": 13, "bounds": true, "sits": [0.62, 0.10], "tail": [NAN, NAN, NAN], "nods": 0.5},
	"fox": {"shells": 15, "sits": [0.62, 0.42], "tail": [NAN, [0.0, 0.05], [-0.2, 0.3]], "nods": 1.0},
	"goat": {"shells": 15, "sits": [0.0, 0.0], "tail": [NAN, NAN, NAN], "nods": 1.0},
	"doe": {"shells": 11, "sits": [0.0, 0.0], "tail": [NAN, [1.0, 1.0], [1.3, 1.3]], "nods": 1.0},
	"buck": {"shells": 11, "sits": [0.0, 0.0], "tail": [NAN, [1.0, 1.0], [1.3, 1.3]], "nods": 1.0},
	"elk": {"shells": 12, "sits": [0.0, 0.0], "tail": [NAN, NAN, NAN], "nods": 1.0},
	"cow": {"shells": 11, "sits": [0.0, 0.0], "tail": [NAN, NAN, NAN], "nods": 1.0}}
# how quickly it changes to each, in parts a second
const RATES := {"eat": 2.6, "sit": 4.0, "hands": 6.0, "wash": 5.0, "scratch": 5.0, "crouch": 6.0, "lie": 1.3, "alarm": 6.0, "ears": 8.0, "jaw": 12.0, "shake": 9.0, "lame": 2.0, "low": 5.0}
static var coats := {} # shared by all of a kind: [near, middle, far, hard]
static var shine := 0.0 # the same for all: how dark it is (wildlife.gd)

var kind := ""
var world: Node3D # height(x, z)
var own := false # it has a coat of its own, because it can be wounded
var skel := Skeleton3D.new()
var model := Node3D.new()
var body := MeshInstance3D.new()
var names := {}
var at: Array[Vector3] = [] # where each joint is on the standing animal
var parent: Array[int] = []
var now: Array[Transform3D] = [] # how each has been moved from there
var legs: Array[PackedInt32Array] = []
var spine: PackedInt32Array
var tail: PackedInt32Array
var tail_rest := PackedFloat32Array()
var size := 1.0 # how long its front legs are, in metres
var long := 1.0 # and its body
var grow := 1.0
var graze := 1.4 # to eat off the ground: how far the neck bends, the head on it, and the body
var graze_head := 0.0
var graze_tilt := 0.0
var reaches := PackedFloat32Array()
# what it wants, and how much of that it does already, from 0 to 1
var want := {}
var has := {}
var look := Vector3.INF # a place in the world
var cling := false # it is on a trunk: down is where its feet point
var fallen := 0.0
var falls := 1.0
var clock := randf() * 50.0
var stride := randf()
var much := 0.0 # of the gallop
var air := 0.0 # off the ground, in metres: a leap (set by its mind)
var paws: Array[Vector3] = []
var from: Array[Vector3] = []
var stepping := [0.0, 0.0, 0.0, 0.0]
var paw_to: Array = [null, null] # a front paw is taken there instead, in its own space (bear.gd)
var paw_much := [0.0, 0.0]
var lunge := Vector3.ZERO # the body is thrown this way, in its own space
var twist := 0.0
var rear := 0.0 # tipped up onto its hind legs, in radians
var was := Vector3.ZERO
var going := Vector3.ZERO
var gaze := Vector2.ZERO
var bend := 0.0
var spun := 0.0
var pitch := 0.0
var roll := 0.0
var blink := 2.0
var shut := 0.0
var detail := -1
var idle := 0.0
var heavy := false
var slack := Vector2.ZERO # its fat hangs behind when the body moves: to the side, and up and down
var slacks := Vector2.ZERO
var was_v := Vector3.ZERO
var roof := INF # inside its den it walks on the floor there, and not on the hill above
var asleep := 0.0
var sniff := 0.0 # nose up into the wind
var droop := 0.0 # lying, its head sinks down onto the ground: a hurt elk (stag.gd)
var chest := NAN # its breath when something else times it, from -1, out, to 1, in
var sunk := Vector2(1.72, 1.80) # how far its neck goes down then, and its head up against it
var lids := 0.0 # its eyes fall shut

func _init(k: String, w: Node3D, bigger := 1.0, alone := false) -> void:
	kind = k
	world = w
	grow = bigger
	own = alone

func _ready() -> void:
	var mesh: ArrayMesh = load(DIR % kind)
	heavy = KINDS[kind].get("heavy", false)
	add_child(model)
	model.rotation.y = PI
	model.scale = Vector3.ONE * grow
	model.add_child(skel)
	var skin := Skin.new()
	var bones: Array = mesh.get_meta("bones")
	for i in bones.size():
		var p := Vector3(bones[i][2][0], bones[i][2][1], bones[i][2][2])
		names[bones[i][0]] = i
		skel.add_bone(bones[i][0])
		at.append(p)
		parent.append(int(bones[i][1]))
		now.append(Transform3D.IDENTITY)
		if parent[i] >= 0:
			skel.set_bone_parent(i, parent[i])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, p - (at[parent[i]] if parent[i] >= 0 else Vector3.ZERO)))
		skin.add_bind(i, Transform3D(Basis.IDENTITY, -p))
	skel.reset_bone_poses()
	for l: String in LEGS:
		var q := PackedInt32Array()
		for n: String in PARTS:
			q.append(names[l % n])
		legs.append(q)
	for n: String in ["hips", "belly", "chest", "neck", "neck2", "head"]:
		if names.has(n):
			spine.append(names[n])
	while names.has("tail%d" % (tail.size() + 1)):
		tail.append(names["tail%d" % (tail.size() + 1)])
	for i in tail.size():
		var d := at[tail[i + 1]] - at[tail[i]] if i + 1 < tail.size() else at[tail[i]] - at[tail[maxi(i - 1, 0)]] if i else Vector3.BACK * -1.0
		tail_rest.append(atan2(d.y, -d.z))
	size = at[legs[0][0]].y
	long = at[spine[2]].z - at[spine[0]].z
	for n: String in RATES:
		want[n] = 0.0
		has[n] = 0.0
	body.mesh = mesh
	body.skin = skin
	body.layers = 2 # blood and prints stay on layer 1
	body.extra_cull_margin = size
	skel.add_child(body)
	body.skeleton = NodePath("..")
	_dress()
	_measure()
	land()

# ---------- its coat

func _fur(shells: int, plain := false) -> Material:
	var first: ShaderMaterial
	var last: ShaderMaterial
	for i in shells:
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/beast_fur.gdshader")
		s.set_shader_parameter("layer", 0.0 if shells == 1 else i / float(shells - 1))
		s.set_shader_parameter("longest", body.mesh.get_meta("fur"))
		s.set_shader_parameter("fine", body.mesh.get_meta("fine"))
		s.set_shader_parameter("plain", plain)
		s.set_shader_parameter("rooted", body.mesh.get_meta("rooted", 0) > 0)
		s.set_shader_parameter("gloss", KINDS[kind].get("gloss", 0.0))
		s.set_shader_parameter("old", KINDS[kind].get("old", 0.0))
		if last:
			last.next_pass = s
		else:
			first = s
		last = s
	return first

func _dress() -> void:
	var key := kind if not own else "%s %d" % [kind, get_instance_id()]
	if not coats.has(key):
		var hard := ShaderMaterial.new()
		hard.shader = load("res://shaders/beast_hard.gdshader")
		hard.set_shader_parameter("slit", 1.0 if kind == "goat" else 0.0)
		var many: int = KINDS[kind].shells
		coats[key] = [_fur(many), _fur(6), _fur(1, true), hard]
	set_meta("coat", key)
	body.set_surface_override_material(1, coats[key][3])
	_detail(0)

func _exit_tree() -> void:
	if own:
		coats.erase(get_meta("coat"))

## Every layer of its own coat, to set something on (wounds)
func fur() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for k in 3:
		var m: ShaderMaterial = coats[get_meta("coat")][k]
		while m:
			out.append(m)
			m = m.next_pass
	return out

func _detail(d: int) -> void:
	if d != detail:
		detail = d
		body.set_surface_override_material(0, coats[get_meta("coat")][d])

## Fewer layers of hair further away, where they could not be told apart
func _far(dist: float) -> void:
	var near := (size + long) * grow
	_detail(0 if dist < near * 9.0 + 1.2 else 1 if dist < near * 22.0 + 2.0 else 2)

# ---------- what it can reach

func _measure() -> void:
	# neck and head point down to the ground, and the shoulders sink until the nose is on it
	var foot := at[spine[3]]
	var top := at[spine[-1]]
	var tip := Vector3(0, body.mesh.get_meta("nose")[1], body.mesh.get_meta("nose")[2])
	graze = atan2(top.y - foot.y, top.z - foot.z) + (0.95 if size > 0.3 else 0.75)
	graze_head = atan2(tip.y - top.y, tip.z - top.z) + 1.25 - graze
	while graze_tilt < 0.65 and _nose(tip).y > size * 0.05:
		graze_tilt += 0.02
	for l in legs:
		reaches.append(at[l[0]].distance_to(at[l[1]]) + at[l[1]].distance_to(at[l[2]]))

func _nose(tip: Vector3) -> Vector3:
	var m := _graze_body(1.0)
	var necks := spine.size() - 4
	for i in range(3, 3 + necks):
		m = m * _about(at[spine[i]], Vector3.RIGHT, graze / necks)
	return m * _about(at[spine[-1]], Vector3.RIGHT, graze_head) * tip

func _graze_body(k: float) -> Transform3D:
	return _about(at[spine[0]], Vector3.RIGHT, k * graze_tilt)

# ---------- how it moves

func _about(p: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis, angle)
	return Transform3D(b, p - b * p)

func _put(i: int, m: Transform3D) -> void:
	now[i] = m

func _to(a: float, b: float, rate: float, dt: float) -> float:
	return lerpf(a, b, 1.0 - exp(-dt * rate))

func _ground(x: float, z: float) -> float:
	return minf(world.height(x, z), roof)

func _down(p: Vector3) -> Vector3:
	if cling:
		var up := global_basis.y.normalized()
		return p - up * (p - global_position).dot(up)
	return Vector3(p.x, _ground(p.x, p.z) + air, p.z)

func _home(i: int) -> Vector3:
	return _down(model.global_transform * (at[legs[i][3]] * Vector3(1, 0, 1)))

## Its paws are put where it stands, without a step: it has just been set down here
func land() -> void:
	was = global_position
	going = Vector3.ZERO
	spun = global_rotation.y
	paws.clear()
	from.clear()
	for i in 4:
		paws.append(_home(i))
		from.append(paws[i])
		stepping[i] = 0.0
	_pose(0.0)

## Called by its mind, and less often when it is far off (wildlife.gd)
func live(dt: float, dist := 0.0) -> void:
	if dt <= 0.0:
		return
	_far(dist)
	clock += dt
	var moved := (global_position - was) / dt
	if not cling:
		moved.y = 0.0
	was = global_position
	if moved.length() > 25.0:
		land()
		return
	going = going.lerp(moved, 1.0 - exp(-dt * 16.0))
	for n: String in RATES:
		has[n] = move_toward(has[n], want[n], RATES[n] * dt)
	blink -= dt
	if blink < 0.0:
		blink = randf_range(2.0, 7.0)
	shut = 1.0 if blink < 0.12 or fallen > 0.6 or asleep > 0.5 else lids
	if detail == 0 and own:
		coats[get_meta("coat")][3].set_shader_parameter("lid", shut)
	var turning := wrapf(global_rotation.y - spun, -PI, PI) / dt if not cling else 0.0
	spun = global_rotation.y
	bend = _to(bend, clampf(turning * 0.10, -0.38, 0.38) + gaze.x * 0.08, 7.0, dt)
	var want_gaze := Vector2.ZERO
	if look != Vector3.INF and fallen <= 0.0:
		var eye := model.global_transform.affine_inverse() * look - at[spine[-1]]
		want_gaze = Vector2(clampf(atan2(eye.x, eye.z), -1.35, 1.35), clampf(atan2(eye.y, Vector2(eye.x, eye.z).length()), -0.7, 0.7))
	gaze = gaze.lerp(want_gaze, 1.0 - exp(-dt * 6.0))
	if fallen <= 0.0:
		_walk(dt)
	_pose(dt)

## Each paw stands where it was put until its turn comes. Then it is carried ahead of where the body will be, and set down.
func _walk(dt: float) -> void:
	var v := going.length()
	var leg := size * grow
	var brisk := v / sqrt(9.8 * leg)
	var hops: bool = KINDS[kind].get("bounds", false)
	var trots := smoothstep(0.50, 0.85, brisk)
	var gallops: Array = KINDS[kind].get("gallops", [1.35, 1.75])
	var quick: Array = AMBLE if heavy else TROT
	var fast := smoothstep(0.15, 0.45, brisk) if hops else smoothstep(gallops[0], gallops[1], brisk)
	much = move_toward(much, fast, dt * (8.0 if hops else 3.5))
	var step := 1.05 * leg + 1.28 * sqrt(leg / 9.8) * v # metres in one stride
	if hops:
		step *= 1.25
	var takes := clampf(step / maxf(v, 0.02), 0.07 + 0.30 * leg, 2.6 * sqrt(leg) + 0.2)
	var up := lerpf(lerpf(0.36, 0.48, trots), 0.70, much)
	stride = fmod(stride + dt / takes, 1.0)
	var slow := v < 0.08 * sqrt(leg) + 0.02
	var free: bool = has.sit > 0.3 or rear > 0.15
	for i in 4:
		if free and i < 2:
			paws[i] = _down(model.global_transform * now[legs[i][3]] * at[legs[i][3]])
			from[i] = paws[i]
			stepping[i] = 0.0
			continue
		var pace: float = lerpf(WALK[i], quick[i] + (1.0 if absf(quick[i] - WALK[i]) > 0.5 else 0.0), trots)
		if much > 0.5:
			pace = BOUND[i] if hops else GALLOP[i]
		var home := _home(i)
		var far := (paws[i] - home).length()
		if stepping[i] <= 0.0:
			var due := fmod(stride - pace + 2.0, 1.0) < 0.14 and not slow and far > 0.05 * leg
			var late := far > leg * (0.16 if slow else 0.70 + 0.12 * brisk + 0.6 * much)
			if (due or late) and (much > 0.5 or stepping[i ^ 1] <= 0.0 or far > leg * 1.4):
				from[i] = paws[i]
				stepping[i] = 0.0001
			else:
				continue
		stepping[i] += dt / (up * takes if not slow else 0.10 + 0.24 * sqrt(leg))
		var t: float = minf(stepping[i], 1.0)
		var to := _down(home + going * ((1.0 - t) * up * takes + (1.0 - up) * takes * 0.48))
		var e := t * t * (3.0 - 2.0 * t)
		paws[i] = from[i].lerp(to, e)
		var lift := sin(PI * pow(t, 0.8)) * leg * (0.10 + 0.05 * minf(brisk, 2.0) + 0.10 * much)
		if cling:
			paws[i] += global_basis.y.normalized() * lift
		else:
			paws[i].y = maxf(lerpf(from[i].y, to.y, e), _down(paws[i]).y) + lift
		if heavy and not cling: # it swings round the leg that stands
			paws[i] += model.global_basis.x.normalized() * signf(at[legs[i][3]].x) * sin(PI * t) * leg * (0.09 if i < 2 else 0.05) * (1.0 - much)
		if t >= 1.0:
			stepping[i] = 0.0
			paws[i] = to

func _pose(dt: float) -> void:
	var into := model.global_transform.affine_inverse()
	var v := going.length()
	var leg := size * grow
	var brisk := v / sqrt(9.8 * leg)
	# the slope it stands on
	var ahead := 0.0
	var behind := 0.0
	var side := 0.0
	if not cling and fallen <= 0.0:
		var half := long * grow * 0.5
		var f := -global_basis.z * half
		var r := global_basis.x * size * grow * 0.3
		var p := global_position
		ahead = _ground(p.x + f.x, p.z + f.z) - p.y
		behind = _ground(p.x - f.x, p.z - f.z) - p.y
		side = (_ground(p.x + r.x, p.z + r.z) - _ground(p.x - r.x, p.z - r.z)) / (size * grow * 0.6)
		if air > 0.0:
			ahead = 0.0
			behind = 0.0
			side = 0.0
	var steep := clampf(atan2(ahead - behind, long * grow), -0.8, 0.8)
	pitch = _to(pitch, steep, 8.0, dt) if dt > 0.0 else steep
	roll = _to(roll, clampf(side * 0.35, -0.25, 0.25), 6.0, dt)
	var level := (ahead + behind) * 0.5 / grow
	var how: Dictionary = KINDS[kind]
	var up: float = smoothstep(0.0, 1.0, has.sit) * how.sits[0] + rear
	var drop: float = smoothstep(0.0, 1.0, has.sit) * how.sits[1] * size
	var eats: float = smoothstep(0.0, 1.0, has.eat) * (1.0 - clampf(up, 0.0, 1.0))
	var lies: float = smoothstep(0.0, 1.0, has.lie)
	var alarm: float = has.alarm
	var lame: float = has.lame
	var hurry := clampf(brisk, 0.0, 1.5)
	var breath := sin(clock * lerpf(2.2, 6.0, clampf(alarm + lame, 0.0, 1.0)) / sqrt(maxf(size, 0.08)) * 0.75)
	breath = lerpf(breath, sin(clock * 1.15) * 3.2, asleep) # slow and deep
	if not is_nan(chest):
		breath = chest * 2.2
	# walking it bobs twice in a stride, galloping it rocks once
	var bob := sin(stride * TAU * 2.0) * minf(hurry, 0.8) * 0.018 * size * (1.0 - much)
	var ph := stride * TAU
	var rock := sin(ph - 0.63) * 0.17 * much * minf(hurry + 0.2, 1.0)
	var flex := cos(ph - 6.1) * (0.24 if how.get("bounds", false) else 0.15) * much * minf(hurry + 0.2, 1.0)
	bob += (0.05 + 0.07 * cos(2.0 * (ph - 2.3))) * size * much * minf(hurry, 1.0) * (1.6 if how.get("bounds", false) else 1.0)
	if heavy and dt > 0.0:
		var push := global_basis.inverse() * (going - was_v) / dt
		was_v = going
		var pull := Vector2(clampf(-push.x * 0.02 - bend * 0.5 - cos(ph) * 0.35 * minf(hurry, 0.8), -1.0, 1.0), clampf(-cos(stride * TAU * 2.0) * 0.5 * minf(hurry, 1.0), -1.0, 1.0))
		slacks += (pull * 90.0 - slack * 90.0 - slacks * 9.0) * minf(dt, 0.03)
		slack = (slack + slacks * minf(dt, 0.03)).limit_length(1.6)
		sniff = move_toward(sniff, float(want.get("sniff", 0.0)), dt * 2.0)
	var limp := 0.0
	if lame > 0.0 and not heavy: # it throws its head up while the lame leg stands, and sinks onto the good one
		limp = lame * cos(stride * TAU - 5.84) * minf(hurry * 4.0, 1.0) * (1.0 - much)
		bob += 0.035 * size * limp
	var amble := minf(hurry, 0.7) / 0.7 * (1.0 - much) if heavy else 0.0
	var rests := (1.0 - minf(hurry * 4.0, 1.0)) * (1.0 - clampf(alarm + lies, 0.0, 1.0)) if heavy else 0.0
	var sink: float = (0.34 * has.crouch + 0.08 * lame * (1.0 - lies) + 0.62 * lies + 0.05 * droop) * size + drop
	var hips := spine[0]
	var cog := Transform3D(Basis.IDENTITY, Vector3(0, level - sink + bob, 0) + lunge)
	if heavy: # its weight goes over to the side that stands, and its hips and shoulders roll with it
		cog.origin.x += (sin(ph + 0.5) * 0.045 * amble + sin(clock * 0.43) * 0.022 * rests + sin(clock * 0.9) * 0.05 * clampf(up, 0.0, 1.0)) * size
		cog = cog * _about(at[hips], Vector3.UP, sin(ph + 0.9) * 0.075 * amble) * _about(at[hips], Vector3.BACK, sin(ph + 0.5) * 0.055 * amble + sin(clock * 0.43) * 0.02 * rests)
	cog = cog * _about(Vector3(0, at[hips].y, 0.0), Vector3.RIGHT, -pitch - rock)
	cog = cog * _about(at[hips], Vector3.RIGHT, -up * 0.62 + 0.06 * float(has.crouch))
	cog = cog * _about(Vector3(0, size, 0), Vector3.BACK, -roll + sin(ph) * 0.020 * minf(hurry, 1.0) * (1.0 - much))
	cog = cog * _graze_body(eats)
	if droop > 0.0: # its weight goes over to one side
		cog = cog * _about(Vector3(0, size * 0.62, 0), Vector3.BACK, -0.16 * droop)
	cog = cog * _about(at[spine[1]], Vector3.RIGHT, -flex)
	var shake: float = has.shake
	if shake > 0.0:
		cog = cog * _about(Vector3(0, at[hips].y, 0), Vector3.BACK, sin(clock * 38.0) * 0.10 * shake)
	var over := smoothstep(0.0, 1.0, fallen)
	var kneels := 0.0
	if fallen > 0.0 and heavy: # the front legs give way first, then it goes over, and its weight settles
		over = pow(smoothstep(0.22, 0.86, fallen), 1.6) + sin(clampf((fallen - 0.84) / 0.16, 0.0, 1.0) * PI) * -0.035
		kneels = smoothstep(0.0, 0.30, fallen) * (1.0 - smoothstep(0.45, 0.85, fallen))
		cog = cog * _about(at[hips], Vector3.RIGHT, 0.42 * kneels)
		cog.origin.y -= 0.16 * size * kneels
	if fallen > 0.0:
		var wide := absf(at[legs[0][0]].x) * 1.25
		cog = Transform3D(Basis(Vector3.BACK, falls * 1.42 * over), Vector3(-falls * size * 0.55 * over, lerpf(0.0, wide, over), 0)) * _about(at[hips], Vector3.RIGHT, 0.0) * Transform3D(Basis.IDENTITY, Vector3(0, -size * 0.92 * over, 0)) * cog
	_put(hips, cog)
	var sways := sin(ph + 0.9) * 0.075 * amble
	var m := cog * _about(at[spine[1]], Vector3.UP, bend * 0.5 + twist * 0.3 - sways * 0.9) * _about(at[spine[1]], Vector3.BACK, slack.x * 0.07 * float(heavy) * (1.0 - over)) * _about(at[spine[1]], Vector3.RIGHT, flex - up * 0.20 - 0.008 * breath)
	_put(spine[1], m)
	m = m * _about(at[spine[2]], Vector3.BACK, (-slack.x * 0.07 * float(heavy) - sin(ph + 0.5) * 0.105 * amble) * (1.0 - over)) * _about(at[spine[2]], Vector3.UP, bend * 0.5 + twist * 0.7 - sways * 0.9) * _about(at[spine[2]], Vector3.RIGHT, flex * 0.8 - up * 0.18 - 0.012 * breath)
	if shake > 0.0:
		m = m * _about(at[spine[2]], Vector3.BACK, sin(clock * 38.0 + 1.2) * 0.16 * shake)
	_put(spine[2], m)
	var chest := m
	# the neck and the head: down to eat, level again when the body tips up, and nodding as it walks
	var necks := spine.size() - 4
	var nod: float = sin(ph * 2.0 + 0.6) * 0.035 * how.nods * minf(hurry, 1.0) * (1.0 - much) + rock * 0.7 + pitch * 0.55
	var level_head := up * 0.90
	var low: float = has.low
	var wash: float = has.wash
	var free_gaze := 1.0 - eats
	var hangs := 0.0
	var swings := 0.0
	if heavy: # it carries its head low and lets it swing, and lifts its nose to smell
		hangs = 0.42 * amble * (1.0 - low) + 0.10 * much - sniff * 0.42 * (1.0 - clampf(up, 0.0, 1.0)) + 0.55 * smoothstep(0.55, 1.0, fallen) - 0.30 * kneels
		swings = sin(ph + 0.2) * 0.10 * amble + sin(clock * 0.37) * 0.12 * rests * free_gaze + sways * 0.9
	for i in range(3, 3 + necks):
		var part := 1.0 / necks
		m = m * _about(at[spine[i]], Vector3.UP, gaze.x * 0.50 * part * free_gaze + swings * part)
		m = m * _about(at[spine[i]], Vector3.RIGHT, (graze * eats + level_head * 0.5 + 0.55 * low + 0.42 * asleep + sunk.x * droop + hangs + nod - 0.20 * limp - gaze.y * 0.35 * free_gaze + 0.25 * wash - alarm * 0.10 * float(size > 0.3)) * part)
		_put(spine[i], m)
	var h := spine[-1]
	var bite := (sin(clock * 9.0) * 0.045 + maxf(0.0, sin(clock * 0.9)) * -0.05) * eats + sin(clock * 21.0) * 0.03 * float(has.hands) * (1.0 - wash)
	m = m * _about(at[h], Vector3.UP, gaze.x * 0.42 * free_gaze + sin(clock * 1.3) * 0.05 * eats)
	m = m * _about(at[h], Vector3.RIGHT, graze_head * eats + level_head * 0.5 - 0.42 * low - sunk.y * droop - 0.30 * asleep - gaze.y * 0.55 * free_gaze - 0.30 * float(has.jaw) + bite + 0.35 * wash + sin(clock * 13.0) * 0.10 * wash - hangs * 0.62 + sin(clock * 7.5) * 0.045 * sniff)
	m = m * _about(at[h], Vector3.BACK, sin(clock * 0.6) * 0.03 + sin(clock * 6.5) * 0.14 * wash + sin(clock * 38.0 + 2.4) * 0.28 * shake + float(has.scratch) * 0.35)
	if droop > 0.0:
		m = m * _about(at[h], Vector3.BACK, -0.30 * droop)
	_put(h, m)
	if names.has("jaw"):
		_put(names.jaw, m * _about(at[names.jaw], Vector3.RIGHT, 0.72 * float(has.jaw)))
	_ears(m, alarm, lame)
	_tail(cog, up, alarm, dt)
	for i in 4:
		_leg(i, chest if i < 2 else cog, into, m, lame if i == 0 else 0.0, lies)
	for i in now.size():
		var k := parent[i]
		var g := now[i] * Transform3D(Basis.IDENTITY, at[i])
		var l := (now[k] * Transform3D(Basis.IDENTITY, at[k])).affine_inverse() * g if k >= 0 else g
		skel.set_bone_pose_position(i, l.origin)
		skel.set_bone_pose_rotation(i, l.basis.get_rotation_quaternion())

func _ears(head: Transform3D, alarm: float, lame: float) -> void:
	var two := names.has("ear1_l")
	for s: float in [1.0, -1.0]:
		var i: int = names[("ear1_%s" if two else "ear_%s") % ("l" if s > 0.0 else "r")]
		var back: float = has.ears * 0.9 + lame * 0.3 + (much * 0.75 if two else much * 0.35) - alarm * 0.15
		var flick := maxf(0.0, sin(clock * 0.83 + s * 1.7) - 0.94) * 7.0 + maxf(0.0, sin(clock * 0.51 + s) - 0.96) * 9.0
		var turns := (sin(clock * 0.31 + s) * 0.25 + flick) * (1.0 - clampf(back, 0.0, 1.0))
		var e := head * _about(at[i], Vector3.RIGHT, -back) * _about(at[i], Vector3.UP, s * turns * 0.6) * _about(at[i], Vector3.BACK, -s * (back * 0.35 + flick * 0.3))
		_put(i, e)
		if two:
			var j: int = names["ear2_%s" % ("l" if s > 0.0 else "r")]
			_put(j, e * _about(at[j], Vector3.RIGHT, -back * 0.3 - 0.10))

func _tail(cog: Transform3D, up: float, alarm: float, _dt: float) -> void:
	var n := tail.size()
	var ways: Array = KINDS[kind].tail
	var runs := maxf(much, smoothstep(0.5, 1.0, going.length() / sqrt(9.8 * size * grow)))
	var m := cog
	var turned := 0.0
	for i in n:
		var a := tail_rest[i]
		var part := i / maxf(n - 1.0, 1.0)
		for k: Array in [[0, 1.0], [1, runs], [2, alarm * (1.0 - runs * 0.6)]]:
			if ways[k[0]] is Array:
				a = lerpf(a, lerpf(ways[k[0]][0], ways[k[0]][1], part), k[1])
		# sitting up, the tail stays on the ground or along the back
		a += up * 0.62
		if kind in ["squirrel", "chipmunk"]:
			a += sin(clock * 11.0 - i * 0.7) * 0.22 * alarm * smoothstep(-0.2, 0.4, sin(clock * 1.9))
		a += sin(clock * 1.5 - i * 0.6) * 0.04 - has.lame * 0.25
		var t := a - tail_rest[i]
		m = m * _about(at[tail[i]], Vector3.RIGHT, t - turned) * _about(at[tail[i]], Vector3.UP, (sin(clock * 1.1 - i * 0.55) * 0.05 - bend * 0.35 + (sin(stride * TAU - i * 0.8) * 0.06 * runs)))
		turned = t
		_put(tail[i], m)

## Two bones reach for the joint above the paw, and the paw stays on the ground
func _leg(i: int, holds: Transform3D, into: Transform3D, head: Transform3D, lame: float, lies: float) -> void:
	var l := legs[i]
	var a := at[l[0]]
	var b := at[l[1]]
	var c := at[l[2]]
	var p := at[l[3]]
	var t: float = stepping[i]
	var paw := into * paws[i] + (Vector3(0, p.y, 0) if not cling else Vector3(0, p.y, 0))
	paw.y += lame * size * (0.10 if t <= 0.0 else 0.06)
	var s := signf(p.x)
	var tips := 0.0
	if i < 2:
		var held := maxf(has.hands, has.wash)
		var sits: float = smoothstep(0.15, 0.7, has.sit * float(KINDS[kind].sits[0] > 0.8)) + smoothstep(0.2, 0.6, rear)
		if sits > 0.0 or held > 0.0:
			# hanging in front of the chest, or at the mouth
			var hang := holds * (a + Vector3(-s * a.x * 0.25, -size * 0.42, size * 0.30))
			var nose := head * (at[spine[-1]] + Vector3(s * absf(a.x) * 0.28, -size * 0.24, size * 0.42))
			if has.wash > 0.0:
				nose = nose.lerp(head * (at[spine[-1]] + Vector3(s * absf(a.x) * 0.55, size * (0.05 + 0.22 * sin(clock * 13.0)), size * (0.20 - 0.16 * sin(clock * 13.0)))), has.wash)
			else:
				nose.y += sin(clock * 21.0) * size * 0.012
			paw = paw.lerp(hang.lerp(nose, held), clampf(maxf(sits, held), 0.0, 1.0))
			tips = -0.9 * clampf(maxf(sits, held), 0.0, 1.0)
		if paw_to[i] != null and paw_much[i] > 0.0:
			paw = paw.lerp(paw_to[i], paw_much[i])
			tips = lerpf(tips, -0.5, paw_much[i])
	elif i == 2 and has.scratch > 0.0:
		var ear := head * (at[spine[-1]] + Vector3(s * absf(a.x) * 0.5, size * 0.05, -size * 0.05))
		paw = paw.lerp(ear + Vector3(0, sin(clock * 42.0) * size * 0.06, sin(clock * 42.0) * size * 0.05), has.scratch)
		tips = -0.6 * float(has.scratch)
	if lies > 0.0 and fallen <= 0.0: # folded under it
		paw = paw.lerp(Vector3(a.x * 1.1, p.y, a.z + size * (0.28 if i < 2 else 0.35)), lies)
	if fallen > 0.0: # it no longer stands on them
		var loose := holds * (p + Vector3(-p.x * 0.35, size * 0.10, size * (0.30 if i < 2 else -0.05) + size * 0.10 * s))
		paw = paw.lerp(loose, smoothstep(0.0, 0.7, fallen))
	var hip := holds * a
	var fold := sin(PI * clampf(t * 1.1, 0.0, 1.0)) if t > 0.0 else 0.0
	var reach := (paw.z - hip.z - (p.z - a.z)) / size
	var tip := (-reach * 0.35 + fold * (1.05 if i < 2 else 0.5) + lame * 0.7 + tips) if i < 2 else (-reach * 0.30 + fold * 0.5 + tips)
	if lies > 0.0:
		tip = lerpf(tip, 1.5 if i < 2 else -0.9, lies)
	var down := Basis(Vector3.RIGHT, tip) * (p - c)
	var ankle := paw - down
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var far := ankle - hip
	var most := (l1 + l2) * 0.988
	if far.length() > most:
		ankle = hip + far.normalized() * most
		down = (paw - ankle).normalized() * down.length()
		far = ankle - hip
	elif far.length() < absf(l1 - l2) * 1.15:
		ankle = hip + far.normalized() * absf(l1 - l2) * 1.15
		far = ankle - hip
	var d := maxf(far.length(), 0.0001)
	var way := far / d
	var pole := holds.basis * (Vector3(0, 0, -1.0 if i < 2 else 1.0) + Vector3(s * 0.25, 0, 0) * float(i < 2))
	pole = (pole - way * pole.dot(way)).normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var knee := hip + way * along + pole * sqrt(maxf(0.0, l1 * l1 - along * along))
	_bone(l[0], a, b, hip, knee)
	_bone(l[1], b, c, knee, ankle)
	_bone(l[2], c, p, ankle, ankle + down)
	if heavy and lies <= 0.0 and fallen < 0.5:
		# flat feet: the heel lifts first, and comes down first. The paws point a little inwards
		var roll_foot := sin(PI * smoothstep(0.0, 0.55, t)) * (0.95 if i < 2 else 0.85) - sin(PI * smoothstep(0.50, 1.0, t)) * 0.38 if t > 0.0 else 0.0
		var free_foot := clampf(maxf(float(has.sit), rear * 1.5), 0.0, 1.0) if i < 2 else 0.0
		var flat := Basis(Vector3.UP, -s * (0.20 if i < 2 else 0.02)) * Basis(Vector3.RIGHT, roll_foot + lame * 0.4 * float(t <= 0.0) - (pitch * 0.8 if t <= 0.0 else 0.0) + (tips * -0.9 if i < 2 else 0.0))
		if i < 2 and free_foot > 0.0:
			flat = flat.slerp(holds.basis.orthonormalized() * Basis(Vector3.RIGHT, 0.9), free_foot * 0.45)
		_put(l[3], Transform3D(flat, ankle + down - flat * p))
		return
	var foot := (holds.basis if fallen > 0.5 else Basis.IDENTITY) * Basis(Vector3.RIGHT, fold * (0.8 if i < 2 else 0.6) + lame * 0.4 * float(t <= 0.0) - (pitch * 0.8 if t <= 0.0 else 0.0) + (tips * -0.9 if i < 2 else 0.0))
	_put(l[3], Transform3D(foot, ankle + down - foot * p))

func _bone(i: int, a: Vector3, b: Vector3, to_a: Vector3, to_b: Vector3) -> void:
	var turn := Basis(Quaternion((b - a).normalized(), (to_b - to_a).normalized()))
	_put(i, Transform3D(turn, to_a - turn * a))

## Where a joint is now, in the world
func thrown() -> Vector3: # how far `lunge` has moved the body, in the world
	return model.global_basis * lunge

func where(n: String) -> Vector3:
	return model.global_transform * (now[names[n]] * at[names[n]])
