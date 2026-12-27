extends Node3D
## The dead grove (docs/exploring.md), over the rope bridge. Water from below the mine seeps out of the slope there and stands in a hollow
## without a way out. It is so full of salts that it does not freeze, it is the brightest blue in the valley, and it has killed every tree round it.
## The ground and the water are made by tools/grove/make.py out of the real land (assets/made/grove.bin), as at the hot spring.
## The trees are scripts/dead_tree.gd. What the water mirrors is a small world of its own, seen from below by a second camera (_mirror()).

const FROM := Vector2(-628, -628)
const TO := Vector2(-580, -588)
const STEP := 0.1
const N := 481
const LONG := 401
const POOL := Vector2(-596.2, -607.6)
const LEVEL := 84.46
const CLEAR := [Vector3(-598, -609, 24.0), Vector3(-613, -615, 13.0), Vector3(-594, -588, 12.0), Vector3(-596, -628, 12.0)] # no living trees: x, z, how far round
const SEEN := 46.0 # how near he must be for the reflection to be drawn
const DeadTree := preload("res://scripts/dead_tree.gd")
var world: Node3D
var h: PackedFloat32Array
var warm: PackedColorArray # g is 0 where the snow has melted
var wet: PackedVector2Array # how far from the water, and how high it stands
var mat: ShaderMaterial
var water := ShaderMaterial.new()
var wood := ShaderMaterial.new()
var sample: Node3D # where he fills Ines's bottle
var trees := [] # [kind, where, how it stands]
var kinds: Array[Dictionary] = []
var glass: SubViewport
var eye: Camera3D
var lamp: DirectionalLight3D
var land_mesh: Mesh

func _init(w: Node3D) -> void:
	world = w

func has(x: float, z: float) -> bool:
	return x > FROM.x and x < TO.x and z > FROM.y and z < TO.y

func height(x: float, z: float) -> float:
	return world._triangle(h, N, minf((x - FROM.x) / STEP, N - 1.001), minf((z - FROM.y) / STEP, LONG - 1.001))

func _at(p: Vector2) -> int:
	return clampi(roundi((p.y - FROM.y) / STEP), 0, LONG - 1) * N + clampi(roundi((p.x - FROM.x) / STEP), 0, N - 1)

func _ground_mat(key: String, extra: String) -> ShaderMaterial:
	var m: ShaderMaterial = world.ground_mat.duplicate()
	var s := Shader.new()
	s.code = world.ground_mat.shader.code.replace("shader_type spatial;", "shader_type spatial;\n" + extra).replace('#include "', '#include "res://shaders/')
	m.shader = s
	m.set_shader_parameter("level", LEVEL)
	world.laid[key] = m # so that it follows the hour
	return m

func ground() -> void:
	var f := FileAccess.open("res://assets/made/grove.bin", FileAccess.READ)
	var part: Array[PackedByteArray] = []
	while f.get_position() < f.get_length():
		var full := f.get_32()
		part.append(f.get_buffer(f.get_32()).decompress(full, FileAccess.COMPRESSION_DEFLATE))
	h = part[0].to_float32_array()
	warm = part[3].to_color_array()
	wet = part[4].to_vector2_array()
	mat = _ground_mat("grove", "#define SPRING\n#define GROVE")
	var land := _mesh([part[1].to_vector3_array(), part[2].to_vector3_array(), part[4].to_vector2_array(), warm, part[6].to_int32_array(), part[5].to_vector2_array()], mat)
	land.lod_bias = 1000.0
	land_mesh = land.mesh
	var hh := part[17].to_float32_array()
	for i in hh.size():
		hh[i] /= STEP
	var hs := HeightMapShape3D.new()
	hs.map_width = N
	hs.map_depth = LONG
	hs.map_data = hh
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3.ONE * STEP
	var sb := StaticBody3D.new()
	sb.position = Vector3((FROM.x + TO.x) / 2.0, 0, (FROM.y + TO.y) / 2.0)
	sb.add_child(cs)
	add_child(sb)
	var im := Image.create_from_data(512, 512, false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes("res://assets/made/ice_noise.bin"))
	im.generate_mipmaps()
	water.shader = preload("res://shaders/grove_water.gdshader")
	water.set_shader_parameter("noise_t", ImageTexture.create_from_image(im))
	for i in [7, 12]:
		_mesh([part[i].to_vector3_array(), part[i + 1].to_vector3_array(), part[i + 2].to_vector2_array(), part[i + 3].to_color_array(), part[i + 4].to_int32_array()], water)

