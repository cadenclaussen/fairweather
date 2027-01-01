extends Node3D
## Tomas, sitting with his splinted leg. He breathes, blinks, and looks from the fire to the player when they come near.
## The model is made by tools/tomas/ (Blender and MakeHuman). Its face has blend shapes such as eyeBlinkLeft, jawOpen and mouthSmileLeft.

const WORN := {"browInnerUp": 0.35, "eyeSquintLeft": 0.25, "eyeSquintRight": 0.25, "mouthFrownLeft": 0.2, "mouthFrownRight": 0.2, "mouthPressLeft": 0.15, "mouthPressRight": 0.15, "eyeWideLeft": 0.0, "eyeWideRight": 0.0, "browOuterUpLeft": 0.0, "browOuterUpRight": 0.0}
const SHOCKED := {"browInnerUp": 0.85, "eyeSquintLeft": 0.0, "eyeSquintRight": 0.0, "mouthFrownLeft": 0.3, "mouthFrownRight": 0.3, "mouthPressLeft": 0.0, "mouthPressRight": 0.0, "eyeWideLeft": 0.55, "eyeWideRight": 0.55, "browOuterUpLeft": 0.35, "browOuterUpRight": 0.35}
const DIR := "res://assets/characters/tomas/"
const Arms := preload("res://scripts/arms.gd")
# while he eats: where his forearm points, his fingers, and what he holds
const FOREARM := Vector3(0.62, 0.62, 0.48)
const HAND := Vector3(0.85, 0.05, 0.50)
const STICK := Vector3(-0.32, 0.85, 0.42)
var beaten := false
var before := {} # his right hand as it lies on his knee
var skel: Skeleton3D
var faces: Array[MeshInstance3D] = []
var rest := {}
var clock := 0.0
var next_blink := 2.0
var blink := 0.0
var look := Vector3.ZERO
var fire := Vector3.ZERO
var player: Node3D
var talking := false
# where on the skin's picture, how wide there, what it does to the colour, and how much
const BRUISES := [[Vector2(0.848, 0.560), Vector2(0.034, 0.042), Color(0.30, 0.17, 0.30), 0.92],
	[Vector2(0.872, 0.592), Vector2(0.036, 0.040), Color(0.50, 0.28, 0.36), 0.8],
	[Vector2(0.915, 0.543), Vector2(0.016, 0.007), Color(0.35, 0.05, 0.05), 0.95]]
var tips := 0.35 # how far his head goes along when he looks up
var reach := 0.9 # how far round he can look
var gaze := Vector3.ZERO # in a scene: where he looks, whatever else is near
var mouth := 0.0
var bite := 0.0 # in a scene: how far his mouth is open to eat
var weak := 0.0 # from the cold (cold.gd): he shakes, his head sinks and his eyes fall shut
var feeling := WORN
var face := {} # each part of the expression now

func _ready() -> void:
	var body: Node3D = (load(DIR + "tomas.glb") as PackedScene).instantiate()
	add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for c: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		c.material_override = _material(str(c.name))
		if str(c.name) in ["boots", "jacket"] or c.name.begins_with("wrap"):
			c.mesh = load(DIR + str(c.name) + ".res") # mended by tools/tomas/clothes.gd
		if c.mesh.get_blend_shape_count() > 0:
			faces.append(c)
	for n in ["spine02", "spine01", "head", "neck01", "eye_L", "eye_R"]:
		var i := skel.find_bone(n)
		if i < 0:
			i = skel.find_bone(n.replace("_", "."))
		rest[n] = [i, skel.get_bone_pose_rotation(i)]
	feel(WORN)

## Before he is treated his leg has no splint
func set_treated(on: bool) -> void:
	for c: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if c.name.begins_with("stick") or c.name.begins_with("wrap"):
			c.visible = on

## The lookouts have hit him: a bruise round one eye, and a split lip
func beat() -> void:
	if beaten:
		return
	beaten = true
	for c: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if not c.name.begins_with("face"):
			continue
		var m := c.material_override as BaseMaterial3D
		var skin := m.albedo_texture.get_image()
		if skin.is_compressed():
			skin.decompress()
		skin.clear_mipmaps()
		for b: Array in BRUISES:
			_stain(skin, b[0], b[1], b[2], b[3])
		skin.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(skin)

func _stain(on: Image, uv: Vector2, wide: Vector2, colour: Color, much: float) -> void:
	var size := Vector2(on.get_size())
	var mid := uv * size
	var r := wide * size
	var rough := FastNoiseLite.new()
	rough.frequency = 3.0 / r.x
	for y in range(maxi(0, int(mid.y - r.y)), mini(int(size.y), int(mid.y + r.y))):
		for x in range(maxi(0, int(mid.x - r.x)), mini(int(size.x), int(mid.x + r.x))):
			var far := ((Vector2(x, y) - mid) / r).length() + rough.get_noise_2d(x, y) * 0.35
			var k := smoothstep(1.0, 0.25, far) * much
			if k > 0.0:
				var c := on.get_pixel(x, y)
				on.set_pixel(x, y, c.lerp(Color(c.r * colour.r, c.g * colour.g, c.b * colour.b, c.a), k))

