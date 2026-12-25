extends Node3D
## The bear's den (docs/wildlife.md): a black hole under the roots of a fallen tree, between two boulders, on the slope east of the
## wreck. Bare trodden earth lies in front of it, and the nearest trunks have been clawed.

var world: Node3D
var front := Vector3.ZERO # where the bear likes to be

func _init(w: Node3D, at: Vector2) -> void:
	world = w
	position = w.at(at.x, at.y)
	var up := Vector2(w.height(at.x + 3, at.y) - w.height(at.x - 3, at.y), w.height(at.x, at.y + 3) - w.height(at.x, at.y - 3)).normalized()
	rotation.y = atan2(-up.x, -up.y) # -Z goes into the hill, +Z looks out of it
	front = w.at(at.x - up.x * 7.5, at.y - up.y * 7.5)

func _ready() -> void:
	_hole()
	var boulder: Mesh = world.meshes("res://assets/models/boulder_01/boulder_01.gltf")[0]
	_rock(boulder, Vector3(-1.62, 0.2, 0.55), 0.5, 2.3)
	_rock(boulder, Vector3(1.62, 0.1, 0.50), 2.2, 2.3)
	_rock(boulder, Vector3(0.25, 1.75, -1.25), 4.0, 3.1)
	for q: Array in [[Vector3(-0.2, 1.42, 0.35), 1.45, -0.16], [Vector3(0.9, 1.75, -0.4), 1.9, 0.12]]:
		for m: Mesh in world.meshes("res://assets/models/dead_tree_trunk/dead_tree_trunk.gltf").slice(0, 1):
			var log_ := MeshInstance3D.new()
			log_.mesh = m
			var box := m.get_aabb()
			var long := maxf(box.size.x, box.size.z)
			var s := 4.4 / long
			log_.basis = Basis(Vector3.BACK, q[2]) * Basis(Vector3.UP, q[1] if box.size.z > box.size.x else q[1] - PI / 2.0) * Basis.from_scale(Vector3.ONE * s)
			log_.position = q[0] - log_.basis * box.get_center()
			log_.visibility_range_end = 160.0
			add_child(log_)
	_roots()
	_earth()
	_claws()

func _rock(mesh: Mesh, at: Vector3, yaw: float, wide: float) -> void:
	var box := mesh.get_aabb()
	var s := wide / maxf(box.size.x, box.size.z)
	var body := StaticBody3D.new()
	body.basis = Basis(Vector3.UP, yaw)
	var g := to_global_flat(at)
	body.position = Vector3(at.x, at.y + (world.height(g.x, g.z) - position.y) * (1.0 if at.y < 1.0 else 0.0), at.z) - body.basis * (box.get_center() * s) + Vector3.UP * box.size.y * s * 0.22
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.scale = Vector3.ONE * s
	m.visibility_range_end = 240.0
	body.add_child(m)
	var c := CollisionShape3D.new()
	c.shape = mesh.create_convex_shape(true, true)
	c.scale = m.scale
	body.add_child(c)
	add_child(body)

func to_global_flat(p: Vector3) -> Vector3:
	return position + Basis(Vector3.UP, rotation.y) * p

## The dark inside: a hollow that goes back into the hill and gets blacker
func _hole() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 7
	const SIDES := 20
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var bumps := []
	for i in SIDES:
		bumps.append(r.randf_range(0.88, 1.10))
	for i in RINGS:
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			var t := i / (RINGS - 1.0)
			var wide: float = lerpf(1.0, 0.25, t * t) * bumps[k % SIDES]
			st.set_color(Color(0.030, 0.021, 0.014) * lerpf(1.0, 0.0, minf(1.0, t * 2.5)))
			st.add_vertex(Vector3(cos(a) * 1.05 * wide, 0.30 + sin(a) * 0.86 * wide, 0.42 - t * 2.4))
	for i in RINGS - 1:
		for k in SIDES:
			var p := i * (SIDES + 1) + k
			for q: int in [p, p + 1, p + SIDES + 2, p, p + SIDES + 2, p + SIDES + 1]:
				st.add_index(q)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = false
	st.set_material(m)
	var hole := MeshInstance3D.new()
	hole.mesh = st.commit()
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hole)

