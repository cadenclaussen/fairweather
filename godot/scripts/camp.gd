extends Node3D
## The lookouts' camp across the lake (docs/story.md, Day 2): a tent with two beds, warm ashes, a card game left halfway,
## empty ammunition boxes, a map with a circle on it, binoculars on three sticks, and Ines's scarf under a crate.
## Only the things. What they mean is told in scripts/crossing.gd. Everything is measured from CAMP, in metres: x is
## east and y is south, and the lake and the wreck are to the south-south-west. The tent stands on the western brow, or it
## could not be seen from the ice.

const CAMP := Vector2(324, -842)
const TENT := Vector2(-8.5, 0.5) # its middle
const FACE := -0.55 # how the tent is turned: its opening looks to the fire and the lake
const ASHES := Vector2(0.4, 0.6)
const TABLE := Vector2(-1.6, -3.4) # the crate with the map on it
const CARDS := Vector2(1.9, 1.9)
const BOXES := Vector2(6.2, -0.6)
const HIDDEN := Vector2(5.3, 0.6) # the crate with the scarf under it
const GLASSES := Vector2(1.5, 23.0) # where the ground begins to fall away to the lake
const LONG := 3.4 # the tent
const HALF := 1.45
const HIGH := 2.15
const M := "res://assets/models/%s/%s.gltf"
const LAND_FROM := Vector2(-1280, -1720) # what the picture of the land shows (map.gd)
const LAND := Vector2(2560, 2240)
const PAPER := Vector2(0.62, 0.5425) # how big the map on the crate is
var world: Node3D
var tent := Node3D.new()
var paper: Node3D
var lid: Node3D # the crate he tips over
var lid_stood := Transform3D.IDENTITY
var under_lid: Node3D # what he bumps into there
var scarf: MeshInstance3D
var glasses: Node3D
var embers: OmniLight3D
var beds: Array[Vector3] = []
var ammo: Array[Node3D] = []
var cards_at := Vector3.ZERO
var red := ShaderMaterial.new()
var clock := 0.0
var next_flap := 3.0

func _init(w: Node3D) -> void:
	world = w

func spot(p: Vector2, up := 0.0) -> Vector3:
	return world.at(CAMP.x + p.x, CAMP.y + p.y, up)

func _ready() -> void:
	_tent()
	_fire()
	_crates()
	_map()
	_binoculars()
	_scarf()

func _model(n: String, at: Vector2, turned: float, up := 0.0, s := 1.0) -> Node3D:
	var out: Node3D = (load(M % [n, n]) as PackedScene).instantiate()
	add_child(out)
	out.transform = _lie(at, turned, up).scaled_local(Vector3.ONE * s)
	return out

## Lies on the ground here, tipped as the ground is
func _lie(at: Vector2, turned: float, up := 0.0) -> Transform3D:
	var e := 0.35
	var n := Vector3(spot(at - Vector2(e, 0)).y - spot(at + Vector2(e, 0)).y, 2.0 * e, spot(at - Vector2(0, e)).y - spot(at + Vector2(0, e)).y).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, turned), spot(at) + n * up)

## Something solid that he cannot walk through
func _solid(on: Node3D, size: Vector3, at: Vector3, turned := 0.0) -> Node3D:
	var b := BoxShape3D.new()
	b.size = size
	var c := CollisionShape3D.new()
	c.shape = b
	var body := StaticBody3D.new()
	body.position = at
	body.rotation.y = turned
	body.add_child(c)
	on.add_child(body)
	return body

