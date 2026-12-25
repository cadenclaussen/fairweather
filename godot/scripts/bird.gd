extends Node3D
## The body of a wild bird, and every move it can make. What it wants to do is up to others (flock.gd): they move this node about,
## which faces -Z and tips with its flight, and set `want`. The models are made by tools/animals/birds.py.
## Moves: standing, looking about in jerks, hopping or walking with its head held still, pecking, preening, shaking and fluffing its
## feathers, stretching up in alarm, calling, crouching to jump; opening its wings, flapping, gliding, banking, braking and landing.

const DIR := "res://assets/models/animals/%s.res"
# beats: wing beats a second, sweep: how far they go. hops: it hops, and does not walk. up: how high its wings are held in a glide
const KINDS := {
	"raven": {"beats": 3.6, "sweep": 0.70, "up": 0.02, "feather": 0.0176, "sit": 0.0},
	"chickadee": {"beats": 12.0, "sweep": 1.00, "up": 0.10, "feather": 0.0044, "hops": true, "sit": 0.0},
	"eagle": {"beats": 2.3, "sweep": 0.58, "up": 0.13, "feather": 0.0272, "sit": -0.18},
	"owl": {"beats": 2.9, "sweep": 0.62, "up": 0.06, "feather": 0.0192, "mottled": 0.7, "sit": 0.0},
	"grouse": {"beats": 9.0, "sweep": 0.85, "up": -0.10, "feather": 0.0112, "mottled": 0.9, "sit": 0.0},
	"goose": {"beats": 3.4, "sweep": 0.62, "up": 0.04, "feather": 0.0272, "sit": 0.0}}
const RATES := {"fly": 5.5, "flap": 3.0, "brake": 3.0, "peck": 7.0, "preen": 4.0, "alarm": 6.0, "fluff": 2.0, "crouch": 9.0, "shake": 8.0, "call": 9.0}
static var coats := {}
var kind := ""
var world: Node3D
var grow := 1.0
var skel := Skeleton3D.new()
var model := Node3D.new()
var body := MeshInstance3D.new()
var names := {}
var at: Array[Vector3] = []
var parent: Array[int] = []
var now: Array[Transform3D] = []
var necks: PackedInt32Array
var size := 1.0 # from its hips to its toes
var level := 0.0 # how far it tips forward to fly
var straight := 0.0 # and its neck
var want := {}
var has := {}
var look := Vector2.ZERO # which way it looks: to the side and up, in radians
var gaze := Vector2.ZERO
var clock := randf() * 60.0
var beat := randf()
var stride := randf()
var was := Vector3.ZERO
var going := 0.0
var stroke := 0.0 # where its wings are, for its sound
var blink := 1.0

func _init(k: String, w: Node3D, bigger := 1.0) -> void:
	kind = k
	world = w
	grow = bigger
	want.flap = 1.0

