extends Node3D
## A wolf, on top of the mind in foe.gd: it only reads the state, `speed`, `low`, `leap`, `lean` and `limp`, and follows.
## The model (assets/CREDITS.md) has a gallop and no colours. Its coat is made here (shaders/wolf_fur.gdshader), and so is
## everything else it does: walking and trotting with each paw set down on the ground and left there, stalking, growling,
## the leap, the bite, flinching and limping.
## All of the posing is in the model's own units, on the standing wolf: Y up, +Z ahead, and SIZE makes metres of them.

const Foe := preload("res://scripts/foe.gd")
const Spill := preload("res://scripts/spill.gd")
const SIZE := 0.0047 # 0.82 m at the shoulder
const SHELLS := 20
const SPINE := ["COG_Jnt_01", "Spine_1_Jnt_02", "Spint_2_Jnt_03", "Spine_3_Jnt_04", "Spine_4_Jnt_05", "Head_Jnt_06"]
const TAIL := ["Tail_1_Jnt_069", "Tail_2_Jnt_070", "Tail_3_Jnt_071", "Tail_4_Jnt_072", "Tail_5_Jnt_073"]
const TONGUE := ["Tounge_1_Jnt_017", "Tounge_2_Jnt_018", "Tounge_3_Jnt_019", "Tounge_4_Jnt_020"]
const LEGS := [
	["L_Front_Leg_1_RK_Jnt_034", "L_Front_Leg_2_RK_Jnt_035", "L_Front_Leg_3_RK_Jnt_036", "L_Front_Paw_RK_Jnt_037"],
	["R_Front_Leg_1_RK_Jnt_022", "R_Front_Leg_2_RK_Jnt_023", "R_Front_Leg_3_RK_Jnt_024", "R_Front_Paw_RK_Jnt_025"],
	["L_Back_Leg_1_RK_Jnt_058", "L_Back_Leg_2_RK_Jnt_059", "L_Back_Leg_3_RK_Jnt_060", "L_Back_Paw_RK_Jnt_061"],
	["R_Back_Leg_1_RK_Jnt_046", "R_Back_Leg_2_RK_Jnt_047", "R_Back_Leg_3_RK_Jnt_048", "R_Back_Paw_RK_Jnt_049"]]
const WALK := [0.25, 0.75, 0.0, 0.5] # when in the stride each leg begins its step
const TROT := [0.0, 0.5, 0.5, 0.0]
const GALLOP := 3.1 # metres in one stride of the model's own gallop
const LEAP := [0.30, 0.67] # the part of that gallop in which it flies
static var made := {} # the coat is worked out once
static var spots: Array[Array] = [] # places a knife can reach: [where on the standing wolf, which way it faces, which bone holds it]
var foe: Node3D
var model: Node3D
var skel: Skeleton3D
var bind := {}
var bone := {}
var run: Animation
var tracks := {} # for each bone: its tracks in the gallop
var fur: Array[ShaderMaterial] = []
var eyes: Array[ShaderMaterial] = []
var clock := 0.0
var stride := 0.0
var gallop := 0.0 # its moment, in seconds
var much := 0.0 # how much of the gallop there is, from 0 to 1
var paws: Array[Vector3] = [] # in the world: where each is
var from: Array[Vector3] = [] # and where its step began
var stepping := [0.0, 0.0, 0.0, 0.0] # how far through its step, 0 while it stands
var paces: Array = WALK.duplicate()
var was := Vector3.ZERO
var going := Vector3.ZERO # how fast it moves over the ground
var gaze := Vector2.ZERO # how far the head is turned: sideways, and up
var jaw := 0.0
var snarl := 0.0
var ears := 0.0 # laid back
var hackles := 0.0
var crouch := 0.0
var bend := 0.0 # of the back, to its left
var spun := 0.0
var flinch := 0.0
var pitch := 0.0 # of the ground under it
# its wounds, for shaders/wolf_fur.gdshader, all on the standing wolf
var cuts: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO] # where, and how much blood has run from it
var ways: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO] # which way the blade went, and half as long as the cut
var outs: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP] # which way the skin faces there
var held_by := [0, 0, 0] # the bone each moves with
var flows := [0.0, 0.0, 0.0] # how much blood runs from each in the end
var hit := 1.0 # the side it was last hit on: 1 its left
var falls := 1.0 # the side that is up when it lies dead
var mouth := 0.0 # his blood round its mouth
var next_drip := 0.0
var pooled := false
var skin: Skin
var spill: Node3D
var shine := 0.0
var hurts := 0 # how often it has been cut
var look_at_him := true
var fallen := 0.0 # 1 when it lies dead on its side

func _init(f: Node3D, grey := 0.0) -> void:
	foe = f
	set_meta("grey", grey)

