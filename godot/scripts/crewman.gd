extends Node3D
## Viktor, the fourth of the station's crew (docs/exploring.md, 8). He climbed up here every morning to watch the sunrise. After the raid he
## waited here for Ines to light a fire, and froze. This node stands on the snow under him, and he looks along +Z.
## He does not move: tools/viktor/sit.gd sits him down and lays the snow on him, in assets/made/viktor.res.

const Timber := preload("res://scripts/timber.gd")
const AT := Vector2(-14.6, -1278.3)
const TOP := [Vector3(-16, 146.4, -1280), Vector3(-12, 146.4, -1280), Vector3(-16, 146.4, -1276), Vector3(-12, 146.4, -1276)] # the crest is a sharp ridge: these points of the land are made level (built.gd)
const CLEAR := [Vector3(-15, -1278, 9.0), Vector3(-7, -1283, 8.0), Vector3(-6, -1276, 8.0)] # no trees: x, z, how far round
const PATH := [ # the way he had made up here, for else it is nowhere less steep than 50 degrees: up to the meadow half-way, and from there round one bend onto the ridge, behind him. Each is x, height, z.
	[Vector3(-28, 104.2, -1221), Vector3(-28.5, 106.9, -1227.3), Vector3(-31.4, 108.1, -1229.9), Vector3(-47.8, 114.8, -1229.1), Vector3(-60.8, 120.2, -1230.9), Vector3(-63, 121.7, -1236)],
	[Vector3(-52, 122.6, -1254), Vector3(-37.3, 124.7, -1256.3), Vector3(-34.5, 125.9, -1258.1), Vector3(-28.1, 128.7, -1261.7), Vector3(-20, 132, -1261.1), Vector3(-14.3, 133.6, -1262.6), Vector3(-14.6, 136.4, -1269.5), Vector3(-24.7, 139.4, -1269.5), Vector3(-30.2, 142.2, -1275.5), Vector3(-28.4, 143.5, -1280), Vector3(-18, 146.2, -1280)]]
const PATH_WIDE := 3.0 # as wide as this to both sides it is level, and it ends at 4.6
const DIR := "res://assets/characters/viktor/"
const HIS := "res://assets/characters/tomas/" # what they both wear
const FACING := 1.95 # +Z of this node in the world: east, a little to the north
const SEAT := 0.25 # as in sit.gd
const BENCH := [-0.46, 1.10] # from where to where along x: there is room for two
const ROCK := 1.28 # how large the stone at his back is, of the scan
var world: Node3D
var body: MeshInstance3D
var bench: Node3D # what happens when Wren sits down beside him
var noise := FastNoiseLite.new()
var two_sided: Shader

## How far a place is from the path, and how high the path is there
static func path(x: float, z: float) -> Vector2:
	var best := Vector2(INF, 0.0)
	if x < -72.0 or x > -6.0 or z < -1288.0 or z > -1212.0:
		return best
	for p: Array in PATH:
		for i in p.size() - 1:
			var a := Vector2(p[i].x, p[i].z)
			var d := Vector2(p[i + 1].x, p[i + 1].z) - a
			var t := clampf((Vector2(x, z) - a).dot(d) / d.length_squared(), 0.0, 1.0)
			var far := (a + d * t).distance_to(Vector2(x, z))
			if far < best.x:
				best = Vector2(far, lerpf(p[i].y, p[i + 1].y, t))
	return best

func _init(w: Node3D) -> void:
	world = w
	position = w.at(AT.x, AT.y)
	rotation.y = FACING
	noise.seed = 12
	noise.frequency = 1.0

func _ready() -> void:
	body = MeshInstance3D.new()
	body.mesh = load("res://assets/made/viktor.res")
	for i in body.mesh.get_surface_count():
		body.set_surface_override_material(i, material(body.mesh.surface_get_name(i)))
	body.lod_bias = 4.0
	add_child(body)
	bench = preload("res://scripts/bench.gd").new(self)
	add_child(bench)
	var walls := StaticBody3D.new()
	add_child(walls)
	_stone(walls)
	_bench(walls)
	Timber.solid(walls, Vector3(0, 0.62, 0.0), Vector3(0.56, 1.25, 0.42))
	Timber.solid(walls, Vector3(0, 0.15, 0.36), Vector3(0.52, 0.72, 0.50))

func _land(x: float, z: float) -> float:
	var p := to_global(Vector3(x, 0, z))
	return world._soil(p.x, p.z) - global_position.y

## How high the storm's snow lies here over the land: against the stone, round the feet of the bench and over his boots
func snow(x: float, z: float) -> float:
	var up := 0.26 * (1.0 - smoothstep(0.0, 1.0, (Vector2(x - 0.15, z + 0.75) / Vector2(1.75, 1.05)).length()))
	up *= 1.0 - 0.95 * (1.0 - smoothstep(0.7, 1.0, (Vector2(x - 0.35, z + 0.02) / Vector2(0.95, 0.36)).length())) # none under the bench
	for f: Vector2 in [Vector2(0.15, 0.50), Vector2(-0.175, 0.44)]:
		up = maxf(up, 0.05 * (1.0 - smoothstep(0.05, 0.24, Vector2(x, z).distance_to(f))))
	return up - 0.03 + 0.028 * noise.get_noise_2d(x * 1.2, z * 1.2) + 0.008 * noise.get_noise_2d(x * 4.5, z * 4.5)