func _ready() -> void:
	var mesh: ArrayMesh = load(DIR % kind)
	add_child(model)
	model.rotation.y = PI
	model.scale = Vector3.ONE * grow
	model.add_child(skel)
	var skin := Skin.new()
	for b: Array in mesh.get_meta("bones"):
		var p := Vector3(b[2][0], b[2][1], b[2][2])
		var i := at.size()
		names[b[0]] = i
		skel.add_bone(b[0])
		at.append(p)
		parent.append(int(b[1]))
		now.append(Transform3D.IDENTITY)
		if parent[i] >= 0:
			skel.set_bone_parent(i, parent[i])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, p - (at[parent[i]] if parent[i] >= 0 else Vector3.ZERO)))
		skin.add_bind(i, Transform3D(Basis.IDENTITY, -p))
	skel.reset_bone_poses()
	for n: String in ["neck", "neck2"]:
		if names.has(n):
			necks.append(names[n])
	size = at[names.hips].y
	var line := at[names.chest] - (at[names.tail] + at[names.hips]) * 0.5
	level = atan2(line.y, line.z)
	line = at[names.head] - at[necks[0]]
	straight = atan2(line.y, line.z)
	for n: String in RATES:
		want[n] = want.get(n, 0.0)
		has[n] = has.get(n, 0.0)
	body.mesh = mesh
	body.skin = skin
	body.layers = 2
	body.extra_cull_margin = size * 4.0 * grow
	skel.add_child(body)
	body.skeleton = NodePath("..")
	if not coats.has(kind):
		var set_: Array[ShaderMaterial] = []
		var bars: Array = mesh.get_meta("bars", [0, 0, 0, 0]) if mesh.has_meta("bars") else [0, 0, 0, 0]
		for i in 3:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/beast_hard.gdshader" if i == 1 else "res://shaders/plumage.gdshader")
			if i != 1:
				m.set_shader_parameter("open", i == 2)
				m.set_shader_parameter("size", KINDS[kind].feather)
				m.set_shader_parameter("gloss", mesh.get_meta("gloss"))
				m.set_shader_parameter("fluffy", mesh.get_meta("fine"))
				m.set_shader_parameter("mottled", KINDS[kind].get("mottled", 0.0))
				m.set_shader_parameter("bars", Vector4(bars[0], bars[1], bars[2], bars[3]))
			set_.append(m)
		coats[kind] = set_
	for i in 3:
		body.set_surface_override_material(i, coats[kind][i])
	was = global_position
	_pose()

func _about(p: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis, angle)
	return Transform3D(b, p - b * p)

## It has just been set down here: do not take it for a move
func land() -> void:
	was = global_position
	going = 0.0

func live(dt: float, _dist := 0.0) -> void:
	if dt <= 0.0:
		return
	clock += dt
	var v := (global_position - was) / dt
	was = global_position
	if v.length() < 60.0:
		going = lerpf(going, Vector2(v.x, v.z).length(), 1.0 - exp(-dt * 14.0))
	for n: String in RATES:
		has[n] = move_toward(has[n], want[n], RATES[n] * dt)
	# a bird's head jumps from one place to the next
	gaze = gaze.lerp(look, 1.0 - exp(-dt * 22.0))
	beat = fmod(beat + dt * KINDS[kind].beats / sqrt(grow) * lerpf(0.75, 1.15, has.brake), 1.0)
	stride = fmod(stride + dt * going / maxf(size * grow * 1.5, 0.01), 1.0)
	_pose()