func _cloth(colour: Color, scale_by := 1.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/rough_linen/rough_linen_nor_gl.jpg")
	m.roughness = 0.95
	m.metallic_specular = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3.ONE * scale_by
	return m

## A sheet of cloth, `point` giving each place on it
func _sheet(m: Material, n: int, k: int, point: Callable, on: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1:
		for j in k + 1:
			var p: Vector3 = point.call(i / float(n), j / float(k))
			st.set_smooth_group(0)
			st.set_uv(Vector2(i / float(n), j / float(k)) * 3.0)
			st.add_vertex(p)
	for i in n:
		for j in k:
			var a := i * (k + 1) + j
			for q: int in [a, a + k + 1, a + 1, a + 1, a + k + 1, a + k + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	on.add_child(mi)
	return mi

func _pole(on: Node3D, a: Vector3, b: Vector3, thick := 0.02) -> void:
	var c := CylinderMesh.new()
	c.top_radius = thick * 0.8
	c.bottom_radius = thick
	c.height = a.distance_to(b)
	c.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = c
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.22, 0.165, 0.115)
	bark.roughness = 0.9
	bark.normal_enabled = true
	bark.normal_texture = load("res://assets/textures/rock_face_03/rock_face_03_nor_gl.jpg")
	bark.uv1_triplanar = true
	bark.uv1_scale = Vector3(6, 2, 6)
	mi.material_override = bark
	on.add_child(mi)
	mi.position = (a + b) / 2.0
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

## A ridge tent of heavy canvas, open to the lake, with a camp bed along each side. Z is out of its opening.
func _tent() -> void:
	add_child(tent)
	tent.position = spot(TENT, -0.04)
	tent.rotation.y = -FACE
	var canvas := _cloth(Color(0.70, 0.68, 0.60), 1.0)
	canvas.backlight_enabled = true
	canvas.backlight = Color(0.20, 0.18, 0.14)
	var sag := FastNoiseLite.new()
	sag.seed = 9
	sag.frequency = 1.0
	var low := func(x: float, z: float) -> float:
		var g := tent.transform * Vector3(x, 0, z)
		return world.height(g.x, g.z) - tent.position.y - 0.02
	for s: float in [-1.0, 1.0]:
		_sheet(canvas, 34, 24, func(u: float, v: float) -> Vector3:
			var z := (u - 0.5) * LONG
			var x := s * lerpf(0.0, HALF, v)
			var y := lerpf(HIGH, low.call(s * HALF, z), v)
			# it hangs between the ridge and the pegs, and is drawn tight where they pull
			var peg := absf(sin(u * PI * 3.0))
			var in_by := sin(v * PI) * 0.09 + sag.get_noise_2d(u * 5.0, v * 3.0 + s * 9.0) * 0.03 + peg * v * v * 0.05
			y -= 0.05 * sin(u * PI) * (1.0 - v)
			return Vector3(x - s * in_by * 0.8, y - in_by * 0.35, z), tent)
	# the back wall, and the two flaps tied open in front
	_sheet(canvas, 20, 16, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0 * HALF
		var top := HIGH * (1.0 - absf(u - 0.5) * 2.0)
		var y := lerpf(top, low.call(x, -LONG / 2.0), v)
		return Vector3(x, y, -LONG / 2.0 + sag.get_noise_2d(u * 4.0, v * 4.0) * 0.05 + 0.02), tent)
	for s: float in [-1.0, 1.0]:
		_sheet(canvas, 10, 20, func(u: float, v: float) -> Vector3:
			var y := lerpf(HIGH - 0.06, low.call(s * HALF, LONG / 2.0) + 0.03, v)
			var edge := HALF * v
			var fold := sin(u * PI * 3.0) * 0.045 * smoothstep(0.0, 0.4, v)
			return Vector3(s * (edge - u * 0.34 * v), y, LONG / 2.0 + 0.02 + fold + u * 0.16 * v), tent)
	_pole(tent, Vector3(0, low.call(0.0, LONG / 2.0 + 0.05), LONG / 2.0 + 0.05), Vector3(0, HIGH + 0.10, LONG / 2.0 + 0.05), 0.026)
	_pole(tent, Vector3(0, low.call(0.0, -LONG / 2.0), -LONG / 2.0 - 0.03), Vector3(0, HIGH + 0.05, -LONG / 2.0 - 0.03), 0.026)
	_pole(tent, Vector3(0, HIGH + 0.015, -LONG / 2.0 - 0.15), Vector3(0, HIGH + 0.015, LONG / 2.0 + 0.18), 0.022)
	# guy ropes
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.52, 0.47, 0.37)
	for s: float in [-1.0, 1.0]:
		for z: float in [-LONG / 2.0, 0.0, LONG / 2.0]:
			var foot := Vector3(s * (HALF + 0.75), 0, z * 1.12)
			foot.y = low.call(foot.x, foot.z)
			var from := Vector3(s * HALF * 0.55, HIGH * 0.45, z)
			var c := CylinderMesh.new()
			c.top_radius = 0.004
			c.bottom_radius = 0.004
			c.height = from.distance_to(foot)
			c.radial_segments = 5
			var mi := MeshInstance3D.new()
			mi.mesh = c
			mi.material_override = rope
			mi.position = (from + foot) / 2.0
			mi.quaternion = Quaternion(Vector3.UP, (from - foot).normalized())
			tent.add_child(mi)
			_pole(tent, foot + Vector3(0, -0.05, 0), foot + Vector3(s * 0.05, 0.16, 0), 0.014)
	for s: float in [-1.0, 1.0]:
		_solid(tent, Vector3(0.12, 1.4, LONG), Vector3(s * (HALF - 0.22), 0.7, 0))
	_solid(tent, Vector3(HALF * 2.0, 2.0, 0.12), Vector3(0, 1.0, -LONG / 2.0))
	_solid(tent, Vector3(0.10, 2.0, 0.10), Vector3(0, 1.0, LONG / 2.0 + 0.05))
	for i in 2:
		_bed(i, low)
	var lamp: Node3D = (load(M % ["Lantern_01", "Lantern_01"]) as PackedScene).instantiate()
	tent.add_child(lamp)
	lamp.position = Vector3(0.02, low.call(0.0, -1.2) + 0.02, -1.25)

func _bed(i: int, low: Callable) -> void:
	var s := -1.0 if i == 0 else 1.0
	var bed := Node3D.new()
	tent.add_child(bed)
	bed.position = Vector3(s * 0.74, low.call(s * 0.74, -0.45), -0.55)
	beds.append(tent.transform * (bed.position + Vector3.UP * 0.4))
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.30, 0.30, 0.29)
	frame.metallic = 0.7
	frame.roughness = 0.5
	for x: float in [-0.31, 0.31]:
		for z: float in [-0.8, 0.0, 0.8]:
			_rod(bed, frame, Vector3(x, 0, z), Vector3(x * 0.96, 0.36, z))
		_rod(bed, frame, Vector3(x, 0.36, -0.95), Vector3(x, 0.36, 0.95))
	_sheet(_cloth(Color(0.33, 0.36, 0.24)), 20, 8, func(u: float, v: float) -> Vector3:
		return Vector3((v - 0.5) * 0.64, 0.365 - 0.035 * sin(v * PI), (u - 0.5) * 1.92), bed)
	# a blanket, thrown back on one bed and pulled straight on the other
	var folds := FastNoiseLite.new()
	folds.seed = 5 + i
	folds.frequency = 1.0
	var far := 0.62 if i == 0 else 0.98
	_sheet(_cloth(Color(0.34, 0.33, 0.31) if i == 0 else Color(0.30, 0.27, 0.21), 1.6), 40, 24, func(u: float, v: float) -> Vector3:
		var x := (v - 0.5) * 0.92
		var z := lerpf(0.93, 0.93 - 1.7 * far, u)
		var heap := 0.05 + 0.10 * smoothstep(0.75, 0.95, u) if i == 0 else 0.03
		var y := 0.40 + absf(folds.get_noise_2d(u * 7.0, v * 3.0)) * heap * 2.0 + heap * 0.4
		var over := maxf(0.0, absf(x) - 0.31)
		y -= over * 1.5
		return Vector3(clampf(x, -0.345, 0.345) + folds.get_noise_2d(v * 5.0, u * 5.0 + 20.0) * 0.03, y, z), bed)
	var pillow := SphereMesh.new()
	pillow.radius = 0.2
	pillow.height = 0.4
	var mi := MeshInstance3D.new()
	mi.mesh = pillow
	mi.scale = Vector3(1.15, 0.28, 0.72)
	mi.material_override = _cloth(Color(0.55, 0.52, 0.45), 2.0)
	mi.position = Vector3(0.01, 0.42, -0.74)
	bed.add_child(mi)

