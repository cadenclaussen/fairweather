extends Node3D
## The snare of Day 2, and what is made for it: the loop Wren holds, the loop set
## between the trees with the hare in it, his knife, and the meat on sticks. The story is scripts/day_two.gd.

const LOOP := 0.050 # half as wide as the loop, and how high above the ground it hangs
const HIGH := 0.075
const STAKE := -0.17 # how far the stick stands to the side of the hare's way: on Wren's right
const BLED := 0.165 # how far from the snare the blood reaches the ground, on his side
const REST := Vector2(4.05, 0.62) # beside the ring of stones, on their side of it
const Blood := preload("res://scripts/blood.gd")
const COOKING: Array[Vector2] = [Vector2(0.26, 0.64), Vector2(0.50, 0.50)] # from the middle of the fire: where the sticks stand
# what ration.hold() calls each of these, once hand_over() has been called
var knife_held := 0
var loop_held := 0
var meat_held := 0
var hare_held := 0
var pieces: Array[Node3D] = [] # of the meat in his hand, from the bottom up
var rest: Node3D # the dead hare by the fire
var bled := 0.0 # how much of its blood is in the frost
var pull: Node3D # the wire to the caught hare
var world: Node3D
var tracks: Node3D
var loose: Node3D # the copper at the wreck (split_cable.gd)
var trap := Node3D.new() # the stick and the loop, set
var ring: MeshInstance3D # the open loop
var hare: Node3D # caught
var meat: Array[Node3D] = [] # over the fire
var knife: Node3D
var loop: Node3D
var stick: Node3D # the meat in his hand
var carried: Node3D # the hare in his hand
var steel := StandardMaterial3D.new()
var bark := StandardMaterial3D.new()
var flesh: Array[StandardMaterial3D] = []

func _init(w: Node3D, t: Node3D) -> void:
	world = w
	tracks = t

func _ready() -> void:
	_materials()
	_make()

func _materials() -> void:
	steel.albedo_color = Color(0.47, 0.26, 0.14) # copper
	steel.metallic = 0.55
	steel.roughness = 0.38
	bark.albedo_color = Color(0.30, 0.22, 0.15)
	bark.roughness = 0.95
	bark.normal_enabled = true
	bark.normal_scale = 1.4
	bark.normal_texture = load("res://assets/textures/rock_face_03/rock_face_03_nor_gl.jpg")
	bark.uv1_triplanar = true
	bark.uv1_scale = Vector3(14, 3, 14)
	for c: Color in [Color(0.50, 0.20, 0.16), Color(0.23, 0.105, 0.045)]: # raw and roasted
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.45
		m.normal_enabled = true
		m.normal_scale = 1.5
		m.normal_texture = bark.normal_texture
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 16.0
		flesh.append(m)

func _make() -> void:
	loose = world.wreck.line.cable.bare
	# the loop between the trees
	add_child(trap)
	var at := tracks.PATH[tracks.SNARE] as Vector2
	trap.position = world.at(at.x, at.y)
	trap.basis = Basis.looking_at(-tracks.way) # Z is the way the hare runs
	trap.add_child(tube(PackedVector3Array([Vector3(STAKE, -0.12, 0.0), Vector3(STAKE - 0.004, 0.10, 0.004), Vector3(STAKE + 0.006, 0.27, 0.0), Vector3(STAKE + 0.002, 0.40, -0.006)]), 0.011, bark))
	ring = tube(_ring(LOOP, Vector3(0.0, HIGH + LOOP, 0.0), Vector3(STAKE, 0.24, 0.0)), 0.0021, steel)
	trap.add_child(ring)
	trap.visible = false

