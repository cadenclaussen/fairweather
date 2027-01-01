extends Node3D
## The lookouts' way over the lake (docs/story.md, Day 3): small yellow flags on thin poles, drilled into the ice. Wren has their map, which
## shows them. `at()` is the way in metres from the meadow's shore, and `near()` how far along it somebody is.

const Places := preload("res://scripts/places.gd")
const APART := 12.0 # metres from one to the next: in the fog the next one just shows
const HIGH := 1.5
const ENDS := 8.0 # the first and the last stand this far out from the ends of the way
var w: Node3D
var way: Array[Vector2] = []
var long := 0.0
var stands: Array[float] = []

func _init(world: Node3D) -> void:
	w = world
	for p: Vector2 in Places.FLAGS:
		way.push_front(p)
	for i in way.size() - 1:
		long += way[i].distance_to(way[i + 1])

func at(s: float) -> Vector2:
	for i in way.size() - 1:
		var l := way[i].distance_to(way[i + 1])
		if s <= l or i == way.size() - 2:
			return way[i] + (way[i + 1] - way[i]) / l * s
		s -= l
	return way[-1]

func ahead(s: float) -> Vector2:
	return (at(s + 0.5) - at(s - 0.5)).normalized()

## How far it is from here to the way, and how far along it
func near(p: Vector3) -> Array:
	var q := Vector2(p.x, p.z)
	var out := [INF, 0.0]
	var s := 0.0
	for i in way.size() - 1:
		var on := Geometry2D.get_closest_point_to_segment(q, way[i], way[i + 1])
		if q.distance_to(on) < out[0]:
			out = [q.distance_to(on), s + way[i].distance_to(on)]
		s += way[i].distance_to(way[i + 1])
	return out

func _ready() -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = 0.011
	pole.bottom_radius = 0.014
	pole.height = HIGH + 0.06
	pole.radial_segments = 10
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.20, 0.16, 0.12)
	wood.roughness = 0.85
	var ring := CylinderMesh.new() # the ice that was scraped out round the hole, frozen again
	ring.top_radius = 0.035
	ring.bottom_radius = 0.085
	ring.height = 0.045
	ring.radial_segments = 14
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color(0.86, 0.90, 0.94)
	snow.roughness = 0.9
	var cloth := ShaderMaterial.new()
	cloth.shader = load("res://shaders/small_flag.gdshader")
	cloth.set_shader_parameter("weave", load("res://assets/textures/rough_linen/rough_linen_nor_gl.jpg"))
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	sheet.subdivide_width = 14
	sheet.subdivide_depth = 6
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var n := int((long - 2.0 * ENDS) / APART)
	for i in n + 1:
		var s := ENDS + i * (long - 2.0 * ENDS) / n
		stands.append(s)
		var p := at(s) + Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5))
		var f := Node3D.new()
		f.position = Vector3(p.x, w.lake.TOP, p.y) if w.height(p.x, p.y) < w.lake.TOP else w.at(p.x, p.y)
		f.basis = Basis(Vector3.RIGHT.rotated(Vector3.UP, r.randf() * TAU), r.randf_range(0.0, 0.07)) * Basis(Vector3.UP, atan2(ahead(s).x, ahead(s).y) + r.randf_range(-0.45, 0.45)) # broadside to who follows them
		add_child(f)
		_part(f, pole, wood, Vector3(0, HIGH / 2.0 - 0.03, 0))
		_part(f, ring, snow, Vector3(0, 0.015, 0))
		var c := _part(f, sheet, cloth, Vector3(0.011, HIGH - 0.015, 0))
		c.custom_aabb = AABB(Vector3(-0.1, -0.7, -0.2), Vector3(0.7, 0.8, 0.4))
		c.set_instance_shader_parameter("when", r.randf() * 20.0)
		c.set_instance_shader_parameter("hangs", r.randf_range(0.35, 0.95))

func _part(on: Node3D, mesh: Mesh, mat: Material, p: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = p
	m.visibility_range_end = 120.0
	on.add_child(m)
	return m