func _rod(on: Node3D, m: Material, a: Vector3, b: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.012
	c.bottom_radius = 0.012
	c.height = a.distance_to(b)
	c.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.position = (a + b) / 2.0
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	on.add_child(mi)

## Stones round a bed of ash that still glows underneath
func _fire() -> void:
	_model("stone_fire_pit", ASHES, 1.1, -0.02)
	var ash := ShaderMaterial.new()
	ash.shader = load("res://shaders/ash.gdshader")
	ash.set_shader_parameter("noise_t", world.noise_tex)
	var middle := spot(ASHES)
	_sheet(ash, 16, 40, func(u: float, v: float) -> Vector3:
		var a := v * TAU
		var x := cos(a) * u * 0.42
		var z := sin(a) * u * 0.42
		return middle + Vector3(x, 0.09 * (1.0 - u * u) + 0.03, z), self)
	for q: Array in [[0.4, 0.22, 0.10], [2.3, 0.26, 0.09], [4.0, 0.18, 0.12]]:
		var a := middle + Vector3(cos(q[0]) * 0.30, 0.10, sin(q[0]) * 0.30)
		_pole(self, a, middle + Vector3(cos(q[0] + 2.7) * q[1], q[2], sin(q[0] + 2.7) * q[1]), 0.022)
	embers = OmniLight3D.new()
	embers.light_color = Color(1.0, 0.42, 0.14)
	embers.light_energy = 0.25
	embers.omni_range = 1.4
	embers.position = middle + Vector3.UP * 0.25
	add_child(embers)
	_model("pot_enamel_01", ASHES + Vector2(0.72, 0.30), 0.7, 0.0)
	_model("folding_wooden_stool", ASHES + Vector2(1.0, 1.9), 0.4)
	_model("folding_wooden_stool", ASHES + Vector2(2.35, 0.75), 2.2)

func _crates() -> void:
	var c := "wooden_military_crate"
	_model(c, TABLE, 0.5)
	_solid(self, Vector3(1.24, 0.46, 0.52), spot(TABLE, 0.23), 0.5)
	# the card game: two hands, and the pile between them
	_model("ammo_box", CARDS + Vector2(0.02, 0.0), 0.2, 0.0, 1.0)
	var board := BoxMesh.new()
	board.size = Vector3(0.62, 0.02, 0.44)
	var top := MeshInstance3D.new()
	top.mesh = board
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.26, 0.17)
	wood.roughness = 0.85
	wood.normal_enabled = true
	wood.normal_texture = load("res://assets/textures/rock_face_03/rock_face_03_nor_gl.jpg")
	wood.uv1_scale = Vector3(0.4, 4, 1)
	top.material_override = wood
	add_child(top)
	top.position = spot(CARDS, 0.275)
	top.rotation.y = 0.5
	cards_at = top.position + Vector3.UP * 0.02
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for q in 14:
		var card := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.063, 0.0006, 0.088)
		card.mesh = b
		var m := StandardMaterial3D.new()
		var up := q >= 10
		m.albedo_color = Color(0.84, 0.81, 0.73) if up else Color(0.10, 0.16, 0.28) # no red backs: red is Ines's
		m.roughness = 0.6
		card.material_override = m
		top.add_child(card)
		var side := -1.0 if q < 5 else 1.0
		if q < 10: # laid face down, as if they would be back in a minute
			card.position = Vector3(side * 0.22 + r.randf_range(-0.012, 0.012), 0.011 + 0.0008 * (q % 5), 0.05 + r.randf_range(-0.01, 0.01))
			card.rotation.y = r.randf_range(-0.12, 0.12)
		else:
			card.position = Vector3(-0.06 + (q - 10) * 0.035, 0.011 + 0.0008 * (q - 10), -0.06 + r.randf_range(-0.01, 0.01))
			card.rotation.y = r.randf_range(-0.3, 0.3)
			var word := Label3D.new()
			word.text = ["9♠", "4♣", "J♠", "7♣"][q - 10]
			word.font_size = 64
			word.outline_size = 0
			word.pixel_size = 0.0004
			word.modulate = Color(0.06, 0.06, 0.07)
			word.shaded = true
			word.rotation.x = -PI / 2.0
			word.position.y = 0.0005
			card.add_child(word)
	var flask: Node3D = (load(M % ["modified_thermos", "modified_thermos"]) as PackedScene).instantiate()
	top.add_child(flask)
	flask.position = Vector3(0.24, 0.01, -0.15)
	for q: Array in [[Vector2(0, 0), 0.3], [Vector2(0.32, 0.12), 0.9], [Vector2(0.10, 0.42), -0.5]]:
		var box := _model("ammo_box", BOXES + q[0], q[1])
		ammo.append(box)
	ammo[2].rotate_object_local(Vector3.BACK, PI / 2.0) # tipped over: there is nothing in it
	ammo[2].position.y += 0.05
	lid = _model(c, HIDDEN, -0.35)
	under_lid = _solid(self, Vector3(1.24, 0.46, 0.52), spot(HIDDEN, 0.23), -0.35)
	lid_stood = lid.transform

