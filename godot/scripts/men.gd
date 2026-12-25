extends Node3D
## One of the two lookouts, seen through binoculars (crossing.gd). The body is Tomas's, standing, in other clothes, with gloves
## and a collar pulled up over the nose. Each has a rifle in his hands: the first across his chest, the second at his side.
## He faces +Z. The rifle leads, the hands are closed round it and the arms follow (hand.gd); the boots stay where they stand,
## on the ground as it is there, and the knees follow the hips.

const Roll := preload("res://scripts/roll_body.gd")
const Hand := preload("res://scripts/hand.gd")
const DIR := "res://assets/characters/tomas/"
const COAT := [Color(0.38, 0.44, 0.34), Color(0.66, 0.53, 0.37)] # light enough to tell them apart at dusk, far away
const TROUSERS := [Color(0.33, 0.33, 0.36), Color(0.38, 0.40, 0.30)]
const SLIM := -0.011 # their coats are cut closer than Tomas's: from ahead that one looks fat (the user, 2026-12-25)
const STRIDE := 1.42 # metres for two steps
const HAT := [Color(0.06, 0.06, 0.065), Color(0.16, 0.15, 0.12)]
const COLLAR := [Color(0.10, 0.11, 0.11), Color(0.20, 0.21, 0.17)]
const SOLE := 0.0266 # how far the boots reach below the model's zero
const NOSE := 1.668 # the collar ends here
# where each boot stands: to his left, ahead, and turned outwards
const FEET := [[Vector3(0.175, 0.05, 0.20), Vector3(-0.165, -0.06, 0.38)], [Vector3(0.150, 0.16, 0.12), Vector3(-0.175, -0.12, 0.42)]]
const SPINE := ["spine05", "spine04", "spine03", "spine02", "spine01"]
# on the rifle, which lies along X in its model with the muzzle at +X: the neck of the stock, and the wood ahead of the magazine
const NECK := Vector3(-0.375, -0.008, 0)
const WOOD := Vector3(-0.085, 0.032, 0)
var world: Node3D # for the height of the ground. Without it, it is flat.
var touch := Vector3.INF # in the world: what the second man lays his left hand on when he bends down
var skel: Skeleton3D
var bind := {}
var which := 0
var lean := 0.0 # from 0 to 1: the second man goes down on his knees' bend
var turn := 0.0 # of his head, to his left
var walks := 0.0 # 1 when they walk, seen from far away (race.gd)
var gait := 0.0 # how far they have walked, in metres
var clock := 0.0
var aims := Roll.new() # only for its arithmetic
var gun := Node3D.new()
var grips := {} # for each hand: where what it holds is, and how its fingers lie
var loose := {} # the second man's left hand, holding nothing

func _init(n := 0) -> void:
	which = n
	clock = n * 1.7

func _ready() -> void:
	var tomas: Node3D = load("res://scripts/tomas.gd").new() # only for its materials
	var body: Node3D = (load(DIR + "tomas.glb") as PackedScene).instantiate()
	add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var part := str(m.name)
		if part.begins_with("stick") or part.begins_with("wrap") or part == "beard":
			m.queue_free()
			continue
		for i in m.skin.get_bind_count():
			bind[String(m.skin.get_bind_name(i))] = m.skin.get_bind_pose(i).affine_inverse()
		var mat: Material = tomas._material(part)
		if part in ["boots", "jacket"]:
			m.mesh = load(DIR + part + ".res") # mended by tools/tomas/clothes.gd
		if part == "jacket":
			mat.albedo_color = COAT[which]
			m.mesh = _slim(m.mesh)
		elif part == "pants":
			mat.albedo_color = TROUSERS[which]
			mat.grow = true # over the boots
			mat.grow_amount = 0.004
		elif part == "boots":
			mat.albedo_color = Color(0.30, 0.25, 0.21)
		elif part.begins_with("hat"):
			mat.albedo_color = HAT[which]
		elif part == "hands":
			mat = _glove()
		elif part == "face":
			_collar(m, tomas._material("hat"))
		m.material_override = mat
		m.extra_cull_margin = 4.0
	tomas.free()
	aims.skel = skel
	aims.bind = bind
	for i in skel.get_bone_count():
		aims.bones.append(skel.get_bone_name(i))
	add_child(gun)
	gun.add_child((load("res://assets/models/bolt_action_rifle_7_62/bolt_action_rifle_7_62.gltf") as PackedScene).instantiate())
	if which == 0:
		_close(".R", 0.019, 0.75)
		_close(".L", 0.027, 0.45)
	else:
		_close(".R", 0.027, 0.10)
		var h := _hand(".L")
		h.drape([[0.05, 0.10, 0.15], [0.16, 0.22, 0.12], [0.22, 0.28, 0.16], [0.27, 0.33, 0.20], [0.32, 0.38, 0.22]], 0.25)
		loose = _fingers(h)
		h.free()
	_pose()