func _ready() -> void:
	clock = randf() * 9.0
	model = (load("res://assets/models/wolf/wolf.glb") as PackedScene).instantiate()
	add_child(model)
	model.scale = Vector3.ONE * SIZE
	model.rotation.y = PI # the mind faces -Z
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	run = player.get_animation("Run")
	for i in run.get_track_count():
		var n := run.track_get_path(i).get_concatenated_subnames()
		if not tracks.has(n):
			tracks[n] = {}
		tracks[n][run.track_get_type(i)] = i
	player.queue_free()
	for i in skel.get_bone_count():
		bone[skel.get_bone_name(i)] = i
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in m.skin.get_bind_count():
			var n := String(m.skin.get_bind_name(i))
			var t := m.skin.get_bind_pose(i).affine_inverse()
			if t.origin != Vector3.ZERO:
				bind[n if n else skel.get_bone_name(m.skin.get_bind_bone(i))] = t
		m.extra_cull_margin = 60.0
	_dress()
	spill = Spill.of(foe.world)
	foe.cut.connect(bleed)
	foe.bit.connect(func(_side: float) -> void: mouth = 1.0)
	was = global_position
	for i in 4:
		paws.append(_home(i))
		from.append(paws[i])
	_pose(0.0)

# ---------- its looks

func _dress() -> void:
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var key: String = str(m.get_path()).get_slice("/", str(m.get_path()).get_slice_count("/") - 1)
		var kind := (m.get_active_material(0) as Material).resource_name
		if not made.has(key):
			made[key] = _painted(m.mesh, kind)
		m.mesh = made[key]
		m.layers = 2 # the blood on the ground stays on layer 1
		if kind.contains("body") or kind.contains("face"):
			skin = m.skin
			if not made.has(key + " spots"):
				made[key + " spots"] = true
				_reachable(m.mesh)
			_grow(m)
		elif kind.contains("eye"):
			var e := ShaderMaterial.new()
			e.shader = load("res://shaders/wolf_eye.gdshader")
			var at: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var box := AABB(at[0], Vector3.ZERO)
			for p in at:
				box = box.expand(p)
			e.set_shader_parameter("middle", box.get_center())
			e.set_shader_parameter("wide", box.size.x * 0.5)
			m.material_override = e
			eyes.append(e)
		elif kind.contains("lens"):
			m.visible = false
		else:
			var t := StandardMaterial3D.new()
			t.vertex_color_use_as_albedo = true
			t.roughness = 0.28
			m.material_override = t

func _grow(m: MeshInstance3D) -> void:
	var last: ShaderMaterial
	for i in SHELLS:
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/wolf_fur.gdshader")
		s.set_shader_parameter("layer", i / float(SHELLS - 1))
		s.set_shader_parameter("grey", get_meta("grey"))
		if last:
			last.next_pass = s
		else:
			m.material_override = s
		last = s
		fur.append(s)

## Remembers the places on this piece that a knife can open: not the legs, the tail, the ears or the muzzle
func _reachable(mesh: Mesh) -> void:
	var a := mesh.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / at.size()
	for i in at.size():
		var p := at[i]
		if p.y < 112.0 or p.y > 222.0 or p.z < -88.0 or p.z > 138.0:
			continue
		var most := i * each
		for k in each:
			if weights[i * each + k] > weights[most]:
				most = i * each + k
		spots.append([p, a[Mesh.ARRAY_NORMAL][i], bones[most]])

## Paints a piece of the model, corner by corner, by where it is on the standing wolf
func _painted(mesh: Mesh, kind: String) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normal: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var colours := PackedColorArray()
	var extra := PackedVector2Array()
	var where := PackedFloat32Array()
	var lies := PackedFloat32Array()
	var hairy := kind.contains("body") or kind.contains("face")
	for i in at.size():
		var p := at[i]
		var n := normal[i]
		where.append_array([p.x, p.y, p.z])
		var lie := _lies(p)
		lie = (lie - n * lie.dot(n)).normalized()
		lies.append_array([lie.x, lie.y, lie.z, 1.0])
		if hairy:
			var c := _coat(p, n)
			colours.append(c[0])
			extra.append(c[1])
		else:
			colours.append(_mouth(p, mesh.get_aabb()))
			extra.append(Vector2.ZERO)
	a[Mesh.ARRAY_COLOR] = colours
	a[Mesh.ARRAY_TEX_UV2] = extra
	a[Mesh.ARRAY_TANGENT] = lies
	a[Mesh.ARRAY_CUSTOM0] = where
	var eight: bool = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / at.size() == 8
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0))
	return out

