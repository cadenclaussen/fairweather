extends Node3D
## Keep physics and root detail local even when a whole hillside is one MultiMesh.
const CELL := 24.0
var cells := {}
var active := {}
var last := Vector2i.MAX
var soil: Callable
var buried := false # the feet of the trees are under the snow
var bark := ShaderMaterial.new()

func _init(surface: Callable, noise: Texture2D) -> void:
	soil = surface
	bark.shader = preload("res://shaders/roots.gdshader")
	bark.set_shader_parameter("noise_t", noise)

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))

func register(t: Transform3D, stem: PackedVector3Array, radius: float, roots := true) -> void:
	var key := _cell(t.origin)
	if not cells.has(key):
		cells[key] = []
	cells[key].append([t, stem, radius, roots])

func update_around(p: Vector3) -> void:
	var center := _cell(p)
	if last != Vector2i.MAX:
		var delta := (Vector2(p.x, p.z) - (Vector2(last) + Vector2.ONE * 0.5) * CELL).abs()
		if maxf(delta.x, delta.y) < CELL * 0.5 + 2.0:
			return
	last = center
	for key: Vector2i in active.keys():
		var delta := (key - center).abs()
		if maxi(delta.x, delta.y) <= 1:
			continue
		active[key].queue_free()
		active.erase(key)
	for j in range(-1, 2):
		for i in range(-1, 2):
			var key := center + Vector2i(i, j)
			if cells.has(key) and not active.has(key):
				_build(key)

func _build(key: Vector2i) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(key.x * CELL, 0, key.y * CELL)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for item: Array in cells[key]:
		var t: Transform3D = item[0]
		var stem: PackedVector3Array = item[1]
		var r: float = item[2] * t.basis.x.length()
		for i in range(1, stem.size()):
			var start := t * stem[i - 1]
			var end := t * stem[i]
			var cap := CapsuleShape3D.new()
			cap.radius = r * (1.0 if i == 1 else 0.9)
			cap.height = start.distance_to(end) + 2.0 * cap.radius
			var c := CollisionShape3D.new()
			c.shape = cap
			c.position = (start + end) * 0.5 - body.position
			c.quaternion = Quaternion(Vector3.UP, (end - start).normalized())
			body.add_child(c)
		if item[3] and not buried:
			_flare(st, body.position, t, stem, r, count)
			count += 1
	if count > 0:
		st.generate_normals()
		st.set_material(bark)
		var mi := MeshInstance3D.new()
		mi.name = "RootFlares"
		mi.mesh = st.commit()
		mi.visibility_range_end = 22.0
		body.add_child(mi)
	active[key] = body
	add_child(body)

# The upper ring disappears into the trunk. Irregular ridges widen downhill
# and each tip goes beneath the actual terrain triangle under it.
const SIDES := 24
const RINGS := 5
func _flare(st: SurfaceTool, offset: Vector3, t: Transform3D, stem: PackedVector3Array, r: float, index: int) -> void:
	var a := t * stem[0]
	var b := t * stem[1]
	var ground: float = soil.call(a.x, a.z)
	var center := a.lerp(b, (ground - a.y) / (b.y - a.y))
	var top := center + (b - a).normalized() * r * 3.5
	var first := index * SIDES * RINGS
	for i in SIDES:
		var angle := TAU * i / SIDES
		var dir := (t.basis * Vector3(cos(angle), 0, sin(angle))).normalized()
		var ridge := pow(maxf(0.0, cos(angle * 5.0 + sin(angle * 3.0))), 2.0)
		var reach := 1.35 + ridge * (2.2 + sin(angle * 2.0))
		for j in RINGS:
			var f := float(j) / (RINGS - 1)
			var p := top.lerp(center, f) + dir * r * (0.64 + reach * f * f)
			var h: float = soil.call(p.x, p.z)
			p.y = lerpf(top.y, h, 1.0 - pow(1.0 - f, 2.6)) + r * (ridge * sin(f * PI) * 0.48 - 0.55 * pow(f, 6))
			st.set_color(Color(0.55 + 0.45 * ridge, 1.0 - f, 0))
			st.add_vertex(p - offset)
			if j > 0:
				var u := first + i * RINGS + j
				var v := first + ((i + 1) % SIDES) * RINGS + j
				for k in [u - 1, u, v - 1, v - 1, u, v]:
					st.add_index(k)
