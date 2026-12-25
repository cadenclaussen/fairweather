extends Node3D
## The hare of Day 2, lying in the snare or hanging from Wren's hand. The model is a rabbit: longer ears with black tips,
## longer legs and greyer fur (shaders/fur.gdshader) make it a hare. Its nose points along Z, and it is posed bone by bone.

const SIZE := 0.0215 # it is 23 units long
const SHELLS := 12
const LENGTH := 1.8 # half as long as the cut, as in fur.gdshader
const CUT := Vector3(0.0, 17.75, 4.95) # the middle of the cut, on the side of the neck, in the mesh as it was made (sitting up)
const SIDE := "_L" # the side that is up when it lies down
var model: Node3D
var skel: Skeleton3D
var alive := false # it breathes, and struggles now and then
var clock := 0.0
var bone := {}
var lying: Array[Quaternion] = []
var flesh: Array = [] # its mesh, to find places on it
var hide: MeshInstance3D
var found := {} # which triangle each place is on
var fight := 0.0
var held := 0.0 # 1 while a hand holds it down: it struggles less
var dying := -1.0 # seconds since the cut
var stir := 0.0 # how much its body moves now, for the hand on it
var fur: Array[ShaderMaterial] = []

func _ready() -> void:
	model = (load("res://assets/models/hare/hare.glb") as PackedScene).instantiate()
	model.scale = Vector3.ONE * SIZE
	add_child(model)
	for a: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
		a.queue_free()
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		bone[n.left(n.rfind("_"))] = i
	var body: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var skin: Texture2D = (body.get_active_material(0) as BaseMaterial3D).albedo_texture
	var last: ShaderMaterial
	for i in SHELLS:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fur.gdshader")
		m.set_shader_parameter("skin_t", skin)
		m.set_shader_parameter("layer", i / float(SHELLS - 1))
		if last:
			last.next_pass = m
		else:
			body.material_override = m
		last = m
		fur.append(m)
	# marks the ears for the shader, by the bones that move them, and the whiskers, which are loose pieces of a few corners
	var parts := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var by := (parts[Mesh.ARRAY_BONES] as PackedInt32Array).size() / points.size()
	var piece := _pieces(points, parts[Mesh.ARRAY_INDEX])
	var marks := PackedColorArray()
	# where the cut goes, on the side that is up: how far each corner is from it along the neck, and across it
	var along := Vector3(0.0, 0.45, 0.89)
	var across := Vector3.RIGHT.cross(along)
	across = across if across.y > 0.0 else -across
	var places := PackedVector2Array()
	for v in points.size():
		var ear := 0.0
		var end := 0.0
		for k in by:
			var b: int = parts[Mesh.ARRAY_BONES][v * by + k]
			var n: String = body.skin.get_bind_name(b)
			if not n:
				n = skel.get_bone_name(body.skin.get_bind_bone(b))
			var much: float = parts[Mesh.ARRAY_WEIGHTS][v * by + k]
			ear += much if n.begins_with("Ear") else 0.0
			end += much if n.begins_with("Ear2") or n.begins_with("EarEnd") else 0.0
		marks.append(Color(smoothstep(0.55, 1.0, end), ear, 1.0 if piece.count(piece[v]) < 40 else 0.0, smoothstep(-0.6, 0.0, points[v].x)))
		places.append(Vector2((points[v] - CUT).dot(along), (points[v] - CUT).dot(across)))
	parts[Mesh.ARRAY_COLOR] = marks
	parts[Mesh.ARRAY_TEX_UV2] = places
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	body.mesh = mesh
	flesh = parts
	hide = body
	body.extra_cull_margin = 0.3
	body.layers = 2 # the footprints are only pressed into layer 1

## Which piece of the mesh each corner belongs to: pieces that share no corner are apart
func _pieces(points: PackedVector3Array, corners: PackedInt32Array) -> PackedInt32Array:
	var of := PackedInt32Array()
	var first := {} # corners in the same place are one
	for i in points.size():
		var at := points[i].snapped(Vector3.ONE * 0.001)
		if not first.has(at):
			first[at] = i
		of.append(first[at])
	var moved := true
	while moved:
		moved = false
		for t in range(0, corners.size(), 3):
			var least := mini(of[corners[t]], mini(of[corners[t + 1]], of[corners[t + 2]]))
			for k in 3:
				var c := corners[t + k]
				if of[c] != least:
					of[first[points[c].snapped(Vector3.ONE * 0.001)]] = least
					of[c] = least
					moved = true
	return of