## A loop with a twisted eye, and the end of the wire running off to `to`
func _ring(wide: float, middle: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := (to - middle).normalized()
	var side := from.cross(Vector3.BACK).normalized()
	for i in 49:
		var a := i / 48.0 * TAU
		var r := wide * (1.0 + 0.05 * sin(a * 3.0 + 1.0))
		out.append(middle + (from * cos(a) + side * sin(a)) * r + Vector3.BACK * 0.003 * sin(a * 2.0))
	var eye := middle + from * wide
	for i in 25: # wound twice round itself
		var a := i / 24.0 * TAU * 2.0
		out.append(eye + from * (0.004 + i * 0.0006) + side * cos(a) * 0.003 + Vector3.BACK * sin(a) * 0.003)
	for i in 12:
		var t := (i + 1) / 12.0
		out.append(eye.lerp(to, t) + Vector3.DOWN * sin(t * PI) * 0.006 + from * 0.018 * (1.0 - t))
	return out

## A rod that follows these points
static func tube(points: PackedVector3Array, wide: float, m: Material, ends := 1.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 8
	var side := Vector3.ZERO
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if not side:
			side = along.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		side = (side - along * side.dot(along)).normalized()
		var r := wide * lerpf(1.0, ends, i / float(points.size() - 1))
		for k in sides + 1:
			var a := k * TAU / sides
			st.set_smooth_group(0)
			st.set_uv(Vector2(k / float(sides), i / float(points.size())))
			st.add_vertex(points[i] + (side * cos(a) + along.cross(side) * sin(a)) * r)
	for i in points.size() - 1:
		for k in sides:
			var n := i * (sides + 1) + k
			for j: int in [n, n + 1, n + sides + 1, n + 1, n + sides + 2, n + sides + 1]:
				st.add_index(j)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	return mi

func gap() -> Vector3:
	return trap.global_position + Vector3.UP * 0.15

## Shows the snare as it is at this moment: not there, set, or with the hare in it
func show_trap(set_up: bool, caught := false, alive := false) -> void:
	trap.visible = set_up
	ring.visible = not caught
	if caught and not hare:
		hare = preload("res://scripts/hare.gd").new()
		trap.add_child(hare)
		hare.lie()
		hare.rotation.y = -1.72 # across his view, with its head on his right
		var off: Vector3 = trap.to_local(hare.neck())
		hare.position = Vector3(-off.x + 0.01, 0.0, -off.z - 0.09)
		_settle(hare)
		var to: Vector3 = trap.to_local(hare.neck()) + Vector3(0.0, 0.055, 0.05) # it comes out of the fur on top
		pull = tube(PackedVector3Array([to, to.lerp(Vector3(STAKE, 0.24, 0.0), 0.5) + Vector3.DOWN * 0.01, Vector3(STAKE, 0.24, 0.0)]), 0.0021, steel)
		trap.add_child(pull)
	if hare:
		pull.visible = caught
		hare.visible = caught
		hare.alive = alive

## Blood in the ground under its neck, from none to all of it (ground.gdshader). It stays there.
func stain(much: float) -> void:
	bled = much
	var at: Vector3 = trap.global_position - tracks.way * BLED + tracks.way.cross(Vector3.UP) * 0.015
	tracks.cover(at, 0.34, much)
	world.ground_mat.set_shader_parameter("blood_at", at)
	world.ground_mat.set_shader_parameter("blood", much)

## Blood on the blade of a knife
func bloody(k: Node3D) -> void:
	(k.get_node("blade") as MeshInstance3D).mesh = _blade(true)

## The dead hare on the ground beside the ring of stones
func lay_by_fire(there: bool) -> void:
	if there and not rest:
		rest = preload("res://scripts/hare.gd").new()
		add_child(rest)
		rest.lie()
		rest.wound(1.0, 0.8)
		rest.position = world.at(REST.x, REST.y)
		rest.rotation.y = 2.2
		_settle(rest)
	if rest:
		rest.visible = there

## Lays the hare along the slope of the ground
func _settle(hare: Node3D) -> void:
	var p: Vector3 = hare.global_position
	var up := Vector3(world.height(p.x - 0.25, p.z) - world.height(p.x + 0.25, p.z), 0.5, world.height(p.x, p.z - 0.25) - world.height(p.x, p.z + 0.25)).normalized()
	hare.global_basis = Basis(Quaternion(Vector3.UP, up)) * hare.global_basis
	hare.global_position.y = world.height(p.x, p.z)

## Pieces of meat on a stick, which stands along Y
func skewer(cooked: bool, seed_of: int, below := 0.20) -> Node3D:
	var out := Node3D.new()
	out.add_child(tube(PackedVector3Array([Vector3(0, -below, 0), Vector3(0.004, 0.0, 0.002), Vector3(-0.002, 0.17, 0), Vector3(0, 0.30, 0.002)]), 0.0052, bark, 0.5))
	var lumps := FastNoiseLite.new()
	lumps.seed = seed_of
	lumps.frequency = 0.9
	for i in 4:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 20
		ball.rings = 12
		var a := ball.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var n := v[k]
			var square := Vector3(signf(n.x) * pow(absf(n.x), 0.7), signf(n.y) * pow(absf(n.y), 0.7), signf(n.z) * pow(absf(n.z), 0.7))
			v[k] = square * (1.0 + 0.30 * lumps.get_noise_3dv(n * 1.4 + Vector3.ONE * i * 5.0)) * Vector3(0.019, 0.0155, 0.016)
		a[Mesh.ARRAY_VERTEX] = v
		var raw := ArrayMesh.new()
		raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var st := SurfaceTool.new()
		st.create_from(raw, 0)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = flesh[1 if cooked else 0]
		mi.position = Vector3(0, 0.135 + i * 0.033, 0)
		mi.rotation = Vector3(0.15 * sin(i * 2.0 + seed_of), i * 1.3 + seed_of, 0.2 * cos(i * 3.0))
		mi.name = "piece%d" % i
		out.add_child(mi)
	return out

## Two sticks of meat leaning in over the fire
func cook(cooked: bool) -> void:
	uncook()
	for i in COOKING.size():
		var s := skewer(cooked, i + 1)
		add_child(s)
		var off := COOKING[i]
		var foot: Vector3 = world.at(world.fire.position.x + off.x, world.fire.position.z + off.y)
		var over: Vector3 = world.fire.global_position + Vector3(off.x * 0.32, 0.46, off.y * 0.32)
		var up := (over - foot).normalized()
		s.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), over - up * 0.20)
		for m: Node3D in s.get_children():
			if m.name.begins_with("piece"):
				m.scale = Vector3(1.4, 1.0, 1.4) # it shrinks as it cooks, and is seen from further away
		s.add_child(tube(PackedVector3Array([Vector3(0, -0.19, 0), Vector3(0.003, -0.4, 0), Vector3(0, -foot.distance_to(over) + 0.13, 0)]), 0.0062, bark))
		meat.append(s)