## Which way the hair lies: back along the body, down the legs, and from the nose to the ears
func _lies(p: Vector3) -> Vector3:
	var leg := smoothstep(125.0, 85.0, p.y) * smoothstep(-130.0, -110.0, p.z)
	var neck := smoothstep(80.0, 110.0, p.z) * smoothstep(150.0, 130.0, p.z)
	return Vector3(signf(p.x) * 0.15, -0.35 - 0.6 * neck, -1.0).normalized().lerp(Vector3(0, -1, -0.15), leg)

## The colour of the hair here, how long it is (alpha), how dark its tips are, and whether the skin is bare
func _coat(p: Vector3, n: Vector3) -> Array:
	var back := Color(0.20, 0.185, 0.165)
	var side := Color(0.34, 0.305, 0.255)
	var pale := Color(0.62, 0.56, 0.47)
	var tan := Color(0.40, 0.305, 0.205)
	var c: Color
	var long := 0.0
	var dark := 0.0
	var bare := 0.0
	var head := smoothstep(118.0, 134.0, p.z) * smoothstep(172.0, 184.0, p.y)
	# the body: dark along the back, grey sides, pale below
	var high := smoothstep(-0.25, 0.85, n.y) * smoothstep(135.0, 178.0, p.y)
	c = pale.lerp(side, smoothstep(112.0, 146.0, p.y + n.y * 14.0)).lerp(back, high)
	dark = high * 0.95 + smoothstep(140.0, 165.0, p.y) * 0.35
	long = lerpf(0.42, 0.62, smoothstep(20.0, 90.0, p.z))
	# the legs: short tan hair, paler inside
	var leg := smoothstep(118.0, 88.0, p.y)
	var inside := smoothstep(0.1, 0.8, -n.x * signf(p.x))
	c = c.lerp(tan.lerp(pale, 0.35 + 0.5 * inside), leg)
	long = lerpf(long, 0.11, leg)
	dark *= 1.0 - leg
	if p.y < 12.0:
		long = 0.07
	# the tail, dark above and black at its end
	var tail := smoothstep(-100.0, -122.0, p.z) * smoothstep(150.0, 170.0, p.y)
	c = c.lerp(side.lerp(back, smoothstep(-0.2, 0.8, n.y)), tail)
	c = c.lerp(Color(0.05, 0.045, 0.04), smoothstep(-205.0, -232.0, p.z))
	dark = lerpf(dark, 0.6, tail)
	long = lerpf(long, 0.62, tail)
	if head > 0.0:
		var h := _face(p, n, back, side, pale, tan)
		c = c.lerp(h[0], head)
		long = lerpf(long, h[1], head)
		dark = lerpf(dark, h[2], head)
		bare = h[3] * head
	return [Color(c.r, c.g, c.b, clampf(long, 0.02, 1.0)), Vector2(clampf(dark, 0, 1), clampf(bare, 0, 1))]

func _face(p: Vector3, n: Vector3, back: Color, side: Color, pale: Color, tan: Color) -> Array:
	var x := absf(p.x)
	# pale cheeks and throat, a grey brow, and a brown bridge down the nose
	var top := smoothstep(0.0, 0.75, n.y) * smoothstep(196.0, 206.0, p.y)
	var c := pale.lerp(side, smoothstep(205.0, 222.0, p.y)).lerp(back.lerp(tan, 0.45), top)
	var muzzle := smoothstep(150.0, 160.0, p.z)
	c = c.lerp(pale.lerp(tan.lerp(back, 0.35), smoothstep(-0.1, 0.65, n.y)), muzzle)
	var long := lerpf(0.40, 0.045, smoothstep(132.0, 156.0, p.z))
	long = lerpf(long, 0.10, smoothstep(214.0, 226.0, p.y))
	var dark := lerpf(0.55, 0.15, muzzle) * smoothstep(0.0, 0.6, n.y)
	# the ears: tan behind, pale in front, dark at the rim
	var ear := smoothstep(234.0, 240.0, p.y)
	c = c.lerp(tan.lerp(back, 0.35), ear)
	c = c.lerp(pale * 0.72, ear * smoothstep(0.2, 0.7, n.z))
	c = c.lerp(Color(0.05, 0.042, 0.036), smoothstep(249.0, 255.0, p.y))
	long = lerpf(long, 0.055, ear)
	# dark round the eyes
	var eye := Vector2(x - 10.2, p.y - 218.2).length() if p.z > 143.0 else 99.0
	c = c.lerp(Color(0.030, 0.024, 0.020), smoothstep(4.4, 2.9, eye))
	long = lerpf(long, 0.02, smoothstep(7.0, 4.0, eye))
	# the nose is black and wet, and so are the lips. Between them it is dark red.
	var bare := 0.0
	var nose := smoothstep(177.0, 178.5, p.z) * smoothstep(194.5, 196.5, p.y)
	var roof := n.y < -0.25 and p.y > 189.0 and p.y < 212.0 and p.z < 172.0
	var ground := n.y > 0.3 and p.y < 202.0 - maxf(0.0, p.z - 150.0) * 0.6
	if nose > 0.0:
		c = c.lerp(Color(0.018, 0.016, 0.016), nose)
		bare = nose
	elif p.z > 135.0 and x < 11.5 and (roof or ground):
		c = Color(0.022, 0.014, 0.014).lerp(Color(0.13, 0.03, 0.03), smoothstep(8.0, 5.5, x) * smoothstep(168.0, 163.0, p.z))
		bare = 1.0
	elif p.z >= 172.0 and n.y < 0.0:
		c = c.lerp(Color(0.03, 0.024, 0.022), smoothstep(192.5, 190.5, p.y))
		long = 0.02
	return [c, long, dark, bare]