## Turns a bone so that the next one lies this way from it
func _aim(n: String, next: String, way: Vector3, longer := 1.0) -> void:
	var i: int = bone[n]
	var at := skel.get_bone_global_pose(i)
	var to := skel.get_bone_global_pose(bone[next]).origin - at.origin
	at.basis = Basis(Quaternion(to.normalized(), way.normalized())) * at.basis
	skel.set_bone_global_pose(i, at)
	if longer != 1.0:
		skel.set_bone_pose_position(bone[next], skel.get_bone_pose_position(bone[next]) * longer)

func _pose(legs: Array, front: Array, neck: Array, ears: Array) -> void:
	skel.reset_bone_poses()
	_aim("Neck_M", "Head_M", neck[0])
	_aim("Head_M", "Nose_M", neck[1])
	for s: String in ["_L", "_R"]:
		var x := 1.0 if s == "_L" else -1.0
		var k := 0 if s == SIDE else 1
		var hind: Array = legs[k]
		_aim("backHip" + s, "backKnee" + s, hind[0] * Vector3(x, 1, 1), 1.1)
		_aim("backKnee" + s, "backAnkle" + s, hind[1] * Vector3(x, 1, 1), 1.15)
		_aim("backAnkle" + s, "backToes" + s, hind[2] * Vector3(x, 1, 1), 1.2)
		_aim("backToes" + s, "backToes1" + s, hind[2] * Vector3(x, 1, 1))
		var fore: Array = front[k]
		_aim("frontHip" + s, "frontKnee" + s, fore[0] * Vector3(x, 1, 1))
		_aim("frontKnee" + s, "frontAnkle" + s, fore[1] * Vector3(x, 1, 1), 1.1)
		_aim("frontAnkle" + s, "frontToes" + s, fore[2] * Vector3(x, 1, 1), 1.1)
		var ear: Array = ears[k]
		for j in 3:
			var names := ["Ear", "Ear1", "Ear2", "EarEnd"]
			_aim(names[j] + s, names[j + 1] + s, ear[j] * Vector3(x, 1, 1), 1.3)
	lying.clear()
	for i in skel.get_bone_count():
		lying.append(skel.get_bone_pose_rotation(i))

## On its right side, stretched out, with its legs loose. It lies on the ground when this node does.
func lie() -> void:
	_pose([[Vector3(0.05, -0.80, -0.30), Vector3(0.0, -0.45, -0.85), Vector3(0.05, -0.80, -0.35)], [Vector3(0.0, -0.6, -0.65), Vector3(0.0, -0.25, -0.95), Vector3(0.0, -0.55, -0.75)]],
		[[Vector3(0.05, -0.9, 0.15), Vector3(0.0, -0.65, 0.55), Vector3(0.1, -0.85, 0.35)], [Vector3(0.0, -0.75, 0.5), Vector3(0.0, -0.4, 0.85), Vector3(0.0, -0.6, 0.75)]],
		[Vector3(0.0, 0.15, 0.95), Vector3(-0.10, -0.45, 0.85)],
		[[Vector3(0.22, 0.90, 0.10), Vector3(0.05, 0.95, 0.02), Vector3(-0.15, 0.95, -0.05)], [Vector3(0.0, 0.85, 0.45), Vector3(-0.2, 0.90, 0.35), Vector3(-0.25, 0.92, 0.2)]])
	model.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3.ONE * SIZE), Vector3(0.19, 0.085, -0.02))

