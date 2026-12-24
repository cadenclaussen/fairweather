extends Node3D
## Fallen branches to pick up, and the ones Wren carries, which can be seen in his arms.

const NEAR := 9.0 # metres from the fire: how close to it branches lie under the trees, and how far
const FAR := 27.0
const APART := 4.0
const STAY := 1 # how many are left lying in the camp itself
const FULL := 5 # as many as a fire takes
const ROOM := 0.06 # metres kept free between a branch and a rock
const ENOUGH := 9 # when fewer are left to find, more turn up under other trees

var world: Node3D
var lying: Array[MeshInstance3D] = []
var carried := 0
var load_of := Node3D.new() # what is in his arms, seen from the eyes
var sticks: Array[MeshInstance3D] = []
var arms: Node3D
var spots: Array[Vector2] = []
var stones: Array[Array] = [] # every rock: from the world into its mesh, and the box round it
var look_again := 0.0
var shiver := 0.0 # his hands shake in the cold
var sway := 0.0
var breath := 0.0
var dip := 0.0
var lag := Vector2.ZERO
var looked := Vector2.ZERO

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	lying = world.branches
	for m: MeshInstance3D in world.rocks.find_children("*", "MeshInstance3D", true, false):
		var box := m.mesh.get_aabb().grow(ROOM / m.global_basis.get_scale().x)
		stones.append([m.global_transform.affine_inverse(), box])
	# the ones in the camp move aside if a rock is in the way
	for b: MeshInstance3D in lying.slice(0, STAY):
		var from := b.position
		var k := 0
		while _hits_rock(b) and k < 60:
			k += 1
			var p := Vector2(from.x, from.z) + Vector2.from_angle(k * 2.4) * 0.35 * sqrt(k)
			b.position = world.at(p.x, p.y, 0.03)
	spots = _under_trees(40)
	var next := STAY
	for p in spots:
		if next < lying.size() and _lay(lying[next], p, next - STAY):
			next += 1

## Beside the trunks nearest the camp, on ground that is easy to walk on
func _under_trees(count: int) -> Array[Vector2]:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var trunks: Array[Vector2] = []
	for cell: Array in world.bases.cells.values():
		for tree: Array in cell:
			var p := Vector2(tree[0].origin.x, tree[0].origin.z)
			if p.distance_to(world.FIRE) < FAR + 4.0:
				trunks.append(p)
	trunks.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(world.FIRE) < b.distance_squared_to(world.FIRE))
	var out: Array[Vector2] = []
	for t in trunks:
		var p := t + Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.9, 1.7)
		var far := p.distance_to(world.FIRE)
		if far < NEAR or far > FAR or world._slope(p.x, p.y) > 0.45 or p.distance_to(Vector2(-1.2, -2.8)) < 7.0:
			continue
		if trunks.any(func(o: Vector2) -> bool: return o.distance_to(p) < 0.7) or out.any(func(o: Vector2) -> bool: return o.distance_to(p) < APART):
			continue
		out.append(p)
		if out.size() == count:
			break
	return out

## Whether any part of this branch is in a rock, or almost touching one
func _hits_rock(b: MeshInstance3D) -> bool:
	var box := b.mesh.get_aabb()
	var reach := (b.global_basis * box.size).length() * 0.5
	for s in stones:
		var into: Transform3D = s[0] * b.global_transform
		var rock: AABB = s[1]
		if not rock.grow(reach * s[0].basis.get_scale().x).has_point(into * box.get_center()):
			continue
		for x in 15:
			for y in 3:
				for z in 15:
					if rock.has_point(into * (box.position + box.size * Vector3(x / 14.0, y / 2.0, z / 14.0))):
						return true
	return false

## Lays a branch here, turned so that it touches no rock. False if there is no room for it.
func _lay(b: MeshInstance3D, p: Vector2, i: int) -> bool:
	# dry wood is paler than the wet ground, so it can be found among the leaves
	var dry: StandardMaterial3D = b.mesh.surface_get_material(0).duplicate()
	dry.albedo_color = Color(1.65, 1.55, 1.42)
	b.material_override = dry
	var up := Vector3(world.height(p.x - 0.3, p.y) - world.height(p.x + 0.3, p.y), 0.6, world.height(p.x, p.y - 0.3) - world.height(p.x, p.y + 0.3)).normalized()
	b.position = world.at(p.x, p.y, 0.08)
	for turn in 8:
		b.basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, i * 2.4 + turn * PI / 8.0) * Basis.from_scale(Vector3.ONE * (1.55 + 0.12 * (i % 4)))
		if not _hits_rock(b):
			return true
	return false