## Teeth, with the gums they stand in, or the tongue
func _mouth(p: Vector3, box: AABB) -> Color:
	if box.size.x < 18.0:
		return Color(0.36, 0.10, 0.095)
	var over := 206.5 - smoothstep(150.0, 172.0, p.z) * 7.0 - p.y if box.position.y > 185.0 else p.y - (199.5 - (p.z - 137.0) * 0.84)
	return Color(0.17, 0.045, 0.045).lerp(Color(0.72, 0.65, 0.49), smoothstep(3.0, 5.0, over))

# ---------- how it moves

func _bind(n: String) -> Vector3:
	return bind[n].origin

func _about(at: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis, angle)
	return Transform3D(b, at - b * at)

func _put(n: String, m: Transform3D) -> void:
	skel.set_bone_global_pose(bone[n], m * bind[n])

## Where this paw stands when it does nothing, in the world
func _home(i: int) -> Vector3:
	var p := skel.global_transform * (_bind(LEGS[i][3]) * Vector3(1.0, 0.0, 1.0))
	return _down(p)

func _down(p: Vector3) -> Vector3:
	return Vector3(p.x, foe.ground(p.x, p.z), p.z)

func _process(dt: float) -> void:
	if dt <= 0.0:
		return
	if hurts > 0:
		_bleeding(dt)
	if foe.state == Foe.DEAD:
		if fallen < 1.0:
			_fall(dt)
		return
	clock += dt
	var moved := (global_position - was) * Vector3(1, 0, 1) / dt
	was = global_position
	going = going.lerp(moved.limit_length(10.0), 1.0 - exp(-dt * 14.0))
	_mood(dt)
	_walk(dt)
	_pose(dt)

## It goes down on its side, and does not move again
func _fall(dt: float) -> void:
	fallen = minf(1.0, fallen + dt / 0.9)
	var down := fallen * fallen * (3.0 - 2.0 * fallen)
	var soft := 1.0 - exp(-dt * 7.0)
	for n: String in ["crouch", "snarl", "ears", "hackles", "flinch", "bend", "pitch", "much"]:
		set(n, lerpf(get(n), 0.0, soft))
	jaw = lerpf(jaw, 0.10, soft)
	gaze = gaze.lerp(Vector2.ZERO, soft)
	going = Vector3.ZERO
	for m in fur:
		m.set_shader_parameter("raised", hackles)
	# it lies on the slope as it is
	var p := foe.global_position as Vector3
	var up := Vector3(foe.ground(p.x - 0.5, p.z) - foe.ground(p.x + 0.5, p.z), 1.0, foe.ground(p.x, p.z - 0.5) - foe.ground(p.x, p.z + 0.5)).normalized()
	global_basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, up), down)) * (foe.global_basis as Basis)
	model.rotation = Vector3(0, PI, 1.50 * down * falls)
	model.position.y = 0.10 * down
	for i in 4: # the legs go slack
		var rest := _bind(LEGS[i][3])
		var slack := Vector3(rest.x * (1.0 - 0.3 * down), (14.0 + 9.0 * (i % 2)) * down, rest.z + (12.0 if i < 2 else -14.0) * down * (1.0 - 0.5 * (i % 2)))
		var to: Vector3 = skel.global_transform * slack
		to.y = lerpf(to.y, foe.ground(to.x, to.z) + 0.05, 0.8 * down)
		paws[i] = paws[i].lerp(to, down)
		stepping[i] = 0.0
	_pose(0.0)

func _to(now: float, goal: float, rate: float, dt: float) -> float:
	return lerpf(now, goal, 1.0 - exp(-dt * rate))

