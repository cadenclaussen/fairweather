extends Node3D
## The hot spring (docs/exploring.md): terraces of pale stone down the bank below the tower. The water comes hot out of a cleft at the top,
## fills sixteen pools of different sizes, each spilling over its rim into the ones below, and leaves the largest as a small stream
## that sinks into the ground. The snow has melted round all of it.
## The shape is made by tools/spring/make.py out of the real hillside (assets/made/spring.bin): the ground, the water, and the water
## that runs over the stone. The valley's own grid is sunk beneath it (_land() in wreck_night.gd), as at the dens.

const FROM := Vector2(-704, -404) # the finer ground, on points of the valley's grid
const TO := Vector2(-656, -368)
const STEP := 0.1
const N := 481 # from west to east
const LONG := 361 # from north to south
const POOL := Vector2(-672.6, -386.8) # the largest pool
const TOP := 69.86 # its water
const SOURCE := Vector2(-697.35, -387.2) # where the water comes out of the rock
const SPOUT := 79.75
const END := Vector2(-665.0, -377.3) # where the stream goes into the ground
const CLEAR := [Vector3(-672.6, -386.8, 9.5), Vector3(-667.6, -380.4, 4.2), Vector3(-681, -387, 9.8), Vector3(-688, -388, 8.0), Vector3(-694.5, -387.3, 6.0)] # no trees: x, z, how far round
const MODEL := "res://assets/models/%s/%s.gltf"
var world: Node3D
var h: PackedFloat32Array
var warm: PackedColorArray # g is 0 where the snow has melted
var wet: PackedVector2Array # how far from the water's edge, and how high the water stands there
var stone: PackedVector2Array # 1 where the water has left stone, and how much water runs over it
var mat: ShaderMaterial # the ground
var water := ShaderMaterial.new()
var steam: Array[GPUParticles3D] = []
var falls: PackedVector3Array # places where water comes down

func _init(w: Node3D) -> void:
	world = w

func has(x: float, z: float) -> bool:
	return x > FROM.x and x < TO.x and z > FROM.y and z < TO.y

func height(x: float, z: float) -> float:
	return world._triangle(h, N, minf((x - FROM.x) / STEP, N - 1.001), minf((z - FROM.y) / STEP, LONG - 1.001))

func _at(p: Vector2) -> int:
	return clampi(roundi((p.y - FROM.y) / STEP), 0, LONG - 1) * N + clampi(roundi((p.x - FROM.x) / STEP), 0, N - 1)

## Whether the snow has melted under these feet
func bare(p: Vector3) -> bool:
	return has(p.x, p.z) and warm[_at(Vector2(p.x, p.z))].g < 0.5