## The crate as it lies once he has tipped it over
func tip_over() -> void:
	lid.transform = lid_stood * preload("res://scripts/take_scarf.gd").tipped(1.0)
	under_lid.transform = Transform3D(Basis(Vector3.UP, -0.35) * Basis(Vector3.RIGHT, PI / 2.0), lid.transform * Vector3(0, 0.23, 0))

func on_paper(p: Vector2) -> Vector3:
	var u := (p - LAND_FROM) / LAND - Vector2(0.5, 0.5)
	return Vector3(u.x * PAPER.x, 0.002, u.y * PAPER.y)

## Their map: the same land as on Wren's, with a circle in black pencil, the way over the ice, and a day
func _map() -> void:
	paper = Node3D.new()
	add_child(paper)
	paper.transform = Transform3D(Basis(Vector3.UP, 0.62), spot(TABLE, 0.474))
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/made/map.jpg")
	m.albedo_color = Color(0.86, 0.88, 0.88)
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var folds := FastNoiseLite.new()
	folds.frequency = 3.0
	_sheet(m, 24, 24, func(u: float, v: float) -> Vector3:
		var lift := 0.012 * smoothstep(0.36, 0.5, maxf(absf(u - 0.5), absf(v - 0.5)) * (0.9 + folds.get_noise_2d(u, v) * 0.6))
		return Vector3((u - 0.5) * PAPER.x, lift, (v - 0.5) * PAPER.y), paper)
	m.uv1_scale = Vector3.ONE / 3.0 # _sheet() repeats its cloth three times
	var pencil := StandardMaterial3D.new()
	pencil.albedo_color = Color(0.03, 0.03, 0.04)
	pencil.roughness = 0.8
	var draw := func(points: PackedVector3Array, wide: float, ink: Material) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in points.size():
			var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized().cross(Vector3.UP) * wide * (0.8 + 0.3 * sin(i * 1.7))
			for q: float in [-1.0, 1.0]:
				st.set_normal(Vector3.UP)
				st.add_vertex(points[i] + way * q)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var both: StandardMaterial3D = ink.duplicate()
		both.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = both
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paper.add_child(mi)
	var middle := on_paper(world.MEADOW)
	var ring := PackedVector3Array()
	for i in 92: # gone round twice, by hand
		var a := i * TAU / 42.0
		ring.append(middle + Vector3(cos(a) * (0.030 + 0.0016 * sin(a * 0.7 + 1.0)), 0.0, sin(a) * (0.026 + 0.0014 * cos(a * 0.6))))
	draw.call(ring, 0.0010, pencil)
	var ochre := StandardMaterial3D.new()
	ochre.albedo_color = Color(0.72, 0.50, 0.05)
	var way: Array = [CAMP]
	way.append_array(preload("res://scripts/places.gd").FLAGS)
	way.append(world.MEADOW + Vector2(20, -60))
	for i in way.size() - 1:
		var a := on_paper(way[i])
		var b := on_paper(way[i + 1])
		var n := maxi(1, int(a.distance_to(b) / 0.011))
		for q in n:
			draw.call(PackedVector3Array([a.lerp(b, q / float(n)), a.lerp(b, (q + 0.55) / n)]), 0.0009, pencil)
	for f: Vector2 in preload("res://scripts/places.gd").FLAGS:
		var p := on_paper(f)
		draw.call(PackedVector3Array([p, p + Vector3(0, 0, -0.016)]), 0.0006, pencil)
		draw.call(PackedVector3Array([p + Vector3(0.001, 0, -0.0135), p + Vector3(0.009, 0, -0.0125)]), 0.0024, ochre)
	for w: Array in [["here   Thurs. 4 pm", middle + Vector3(-0.088, 0.0005, 0.036), 0.00017], ["safe, keep to flags", on_paper(Vector2(330, -520)) + Vector3(0.050, 0.0005, 0), 0.00013]]:
		var word := Label3D.new()
		word.font = load("res://assets/fonts/Caveat.ttf")
		word.text = w[0]
		word.font_size = 96
		word.outline_size = 0
		word.pixel_size = w[2]
		word.modulate = Color(0.03, 0.03, 0.05)
		word.shaded = true
		word.position = w[1]
		word.rotation = Vector3(-PI / 2.0, 0.07, 0)
		paper.add_child(word)
	# a stone and a tin on its corners, against the wind
	_model("ammo_box", TABLE + Vector2(-0.40, 0.24), 1.2, 0.465)