## What it does with its head, its teeth and its back, by what it is about to do
func _mood(dt: float) -> void:
	var s: int = foe.state
	var flying: bool = s == Foe.LUNGE
	crouch = _to(crouch, 1.0 if s == Foe.TELL else 0.52 if s == Foe.CREEP else 0.20 if s == Foe.CIRCLE else 0.0, 9.0 if s == Foe.TELL else 5.0, dt)
	snarl = _to(snarl, 1.0 if s in [Foe.TELL, Foe.LUNGE] else 0.75 if s == Foe.REEL else 0.45 if s == Foe.CREEP else 0.12 if s == Foe.CIRCLE else 0.0, 7.0, dt)
	var gape := 0.0
	if flying:
		gape = 1.0 if foe.t < Foe.LEAPS * 0.75 else 0.35
	elif s == Foe.OPEN and not foe.done and foe.t < 0.12:
		gape = 0.05 # it has bitten
	elif s == Foe.TELL:
		gape = 0.20 + 0.05 * sin(clock * 34.0)
	elif s == Foe.REEL and foe.t < 0.35:
		gape = 0.6
	elif s == Foe.OPEN or s == Foe.LEAVE:
		gape = 0.24 + 0.06 * sin(clock * 9.0) # panting
	jaw = _to(jaw, gape, 22.0 if flying or s == Foe.OPEN else 10.0, dt)
	ears = _to(ears, 1.0 if s in [Foe.TELL, Foe.LUNGE, Foe.REEL, Foe.LEAVE] else 0.5 if s == Foe.CREEP else 0.12, 9.0, dt)
	hackles = _to(hackles, 1.0 if s in [Foe.TELL, Foe.LUNGE] else 0.6 if s == Foe.CREEP else 0.3, 4.0, dt)
	flinch = _to(flinch, 1.0 if s == Foe.REEL and foe.t < 0.45 else 0.0, 14.0 if s == Foe.REEL else 5.0, dt)
	# it looks at him, unless it has had enough
	var want := Vector2.ZERO
	if look_at_him and s != Foe.LEAVE:
		var eye: Vector3 = skel.global_transform.affine_inverse() * (foe.player.global_position + Vector3.UP * 1.35) - Vector3(0, 205, 120)
		want = Vector2(clampf(atan2(eye.x, eye.z), -1.25, 1.25), clampf(atan2(eye.y, Vector2(eye.x, eye.z).length()), -0.6, 0.5))
	gaze = gaze.lerp(want, 1.0 - exp(-dt * 7.0))
	var turning := wrapf(global_rotation.y - spun, -PI, PI) / dt
	spun = global_rotation.y
	bend = _to(bend, clampf(turning * 0.10, -0.30, 0.30) + gaze.x * 0.10, 6.0, dt)
	for m in fur:
		m.set_shader_parameter("raised", hackles)
		m.set_shader_parameter("night", shine)
		m.set_shader_parameter("mouth", mouth)
	for e in eyes:
		e.set_shader_parameter("shine", shine)

## Each paw stands where it was put, until its turn comes. It is lifted, carried ahead of where the body will be, and set down.
func _walk(dt: float) -> void:
	var speed := going.length()
	var trots := smoothstep(1.3, 2.3, speed)
	var long := 0.60 + 0.31 * speed # metres in one stride
	var takes := clampf(long / maxf(speed, 0.05), 0.36, 1.5) # seconds
	var up := lerpf(0.36, 0.48, trots) # the part of it each paw is in the air
	stride = fmod(stride + dt / takes, 1.0)
	for i in 4:
		paces[i] = lerpf(WALK[i], TROT[i] + (1.0 if absf(TROT[i] - WALK[i]) > 0.5 else 0.0), trots)
		var home := _home(i)
		var far := (paws[i] - home).length()
		if stepping[i] <= 0.0:
			var turn := fmod(stride - paces[i] + 2.0, 1.0)
			var due := turn < 0.14 and speed > 0.12 and far > 0.04
			var late := far > (0.10 if speed < 0.12 else 0.42 + speed * 0.10)
			var other: int = i ^ 1
			if (due or late) and (stepping[other] <= 0.0 or far > 0.8):
				from[i] = paws[i]
				stepping[i] = 0.0001
			else:
				continue
		stepping[i] += dt / (up * takes if speed > 0.12 else 0.26)
		var t: float = minf(stepping[i], 1.0)
		var to := _down(home + going * ((1.0 - t) * up * takes + (1.0 - up) * takes * 0.48))
		var e := t * t * (3.0 - 2.0 * t)
		paws[i] = from[i].lerp(to, e)
		paws[i].y = maxf(lerpf(from[i].y, to.y, e), _down(paws[i]).y) + sin(PI * pow(t, 0.8)) * (0.055 + 0.028 * speed)
		if t >= 1.0:
			stepping[i] = 0.0
			paws[i] = to