func _mesh(what: Array, m: Material) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for k in what.size():
		a[[Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX, Mesh.ARRAY_TEX_UV2][k]] = what[k]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

# ---------- the trees

func dress() -> void:
	wood.shader = preload("res://shaders/dead_wood.gdshader")
	for q: Array in [["wood_c", "rough_wood", "diffuse"], ["wood_n", "rough_wood", "nor_gl"], ["bark_c", "pine_bark", "diffuse"], ["bark_n", "pine_bark", "nor_gl"]]:
		wood.set_shader_parameter(q[0], world.tex(q[1], q[2]))
	wood.set_shader_parameter("noise_t", world.noise_tex)
	wood.set_shader_parameter("level", LEVEL)
	wood.set_shader_parameter("pool", Vector3(POOL.x, POOL.y, 7.5))
	world.laid["dead"] = wood
	for q: Array in [[1, 14.0, "spruce", 0.93], [2, 11.5, "spruce", 0.70], [3, 16.0, "spruce", 0.96], [4, 9.0, "spruce", 0.45], [5, 12.5, "birch", 0.90], [6, 10.0, "birch", 0.86], [7, 13.5, "birch", 0.78], [8, 6.5, "spruce", 0.97]]:
		kinds.append(DeadTree.grow(q[0], q[1], q[2], q[3]))
	# those that fell broke their branches. Two were torn out with their roots, and two broke off and left a stump
	for q: Array in [[9, 13.0, "spruce", 0.86, 0.93, "root"], [12, 12.0, "spruce", 0.88, 0.90, "snap"], [10, 11.0, "birch", 0.80, 0.75, "root"], [13, 11.5, "birch", 0.82, 0.75, "snap"]]:
		kinds.append(DeadTree.grow(q[0], q[1], q[2], q[3], q[4], q[5]))
	kinds.append(DeadTree.grow(14, 12.0, "spruce", 0.125))
	kinds.append(DeadTree.grow(15, 11.5, "birch", 0.125))
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var taken: Array[Vector2] = []
	# some stand in the water itself
	for q: Array in [[-599.2, -613.2, 0, 0.9], [-593.6, -611.4, 1, 1.0], [-591.6, -604.6, 4, 0.95], [-600.9, -606.4, 3, 1.05], [-597.6, -601.9, 5, 0.9], [-595.2, -614.9, 7, 1.1]]:
		_plant(dice, Vector2(q[0], q[1]), q[2], q[3], 0.10)
		taken.append(Vector2(q[0], q[1]))
	for go in 6000:
		if trees.size() >= 84:
			break
		var p := POOL + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(6.0, 33.0) * Vector2(1.15, 1.0)
		var far := p.distance_to(POOL)
		if dice.randf() < smoothstep(20.0, 34.0, far) or p.y > -582.0:
			continue
		if has(p.x, p.y) and (wet[_at(p)].x < 0.5 or p.x < -603.0 and wet[_at(p)].x < 1.1):
			continue
		# the way from the bridge to the water stays open, so that the blue is seen between the trunks
		if p.y > -603.0 and absf(p.x - lerpf(-596.0, -594.5, (p.y + 578.0) / -25.0)) < 2.4:
			continue
		if world._slope(p.x, p.y) > 0.75 or taken.any(func(o: Vector2) -> bool: return o.distance_to(p) < 1.9 + 1.4 * smoothstep(10.0, 25.0, far)):
			continue
		taken.append(p)
		_plant(dice, p, dice.randi() % 8, dice.randf_range(0.78, 1.15), 0.05 if dice.randf() < 0.85 else 0.20)
	# and some have fallen: x, z, which, which way
	var down := [[-606.0, -603.6, 8, 0.20], [-586.4, -612.2, 9, 2.95], [-607.0, -622.0, 10, 1.0], [-586.0, -596.0, 11, 3.5]]
	for i in [1, 3]: # their stumps
		var q: Array = down[i]
		_plant(dice, Vector2(q[0], q[1]) - Vector2.from_angle(q[3] + 0.25) * 0.75, 12 if i == 1 else 13, 1.0, 0.03)
	for q: Array in down:
		_fallen(q)
	_stand(self, wood, [0, 1, 2])
	sample = preload("res://scripts/sample.gd").new(self)
	add_child(sample)
	_mirror()