## The stone at his back. It is moved up to him until it touches his coat.
func _stone(walls: StaticBody3D) -> void:
	var mesh: Mesh = world.whiten_mesh(world.meshes("res://assets/models/boulder_01/boulder_01.gltf")[0].duplicate())
	var box := mesh.get_aabb()
	var turn := Basis(Vector3.UP, 1.75) * Basis(Vector3.RIGHT, 0.05)
	var on := Transform3D(turn.scaled(Vector3.ONE * ROCK), Vector3.ZERO)
	on.origin = Vector3(0.22, 0.34, -1.0) - on.basis * box.get_center()
	var rock := {}
	for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var q := on * p
		var c := Vector2i(floori(q.x / 0.07), floori(q.y / 0.07))
		rock[c] = maxf(rock.get(c, -INF), q.z)
	var gap := INF
	for i in body.mesh.get_surface_count():
		if body.mesh.surface_get_name(i) != "jacket":
			continue
		var back := {}
		for q: Vector3 in body.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			var c := Vector2i(floori(q.x / 0.07), floori(q.y / 0.07))
			back[c] = minf(back.get(c, INF), q.z)
		for c: Vector2i in back:
			if rock.has(c):
				gap = minf(gap, back[c] - rock[c])
	on.origin.z += gap + 0.012
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = on
	mi.lod_bias = 2.0
	add_child(mi)
	Timber.solid(walls, on * box.get_center(), box.size * ROCK * 0.84, turn)

## A plank he cut himself, on two rounds of a trunk
func _bench(walls: StaticBody3D) -> void:
	var t := Timber.new(world, 12)
	t.mask = func(p: Vector3) -> float: return 0.55 * smoothstep(0.12, 0.17, absf(p.z)) # only along its edges
	t.board("board", Vector3(BENCH[0], SEAT - 0.034, 0.0), Vector3(BENCH[1], SEAT - 0.034, 0.0), Vector3.UP, 0.335, 0.068, 1.4)
	t.mask = func(p: Vector3) -> float: return 0.7 * smoothstep(-0.02, -0.12, p.y)
	for x: float in [-0.27, 0.90]:
		t.rod("bark", Vector3(x, -0.34, 0.0), Vector3(x, SEAT - 0.066, 0.0), 0.128, 0.118, 20, 0.4, "end", 4)
	t.mask = func(_p: Vector3) -> float: return 1.0
	for e: Array in [[0.93, BENCH[1] - 0.004, 0.034], [BENCH[0] + 0.004, -0.395, 0.022]]: # the storm's snow has slid off the rest
		t.sheet("snow", 14, 22, func(u: float, v: float) -> Vector3:
			var c := Vector2(u, v) * 2.0 - Vector2.ONE
			var x := lerpf(e[0], e[1], u) + 0.030 * noise.get_noise_2d(v * 2.2, e[0] * 9.0) * (1.0 - absf(c.x))
			var full := sqrt(maxf(0.0, 1.0 - pow(absf(c.x), 3.0))) * sqrt(maxf(0.0, 1.0 - pow(absf(c.y), 4.0)))
			return Vector3(x, SEAT - 0.003 + full * float(e[2]) * (1.0 + 0.4 * noise.get_noise_2d(x * 9.0, v * 4.0)), c.y * 0.162))
	const HALF := Vector2(5.4, 4.4)
	t.sheet("drift", 150, 122, func(u: float, v: float) -> Vector3:
		var x := lerpf(-HALF.x, HALF.x, u)
		var z := lerpf(-HALF.y, HALF.y, v)
		var there := to_global(Vector3(x, 0, z))
		var beyond := Vector2(maxf(0.0, absf(there.x + 14.0) - 2.0), maxf(0.0, absf(there.z + 1278.0) - 2.0)).length() # past the level part (TOP)
		var rim := smoothstep(0.0, 0.8, minf(HALF.x - absf(x), HALF.y - absf(z))) 
		var front := maxf(smoothstep(-13.0, -11.5, there.x), smoothstep(-1277.0, -1275.8, there.z) * smoothstep(-15.6, -14.4, there.x)) # before him it hangs over the edge, and unevenly
		beyond += front * 0.7 * noise.get_noise_2d(x * 0.55 + 7.0, z * 0.55)
		rim *= (1.0 - smoothstep(0.0, lerpf(0.75, 1.7, front), beyond)) * (1.0 - smoothstep(0.08, 0.35, _land(x, z))) # and it stays off the bank beside it
		rim *= smoothstep(-16.0, -14.8, there.x) # and behind the stone, where the slope lies in the shade
		# the wind has heaped it up a little along the edge, so that this is no straight line
		var inside := minf(2.0 - absf(there.x + 14.0), 2.0 - absf(there.z + 1278.0))
		var heap := front * smoothstep(1.5, 0.1, inside) * maxf(0.0, 0.07 + 0.30 * noise.get_noise_2d(there.x * 0.8 + 3.0, there.z * 0.8))
		# over the edge it hangs a little, and rounds it off
		var round_about := 0.0
		for k in 6:
			var o := Vector2.from_angle(k * TAU / 6.0) * 0.55
			round_about += _land(x + o.x, z + o.y) / 6.0
		var on := lerpf(_land(x, z) - 0.05, maxf(_land(x, z), round_about), rim)
		return Vector3(x, on - 0.03 + (0.045 + heap + maxf(0.0, 0.03 + snow(x, z))) * rim, z))
	t.finish(self).lod_bias = 1000.0
	# he was watching for her fire
	t.model(self, "binoculars", Transform3D(Basis(Vector3.UP, 0.45).scaled(Vector3.ONE * 1.15), Vector3(-0.345, SEAT + 0.0095, 0.05)))
	Timber.solid(walls, Vector3(0.32, 0.0, 0.0), Vector3(1.56, SEAT * 2.0, 0.33))