func _pose(dt: float) -> void:
	var flying: bool = foe.state == Foe.LUNGE
	var speed := going.length()
	# the gallop: at speed, and for the leap only the part of it in which it flies
	var want := 1.0 if flying else smoothstep(3.8, 5.0, speed)
	much = move_toward(much, want, dt * (9.0 if flying else 4.0))
	if flying:
		gallop = lerpf(LEAP[0], LEAP[1], clampf(foe.t / Foe.LEAPS, 0.0, 1.0))
	else:
		gallop = fmod(gallop + dt * speed / GALLOP * run.length, run.length)
	# the slope it stands on
	var front := (paws[0] + paws[1]) / 2.0
	var rear := (paws[2] + paws[3]) / 2.0
	var ahead := _down(global_position - global_basis.z * 0.42).y
	var behind := _down(global_position + global_basis.z * 0.42).y
	if fallen > 0.0:
		ahead = global_position.y
		behind = ahead
	pitch = lerpf(pitch, atan2(ahead - behind, 0.84), 1.0 - exp(-dt * 8.0)) if dt > 0.0 else atan2(ahead - behind, 0.84)
	var into := skel.global_transform.affine_inverse()
	var level: float = ((ahead + behind) / 2.0 - global_position.y) / SIZE
	# the lame paw: it hardly puts weight on it, and its head goes up when it does
	var lame: float = foe.limp
	var bob := sin(stride * TAU * 2.0) * minf(speed, 2.0) * 1.3
	var nod := lame * (4.0 + 7.0 * maxf(0.0, sin((stride - paces[0]) * TAU)) * minf(speed, 1.0))
	var breath := sin(clock * lerpf(2.4, 7.0, maxf(lame, 0.0)))
	var sink := 25.0 * crouch + 5.0 * lame
	var over := bend - hit * flinch * 0.42 # away from the knife
	var cog := Transform3D(Basis.IDENTITY, Vector3(0, level - sink * 0.75 + bob - 12.0 * flinch, 0))
	cog = cog * _about(_bind(SPINE[0]), Vector3.RIGHT, -pitch + 0.085 * crouch + 0.02 * breath * 0.3)
	cog = cog * _about(_bind(SPINE[0]), Vector3.BACK, foe.lean * 0.26 * hit + sin(stride * TAU) * 0.025 * minf(speed, 2.0))
	_put(SPINE[0], cog)
	var m := cog
	for i in range(1, 4):
		var n: String = SPINE[i]
		m = m * _about(_bind(n), Vector3.UP, over / 3.0) * _about(_bind(n), Vector3.RIGHT, 0.045 * crouch - 0.012 * breath)
		_put(n, m)
	var chest := m
	# the neck and the head: carried low when it stalks
	var low := clampf(0.30 + 0.62 * crouch + 0.35 * lame, 0.0, 1.0)
	m = m * _about(_bind(SPINE[4]), Vector3.UP, gaze.x * 0.48) * _about(_bind(SPINE[4]), Vector3.RIGHT, 0.95 * low - gaze.y * 0.35 - 0.012 * nod + 0.5 * flinch)
	_put(SPINE[4], m)
	var head := m * _about(_bind(SPINE[5]), Vector3.UP, gaze.x * 0.42 - hit * flinch * 0.7) * _about(_bind(SPINE[5]), Vector3.RIGHT, -0.86 * low - 0.34 * crouch + pitch * 0.7 - gaze.y * 0.55 + 0.10 * snarl - 0.30 * jaw * float(flying))
	head = head * _about(_bind(SPINE[5]), Vector3.BACK, hit * flinch * 0.35 + sin(clock * 0.7) * 0.03)
	_put(SPINE[5], head)
	_head(head)
	_tail(cog)
	for i in 4:
		_leg(i, chest if i < 2 else cog, into, lame if i == 0 else 0.0)
	if much > 0.0:
		_blend()
	# in the leap it rises off its hind legs, and comes down on the front ones
	var t: float = clampf(foe.t / Foe.LEAPS, 0.0, 1.0) if flying else 1.0
	if fallen > 0.0:
		return
	model.position.y = lerpf(model.position.y, foe.leap * 0.30 if flying else 0.0, 1.0 - exp(-dt * 30.0))
	model.rotation.x = lerpf(model.rotation.x, lerpf(-0.42, 0.20, t) if flying else 0.0, 1.0 - exp(-dt * 16.0))
	if flying: # its paws are wherever the leap has carried them
		for i in 4:
			paws[i] = _down(skel.global_transform * skel.get_bone_global_pose(bone[LEGS[i][3]]).origin)
			stepping[i] = 0.0

