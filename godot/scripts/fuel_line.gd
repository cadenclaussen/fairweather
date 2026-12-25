extends Node3D
## The fuel hose that sticks out where the tail tore off, cut clean through (docs/story.md). It is a child of the wreck, whose X is forward.
## Everything round it is torn and ragged: the flat, bright end is the clue.

const PATH := [Vector3(-2.35, 1.40, -0.10), Vector3(-2.75, 1.52, -0.06), Vector3(-3.08, 1.50, 0.08), Vector3(-3.30, 1.38, 0.20), Vector3(-3.47, 1.34, 0.24), Vector3(-3.60, 1.37, 0.24)]
const THICK := 0.021
const BORE := 0.013
var cable: Node3D = preload("res://scripts/split_cable.gd").new() # the torn cable beside it, with the copper for the snare
var drop := MeshInstance3D.new() # the last of the fuel
var clock := 0.0
var fall := 1.0 # how far down the ground is

## The middle of the cut face, and which way it points
func cut() -> Vector3:
	return to_global(PATH[-1])

func way() -> Vector3:
	return (global_basis * (PATH[-1] - PATH[-2])).normalized()

func _ready() -> void:
	add_child(cable)
	var curve := Curve3D.new()
	curve.bake_interval = 0.02
	for i in PATH.size():
		var along: Vector3 = (PATH[mini(i + 1, PATH.size() - 1)] - PATH[maxi(i - 1, 0)]) * 0.18
		curve.add_point(PATH[i], -along, along)
	var braid := StandardMaterial3D.new()
	braid.albedo_color = Color(0.25, 0.24, 0.22)
	braid.roughness = 0.8
	braid.metallic_specular = 0.25
	braid.normal_enabled = true
	braid.normal_scale = 0.7
	braid.normal_texture = _weave()
	braid.uv1_scale = Vector3(5, 50, 1)
	var points := curve.get_baked_points()
	_pipe(points, THICK, braid)
	var inside := StandardMaterial3D.new()
	inside.albedo_color = Color(0.015, 0.013, 0.012)
	inside.roughness = 1.0
	inside.metallic_specular = 0.0 # or the bore shines with the sky
	inside.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pipe(points.slice(points.size() - 6), BORE, inside)
	_ring(BORE, 0.0, Color(0.008, 0.007, 0.006), 0.0, -0.012) # too dark to see further in
	# the face of the cut: new, bright metal braid round black rubber
	_ring(THICK, THICK - 0.0028, Color(0.80, 0.80, 0.78), 0.8)
	_ring(THICK - 0.0028, BORE, Color(0.17, 0.155, 0.15), 0.0)
	var ball := SphereMesh.new()
	ball.radius = 0.0045
	ball.height = 0.011
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.45, 0.33, 0.16)
	wet.roughness = 0.05
	ball.material = wet
	drop.mesh = ball
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drop)

func _pipe(points: PackedVector3Array, wide: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 20
	for i in points.size():
		var x := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := x.cross(Vector3.UP).normalized()
		var up := side.cross(x)
		for k in sides + 1:
			var a := k * TAU / sides
			var out := side * cos(a) + up * sin(a)
			st.set_normal(out)
			st.set_uv(Vector2(k / float(sides), i / float(points.size())))
			st.add_vertex(points[i] + out * wide)
	for i in points.size() - 1:
		for k in sides:
			var n := i * (sides + 1) + k
			for j: int in [n, n + 1, n + sides + 1, n + 1, n + sides + 2, n + sides + 1]:
				st.add_index(j)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # it is thin enough to throw streaks on itself
	add_child(mi)

func _ring(outer: float, inner: float, c: Color, metal: float, out := 0.0004) -> void:
	var x: Vector3 = (PATH[-1] - PATH[-2]).normalized()
	var side := x.cross(Vector3.UP).normalized()
	var up := side.cross(x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(x)
	for k in 28:
		var a := side * cos(k * TAU / 28.0) + up * sin(k * TAU / 28.0)
		var b := side * cos((k + 1) * TAU / 28.0) + up * sin((k + 1) * TAU / 28.0)
		for p: Vector3 in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			st.add_vertex(PATH[-1] + x * out + p)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = 0.35 if metal else 0.95
	m.metallic_specular = 0.5 if metal else 0.1
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # it is thin enough to throw streaks on itself
	add_child(mi)

## A woven pattern, drawn in code: two sets of slanted strands
func _weave() -> ImageTexture:
	var n := 32
	var im := Image.create(n, n, true, Image.FORMAT_RGB8)
	var high := func(x: int, y: int) -> float: return maxf(sin((x + y) * TAU / 16.0), sin((x - y) * TAU / 16.0))
	for x in n:
		for y in n:
			var v := Vector3(high.call(x - 1, y) - high.call(x + 1, y), high.call(x, y - 1) - high.call(x, y + 1), 1.6).normalized()
			im.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

## Every few seconds one more drop swells at the lower lip of the hose and falls
func _process(dt: float) -> void:
	clock = fmod(clock + dt, 3.4)
	var t := maxf(0.0, clock - 2.6)
	drop.scale = Vector3.ONE * smoothstep(0.4, 2.4, clock)
	drop.global_position = cut() + Vector3.DOWN * (THICK * 0.9 + 4.9 * t * t)
	drop.visible = 4.9 * t * t < fall