## Changes slowly to another expression: WORN or SHOCKED
func feel(what: Dictionary) -> void:
	feeling = what

## Sets parts of the expression, from 0 to 1, on the face and on the beard, brows and lashes
func express(parts: Dictionary) -> void:
	for f in faces:
		for n: String in parts:
			var i := f.find_blend_shape_by_name(n)
			if i >= 0:
				f.set_blend_shape_value(i, parts[n])

## Lifts his right hand off his knee and closes it round something to eat, which stands up out of his fist along Y.
## It is placed clear of his leg, his coat and his beard.
func take(thing: Node3D) -> void:
	put_down()
	for n: String in ["lowerarm01.R", "lowerarm02.R", "wrist.R"]:
		_keep_pose(skel.find_bone(n))
	for f in range(1, 6):
		for j in range(1, 4):
			_keep_pose(skel.find_bone("finger%d-%d.R" % [f, j]))
	var into := skel.global_basis.inverse() * global_basis
	var place := func(n: String) -> Vector3: return skel.get_bone_global_pose(skel.find_bone(n)).origin
	# the forearm swings up and forwards from the elbow
	var elbow: Vector3 = place.call("lowerarm01.R")
	var was: Vector3 = place.call("wrist.R") - elbow
	_turn_bone("lowerarm01.R", Basis(Quaternion(was.normalized(), (into * FOREARM).normalized())))
	# the hand turns to hold it upright, and the forearm takes half of the twist
	var wrist: Vector3 = place.call("wrist.R")
	var up := (into * STICK).normalized()
	var fingers := into * HAND
	fingers = (fingers - up * fingers.dot(up)).normalized()
	var palm := up.cross(fingers)
	var f0: Vector3 = place.call("finger3-1.R") - wrist
	var back0: Vector3 = f0.cross(place.call("finger2-1.R") - place.call("finger5-1.R"))
	var turn := Basis(fingers, -palm, fingers.cross(-palm)) * _square(f0, back0).inverse()
	var q := turn.get_rotation_quaternion()
	var along := (wrist - elbow).normalized()
	var twist := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(along), q.w), -PI, PI) * 0.5
	_turn_bone("lowerarm02.R", Basis(along, twist))
	_turn_bone("wrist.R", turn * Basis(along, -twist))
	Arms.close(skel, Basis.IDENTITY, ".R", 1.0, fingers, palm, 1.15, [-0.10, 0.30, 0.40])
	var hold := BoneAttachment3D.new()
	skel.add_child(hold)
	hold.bone_name = "wrist.R"
	hold.add_child(thing)
	thing.global_transform = skel.global_transform * Transform3D(Basis(up.cross(palm), up, palm), wrist + fingers * 0.088 + palm * 0.026)

## His hand goes back to his knee
func put_down() -> void:
	for i: int in before:
		skel.set_bone_pose_rotation(i, before[i])
	before.clear()

func _keep_pose(i: int) -> void:
	before[i] = skel.get_bone_pose_rotation(i)

func _turn_bone(n: String, by: Basis) -> void:
	var i := skel.find_bone(n)
	var at := skel.get_bone_global_pose(i)
	at.basis = by * at.basis
	skel.set_bone_global_pose(i, at)

func _square(x: Vector3, hint: Vector3) -> Basis:
	var a := x.normalized()
	var c := a.cross(hint).normalized()
	return Basis(a, c.cross(a), c)