func _plant(dice: RandomNumberGenerator, p: Vector2, id: int, size: float, lean: float) -> void:
	var tip := Vector3(cos(dice.randf() * TAU), 0, sin(dice.randf() * TAU)).normalized()
	var turn := Basis(tip, dice.randf() * lean) * Basis(Vector3.UP, dice.randf() * TAU)
	var y := INF
	for i in 6: # so that no root hangs out downhill
		var o := Vector2.from_angle(TAU * i / 6.0) * 0.3
		y = minf(y, world._soil(p.x + o.x, p.y + o.y))
	var t := Transform3D(turn.scaled(Vector3.ONE * size), Vector3(p.x, y - 0.02, p.y))
	trees.append([id, t])
	world.bases.register(t, kinds[id].stem, kinds[id].radius * 1.05, false)

func _fallen(q: Array) -> void:
	var from := Vector2(q[0], q[1])
	var way := Vector2.from_angle(q[3])
	var k: Dictionary = kinds[q[2]]
	var long: float = k[2].get_aabb().end.y * 0.9
	var a := Vector3(from.x, world._soil(from.x, from.y), from.y)
	var b := Vector3(from.x + way.x * long, 0, from.y + way.y * long)
	b.y = maxf(world._soil(b.x, b.z), LEVEL - 0.25)
	for i in range(1, 10): # it lies on whatever is highest under it
		var on := a.lerp(b, i / 10.0)
		var over: float = world._soil(on.x, on.z) - on.y
		if over > 0.0:
			a.y += over * (1.0 - i / 10.0)
			b.y += over * i / 10.0
	var up := (b - a).normalized()
	var x := up.cross(Vector3.UP).normalized()
	var torn: bool = q[2] in [8, 10]
	if torn: # its roots hold its foot off the ground
		a.y += k.radius * 1.2
		up = (b - a).normalized()
		x = up.cross(Vector3.UP).normalized()
		var plate := CylinderShape3D.new()
		plate.radius = k.radius * 5.0
		plate.height = k.radius * 2.5
		var cs := CollisionShape3D.new()
		cs.shape = plate
		cs.transform = Transform3D(Basis(x, up, x.cross(up)), a)
		var body := StaticBody3D.new()
		body.add_child(cs)
		add_child(body)
	var t := Transform3D(Basis(x, up, x.cross(up)) * Basis(Vector3.UP, 0.7), a + Vector3.UP * k.radius * 0.55)
	trees.append([q[2], t])
	world.bases.register(t, k.stem, k.radius, false)

## Rings on the water, eight at most: where (x and z), how old they are, and how strong
func stir(rings: Array) -> void:
	var all := PackedVector4Array()
	all.resize(8)
	for i in mini(rings.size(), 8):
		all[i] = rings[i]
	water.set_shader_parameter("rings", all)
	water.set_shader_parameter("stirred", not rings.is_empty())