## Lays one that has been burnt under another tree, somewhere he is not looking
func _more() -> void:
	var gone: Array[MeshInstance3D] = lying.filter(func(b: MeshInstance3D) -> bool: return not b.visible)
	if lying.size() - gone.size() >= ENOUGH or not gone:
		return
	var eye: Camera3D = world.player.cam
	var free := spots.filter(func(p: Vector2) -> bool:
		var to: Vector3 = world.at(p.x, p.y) - eye.global_position
		return to.length() > 9.0 and to.normalized().dot(-eye.global_basis.z) < 0.3 and not lying.any(func(b: MeshInstance3D) -> bool: return b.visible and Vector2(b.position.x, b.position.z).distance_to(p) < 1.0))
	free.shuffle()
	for p: Vector2 in free:
		if _lay(gone[0], p, randi() % 16):
			gone[0].visible = true
			return

func where(b: MeshInstance3D) -> Vector3:
	return b.global_transform * b.mesh.get_aabb().get_center()

func take(b: MeshInstance3D) -> void:
	b.visible = false
	carry(carried + 1)
	dip = 0.16

## Shows this many branches in his arms
func carry(n: int) -> void:
	carried = n
	if not sticks:
		_bundle()
	for i in sticks.size():
		sticks[i].visible = i < n

func _bundle() -> void:
	world.player.cam.add_child(load_of)
	for i in FULL:
		var s := MeshInstance3D.new()
		s.mesh = lying[i * 3 % lying.size()].mesh
		s.material_override = lying[STAY].material_override
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box := s.mesh.get_aabb()
		var row := [Vector3(0.0, 0.0, 0.0), Vector3(0.02, -0.004, 0.072), Vector3(-0.03, 0.045, 0.062), Vector3(0.04, -0.02, 0.145), Vector3(0.0, 0.058, 0.105)][i] as Vector3
		var b := Basis(Vector3.UP, PI / 2.0 + [0.10, -0.07, 0.03, 0.16, -0.14][i]) * Basis(Vector3.BACK, i * 1.9) * Basis(Vector3.RIGHT, [0.05, -0.04, 0.09, 0.0, -0.08][i])
		b = b * Basis.from_scale(Vector3(0.62, 0.62, 0.74 / box.size.z))
		s.transform = Transform3D(b, row - b * box.get_center())
		load_of.add_child(s)
		sticks.append(s)
	arms = preload("res://scripts/roll_body.gd").new()
	load_of.add_child(arms)
	arms.visible = true
	for m in arms.legs:
		m.visible = false
	for m in arms.arms:
		m.visible = not str(m.name).begins_with("jacket") # it tears in this pose
		var glove := StandardMaterial3D.new()
		glove.albedo_color = Color(0.30, 0.21, 0.15)
		glove.albedo_texture = load("res://assets/textures/brown_leather/brown_leather_diffuse.jpg")
		glove.normal_enabled = true
		glove.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
		glove.roughness = 0.8
		glove.uv1_triplanar = true
		glove.uv1_scale = Vector3.ONE * 7.0
		m.material_override = glove
	# the wood lies across his forearms and in his palms, with the fingers curled up round the front.
	# The two arms are not alike: a perfect mirror image looks like a robot.
	for i in 2:
		var left := i == 0
		var s := -1.0 if left else 1.0
		var side := ".L" if left else ".R"
		var wrist := Vector3(-0.205, -0.066, 0.055) if left else Vector3(0.165, -0.080, 0.042)
		var elbow := Vector3(-0.30, -0.20, 0.36) if left else Vector3(0.29, -0.17, 0.40)
		var fingers := Vector3(0.17, 0.18, -1.0).normalized() if left else Vector3(-0.14, 0.22, -1.0).normalized()
		var back := Vector3(-0.12, -1.0, -0.1).normalized() if left else Vector3(0.10, -1.0, -0.1).normalized()
		_sleeve(wrist + (elbow - wrist).normalized() * -0.028, elbow)
		arms._arm(side, s, elbow + Vector3(0, 0, 0.12), wrist, fingers, back)
		_grip(side, s, fingers, -back, 0.90 if left else 0.80)