func _head(head: Transform3D) -> void:
	var up := head * _about(_bind("Upper_Jaw_1_Jnt_011"), Vector3.RIGHT, -0.05 * snarl)
	_put("Upper_Jaw_1_Jnt_011", up)
	for s: String in ["R_Upper_Jaw_Mouth_Jnt_013", "L_Upper_Jaw_Mouth_Jnt_014"]: # the lips are drawn up off the teeth
		_put(s, up * Transform3D(Basis.IDENTITY, Vector3(0, 3.4, -1.2) * snarl))
	var shut := 0.40 # the model's mouth hangs open
	var under := head * _about(_bind("Lower_Jaw_1_Jnt_015"), Vector3.RIGHT, -shut + 0.78 * jaw + 0.10 * snarl)
	_put("Lower_Jaw_1_Jnt_015", under)
	for i in TONGUE.size():
		_put(TONGUE[i], under * _about(_bind(TONGUE[0]), Vector3.RIGHT, 0.10))
	for s: Array in [["R_Ear_1_Jnt_07", -1.0], ["L_Ear_1_Jnt_09", 1.0]]:
		var on := _bind(s[0])
		var flick := maxf(0.0, sin(clock * 0.9 + s[1]) - 0.93) * 4.0
		_put(s[0], head * _about(on, Vector3.RIGHT, -0.85 * ears) * _about(on, Vector3.BACK, -s[1] * (0.40 * ears + flick)))

func _tail(cog: Transform3D) -> void:
	# it hangs. Tucked in when it has been hurt, straight out behind when it means to attack
	var out: float = maxf(crouch, much)
	var m := cog
	for i in TAIL.size():
		var droop: float = [-0.75, -0.30, 0.02, 0.14, 0.14][i]
		droop = lerpf(droop, [-0.30, -0.10, 0.03, 0.05, 0.05][i], out)
		droop -= [0.30, 0.10, -0.16, -0.22, -0.15][i] * maxf(foe.limp, flinch)
		m = m * _about(_bind(TAIL[i]), Vector3.RIGHT, droop) * _about(_bind(TAIL[i]), Vector3.UP, sin(clock * 1.7 - i * 0.55) * 0.05 - bend * 0.25)
		_put(TAIL[i], m)

## Two bones reach for the joint above the paw, and the paw stays on the ground
func _leg(i: int, body: Transform3D, into: Transform3D, lame: float) -> void:
	var l: Array = LEGS[i]
	var a := _bind(l[0])
	var b := _bind(l[1])
	var c := _bind(l[2])
	var p := _bind(l[3])
	var t: float = stepping[i]
	var paw := into * paws[i] + Vector3(0, p.y, 0)
	paw.y += lame * (13.0 if t <= 0.0 else 8.0)
	var hip := body * a
	# the part above the paw leans with the leg, and folds while it is carried
	var fold := sin(PI * clampf(t * 1.1, 0.0, 1.0)) if t > 0.0 else 0.0
	var reach := (paw.z - hip.z - (p.z - a.z)) * 0.0045
	var tip := (-reach * 0.6 + fold * (1.15 if i < 2 else 0.55) + lame * 0.8) if i < 2 else (-reach * 0.5 + fold * 0.55)
	var down := Basis(Vector3.RIGHT, tip) * (p - c)
	var ankle := paw - down
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var far := ankle - hip
	if far.length() > (l1 + l2) * 0.985:
		ankle = hip + far.normalized() * (l1 + l2) * 0.985
		down = (paw - ankle).normalized() * down.length()
		far = ankle - hip
	elif far.length() < absf(l1 - l2) * 1.1:
		ankle = hip + far.normalized() * absf(l1 - l2) * 1.1
		far = ankle - hip
	var d := far.length()
	var way := far / d
	var pole := Vector3(0, 0, -1.0 if i < 2 else 1.0)
	pole = (pole - way * pole.dot(way)).normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var knee := hip + way * along + pole * sqrt(maxf(0.0, l1 * l1 - along * along))
	_bone(l[0], a, b, hip, knee)
	_bone(l[1], b, c, knee, ankle)
	_bone(l[2], c, p, ankle, ankle + down)
	var foot := Basis(Vector3.RIGHT, fold * (0.9 if i < 2 else 0.7) + lame * 0.5 * float(t <= 0.0))
	_put(l[3], Transform3D(foot, ankle + down - foot * p))

func _bone(n: String, a: Vector3, b: Vector3, to_a: Vector3, to_b: Vector3) -> void:
	var turn := Basis(Quaternion((b - a).normalized(), (to_b - to_a).normalized()))
	_put(n, Transform3D(turn, to_a - turn * a))

