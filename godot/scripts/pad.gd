extends Node3D
## Ines's pad in the weather station: four pages on a wire (tools/station/pages.py draws them). Zero is the middle of its lower edge on the desk, X to
## the right, Y up and -Z away from who reads it. `turned` says how far each page has been turned, from 0 to 1: it goes up over the wire and comes
## down behind it. `held()` is where a hand holds one, for read_pad.gd.

const Company := preload("res://scripts/company_radio.gd")
const WIDE := 0.100
const LONG := 0.150
const EDGE := 0.0042 # how far the holes are from the upper edge
const RING := 0.0046
const HIGH := 0.0030 # the pages lie this high over the desk
const L := LONG - EDGE
const ROWS := 18
const ACROSS := 6
const MANY := 4
var turned: Array[float] = [0.0, 0.0, 0.0, 0.0]
var lifted: Array[float] = [0.0, 0.0, 0.0, 0.0] # how far his fingers bend its lower edge up, as an angle
var pages: Array[MeshInstance3D] = []
var was: Array[Vector2] = [Vector2.ONE * -1.0, Vector2.ONE * -1.0, Vector2.ONE * -1.0, Vector2.ONE * -1.0]

func _ready() -> void:
	var card := Company.mat(Color(0.115, 0.095, 0.070), 0.95)
	var board := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(WIDE + 0.004, 0.0018, LONG + 0.003)
	board.mesh = b
	board.material_override = card
	board.position = Vector3(0, 0.0009, -LONG * 0.5)
	add_child(board)
	var steel := Company.mat(Color(0.45, 0.45, 0.44), 0.35, 0.9)
	var ring := TorusMesh.new()
	ring.inner_radius = RING - 0.00045
	ring.outer_radius = RING + 0.00045
	ring.rings = 20
	ring.ring_segments = 6
	for k in 14:
		var m := MeshInstance3D.new()
		m.mesh = ring
		m.material_override = steel
		m.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0 + 0.10), Vector3(-WIDE * 0.5 + 0.0070 + k * 0.0066, HIGH + 0.0006, -L - RING))
		add_child(m)
	for k in MANY:
		var m := MeshInstance3D.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/pad.gdshader")
		mat.set_shader_parameter("page_t", load("res://assets/made/pad_%d.png" % (k + 1)))
		m.material_override = mat
		add_child(m)
		pages.append(m)
	show_so()

static func soft(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

## How steep the page stands at the wire and at its lower edge, here across it: the edge he lifts goes first
func _angles(k: int, x: float) -> Vector2:
	var u := turned[k]
	var late := 0.10 * (0.5 - x / WIDE) * sin(PI * clampf(u, 0.0, 1.0)) # its left side follows
	var tip := 181.2 * soft((u - late) / 0.90)
	var base := 180.4 * soft((u - 0.20 - late * 0.6) / 0.76)
	return Vector2(base, tip) * PI / 180.0

## Where a place on it is: x across it, and how far from the wire
func place(k: int, x: float, s: float) -> Vector3:
	var a := _angles(k, x)
	var c := Vector3(x, HIGH + 0.0004 * (MANY - 1 - k) * cos(a.x), -L - RING)
	var at := c + Vector3(0, sin(a.x), cos(a.x)) * RING
	if s < 0.0:
		return at + Vector3(0, sin(a.x), cos(a.x)) * s
	const N := 12
	for i in N: # along its curve
		var far := (i + 0.5) / N * s / L
		var q := lerpf(a.x, a.y, far) + lifted[k] * (0.65 + 0.35 * clampf(x / WIDE + 0.5, 0.0, 1.0)) * smoothstep(0.45, 0.95, far)
		at += Vector3(0, sin(q), cos(q)) * s / N
	return at

func show_so() -> void:
	for k in MANY:
		if was[k] == Vector2(turned[k], lifted[k]):
			continue
		was[k] = Vector2(turned[k], lifted[k])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in ROWS + 1:
			var s := lerpf(-EDGE, L, j / float(ROWS))
			for i in ACROSS + 1:
				var x := (i / float(ACROSS) - 0.5) * WIDE
				st.set_uv(Vector2(i / float(ACROSS), (s + EDGE) / LONG))
				st.add_vertex(place(k, x, s))
		for j in ROWS:
			for i in ACROSS:
				var q := j * (ACROSS + 1) + i
				for v: int in [q, q + 1, q + ACROSS + 1, q + 1, q + ACROSS + 2, q + ACROSS + 1]:
					st.add_index(v)
		st.generate_normals()
		pages[k].mesh = st.commit()

## How a hand holds the page there (leaf() in hand.gd): Y goes on into the page, the way `into` points on it (x, and up to the wire), and Z to the
## thumb, which is behind the page or on the side with the writing
func held(k: int, x: float, s: float, into: Vector2, thumb_behind: bool) -> Transform3D:
	var at := place(k, x, s)
	var across := place(k, x + 0.001, s) - at
	var up := place(k, x, s - 0.001) - at
	var n := across.cross(up).normalized() * (-1.0 if thumb_behind else 1.0)
	var y := (across * into.x + up * into.y).normalized()
	return Transform3D(Basis(y.cross(n), y, n), at)