## Roots hang down over the opening
func _roots() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for i in 15:
		var x := lerpf(-1.15, 1.15, i / 14.0) + r.randf_range(-0.05, 0.05)
		var p := Vector3(x, 1.36 - x * x * 0.22, 0.62 + r.randf_range(-0.12, 0.10))
		var way := Vector3(r.randf_range(-0.35, 0.35), -1.0, r.randf_range(0.0, 0.35))
		var long := r.randf_range(0.35, 0.95) * (0.55 + 0.6 * absf(x))
		var thick := r.randf_range(0.014, 0.042)
		for s in 8:
			for k in 6:
				var a := TAU * k / 6.0
				var out := Vector3(cos(a), 0, sin(a))
				st.set_normal(out)
				st.set_uv(Vector2(k / 6.0, s * 0.2))
				st.add_vertex(p + out * thick * lerpf(1.0, 0.15, s / 7.0))
			p += way.normalized() * long / 7.0
			way += Vector3(r.randf_range(-0.45, 0.45), 0.10, r.randf_range(-0.3, 0.3))
		for s in 7:
			for k in 6:
				var a := count + s * 6 + k
				var b := count + s * 6 + (k + 1) % 6
				for q: int in [a, b, b + 6, a, b + 6, a + 6]:
					st.add_index(q)
		count += 48
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.12, 0.085)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	var roots := MeshInstance3D.new()
	roots.mesh = st.commit()
	add_child(roots)

func _decal(at: Vector3, turn: Basis, size: Vector3, picture: Image, albedo := 1.0) -> void:
	var d := Decal.new()
	picture.generate_mipmaps()
	d.texture_albedo = ImageTexture.create_from_image(picture)
	d.size = size
	d.albedo_mix = albedo
	d.basis = turn
	d.position = at
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 60.0
	d.distance_fade_length = 20.0
	add_child(d)

## Trodden earth in front
func _earth() -> void:
	var n := FastNoiseLite.new()
	n.seed = 9
	n.frequency = 0.05
	var i := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 64, y - 64).length() / 64.0 + n.get_noise_2d(x, y) * 0.35
			var c := Color(0.115, 0.082, 0.056).lightened(0.10 * n.get_noise_2d(x * 4.0, y * 4.0))
			c.a = smoothstep(0.95, 0.45, d) * 0.92
			i.set_pixel(x, y, c)
	_decal(Vector3(0, -0.6, 3.0), Basis.IDENTITY, Vector3(5.2, 5.0, 6.4), i)

## Long pale gashes in the bark, as high as it can reach
func _claws() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var i := Image.create_empty(64, 128, false, Image.FORMAT_RGBA8)
	i.fill(Color(0.42, 0.29, 0.17, 0.0))
	for stroke in 9:
		var x := 9.0 + (stroke % 5) * 10.5 + (5.0 if stroke > 4 else 0.0)
		var top := r.randi_range(4, 30) + (34 if stroke > 4 else 0)
		var long := r.randi_range(46, 74)
		var lean := r.randf_range(-0.05, 0.14)
		for y in long:
			if top + y > 127:
				break
			var t := y / float(long)
			var wide := 2.1 * sin(PI * pow(t, 0.7)) + 0.4
			for k in range(-4, 5):
				var px := int(x + lean * y) + k
				if px >= 0 and px < 64:
					var edge := absf(k) / wide
					var c := Color(0.50, 0.35, 0.20) if edge < 0.65 else Color(0.09, 0.06, 0.04)
					c.a = smoothstep(1.5, 1.0, edge)
					if c.a > i.get_pixel(px, top + y).a:
						i.set_pixel(px, top + y, c)
	var done := 0
	var near := []
	for j in range(-1, 2):
		for k in range(-1, 2):
			near.append_array(world.bases.cells.get(Vector2i(floori(front.x / 24.0) + j, floori(front.z / 24.0) + k), []))
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0].origin.distance_to(front) < b[0].origin.distance_to(front))
	for t: Array in near:
		var wide: float = t[2] * t[0].basis.x.length()
		if wide < 0.09 or done >= 4:
			continue
		done += 1
		var to: Vector3 = (front - t[0].origin) * Vector3(1, 0, 1)
		var out := to.normalized()
		var at: Vector3 = t[0].origin + Vector3.UP * r.randf_range(1.35, 1.75) + out * wide
		var turn := Basis(Vector3.UP.cross(out), out, Vector3.UP.cross(out).cross(out))
		_decal(to_local_flat(at), Basis(Vector3.UP, -rotation.y) * turn, Vector3(wide * 1.9, wide * 1.6, wide * 3.8), i.duplicate())

func to_local_flat(p: Vector3) -> Vector3:
	return Basis(Vector3.UP, -rotation.y) * (p - position)