func uncook() -> void:
	for s in meat:
		s.queue_free()
	meat.clear()

## What he holds in his hand, made the first time it is needed. ration.gd shows one of them at a time.
func hand_over(ration: Node3D) -> void:
	if knife:
		return
	knife = make_knife()
	knife_held = ration.add(knife, 0.0)
	loop = Node3D.new()
	loop.add_child(tube(_ring(LOOP, Vector3(0, 0.112, 0), Vector3(0.002, -0.06, 0)), 0.0020, steel))
	loop_held = ration.add(loop, 0.0)
	stick = skewer(true, 1)
	meat_held = ration.add(stick, -0.02)
	for i in 4:
		pieces.append(stick.get_node("piece%d" % i))
	carried = Node3D.new()
	var h: Node3D = preload("res://scripts/hare.gd").new()
	carried.add_child(h)
	hare_held = ration.add(carried, 0.05)
	h.hang()
	h.wound(1.0, 0.8)
	h.position.z = -0.012

## A hunting knife: a wooden handle, a small steel guard and a broad blade that curves up to its point.
## Y runs along it from the handle to the point, and the edge is on the side of -X.
func make_knife() -> Node3D:
	var out := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.20, 0.105, 0.055)
	wood.roughness = 0.5
	wood.normal_enabled = true
	wood.normal_scale = 0.35
	wood.normal_texture = bark.normal_texture
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3(30, 5, 30)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.50, 0.51, 0.53)
	metal.metallic = 0.9
	metal.roughness = 0.34
	# how wide and how thick it is along its length
	_shape(out, wood, [[-0.062, 0.010, 0.008], [-0.058, 0.0155, 0.0115], [-0.045, 0.0150, 0.0115], [-0.015, 0.0130, 0.0110], [0.015, 0.0145, 0.0115], [0.040, 0.0125, 0.0105], [0.050, 0.0125, 0.0105]])
	_shape(out, metal, [[0.049, 0.0125, 0.0105], [0.050, 0.0200, 0.0110], [0.056, 0.0200, 0.0105], [0.057, 0.0125, 0.0045]])
	var blade := StandardMaterial3D.new()
	blade.albedo_color = Color(0.62, 0.63, 0.66)
	blade.metallic = 0.85
	blade.roughness = 0.27
	blade.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.name = "blade"
	mi.mesh = _blade(false)
	mi.material_override = blade
	out.add_child(mi)
	return out