## Closes the hand round the wood, joint by joint, towards the palm. The little finger closes the most.
func _grip(side: String, s: float, fingers: Vector3, palm: Vector3, tight: float) -> void:
	var skel: Skeleton3D = arms.skel
	var into := skel.global_basis.inverse() * load_of.global_basis
	for f in range(1, 6):
		var bends: Array = [0.92, -0.10, -0.05] if f == 1 else [0.46 + 0.025 * f, 0.62 + 0.02 * f, 0.32]
		# read them all first: moving one joint carries the later ones with it
		var joints: Array[int] = []
		var poses: Array[Transform3D] = []
		for j in range(1, 4):
			var b: int = arms.bones.find("finger%d-%d%s" % [f, j, side])
			joints.append(b)
			poses.append(skel.get_bone_global_pose(b))
		# each finger bends in its own plane, or neighbours lean into each other
		var along := (poses[1].origin - poses[0].origin).normalized()
		var axis := (into * (-fingers * s)).normalized() if f == 1 else along.cross(into * palm).normalized()
		var bent := Transform3D.IDENTITY
		for j in 3:
			var about := axis
			if f == 1 and j == 0:
				about = (into * (palm * -s + fingers * s * 0.75)).normalized() # the thumb opens out to the side, away from the fingers
			var turn := Basis(about, bends[j] * tight)
			var at := bent * poses[j].origin
			bent = Transform3D(turn, at - turn * at) * bent
			skel.set_bone_global_pose(joints[j], bent * poses[j])

## A coat sleeve from the wrist back to the elbow, with a few folds
func _sleeve(wrist: Vector3, elbow: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 26
	var sides := 20
	for i in rings + 1:
		var t := i / float(rings)
		# a cuff, and folds that slide round the arm
		var wide := lerpf(0.040, 0.056, t) + (0.006 if t < 0.12 else 0.0) - (0.005 if i == 0 else 0.0)
		for k in sides + 1:
			var a := k * TAU / sides
			var fold := (sin(t * 27.0 + sin(a + 0.6) * 2.6) * 0.0034 + sin(t * 49.0 - a * 2.0 + wrist.x * 30.0) * 0.0016) * smoothstep(0.12, 0.3, t)
			st.set_uv(Vector2(k / float(sides), t * 2.0))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a), sin(a), 0.0) * (wide + fold) + Vector3(0, -sin(t * PI) * 0.012, t * wrist.distance_to(elbow)))
	for i in rings:
		for k in sides:
			var n := i * (sides + 1) + k
			for j: int in [n, n + 1, n + sides + 1, n + 1, n + sides + 2, n + sides + 1]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.085, 0.105, 0.135)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.normal_scale = 0.5
	m.normal_texture = load("res://assets/textures/curly_teddy_natural/curly_teddy_natural_nor_gl.jpg")
	m.uv1_scale = Vector3(3, 3, 1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(Basis.looking_at(wrist - elbow), wrist)
	load_of.add_child(mi)

func _process(dt: float) -> void:
	look_again -= dt
	if look_again < 0.0:
		look_again = 1.0
		_more()
	if not sticks:
		return
	var p: CharacterBody3D = world.player
	load_of.visible = carried > 0 and p.rolling <= 0.0
	# the load lags behind when he turns, rocks as he walks, and dips when he bends for another branch
	var look := Vector2(p.rotation.y, p.cam.rotation.x)
	var turned := Vector2(angle_difference(looked.x, look.x), look.y - looked.y)
	looked = look
	lag = (lag + turned * 0.35).limit_length(0.13) * exp(-dt * 7.0)
	dip = lerpf(dip, 0.0, 1.0 - exp(-dt * 4.5))
	sway = lerpf(sway, minf(Vector2(p.velocity.x, p.velocity.z).length(), 4.0), 1.0 - exp(-dt * 6.0))
	breath += dt
	var step := sin(p.bob * 0.5)
	load_of.position = Vector3(step * 0.007 * sway + lag.x * 0.25, -0.245 - dip + absf(step) * 0.009 * sway + sin(breath * 1.5) * 0.003 - lag.y * 0.2, -0.56)
	load_of.position += Vector3(sin(breath * 47.0), sin(breath * 61.0 + 1.0), 0.0) * 0.0011 * shiver
	load_of.rotation = Vector3(-dip * 0.8 - lag.y * 0.5, -lag.x * 0.6, -0.035 + step * 0.012 * sway + lag.x * 0.35)