## Mixes in the model's own gallop
func _blend() -> void:
	for n: String in tracks:
		if not bone.has(n):
			continue
		var i: int = bone[n]
		var keep := 0.0 if n.contains("Jaw") or n.contains("Tounge") or n.contains("Ear") else much
		if tracks[n].has(Animation.TYPE_ROTATION_3D) and keep > 0.0:
			skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(run.rotation_track_interpolate(tracks[n][Animation.TYPE_ROTATION_3D], gallop), keep))
		if tracks[n].has(Animation.TYPE_POSITION_3D) and keep > 0.0:
			skel.set_bone_pose_position(i, skel.get_bone_pose_position(i).lerp(run.position_track_interpolate(tracks[n][Animation.TYPE_POSITION_3D], gallop), keep))

# ---------- its wounds

## What moves a place on the standing wolf to where it is in the world now
func _carried(b: int) -> Transform3D:
	var n := String(skin.get_bind_name(b))
	var on: int = bone[n] if n else skin.get_bind_bone(b)
	return skel.global_transform * skel.get_bone_global_pose(on) * skin.get_bind_pose(b)

## The knife has gone through it: opens a cut on the side he sees, where he aims
func bleed(deep: bool) -> void:
	var cam: Camera3D = foe.player.cam
	var eye := cam.global_position
	var aim: Vector3 = ((foe.middle() - eye).normalized() - cam.global_basis.z).normalized()
	aim = (aim + cam.global_basis.x * randf_range(-0.10, 0.10) + cam.global_basis.y * randf_range(-0.08, 0.08)).normalized()
	var carried := {}
	var best: Array = []
	var least := INF
	for s in spots:
		if not carried.has(s[2]):
			carried[s[2]] = _carried(s[2])
		var m: Transform3D = carried[s[2]]
		var p: Vector3 = m * (s[0] as Vector3)
		var to := p - eye
		var facing := -(m.basis * (s[1] as Vector3)).normalized().dot(to.normalized())
		if facing < 0.25:
			continue
		var score := aim.angle_to(to) + 0.35 * (1.0 - facing) + 0.15 * to.length()
		for i in mini(hurts, 3): # not twice in the same place
			score += 0.6 * smoothstep(62.0, 24.0, (s[0] as Vector3).distance_to(Vector3(cuts[i].x, cuts[i].y, cuts[i].z)))
		if score < least:
			least = score
			best = s
	if best.is_empty():
		return
	var moved: Transform3D = carried[best[2]]
	var blade := (-cam.global_basis.x * (0.5 if deep else 1.0) - cam.global_basis.y * (0.85 if deep else 0.28 + randf_range(-0.30, 0.40))).normalized()
	var out: Vector3 = best[1]
	var way := moved.basis.inverse() * blade
	way = (way - out * way.dot(out)).normalized()
	var at: Vector3 = best[0]
	var n := hurts % 3
	hurts += 1
	cuts[n] = Vector4(at.x, at.y, at.z, 0.12)
	ways[n] = Vector4(way.x, way.y, way.z, randf_range(19.0, 23.0) if deep else randf_range(13.0, 18.0))
	outs[n] = out
	held_by[n] = best[2]
	flows[n] = 1.0 if deep else 0.75
	hit = signf(at.x) if absf(at.x) > 9.0 else -signf(way.x)
	hit = hit if hit != 0.0 else 1.0
	falls = hit
	next_drip = 0.25
	for m in fur:
		m.set_shader_parameter("ways", ways)
		m.set_shader_parameter("outs", outs)
	spill.burst(moved * at, blade, (moved.basis * out).normalized(), deep)

## The blood runs down its coat and drips, and when it is dead it gathers under it
func _bleeding(dt: float) -> void:
	for i in 3:
		cuts[i].w = lerpf(cuts[i].w, flows[i], 1.0 - exp(-dt * 0.9))
	for m in fur:
		m.set_shader_parameter("cuts", cuts)
	if foe.state == Foe.DEAD:
		if fallen >= 1.0 and not pooled:
			pooled = true
			var under := Vector3.ZERO
			for i in mini(hurts, 3):
				under += _carried(held_by[i]) * Vector3(cuts[i].x, cuts[i].y, cuts[i].z) / minf(hurts, 3.0)
			spill.pool(under, 1.35)
		return
	next_drip -= dt
	if next_drip <= 0.0:
		var i := randi() % mini(hurts, 3)
		next_drip = randf_range(0.18, 0.55) / minf(hurts, 3.0)
		spill.drip(_carried(held_by[i]) * (Vector3(cuts[i].x, cuts[i].y - 14.0, cuts[i].z) + outs[i] * 3.0), going * 0.6)