func _material(n: String) -> Material:
	var m := StandardMaterial3D.new()
	var t := func(f: String) -> Texture2D: return load(DIR + f + ".png")
	if n.begins_with("face") or n.begins_with("hands"):
		m.albedo_texture = t.call("head_color" if n.begins_with("face") else "hands_color")
		m.roughness = 0.55
		if n.begins_with("face"):
			m.normal_enabled = true
			m.normal_texture = t.call("head_normal")
			m.roughness = 1.0
			m.roughness_texture = t.call("head_rough")
		m.metallic_specular = 0.42
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.18
		m.subsurf_scatter_skin_mode = true
	elif n.begins_with("eyes"):
		m.albedo_texture = t.call("eyes_color")
		m.albedo_color = Color(0.82, 0.80, 0.78)
		# a low shine: the fire is so close that a real one turns the whole eye white
		m.roughness = 0.16
		m.metallic_specular = 0.07
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	elif n.begins_with("beard") or n.begins_with("fleece"):
		var h := ShaderMaterial.new()
		h.shader = load("res://shaders/hair.gdshader")
		h.set_shader_parameter("strands", t.call("hair"))
		h.set_shader_parameter("rough", 0.6 if n.begins_with("beard") else 0.95)
		return h
	elif n.begins_with("brows"):
		m.albedo_color = Color(0.055, 0.036, 0.024)
		m.roughness = 0.7
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif n.begins_with("lashes"):
		m.albedo_color = Color(0.02, 0.015, 0.012)
		m.albedo_texture = load(DIR + "lashes_color.png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif n.begins_with("hat"):
		m.albedo_texture = t.call("knit_color")
		m.albedo_color = Color(0.21, 0.27, 0.235)
		m.normal_enabled = true
		m.normal_texture = t.call("knit_normal")
		m.roughness = 1.0
		m.metallic_specular = 0.15
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif n.begins_with("stick"):
		m.albedo_color = Color(0.21, 0.15, 0.10)
		m.roughness = 0.95
		_detail(m, "rock_face_03", 5.0)
	elif n.begins_with("wrap"):
		m.albedo_color = Color(0.46, 0.42, 0.35)
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_detail(m, "curly_teddy_natural", 6.0)
	else:
		var k := "jacket" if n.begins_with("jacket") else ("pants" if n.begins_with("pants") else "boots")
		m.albedo_texture = t.call(k + "_color")
		m.normal_enabled = true
		m.normal_texture = t.call(k + "_normal")
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = {"jacket": 0.86, "pants": 0.95, "boots": 0.5}[k]
		if k == "boots":
			m.albedo_color = Color(0.62, 0.46, 0.34)
	return m

func _detail(m: StandardMaterial3D, set_name: String, s: float) -> void:
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s/%s_nor_gl.jpg" % [set_name, set_name])
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * s

func _bone(n: String, q: Quaternion) -> void:
	skel.set_bone_pose_rotation(rest[n][0], (rest[n][1] as Quaternion) * q)

## Where his breath leaves him, with -Z pointing out of his mouth
func mouth_at() -> Transform3D:
	var head: Vector3 = global_transform.affine_inverse() * (skel.global_transform * skel.get_bone_global_pose(rest["head"][0]).origin)
	var turn := Basis(Vector3.UP, PI + look.x * 0.65)
	return Transform3D(turn, head + turn * Vector3(0, 0.015, -0.10))

func _process(dt: float) -> void:
	clock += dt
	# breathing, slower and deeper than normal
	var br := sin(clock * 1.45)
	var shakes := weak * smoothstep(-0.3, 0.4, sin(clock * 0.9)) * sin(clock * 41.0) * 0.007 # in bouts
	_bone("spine02", Quaternion(Vector3.RIGHT, br * 0.010 + weak * 0.05 + shakes))
	_bone("spine01", Quaternion(Vector3.RIGHT, br * 0.012 + weak * 0.05 + shakes))
	# the eyes and head turn towards the player when they are close, and drift back to the fire
	var goal := fire
	if player and player.global_position.distance_to(global_position) < 5.0 and (talking or fmod(clock, 11.0) < 6.5):
		goal = player.global_position + Vector3.UP * 1.6
	if gaze:
		goal = gaze
	var hb: Transform3D = skel.global_transform * skel.get_bone_global_pose(rest["head"][0])
	var to := global_basis.inverse() * (goal - hb.origin)
	var want := Vector3(clampf(atan2(to.x, to.z), -reach, reach), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.5, 0.6), 0)
	look = look.lerp(want, 1.0 - exp(-dt * 2.2))
	_bone("neck01", Quaternion(Vector3.UP, look.x * 0.25))
	_bone("head", Quaternion(Vector3.UP, look.x * 0.4) * Quaternion(Vector3.RIGHT, -look.y * tips + 0.02 * sin(clock * 0.37) + weak * 0.30 + shakes * 1.5))
	var dart := 0.03 * signf(sin(clock * 1.9)) * signf(sin(clock * 0.83))
	for e in ["eye_L", "eye_R"]:
		_bone(e, Quaternion(Vector3.UP, clampf(look.x * 0.3 + dart, -0.4, 0.4)) * Quaternion(Vector3.RIGHT, clampf(-look.y * 0.4, -0.25, 0.25)))
	next_blink -= dt
	if next_blink < 0.0:
		next_blink = randf_range(1.8, 5.5)
		blink = 1.0
	if blink > 0.0:
		blink = maxf(0.0, blink - dt * 5.0)
	var b := maxf(sin(blink * PI), weak * 0.62)
	# not real lip movement: the jaw opens and closes unevenly while he speaks
	mouth = lerpf(mouth, absf(sin(clock * 9.0) * sin(clock * 5.3 + 1.0)) * 0.32 if talking else 0.0, 1.0 - exp(-dt * 18.0))
	for n: String in feeling:
		face[n] = lerpf(face.get(n, 0.0), feeling[n], 1.0 - exp(-dt * 4.0))
	express(face)
	express({"eyeBlinkLeft": b, "eyeBlinkRight": b, "jawOpen": maxf(mouth, bite)})