func material(n: String) -> Material:
	var m := StandardMaterial3D.new()
	var t := func(f: String, d := DIR) -> Texture2D: return load(d + f + ".png")
	match n:
		"snow": # the same as the snow on his clothes round it
			m.albedo_color = Color(0.80, 0.84, 0.90)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			var pile := _frosted(m, 1.0)
			(pile as ShaderMaterial).set_shader_parameter("normal_t", world.tex("snow_02", "nor_gl"))
			return pile
		"face":
			m.albedo_texture = t.call("head_color")
			m.normal_enabled = true
			m.normal_texture = t.call("head_normal")
			m.roughness_texture = t.call("head_rough")
			m.metallic_specular = 0.35
			return m
		"beard":
			var h := ShaderMaterial.new()
			h.shader = load("res://shaders/hair.gdshader")
			h.set_shader_parameter("strands", t.call("hair", HIS))
			h.set_shader_parameter("rough", 0.75)
			return h
		"brows":
			m.albedo_color = Color(0.62, 0.62, 0.62)
			m.roughness = 0.8
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			return m
		"lashes":
			m.albedo_texture = _pale(t.call("lashes_color", HIS))
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.4
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			return m
		"hands": # leather gloves, stiff with frost
			m.albedo_color = Color(0.36, 0.31, 0.28)
			m.albedo_texture = world.tex("brown_leather", "diffuse")
			m.normal_enabled = true
			m.normal_texture = world.tex("brown_leather", "nor_gl")
			m.normal_scale = 2.0
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 7.0
			m.roughness = 0.85
			m.grow = true
			m.grow_amount = 0.0021
			return m
		"hat_crown", "hat_cuff":
			m.albedo_texture = t.call("knit_color", HIS)
			m.albedo_color = Color(0.32, 0.135, 0.075)
			m.normal_enabled = true
			m.normal_texture = t.call("knit_normal", HIS)
			m.roughness = 1.0
			m.metallic_specular = 0.15
		"jacket":
			m.albedo_texture = t.call("jacket_color")
			m.albedo_color = Color(1.15, 1.15, 1.15)
			m.normal_enabled = true
			m.normal_texture = t.call("jacket_normal", HIS)
			m.roughness = 0.9
		_:
			m.albedo_texture = t.call(n + "_color", HIS)
			m.normal_enabled = true
			m.normal_texture = t.call(n + "_normal", HIS)
			m.roughness = 0.95 if n == "pants" else 0.55
			m.albedo_color = Color(1.45, 1.28, 1.12) if n == "pants" else Color(0.55, 0.42, 0.32)
	return _frosted(m, {"jacket": 0.86, "hat_crown": 0.86, "hat_cuff": 0.86, "pants": 0.80}.get(n, 0.6))

## Hoarfrost on whatever looks up. Both sides are drawn: one can see into his collar and under the hem.
func _frosted(from: StandardMaterial3D, amount: float) -> Material:
	var m: ShaderMaterial = world.whiten(from, amount)
	if not two_sided:
		two_sided = Shader.new()
		two_sided.code = m.shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;").replace('#include "', '#include "res://shaders/')
	m.shader = two_sided
	var plain := Image.create_empty(4, 4, false, Image.FORMAT_RGB8) # cloth is no metal
	plain.fill(Color(1.0, from.roughness, 0.0))
	m.set_shader_parameter("orm_t", ImageTexture.create_from_image(plain))
	m.set_shader_parameter("masked", 1.0) # sit.gd keeps it off his hand and the note
	return m

## His lashes are white with frost
func _pale(from: Texture2D) -> Texture2D:
	var i := from.get_image()
	i.decompress()
	i.clear_mipmaps()
	i.convert(Image.FORMAT_RGBA8)
	var d := i.get_data()
	for k in range(0, i.get_width() * i.get_height() * 4, 4):
		d[k] = 178
		d[k + 1] = 178
		d[k + 2] = 184
	return ImageTexture.create_from_image(Image.create_from_data(i.get_width(), i.get_height(), false, Image.FORMAT_RGBA8, d))