func _binoculars() -> void:
	var foot := spot(GLASSES)
	var top := foot + Vector3.UP * 1.28
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var p := GLASSES + Vector2(cos(a), sin(a)) * 0.38
		_pole(self, spot(p, -0.06), top + Vector3(-cos(a), 0.5, -sin(a)) * 0.08, 0.019)
	glasses = Node3D.new()
	add_child(glasses)
	glasses.position = top + Vector3.UP * 0.045
	var to: Vector3 = world.tomas.global_position - glasses.position
	glasses.rotation.y = atan2(-to.x, -to.z)
	var b: Node3D = (load(M % ["binoculars", "binoculars"]) as PackedScene).instantiate()
	glasses.add_child(b)
	var box := AABB()
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(m.transform * m.get_aabb())
	b.position = -box.get_center()

## Bright red as nothing else in the valley, folded and pushed under the crate. One end sticks out.
func _scarf() -> void:
	red.shader = load("res://shaders/scarf.gdshader")
	red.set_shader_parameter("noise_t", world.noise_tex)
	scarf = preload("res://scripts/scarf.gd").new(red)
	add_child(scarf)
	scarf.transform = _lie(HIDDEN, -0.35)

func _process(dt: float) -> void:
	clock += dt
	embers.light_energy = 0.22 + 0.06 * sin(clock * 1.3) * sin(clock * 0.7 + 1.0)
	next_flap -= dt
	if next_flap < 0.0: # the canvas moves in the wind: the only sound here
		next_flap = randf_range(3.0, 9.0)
		if world.player.position.distance_to(tent.position) < 45.0:
			world.sound.play("canvas", tent.position + Vector3.UP * 1.2)