static var slimmed: Mesh

## The coat cut closer. Corners that lie on each other move together, or it would tear along its seams.
static func _slim(coat: Mesh) -> Mesh:
	if slimmed:
		return slimmed
	var out := ArrayMesh.new()
	for k in coat.get_surface_count():
		var a := coat.surface_get_arrays(k)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ways := {}
		for i in v.size():
			var at := v[i].snapped(Vector3.ONE * 0.0005)
			ways[at] = ways.get(at, Vector3.ZERO) + n[i]
		for i in v.size():
			v[i] += (ways[v[i].snapped(Vector3.ONE * 0.0005)] as Vector3).normalized() * SLIM
		a[Mesh.ARRAY_VERTEX] = v
		var eight: bool = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size() == 8
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
	slimmed = out
	return out

func _exit_tree() -> void:
	if is_instance_valid(aims):
		aims.dark.free()
		aims.free()

func _glove() -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.27, 0.25) if which == 0 else Color(0.42, 0.31, 0.22)
	m.albedo_texture = load("res://assets/textures/brown_leather/brown_leather_diffuse.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 7.0
	m.roughness = 0.75
	m.grow = true # thick leather: no nails show through
	m.grow_amount = 0.0021
	return m

## A knitted collar pulled up over his nose: the lower part of his face again, a little larger
func _collar(face: MeshInstance3D, knit: BaseMaterial3D) -> void:
	var a := face.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var to := PackedInt32Array()
	for t in range(0, from.size(), 3):
		if maxf(v[from[t]].y, maxf(v[from[t + 1]].y, v[from[t + 2]].y)) < NOSE:
			to.append_array([from[t], from[t + 1], from[t + 2]])
	a[Mesh.ARRAY_INDEX] = to
	var eight: bool = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size() == 8
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
	var m := MeshInstance3D.new()
	m.mesh = out
	m.skin = face.skin
	face.get_parent().add_child(m)
	m.skeleton = m.get_path_to(skel)
	knit.albedo_color = COLLAR[which]
	knit.uv1_scale = Vector3.ONE * 2.0
	knit.grow = true
	knit.grow_amount = 0.006
	m.material_override = knit
	m.extra_cull_margin = 4.0

func _hand(side: String) -> Node3D:
	var h: Node3D = Hand.new(side == ".R")
	add_child(h)
	return h

func _fingers(h: Node3D) -> Dictionary:
	var out := {}
	for i in h.skel.get_bone_count():
		var n: String = h.skel.get_bone_name(i)
		if n.begins_with("finger") and n.ends_with(h.side):
			out[skel.find_bone(n)] = h.skel.get_bone_pose(i)
	return out

func _close(side: String, thick: float, slant: float) -> void:
	var h := _hand(side)
	var at: Transform3D = h.hold(thick, slant)
	grips[side] = [at, _fingers(h)]
	h.free()

## Where the ground is under this place of his
func _ground(x: float, z: float) -> float:
	if not world:
		return 0.0
	var p := global_transform * Vector3(x, 0, z)
	return world.height(p.x, p.z) - global_position.y

func _pose() -> void:
	var down := lean if which == 1 else 0.0
	var breath := sin(clock * 1.5) * 0.008
	# from one leg to the other now and then
	var sway := sin(clock * 0.43) * 0.016 * (1.0 - down)
	# the boots first
	var feet: Array[Transform3D] = []
	var low := 0.0
	for i in 2:
		var f: Vector3 = FEET[which][i]
		var stride := _step(fposmod(gait / STRIDE + 0.5 * i, 1.0))
		f = f.lerp(Vector3(0.082 if i == 0 else -0.082, stride.x, 0.10), walks)
		var out := f.z * (1.0 if i == 0 else -1.0)
		var way := Vector3(sin(out), 0, cos(out))
		var heel := _ground(f.x - way.x * 0.06, f.y - way.z * 0.06)
		var toe := _ground(f.x + way.x * 0.16, f.y + way.z * 0.16)
		var across := Vector3(way.z, 0, -way.x)
		var tilt := _ground(f.x + across.x * 0.05, f.y + across.z * 0.05) - _ground(f.x - across.x * 0.05, f.y - across.z * 0.05)
		var z := (way * 0.22 + Vector3.UP * (toe - heel)).normalized()
		var x := (across * 0.10 + Vector3.UP * tilt).normalized()
		var y := z.cross(x).normalized()
		var on := Vector3(f.x, lerpf(heel, toe, 0.27), f.y)
		var tip := Basis(Vector3.RIGHT, -stride.z * walks) # the heel comes down first, and the toes leave last
		feet.append(Transform3D(Basis(y.cross(z), y, z) * tip, on + y * (aims._at("foot.L").y + SOLE + stride.y * walks)))
		low += on.y / 2.0
	# the hips, a little lower than when he stands to attention, and the back bent bit by bit
	var hips := aims._at("spine05")
	# walking, they carry him over the leg he stands on: up and to its side, and turned with the leg that swings
	var beat := gait / STRIDE * TAU
	var shift := Vector3(lerpf(sway, 0.024 * sin(beat), walks), low + SOLE - 0.022 - 0.42 * down - walks * (0.020 + 0.019 * cos(beat * 2.0 - 0.5)), lerpf(0.0, -0.10, down))
	var twist := cos(beat) * walks
	var at := Transform3D(Basis.IDENTITY, shift) * _about(hips, Vector3.UP, -0.13 * twist) * _about(hips, Vector3.RIGHT, 0.20 * down) * _about(hips, Vector3.BACK, -0.045 * sin(beat) * walks)
	var backs := {}
	var m := at
	for n: String in SPINE:
		m = m * _about(aims._at(n), Vector3.RIGHT, (0.04 + 0.68 * down + breath + 0.075 * walks) / 5.0) * _about(aims._at(n), Vector3.BACK, (sway * 0.5 * (1.0 - walks) + 0.045 * sin(beat) * walks / 5.0))
		m = m * _about(aims._at(n), Vector3.UP, (0.13 + 0.12) * twist / 5.0) # the shoulders go the other way
		backs[n] = m
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		if bind.has(n):
			var lower := n.contains("leg") or n.begins_with("foot") or n.begins_with("toe") or n.begins_with("pelvis") or n == "root"
			skel.set_bone_global_pose(i, (at if lower else backs.get(n, m)) * (bind[n] as Transform3D))
	for i in 2:
		var side: String = [".L", ".R"][i]
		var s := 1.0 - 2.0 * i
		aims._leg(side, at * aims._at("upperleg01" + side), feet[i].origin, Vector3(s * (0.28 + 0.25 * down), 0, 1))
		aims._place(["foot", "toe"], side, feet[i] * Transform3D(Basis(Vector3.UP, -s * 0.0), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -aims._at("foot" + side)))
	_head(m, down)
	if which == 0:
		# walking, he carries it steeper and closer, and it rocks with his shoulders
		var rock := 0.05 * sin(beat * 2.0) * walks
		_rifle(m * Vector3(0.000, 1.255 - 0.03 * walks, 0.255 - 0.02 * walks), m.basis * Vector3(0.76, lerpf(-0.55, -0.80, walks) + rock, 0.34), Vector3(0.25, 0.55, 0.80), NECK)
		_hold(".R", NECK, Vector3(0.05, -0.75, -0.65))
		_hold(".L", WOOD, Vector3(-0.15, 0.95, -0.30))
	else:
		var shoulder := m * aims._at("upperarm01.R")
		var swings := 0.10 * twist # with the left leg, and only a little: it is heavy
		_rifle(shoulder + Vector3(-0.135 - 0.02 * down + 0.03 * walks, -0.555, 0.05 + 0.06 * down + swings), Vector3(-0.10, -0.10 + 0.12 * down - 0.14 * walks + 0.05 * twist, 1.0), Vector3.UP, WOOD)
		_hold(".R", WOOD, Vector3(1, 0, 0))
		_free_hand(m, down)

## One foot at this moment of a stride, from 0 to 1: how far ahead of him its ankle is, how much higher than when it stands
## flat, and how far its toes are up. On the ice until 0.62: it lands on the heel, lies flat, and rolls off over the ball.
func _step(t: float) -> Vector3:
	const ON := 0.62
	const FIRST := 0.40 # where it lands
	const HEEL := -0.055 # from the ankle, along the sole
	const BALL := 0.135
	var tall: float = aims._at("foot.L").y + SOLE
	var rolled := func(u: float) -> Vector3:
		var toes := 0.32 * (1.0 - smoothstep(0.0, 0.10, u)) - 0.85 * smoothstep(0.34, ON, u) * smoothstep(0.30, ON, u)
		var on := HEEL if toes > 0.0 else BALL
		# the sole turns round the heel or the ball, and the ankle goes with it
		return Vector3(FIRST - u * STRIDE + on - on * cos(toes) - tall * sin(toes), tall * cos(toes) - on * sin(toes) - tall, toes)
	if t <= ON:
		return rolled.call(t)
	var u := (t - ON) / (1.0 - ON)
	var a: Vector3 = rolled.call(ON)
	var b: Vector3 = rolled.call(0.0)
	var e := smoothstep(0.0, 1.0, u)
	return Vector3(lerpf(a.x, b.x, lerpf(u, e, 0.75)), lerpf(a.y, b.y, smoothstep(0.0, 0.75, u)) + 0.035 * sin(PI * u), lerpf(a.z, b.z, smoothstep(0.0, 0.85, u)))

func _about(on: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis, angle)
	return Transform3D(b, on - b * on)

## He looks down at Tomas, and turns his head without his collar tearing: neck and head share it
func _head(m: Transform3D, down: float) -> void:
	for n: String in ["neck01", "head"]:
		var i := skel.find_bone(n)
		var at := skel.get_bone_global_pose(i)
		var nod := (0.20 if which == 0 else 0.26) * (1.0 - absf(turn)) - 0.10 * down - 0.17 * walks # they look ahead
		at.basis = Basis(Vector3.UP, turn * 0.5) * Basis(m.basis.x.normalized(), nod * 0.5) * at.basis
		skel.set_bone_global_pose(i, at)

## Puts the rifle so that `part` of it is here
func _rifle(here: Vector3, way: Vector3, up: Vector3, part: Vector3) -> void:
	var x := way.normalized()
	var y := (up - x * up.dot(x)).normalized()
	var b := Basis(x, y, x.cross(y))
	gun.transform = Transform3D(b, here - b * part)

## Closes a hand round a part of the rifle, with the forefinger towards the muzzle and the palm facing this way
func _hold(side: String, part: Vector3, palm: Vector3) -> void:
	var along := gun.basis.x
	var z := (palm - along * palm.dot(along)).normalized() * (1.0 if side == ".R" else -1.0)
	var held := Transform3D(Basis(along.cross(z), along, z), gun.transform * part)
	_set_hand(side, held * (grips[side][0] as Transform3D).affine_inverse(), grips[side][1])

func _set_hand(side: String, at: Transform3D, fingers: Dictionary) -> void:
	var s := 1.0 if side == ".R" else -1.0
	# the shoulder where the back has carried it
	var i := skel.find_bone("upperarm01" + side)
	var shoulder := skel.get_bone_global_pose(i).origin
	aims._arm(side, s, shoulder, at.origin, -at.basis.z, at.basis.x * s, Vector3(-s * 0.8, -0.45, -0.55)) # he faces +Z, so his right is -X
	for f: int in fingers:
		skel.set_bone_pose(f, fingers[f])

## The second man's left hand: at his side, and then on Tomas's shoulder
func _free_hand(m: Transform3D, down: float) -> void:
	var shoulder := m * aims._at("upperarm01.L")
	var a := -0.42 * cos(gait / STRIDE * TAU) * walks # it swings with the right leg
	var side := Transform3D(_turned(Vector3(-0.05, -1.0, 0.18 + a), Vector3(-1, 0, -0.1)), shoulder + Vector3(0.105 - 0.03 * walks, -0.485 + 0.10 * a * a + 0.05 * maxf(0.0, a), 0.05 + 0.46 * a))
	var on := side
	if touch != Vector3.INF:
		var to := global_transform.affine_inverse() * touch
		var way := ((to - shoulder) * Vector3(1, 0, 1)).normalized()
		on = Transform3D(_turned(way + Vector3.DOWN * 0.35, Vector3.DOWN + way * 0.25), to - way * 0.085 + Vector3.UP * 0.035)
	_set_hand(".L", side.interpolate_with(on, smoothstep(0.25, 1.0, down)), loose)

## The left hand's turn for these fingers and this palm, which is its X
func _turned(fingers: Vector3, palm: Vector3) -> Basis:
	var z := -fingers.normalized()
	var x := (palm - z * palm.dot(z)).normalized()
	return Basis(x, z.cross(x), z)

func _process(dt: float) -> void:
	clock += dt
	_pose()
