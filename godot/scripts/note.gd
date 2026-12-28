extends MeshInstance3D
## Viktor's note to Ines: a page folded once, not quite in the middle, so that the back part stands out over the shorter flap.
## Its zero is the middle of the fold. X runs across, Y up and Z out of the side with the writing. `fold` is PI when it is shut, 0 when it is flat.
## Its two sides are made by tools/viktor/note.py.

const WIDE := 0.130
const UPPER := 0.105 # above the fold, and
const LOWER := 0.085 # below it: this part folds over the front, and "Ines" stands on its back
const REST := 2.86 # it springs open this far by itself
const FLAT := 0.24 # and never lies quite flat again
var fold := PI
var curl := 0.0
var sag := 0.0
var over := 0.0 # how it bends the other way, round the leg it lies on: highest at RIDGE above the fold
var lift := 0.0 # how much less it does that on the side of the fold, where fingers are under it
const RIDGE := 0.065

func _init() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS := 14
	var rows: Array[float] = []
	for i in 9:
		rows.append(UPPER * (1.0 - i / 8.0))
	rows.append(-0.002)
	for i in range(1, 10):
		rows.append(-LOWER * i / 9.0)
	for y in rows:
		for i in ACROSS + 1:
			st.set_uv(Vector2(i / float(ACROSS), (UPPER - y) / (UPPER + LOWER)))
			st.add_vertex(Vector3((i / float(ACROSS) - 0.5) * WIDE, y, 0))
	for r in rows.size() - 1:
		for i in ACROSS:
			var k := r * (ACROSS + 1) + i
			for j: int in [k, k + 1, k + ACROSS + 1, k + 1, k + ACROSS + 2, k + ACROSS + 1]:
				st.add_index(j)
	st.generate_normals()
	mesh = st.commit()
	custom_aabb = AABB(Vector3(-0.13, -0.13, -0.13), Vector3.ONE * 0.26)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/note.gdshader")
	m.set_shader_parameter("front_t", load("res://assets/made/note.png"))
	m.set_shader_parameter("back_t", load("res://assets/made/note_back.png"))
	material_override = m

func show_so() -> void:
	material_override.set_shader_parameter("fold", fold)
	material_override.set_shader_parameter("curl", curl)
	material_override.set_shader_parameter("sag", sag)
	material_override.set_shader_parameter("lift", lift)
	material_override.set_shader_parameter("over", over)

## Where a place on the page is now, in this node's space
func place(p: Vector2) -> Vector3:
	var o := Vector3(p.x, p.y, 0)
	if p.y < 0.0:
		var a := fold - sag * p.y
		o.y = p.y * cos(a)
		o.z = -p.y * sin(a) + 0.0005 * (1.0 - cos(fold)) * smoothstep(0.0, 0.004, -p.y)
	o.z -= curl * p.x * p.x
	var b := o.y - RIDGE
	o.z -= (over - (lift if b < 0.0 else 0.0)) * b * b
	return o

## How a hand holds it there (leaf() in hand.gd): Y goes on into the page the way `into` points on it, and Z to the thumb,
## which is on the side with the writing, or behind it
func held(p: Vector2, into: Vector2, thumb_behind := false) -> Transform3D:
	var at := place(p)
	var across := place(p + Vector2(0.001, 0)) - at
	var up := (place(p + Vector2(0, 0.001)) - at) if p.y >= 0.0 else (at - place(p - Vector2(0, 0.001)))
	var n := across.cross(up).normalized() * (-1.0 if thumb_behind else 1.0)
	var y := (across * into.x + up * into.y).normalized()
	return Transform3D(Basis(y.cross(n), y, n), at)