func ground() -> void:
	var f := FileAccess.open("res://assets/made/spring.bin", FileAccess.READ)
	var part: Array[PackedByteArray] = []
	while f.get_position() < f.get_length():
		var full := f.get_32()
		part.append(f.get_buffer(f.get_32()).decompress(full, FileAccess.COMPRESSION_DEFLATE))
	h = part[1].to_float32_array()
	warm = part[4].to_color_array()
	wet = part[5].to_vector2_array()
	stone = part[6].to_vector2_array()
	mat = world.ground_mat.duplicate()
	var s := Shader.new()
	s.code = world.ground_mat.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define SPRING").replace('#include "', '#include "res://shaders/')
	mat.shader = s
	world.laid["spring"] = mat # so that it follows the hour, as the snow on roofs does
	var land := _mesh({Mesh.ARRAY_VERTEX: part[2].to_vector3_array(), Mesh.ARRAY_NORMAL: part[3].to_vector3_array(), Mesh.ARRAY_COLOR: warm, Mesh.ARRAY_TEX_UV: wet, Mesh.ARRAY_TEX_UV2: stone, Mesh.ARRAY_INDEX: part[7].to_int32_array()}, mat)
	land.lod_bias = 1000.0
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # like the valley's: the sun grazes this stone, and its own shadow drew a weave on it
	var hs := HeightMapShape3D.new()
	hs.map_width = N
	hs.map_depth = LONG
	var hh := part[17].to_float32_array() # with a ramp over the edge of the snow, so that he can walk up on it
	for i in hh.size():
		hh[i] /= STEP
	hs.map_data = hh
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3.ONE * STEP
	var sb := StaticBody3D.new()
	sb.position = Vector3((FROM.x + TO.x) / 2.0, 0, (FROM.y + TO.y) / 2.0)
	sb.add_child(cs)
	add_child(sb)
	# the water, and what of it runs over the stone
	var im := Image.create_from_data(512, 512, false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes("res://assets/made/ice_noise.bin"))
	im.generate_mipmaps()
	var noise := ImageTexture.create_from_image(im)
	water.shader = preload("res://shaders/spring.gdshader")
	water.set_shader_parameter("noise_t", noise)
	var v := part[8].to_vector3_array()
	var up := PackedVector3Array()
	up.resize(v.size())
	up.fill(Vector3.UP)
	_mesh({Mesh.ARRAY_VERTEX: v, Mesh.ARRAY_NORMAL: up, Mesh.ARRAY_TEX_UV: part[9].to_vector2_array(), Mesh.ARRAY_COLOR: part[10].to_color_array(), Mesh.ARRAY_INDEX: part[11].to_int32_array()}, water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var over := ShaderMaterial.new()
	over.shader = preload("res://shaders/spring_film.gdshader")
	over.set_shader_parameter("noise_t", noise)
	falls = part[12].to_vector3_array()
	_mesh({Mesh.ARRAY_VERTEX: falls, Mesh.ARRAY_NORMAL: part[13].to_vector3_array(), Mesh.ARRAY_TEX_UV: part[14].to_vector2_array(), Mesh.ARRAY_COLOR: part[15].to_color_array(), Mesh.ARRAY_INDEX: part[16].to_int32_array()}, over).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mesh(what: Dictionary, m: Material) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for k: int in what:
		a[k] = what[k]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	add_child(mi)
	return mi

# ---------- what stands round it

func dress() -> void:
	var a: Array = world.meshes(MODEL % ["rock_moss_set_01", "rock_moss_set_01"])
	var b: Array = world.meshes(MODEL % ["rock_moss_set_02", "rock_moss_set_02"])
	var big: Mesh = world.meshes(MODEL % ["boulder_01", "boulder_01"])[0]
	# the rocks the water comes out between: one on each side and a slab across
	_rock(a[3], SOURCE + Vector2(-0.35, -0.95), INF, 0.5, 0.75, 0.10, 0.30)
	_rock(a[1], SOURCE + Vector2(-0.40, 1.02), INF, 1.75, 0.70, -0.12, 0.28)
	_rock(big, SOURCE + Vector2(-1.35, 0.05), INF, 0.4, 1.15, 0.10, 0.34)
	# and the stream goes in under these
	_rock(a[2], END + Vector2(0.62, 0.62), INF, 0.6, 0.50, 0.12, 0.30)
	_rock(b[3], END + Vector2(0.72, -0.42), INF, 2.2, 0.46, 0.0, 0.36)
	_rock(b[5], END + Vector2(-0.52, 0.80), INF, 1.0, 0.40, 0.0, 0.36)
	_rock(a[5], END + Vector2(0.24, 0.22), TOP - 0.02, 0.9, 0.34, 0.1, 0.5)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var laid: Array[Vector3] = []
	for go in 4000: # stones in the bank round the terraces, and pebbles
		var p := Vector2(dice.randf_range(-700, -662), dice.randf_range(-399, -375))
		var k := _at(p)
		var large := laid.size() < 22
		var size := dice.randf_range(0.35, 0.85) if large else dice.randf_range(0.05, 0.16)
		if laid.size() > 90 or warm[k].g > 0.4 or wet[k].x < (0.5 + size * 0.5 if large else 0.05) or stone[k].x > (0.35 if large else 0.9) or p.distance_to(SOURCE) < 2.0:
			continue
		if laid.any(func(q: Vector3) -> bool: return Vector2(q.x, q.y).distance_to(p) < (q.z + size) * (1.5 if large else 0.9)):
			continue
		laid.append(Vector3(p.x, p.y, size))
		var from: Array = a if large and dice.randf() < 0.5 else b
		_rock(from[dice.randi() % from.size()], p, INF, dice.randf() * TAU, size, dice.randf_range(-0.2, 0.2), 0.42, large)
	# ferns and grass stay green on the warm ground
	var ferns: Array = world.meshes(MODEL % ["fern_02", "fern_02"])
	var tufts: Array = world.meshes(MODEL % ["grass_medium_01", "grass_medium_01"])
	var fern := 0
	var leafy: Array[Material] = []
	for m: Mesh in [ferns[0], tufts[0]]: # their own colours: rocks.gd and _props() give the shared ones snow and autumn
		var g: BaseMaterial3D = (m.surface_get_material(0) as BaseMaterial3D).duplicate()
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		g.alpha_scissor_threshold = 0.35
		g.cull_mode = BaseMaterial3D.CULL_DISABLED
		g.backlight_enabled = true
		g.backlight = Color(0.10, 0.14, 0.03)
		leafy.append(g)
	for go in 6000:
		var p := Vector2(dice.randf_range(-700, -662), dice.randf_range(-399, -375))
		var k := _at(p)
		if wet[k].x < 0.35 or warm[k].g > 0.02 or stone[k].x > 0.3 or fern > 190 or p.distance_to(SOURCE) < 1.2:
			continue
		fern += 1
		var mi := MeshInstance3D.new()
		mi.mesh = ferns[dice.randi() % ferns.size()] if fern % 2 == 0 else tufts[dice.randi() % tufts.size()]
		var box := mi.mesh.get_aabb()
		var turn := Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.7, 1.2))
		var foot := box.get_center()
		foot.y = maxf(box.position.y, 0.0) + 0.02
		mi.transform = Transform3D(turn, Vector3(p.x, height(p.x, p.y), p.y) - turn * foot)
		mi.material_override = leafy[fern % 2]
		mi.visibility_range_end = 60.0
		add_child(mi)
	var bushes: Array[Vector2] = []
	for go in 4000: # bare bushes in the snow close to the steam
		var p := Vector2(dice.randf_range(-700, -662), dice.randf_range(-401, -372))
		var k := _at(p)
		if bushes.size() < 11 and p.x < -670.0 and wet[k].x > 2.7 and wet[k].x < 3.6 and warm[k].g > 0.99 and bushes.all(func(q: Vector2) -> bool: return q.distance_to(p) > 4.0):
			bushes.append(p)
			_bush(p, dice.randf_range(1.2, 1.9), go)
	_steam()