## Each tree by itself, so that only the nearest are drawn with every twig
func _stand(to: Node, m: Material, levels: Array) -> void:
	for q: Array in trees:
		for level: int in levels:
			var mi := MeshInstance3D.new()
			mi.mesh = kinds[q[0]][level]
			mi.material_override = m
			mi.transform = q[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if levels.size() > 1:
				mi.visibility_range_begin = [75.0, 16.0, 0.0][level]
				mi.visibility_range_end = [0.0, 75.0, 16.0][level]
			to.add_child(mi)
		if levels.size() > 1:
			for level in 2:
				var dark := MeshInstance3D.new()
				dark.mesh = kinds[q[0]][level]
				dark.material_override = m
				dark.transform = q[1]
				dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				dark.visibility_range_begin = [30.0, 0.0][level]
				dark.visibility_range_end = [110.0, 30.0][level]
				to.add_child(dark)

# ---------- what the water mirrors

func _mirror() -> void:
	glass = SubViewport.new()
	glass.own_world_3d = true
	glass.use_hdr_2d = true
	glass.msaa_3d = Viewport.MSAA_2X
	glass.size = Vector2i(800, 450)
	glass.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(glass)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = world.env.sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR # the real picture is toned once, with the water in it
	eye = Camera3D.new()
	eye.environment = e
	eye.far = 4000.0
	glass.add_child(eye)
	lamp = DirectionalLight3D.new()
	glass.add_child(lamp)
	var low_wood: ShaderMaterial = wood.duplicate()
	low_wood.set_shader_parameter("mirror", 1.0)
	low_wood.set_shader_parameter("noise_t", world.noise_tex)
	world.laid["dead_low"] = low_wood
	_stand(glass, low_wood, [1])
	# the banks, the mountains and the living forest. From below the near ground shows only its back, which is not drawn
	var bank := MeshInstance3D.new()
	bank.mesh = land_mesh
	bank.material_override = _ground_mat("grove_low", "#define SPRING\n#define GROVE\n#define MIRROR")
	glass.add_child(bank)
	var hills := _ground_mat("hills_low", "#define MIRROR")
	for m: Node in world.get_children():
		if m is MeshInstance3D and m.mesh is ArrayMesh and m.mesh.surface_get_material(0) == world.ground_mat:
			var copy := MeshInstance3D.new()
			copy.mesh = m.mesh
			copy.material_override = hills
			glass.add_child(copy)
	for m: Node in world.forest.get_children():
		if m is MultiMeshInstance3D:
			var copy := MultiMeshInstance3D.new()
			copy.multimesh = m.multimesh
			copy.extra_cull_margin = 40
			var pictures: ShaderMaterial = world.forest.mat.duplicate()
			pictures.set_shader_parameter("detail_radius", 0.0)
			world.laid["forest_low"] = pictures
			copy.material_override = pictures
			glass.add_child(copy)
	for g: Node in glass.get_children():
		if g is GeometryInstance3D:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.set_shader_parameter("mirror_t", glass.get_texture())
	RenderingServer.frame_pre_draw.connect(_look)

## Just before each picture: the second camera stands as deep under the water as he stands over it
func _look() -> void:
	if not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var on := cam != null and Vector2(cam.global_position.x, cam.global_position.z).distance_to(POOL) < SEEN and cam.global_position.y > LEVEL
	glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	water.set_shader_parameter("mirrored", smoothstep(SEEN, SEEN - 9.0, Vector2(cam.global_position.x, cam.global_position.z).distance_to(POOL)) if on else 0.0)
	if not on:
		return
	var full := Vector2(get_viewport().get_visible_rect().size)
	var size := Vector2i((full * minf(1.0, 960.0 / full.x)).round())
	if glass.size != size:
		glass.size = size
	var t := cam.global_transform
	var flip := Basis.from_scale(Vector3(1, -1, 1))
	eye.global_transform = Transform3D(flip * t.basis * flip, Vector3(t.origin.x, 2.0 * LEVEL - t.origin.y, t.origin.z))
	eye.fov = cam.fov
	eye.near = cam.near
	eye.keep_aspect = cam.keep_aspect
	lamp.global_transform.basis = world.moon.global_transform.basis
	lamp.light_color = world.moon.light_color
	lamp.light_energy = world.moon.light_energy
	lamp.visible = world.moon.visible
	eye.environment.ambient_light_energy = world.env.ambient_light_energy
	eye.environment.ambient_light_sky_contribution = world.env.ambient_light_sky_contribution
	eye.environment.ambient_light_color = world.env.ambient_light_color