## A solid with an oval cut, given as [how far along, half as wide, half as thick]
func _shape(on: Node3D, m: Material, rows: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 20
	for r: Array in rows:
		for k in sides + 1:
			var a := k * TAU / sides
			st.set_smooth_group(0)
			st.set_uv(Vector2(k / float(sides), r[0]))
			st.add_vertex(Vector3(cos(a) * r[1], r[0], sin(a) * r[2]))
	for end: int in [0, rows.size() - 1]:
		st.add_vertex(Vector3(0, rows[end][0], 0))
	var middle := rows.size() * (sides + 1)
	for i in rows.size() - 1:
		for k in sides:
			var n := i * (sides + 1) + k
			for j: int in [n, n + 1, n + sides + 1, n + 1, n + sides + 2, n + sides + 1]:
				st.add_index(j)
	for k in sides:
		var n := (rows.size() - 1) * (sides + 1) + k
		for j: int in [k + 1, k, middle, n, n + 1, middle + 1]:
			st.add_index(j)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	on.add_child(mi)

func _blade(blood: bool) -> ArrayMesh:
	const LONG := 0.118
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var across := 10
	var smear := FastNoiseLite.new()
	smear.seed = 3
	smear.frequency = 26.0
	for face: float in [1.0, -1.0]:
		for i in n + 1:
			var t := i / float(n)
			var back := lerpf(0.0105, -0.001, smoothstep(0.55, 1.0, t) * 0.9)
			var edge := -0.0150 + 0.0140 * pow(t, 5.0) - 0.0012 * sin(t * PI)
			for k in across + 1:
				var q := k / float(across) # 0 at the back, 1 at the edge
				var x := lerpf(back, edge, q)
				var fat := 0.0017 * (1.0 if q < 0.55 else 1.0 - (q - 0.55) / 0.45) * (1.0 - 0.8 * t * t)
				var c := Color.WHITE if q < 0.60 else Color(1.25, 1.25, 1.25)
				if blood:
					var in_it := smoothstep(-0.10, 0.25, smear.get_noise_2d(x * 0.8, t * 0.10) + (q - 0.62) * 1.1 + smoothstep(0.25, 0.5, t) * 0.55 - 0.18)
					c = c.lerp(Color(0.135, 0.006, 0.005), in_it * 0.96)
				st.set_smooth_group(-1 if q >= 0.6 else 0)
				st.set_color(c)
				st.add_vertex(Vector3(x, 0.054 + t * LONG, fat * face))
	for f in 2:
		for i in n:
			for k in across:
				var a := f * (n + 1) * (across + 1) + i * (across + 1) + k
				var b := a + across + 1
				for j: int in ([a, b, a + 1, a + 1, b, b + 1] if f == 0 else [a, a + 1, b, a + 1, b + 1, b]):
					st.add_index(j)
	st.generate_normals()
	return st.commit()