## Head down, with this node where the hind feet are held
func hang() -> void:
	_pose([[Vector3(-0.35, -0.10, -0.95), Vector3(-0.15, -0.05, -1.0), Vector3(-0.05, 0.0, -1.0)], [Vector3(-0.35, -0.16, -0.95), Vector3(-0.15, -0.02, -1.0), Vector3(-0.10, 0.0, -1.0)]],
		[[Vector3(0.1, -0.55, 0.8), Vector3(0.0, -0.25, 0.95), Vector3(0.0, -0.1, 1.0)], [Vector3(0.1, -0.65, 0.7), Vector3(0.0, -0.35, 0.9), Vector3(0.0, -0.2, 1.0)]],
		[Vector3(0.0, 0.0, 1.0), Vector3(0.0, -0.35, 0.9)],
		[[Vector3(0.45, 0.35, 0.8), Vector3(0.25, 0.1, 0.95), Vector3(0.1, 0.0, 1.0)], [Vector3(0.45, 0.25, 0.85), Vector3(0.3, 0.05, 0.95), Vector3(0.15, 0.0, 1.0)]])
	var turn := Basis(Vector3.RIGHT, PI / 2.0) # its back to the front, its nose down
	var feet := (skel.get_bone_global_pose(bone["backToes_L"]).origin + skel.get_bone_global_pose(bone["backToes_R"]).origin) / 2.0
	model.transform = Transform3D(turn * Basis.from_scale(Vector3.ONE * SIZE), -(turn * feet) * SIZE)

## Where the wire closes, behind its ears
func neck() -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(bone["Neck_M"]).origin

## Where the cut is when the knife has drawn this much of it, from the throat (0) to the back of the neck (1)
func cut_at(t: float) -> Vector2:
	var y := lerpf(-LENGTH, LENGTH, t)
	return Vector2(y * 0.16, y)