func _pose() -> void:
	var how: Dictionary = KINDS[kind]
	var fly: float = smoothstep(0.0, 1.0, has.fly)
	var brake: float = has.brake * fly
	var ground := 1.0 - fly
	var walks := ground * clampf(going / (size * grow * 1.2), 0.0, 1.0)
	var hop: bool = how.get("hops", false)
	var ph := stride * TAU
	var flap: float = has.flap
	# the wings: down is quicker than up, and the hand comes after the arm
	var p := beat + 0.10 * sin(beat * TAU) / TAU
	stroke = sin(p * TAU)
	var amp: float = how.sweep * flap * (1.0 + 0.25 * brake)
	var lift := -cos(p * TAU) * amp * 0.10 * size * fly
	var tipped := level * 0.92 * fly - 0.95 * brake + float(how.sit) * ground
	tipped += (0.55 * float(has.peck) - 0.22 * float(has.alarm) + 0.35 * float(has.crouch)) * ground
	var hips := at[names.hips]
	var bounce := absf(sin(ph * 0.5)) * size * 0.5 * walks if hop else absf(sin(ph)) * size * 0.05 * walks
	var sink := (0.22 * float(has.crouch) + 0.10 * float(has.peck)) * size * ground
	var shake := sin(clock * 70.0) * 0.16 * float(has.shake)
	var cog := Transform3D(Basis.IDENTITY, Vector3(0, lift + bounce - sink, 0)) * _about(hips, Vector3.RIGHT, tipped) * _about(hips, Vector3.BACK, shake)
	var breath := 1.0 + 0.010 * sin(clock * 4.0) + 0.11 * float(has.fluff) + 0.05 * float(has.shake)
	now[names.hips] = cog * _swell(hips, breath)
	now[names.chest] = cog * _swell(at[names.chest], breath)
	# the head stays level, whatever the body does, and still while a step is taken
	var hold := (sin(ph * 2.0) * 0.22 * walks) if not hop else 0.0
	var peck: float = has.peck * ground
	var dip := maxf(0.0, sin(clock * 13.0)) * 0.35 * peck
	var preen: float = has.preen * ground
	var neck_to := (straight - 0.12) * fly - tipped * 0.9 + 0.5 * brake + 1.05 * peck + dip + hold - 0.18 * float(has.alarm) + 0.45 * preen
	var m := cog
	for i in necks:
		m = m * _about(at[i], Vector3.UP, (gaze.x * 0.35 + preen * 1.3) / necks.size()) * _about(at[i], Vector3.RIGHT, neck_to / necks.size())
		now[i] = m
	var h: int = names.head
	var head_to := -(tipped + neck_to) * (1.0 - peck * 0.55) - hold * 0.8 + 0.6 * preen + 0.25 * dip - gaze.y * 0.7 - 0.35 * float(has.call)
	m = m * _about(at[h], Vector3.UP, gaze.x * 0.65 + preen * 1.1) * _about(at[h], Vector3.RIGHT, head_to + sin(clock * 17.0) * 0.10 * preen)
	m = m * _about(at[h], Vector3.BACK, sin(clock * 0.7) * 0.05 + 0.25 * peck * sin(clock * 0.9))
	m.origin += Vector3(0, 0, size * 0.05 * sin(clock * 22.0) * float(has.call))
	now[h] = m
	var tail := cog * _about(at[names.tail], Vector3.RIGHT, -0.30 * tipped * ground + (0.55 * level + 0.06 * cos(p * TAU) * flap) * fly * 0.35 + 0.7 * brake - 0.16 * maxf(0.0, sin(clock * 1.7) - 0.8) * 5.0 * ground)
	now[names.tail] = tail
	var fan := clampf(0.30 * fly + 0.65 * brake + 0.18 * (1.0 - flap) * fly, 0.0, 1.0)
	now[names.fan] = tail * _wide(at[names.fan], fan if fly > 0.05 else 0.0)
	for k: float in [1.0, -1.0]:
		var s := "l" if k > 0.0 else "r"
		_leg(s, k, cog, fly, brake, ph + (PI if k < 0.0 and not hop else 0.0), walks, hop)
		# the wing
		var sh: int = names["arm_" + s]
		var up: float = stroke * amp + how.up + 0.12 * amp + sin(clock * 0.9 + k) * 0.02 + 0.35 * brake
		var back := maxf(0.0, cos(p * TAU)) * flap # drawn in on the way up
		var shut := 1.0 - fly
		var place := cog * at[sh]
		var turn := cog.basis.orthonormalized() * Basis(Vector3.RIGHT, -tipped * 0.98 - 0.10 * stroke * flap - 0.55 * brake)
		var arm := turn * Basis(Vector3.BACK, k * up) * Basis(Vector3.UP, k * (0.22 * back + 1.1 * shut))
		var much := maxf(fly, 0.0) if fly > 0.04 else 0.0
		_wing(sh, arm, place, much)
		var fore_at := place + arm * (at[names["fore_" + s]] - at[sh]) * much
		var fore := arm * Basis(Vector3.BACK, k * (sin((p - 0.06) * TAU) * amp * 0.12)) * Basis(Vector3.UP, -k * (0.35 * back + 1.3 * shut))
		_wing(names["fore_" + s], fore, fore_at, much)
		var hand_at := fore_at + fore * (at[names["hand_" + s]] - at[names["fore_" + s]]) * much
		var hand := fore * Basis(Vector3.BACK, k * (sin((p - 0.13) * TAU) * amp * 0.62 + 0.05 * (1.0 - flap))) * Basis(Vector3.UP, k * (0.55 * back + 1.6 * shut + 0.06))
		_wing(names["hand_" + s], hand, hand_at, much)
	for i in now.size():
		var k := parent[i]
		if k < 0:
			skel.set_bone_pose(i, now[i] * Transform3D(Basis.IDENTITY, at[i]))
		else:
			skel.set_bone_pose(i, (now[k] * Transform3D(Basis.IDENTITY, at[k])).affine_inverse() * now[i] * Transform3D(Basis.IDENTITY, at[i]))