func _rock(mesh: Mesh, p: Vector2, y: float, yaw: float, size: float, tip: float, sunk: float, solid := true, snowed := false) -> void:
	var box := mesh.get_aabb()
	var turn := Basis(Vector3.RIGHT, tip) * Basis(Vector3.UP, yaw)
	var foot := box.get_center()
	if y == INF: # it lies on the ground, partly in it
		y = height(p.x, p.y)
		foot.y = box.position.y + box.size.y * sunk
	var body := StaticBody3D.new()
	body.transform = Transform3D(turn, Vector3(p.x, y, p.y) - turn * (foot * size))
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.scale = Vector3.ONE * size
	m.visibility_range_end = 220.0 if solid else 50.0
	body.add_child(m)
	if not snowed: # the steam keeps it bare. The shared stones get their snow later, in rocks.gd
		for i in mesh.get_surface_count():
			m.set_surface_override_material(i, mesh.surface_get_material(i))
	if solid:
		var s := CollisionShape3D.new()
		s.shape = mesh.create_convex_shape(true, true)
		s.scale = m.scale
		body.add_child(s)
	add_child(body)

## A bare bush in the steam: the frost has grown on its twigs in long needles
func _bush(p: Vector2, tall: float, seed_: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	var wood := SurfaceTool.new()
	var rime := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	rime.begin(Mesh.PRIMITIVE_TRIANGLES)
	var todo := []
	for i in 7:
		var a := TAU * i / 7.0 + dice.randf_range(-0.3, 0.3)
		todo.append([Vector3(cos(a), 0, sin(a)) * 0.07 + Vector3.DOWN * 0.08, Vector3(cos(a) * 0.5, dice.randf_range(0.8, 1.3), sin(a) * 0.5).normalized(), tall * dice.randf_range(0.55, 0.8), 0.013, 0])
	while todo:
		var b: Array = todo.pop_back()
		var at: Vector3 = b[0]
		var way: Vector3 = b[1]
		var n := 7
		var ring: Array = []
		for i in n + 1:
			var f := i / float(n)
			var r: float = lerpf(b[3], b[3] * 0.45, f)
			var x := way.cross(Vector3(0.31, 0.2, 0.93)).normalized()
			var z := way.cross(x)
			var now := []
			for k in 5:
				var out := x * cos(TAU * k / 5.0) + z * sin(TAU * k / 5.0)
				now.append([at + out * r, out])
			if ring:
				for k in 5:
					var k2 := (k + 1) % 5
					for e: Array in [ring[k], now[k2], ring[k2], ring[k], now[k], now[k2]]:
						wood.set_normal(e[1])
						wood.add_vertex(e[0])
			ring = now
			# frost, longest where the steam comes from and at the ends
			if b[4] > 0 or i > 2:
				for q in (6 if b[4] > 0 else 4):
					var from: Vector3 = at - way * dice.randf() * b[2] / n
					var out := (x * dice.randf_range(-1, 1) + z * dice.randf_range(-1, 1) + way * 0.5 + Vector3(0, 0.15, 0)).normalized()
					var long := dice.randf_range(0.012, 0.034) * (0.7 + 0.6 * f)
					var wide := out.cross(way).normalized() * long * 0.17
					for e: Vector3 in [from - wide, from + out * long, from + wide]:
						rime.set_normal((out + Vector3.UP * 0.6).normalized())
						rime.add_vertex(e)
			if i == n:
				break
			if b[4] < 3 and i > 0 and dice.randf() < [0.75, 0.62, 0.42][b[4]]:
				var off := (x * dice.randf_range(-1, 1) + z * dice.randf_range(-1, 1)).normalized()
				todo.append([at, (way * 0.8 + off * 0.75 + Vector3.UP * 0.12).normalized(), b[2] * dice.randf_range(0.35, 0.55), r * 0.62, b[4] + 1])
			at += way * b[2] / n
			way = (way + Vector3(dice.randf_range(-0.16, 0.16), dice.randf_range(-0.05, 0.14), dice.randf_range(-0.16, 0.16))).normalized()
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.16, 0.115, 0.085)
	bark.roughness = 0.9
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.90, 0.94, 0.98)
	ice.roughness = 0.45
	ice.cull_mode = BaseMaterial3D.CULL_DISABLED
	ice.backlight_enabled = true
	ice.backlight = Color(0.35, 0.38, 0.42)
	for q: Array in [[wood, bark, 120.0], [rime, ice, 70.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (q[0] as SurfaceTool).commit()
		mi.material_override = q[1]
		mi.position = Vector3(p.x, height(p.x, p.y), p.y)
		mi.visibility_range_end = q[2]
		add_child(mi)

## Steam rises from every pool: the places it starts from are scattered over the water
func _steam() -> void:
	var sheet := load(preload("res://scripts/fire.gd").DIR + "smoke.webp")
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var on := PackedVector3Array()
	while on.size() < 1500:
		var p := Vector2(dice.randf_range(-698, -664), dice.randf_range(-396, -376))
		var k := _at(p)
		if wet[k].x < -0.15 and (p.x < -678 or dice.randf() < 0.55):
			on.append(Vector3(p.x, wet[k].y + 0.12, p.y))
	var spray := PackedVector3Array()
	for i in 500:
		spray.append(falls[dice.randi() % falls.size()] + Vector3(0, 0.1, 0))
	for q: Array in [ # amount, seconds, how fast, size, how thick, where from
			[210, 7.5, 0.32, [1.2, 3.0], 0.32, on],
			[60, 4.0, 0.25, [0.5, 1.1], 0.16, spray],
			[120, 44.0, 1.5, [10.0, 18.0], 0.95, PackedVector3Array()]]:
		var p := GPUParticles3D.new()
		p.amount = q[0]
		p.lifetime = q[1]
		p.preprocess = q[1]
		var column: bool = q[1] > 40.0 # it rises over the trees, so that it is seen from the tower
		p.visibility_aabb = AABB(Vector3(-706, 60, -406), Vector3(54, 30, 44))
		p.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		if column:
			p.position = Vector3(-680, 76, -387.2)
			p.visibility_aabb = AABB(Vector3(-16, -4, -16), Vector3(36, 90, 36))
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(5.0, 0.5, 2.5)
		else:
			var from: PackedVector3Array = q[5]
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINTS
			pm.emission_point_count = from.size()
			pm.emission_point_texture = ImageTexture.create_from_image(Image.create_from_data(from.size(), 1, false, Image.FORMAT_RGBF, from.to_byte_array()))
		pm.direction = Vector3(0.08, 1, 0.04) if column else Vector3(0.25, 1, 0.12)
		pm.spread = 5.0 if column else 16.0
		pm.initial_velocity_min = q[2] * 0.7
		pm.initial_velocity_max = q[2] * 1.2
		pm.gravity = Vector3(0.012, 0.0, 0.006) if column else Vector3(0.030, 0.02, 0.014)
		pm.turbulence_enabled = not column # it would eat the speed the column rises with
		pm.turbulence_noise_strength = 0.5
		pm.turbulence_noise_scale = 2.4
		pm.turbulence_influence_min = 0.02
		pm.turbulence_influence_max = 0.07
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -7.0
		pm.angular_velocity_max = 7.0
		pm.anim_offset_max = 1.0
		var f := preload("res://scripts/fire.gd")
		pm.scale_curve = f._curve([Vector2(0, 0.35), Vector2(0.4, 0.7), Vector2(1, 1.0)] if not column else [Vector2(0, 0.16), Vector2(0.3, 0.5), Vector2(1, 1.0)])
		pm.scale_min = q[3][0]
		pm.scale_max = q[3][1]
		var white := Color(0.93, 0.95, 0.97)
		pm.color_ramp = f._ramp([[0.0, Color(white, 0.0)], [0.12, Color(white, 0.07 if column else q[4])], [0.32, Color(white, q[4])], [0.65, Color(white, q[4] * 0.6)], [1.0, Color(white, 0.0)]])
		p.process_material = pm
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/steam.gdshader")
		m.set_shader_parameter("water_y", -1000.0) # the pools stand at sixteen heights
		m.set_shader_parameter("sheet", sheet)
		m.set_shader_parameter("clear_of_eyes", 0.9)
		m.render_priority = 1 # over the water
		var quad := QuadMesh.new()
		quad.material = m
		p.draw_pass_1 = quad
		add_child(p)
		steam.append(p)