## Where a place on its upper side is now in the world, as it is posed. `uv` is measured from the middle of the cut.
func surface(uv: Vector2) -> Vector3:
	var key := uv.snapped(Vector2.ONE * 0.05)
	if not found.has(key):
		found[key] = _find(key)
	var out := Vector3.ZERO
	var bones_of: PackedInt32Array = flesh[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = flesh[Mesh.ARRAY_WEIGHTS]
	var each := bones_of.size() / (flesh[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for part: Array in found[key]:
		var v: int = part[0]
		for k in each:
			var much := weights[v * each + k]
			if much > 0.0:
				var b := bones_of[v * each + k]
				var i := hide.skin.get_bind_bone(b)
				if hide.skin.get_bind_name(b):
					i = skel.find_bone(hide.skin.get_bind_name(b))
				out += skel.get_bone_global_pose(i) * hide.skin.get_bind_pose(b) * (flesh[Mesh.ARRAY_VERTEX][v] as Vector3) * much * part[1]
	return skel.global_transform * out

## Its upper side as it lies now, near this place in the world, as triangles in the space of `into`: for a hand on it.
## The hairs give way under a glove, so only a third of their length counts.
func hide_near(at: Vector3, far: float, into: Transform3D) -> PackedVector3Array:
	var points: PackedVector3Array = flesh[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = flesh[Mesh.ARRAY_NORMAL]
	var bones_of: PackedInt32Array = flesh[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = flesh[Mesh.ARRAY_WEIGHTS]
	var each := bones_of.size() / points.size()
	var moves: Array[Transform3D] = []
	for b in hide.skin.get_bind_count():
		var i := skel.find_bone(hide.skin.get_bind_name(b)) if hide.skin.get_bind_name(b) else hide.skin.get_bind_bone(b)
		moves.append(into * skel.global_transform * skel.get_bone_global_pose(i) * hide.skin.get_bind_pose(b))
	var now := PackedVector3Array()
	for v in points.size():
		var p := Vector3.ZERO
		for k in each:
			if weights[v * each + k] > 0.0:
				p += moves[bones_of[v * each + k]] * (points[v] + normals[v] * 0.35 * 0.33) * weights[v * each + k]
		now.append(p)
	var out := PackedVector3Array()
	var corners: PackedInt32Array = flesh[Mesh.ARRAY_INDEX]
	var middle := into * at
	for t in range(0, corners.size(), 3):
		if now[corners[t]].distance_to(middle) < far:
			for k in 3:
				out.append(now[corners[t + k]])
	return out

## The three corners round a place and how much of each, or the nearest corner
func _find(uv: Vector2) -> Array:
	var at: PackedVector2Array = flesh[Mesh.ARRAY_TEX_UV2]
	var marks: PackedColorArray = flesh[Mesh.ARRAY_COLOR]
	var corners: PackedInt32Array = flesh[Mesh.ARRAY_INDEX]
	var best := []
	var out := -INF
	for t in range(0, corners.size(), 3):
		var a := at[corners[t]]
		if absf(a.x - uv.x) > 3.0 or absf(a.y - uv.y) > 3.0: # too far off to hold it
			continue
		var i := PackedInt32Array([corners[t], corners[t + 1], corners[t + 2]])
		var ab := at[i[1]] - a
		var ac := at[i[2]] - a
		var whole := ab.cross(ac)
		if absf(whole) < 0.000001:
			continue
		var v := (uv - a).cross(ac) / whole
		var w := ab.cross(uv - a) / whole
		var high: float = (flesh[Mesh.ARRAY_VERTEX][i[0]] as Vector3).x
		if v >= 0.0 and w >= 0.0 and v + w <= 1.0 and high > out and marks[i[0]].g < 0.3 and marks[i[0]].b < 0.5: # the outermost, if the skin is folded
			out = high
			best = [[i[0], 1.0 - v - w], [i[1], v], [i[2], w]]
	if not best:
		var near := 0
		for v in at.size():
			if marks[v].a > 0.3 and marks[v].g < 0.3 and at[v].distance_to(uv) < at[near].distance_to(uv):
				near = v
		best = [[near, 1.0]]
	return best

## How far the cut has been drawn, and how much blood is in the fur round it
func wound(cut: float, wet: float) -> void:
	for m in fur:
		m.set_shader_parameter("cut", cut)
		m.set_shader_parameter("wet", wet)

func _process(dt: float) -> void:
	if not alive or lying.is_empty():
		stir = 0.0
		return
	if dying >= 0.0:
		_die(dt)
		return
	clock += dt
	# quick, shallow breaths, and a short struggle every few seconds
	var round_of := fmod(clock, 5.2)
	fight = move_toward(fight, 1.0 if round_of < 0.9 else 0.0, dt * 6.0)
	for n: String in ["Spine1_M", "Spine2_M", "backHip_L", "backKnee_L", "frontHip_L", "Head_M"]:
		var i: int = bone[n]
		var a := sin(clock * 17.0) * 0.012 if n.begins_with("Spine") else 0.0
		a += sin(clock * 21.0 + i) * 0.20 * fight * (1.0 - 0.65 * held) * (0.3 if n.begins_with("Spine") or n == "Head_M" else 1.0)
		skel.set_bone_pose_rotation(i, lying[i] * Quaternion(Vector3.BACK, a))
	stir = sin(clock * 17.0) * 0.2 + sin(clock * 21.0) * fight * (1.0 - 0.65 * held)

## It kicks hard, then less, with a last twitch. Its breath slows and stops, and its head sinks.
func _die(dt: float) -> void:
	dying += dt
	clock += dt
	var kick := maxf(smoothstep(0.05, 0.15, dying) * (1.0 - smoothstep(0.7, 1.5, dying)), 0.45 * smoothstep(1.9, 2.0, dying) * (1.0 - smoothstep(2.2, 2.6, dying)))
	kick = maxf(kick, 0.22 * smoothstep(3.6, 3.65, dying) * (1.0 - smoothstep(3.75, 4.0, dying)))
	var breath := 1.0 - smoothstep(1.0, 4.6, dying)
	var slack := smoothstep(1.2, 4.8, dying)
	stir = sin(clock * 27.0) * kick + sin(dying * 9.0) * 0.3 * breath
	for n: String in ["Spine1_M", "Spine2_M", "backHip_L", "backKnee_L", "backHip_R", "backKnee_R", "frontHip_L", "Head_M"]:
		var i: int = bone[n]
		var body := n.begins_with("Spine") or n == "Head_M"
		var a := sin(dying * 9.0) * 0.018 * breath if n.begins_with("Spine") else 0.0
		a += sin(clock * 27.0 + i) * kick * (0.06 if body else 0.36)
		a += slack * (0.10 if n == "Head_M" else 0.0)
		skel.set_bone_pose_rotation(i, lying[i] * Quaternion(Vector3.BACK, a))
	if dying > 5.0:
		alive = false