func _swell(p: Vector3, k: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(k, k, k)), p - p * k)

func _wide(p: Vector3, k: float) -> Transform3D:
	var b := Basis.from_scale(Vector3(maxf(k, 0.001), 1.0, 1.0) * (1.0 if k > 0.0 else 0.001))
	return Transform3D(b, p - b * p)

func _wing(i: int, turn: Basis, place: Vector3, much: float) -> void:
	var b := turn * Basis.from_scale(Vector3.ONE * maxf(much, 0.001))
	now[i] = Transform3D(b, place - b * at[i])

## On the ground the feet stay where they are set down; in the air they are drawn up behind, and before landing stretched out ahead
func _leg(s: String, _k: float, cog: Transform3D, fly: float, brake: float, ph: float, walks: float, hop: bool) -> void:
	var a := at[names["leg_up_" + s]]
	var b := at[names["leg_low_" + s]]
	var c := at[names["leg_foot_" + s]]
	var q := fmod(ph / TAU + 1.0, 1.0)
	var foot := c
	var curl := 0.0
	if walks > 0.0:
		var far := size * 0.75 * walks
		var z := lerpf(0.5, -0.5, q / 0.6) if q < 0.6 else lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, (q - 0.6) / 0.4))
		if hop:
			foot.y += absf(sin(ph * 0.5)) * size * 0.45 * walks
		else:
			foot.z += z * far
			foot.y += (sin(PI * (q - 0.6) / 0.4) * size * 0.22 * walks) if q > 0.6 else 0.0
			curl = (sin(PI * (q - 0.6) / 0.4) * 0.9 * walks) if q > 0.6 else 0.0
	var hip := cog * a
	if fly > 0.0:
		var tucked := cog * (a + Vector3(0, -0.10 * size, -0.55 * size)).lerp(a + Vector3(0, -0.45 * size, 0.55 * size), 0.0)
		var out := hip + Vector3(0, -(a.distance_to(b) + b.distance_to(c)) * 0.75, size * 0.42)
		foot = foot.lerp(tucked.lerp(out, brake), fly)
		curl = lerpf(curl, lerpf(2.5, -0.3, brake), fly)
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var way := foot - hip
	var d := clampf(way.length(), absf(l1 - l2) * 1.1 + 0.0001, (l1 + l2) * 0.995)
	way = way.normalized()
	foot = hip + way * d
	var pole := Vector3(0, 0, -1.0)
	pole = (pole - way * pole.dot(way)).normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var knee := hip + way * along + pole * sqrt(maxf(0.0, l1 * l1 - along * along))
	_bone(names["leg_up_" + s], a, b, hip, knee)
	_bone(names["leg_low_" + s], b, c, knee, foot)
	var f := Basis(Vector3.RIGHT, curl)
	now[names["leg_foot_" + s]] = Transform3D(f, foot - f * c)

func _bone(i: int, a: Vector3, b: Vector3, to_a: Vector3, to_b: Vector3) -> void:
	var turn := Basis(Quaternion((b - a).normalized(), (to_b - to_a).normalized()))
	now[i] = Transform3D(turn, to_a - turn * a)

## Where a joint is now, in the world
func where(n: String) -> Vector3:
	return model.global_transform * (now[names[n]] * at[names[n]])
