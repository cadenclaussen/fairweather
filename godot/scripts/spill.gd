extends Node3D
## Blood in a fight: the drops that fly off the knife and fall from a wound, and what they leave on the ground.
## Dark red, never bright: only Ines's scarf is (docs/look.md). There is one of these in a world: Spill.of(world).
## The wounds themselves are in wolf.gd and shaders/wolf_fur.gdshader.

const MOST := 110 # marks on the ground. After that the oldest goes
const DROPS := 160
const PUFFS := 16
const HAZE := 0.30 # seconds a puff of fine drops lasts
enum {SPOT, SPRAY, POOL}
static var pictures := {} # for each kind: [colour, wetness] pairs, drawn once
var world: Node3D
var drops: Array[Array] = [] # [where, how fast, how thick, how wide a mark it leaves]
var puffs: Array[Array] = [] # [where, how fast, how wide, seconds]
var marks: Array[Decal] = []
var flying := MultiMesh.new()
var haze := MultiMesh.new()

static func of(w: Node3D) -> Node3D:
	var s := w.get_node_or_null("spill") as Node3D
	if not s:
		s = load("res://scripts/spill.gd").new(w)
		s.name = "spill"
		w.add_child(s)
	return s

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	top_level = true
	if not pictures:
		pictures = {SPOT: [_drawn(SPOT, 1), _drawn(SPOT, 2), _drawn(SPOT, 3)], SPRAY: [_drawn(SPRAY, 4), _drawn(SPRAY, 5)], POOL: [_drawn(POOL, 6)]}
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 7
	ball.rings = 4
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.095, 0.0045, 0.0035).linear_to_srgb()
	wet.roughness = 0.16
	ball.material = wet
	_many(flying, ball, DROPS)
	var quad := QuadMesh.new()
	var fine := ShaderMaterial.new()
	fine.shader = load("res://shaders/blood_mist.gdshader")
	quad.material = fine
	haze.use_custom_data = true
	_many(haze, quad, PUFFS)

func _many(m: MultiMesh, mesh: Mesh, count: int) -> void:
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = count
	m.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = m
	i.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 2000, 8000))
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

func clear() -> void:
	drops.clear()
	puffs.clear()
	for d in marks:
		d.queue_free()
	marks.clear()

func _ground(p: Vector3) -> float:
	var h: float = world.height(p.x, p.z)
	return maxf(h, world.lake.TOP) if world.get("lake") else h

## The knife goes through here, moving this way (length 1). `out` is away from the body.
func burst(at: Vector3, way: Vector3, out: Vector3, deep: bool) -> void:
	var many := 62 if deep else 42
	for i in many:
		# most of it is thrown along the cut in a flat sheet, and some straight out
		var fast := randf_range(0.6, 4.6) * (1.0 if i % 4 else 0.5)
		var v := way * fast + out * randf_range(0.3, 1.7) + Vector3.UP * randf_range(-0.3, 1.5) + Vector3(randfn(0, 0.35), randfn(0, 0.35), randfn(0, 0.35))
		var thick := 0.0022 + 0.0060 * pow(randf(), 2.4)
		_drop(at + way * randf_range(-0.06, 0.06), v, thick, randf_range(0.05, 0.12) if i % 5 == 0 else 0.0)
	for i in 5 if deep else 4:
		puffs.append([at + way * 0.05 * i, way * randf_range(0.8, 2.2) + out * 0.5, randf_range(0.10, 0.20), 0.0])
	# the sheet itself comes down as one long spray
	var to := at + way * randf_range(0.45, 0.75) + out * 0.35
	get_tree().create_timer(0.34, false).timeout.connect(func() -> void: mark(SPRAY, to, randf_range(0.75, 1.05), atan2(-way.x, -way.z)))

## One drop that falls from a wound
func drip(at: Vector3, speed: Vector3) -> void:
	_drop(at, speed + Vector3(randfn(0, 0.12), 0, randfn(0, 0.12)), randf_range(0.004, 0.0065), randf_range(0.05, 0.14))

func _drop(at: Vector3, v: Vector3, thick: float, wide: float) -> void:
	if drops.size() < DROPS:
		drops.append([at, v, thick, wide])

func pool(at: Vector3, wide: float) -> void:
	mark(POOL, at, wide, randf() * TAU, 16.0)

## Leaves a mark on the ground, `wide` metres across. It soaks outwards for so many seconds.
func mark(kind: int, at: Vector3, wide: float, turn := randf() * TAU, soaks := 0.5) -> void:
	var d: Decal
	if marks.size() >= MOST:
		d = marks.pop_front()
	else:
		d = Decal.new()
		d.cull_mask = 1 # not on the wolves
		d.normal_fade = 0.25
		d.upper_fade = 0.4
		d.lower_fade = 0.4
		d.distance_fade_enabled = true
		d.distance_fade_begin = 26.0
		d.distance_fade_length = 10.0
		add_child(d)
	var p: Array = pictures[kind].pick_random()
	d.texture_albedo = p[0]
	d.texture_orm = p[1]
	d.global_position = Vector3(at.x, _ground(at), at.z)
	d.rotation = Vector3(0, turn, 0)
	var high := 0.7 if kind == POOL else 0.45
	d.size = Vector3(wide * 0.3, high, wide * 0.3)
	d.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART).tween_property(d, "size", Vector3(wide, high, wide), soaks)
	marks.append(d)

func _process(dt: float) -> void:
	if drops.is_empty() and puffs.is_empty() and flying.visible_instance_count == 0 and haze.visible_instance_count == 0:
		return
	var left: Array[Array] = []
	for d in drops:
		d[1] = (d[1] as Vector3) * exp(-dt * 0.9) + Vector3.DOWN * 9.8 * dt
		d[0] += d[1] * dt
		if d[0].y > _ground(d[0]):
			left.append(d)
		elif d[3] > 0.0:
			mark(SPOT, d[0], d[3])
	drops = left
	flying.visible_instance_count = drops.size()
	for i in drops.size():
		var v: Vector3 = drops[i][1]
		var fast := v.length()
		var y := v / maxf(fast, 0.001)
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
		var b := Basis(x, y, x.cross(y)).scaled_local(Vector3(1.0, 1.0 + minf(fast, 6.0) * 0.75, 1.0) * (drops[i][2] as float))
		flying.set_instance_transform(i, Transform3D(b, drops[i][0]))
	var hang: Array[Array] = []
	for p in puffs:
		p[3] += dt
		p[1] = (p[1] as Vector3) * exp(-dt * 6.0)
		p[0] += p[1] * dt
		if p[3] < HAZE and hang.size() < PUFFS:
			hang.append(p)
	puffs = hang
	haze.visible_instance_count = puffs.size()
	for i in puffs.size():
		var t: float = puffs[i][3] / HAZE
		haze.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (puffs[i][2] as float) * (0.6 + 1.3 * sqrt(t))), puffs[i][0]))
		haze.set_instance_custom_data(i, Color(1.0 - t, i * 0.37, 0, 0))

# ---------- the pictures of the marks

## How thick the blood lies, from 0 to 1, drawn into a colour and a wetness
func _drawn(kind: int, number: int) -> Array:
	const N := 160
	var r := RandomNumberGenerator.new()
	r.seed = number
	var rough := FastNoiseLite.new()
	rough.seed = number
	rough.frequency = 0.035
	rough.fractal_octaves = 4
	var lies := PackedFloat32Array()
	lies.resize(N * N)
	var half := N * 0.5
	if kind != SPRAY:
		var wide := 0.62 if kind == POOL else 0.36
		for y in N:
			for x in N:
				var far := Vector2(x - half, y - half).length() / half
				if far < 0.97:
					lies[y * N + x] = clampf((wide - far + rough.get_noise_2d(x, y) * (0.62 if kind == POOL else 0.40)) * 5.0, 0.0, 1.0) * smoothstep(0.97, 0.85, far)
	for i in 190 if kind == SPRAY else 26:
		var at: Vector2
		var size: float
		var long := 1.0
		if kind == SPRAY: # it widens as it goes, and the drops get longer (up in the picture is ahead)
			var t := pow(r.randf(), 0.8)
			at = Vector2(half + r.randfn(0.0, 0.05 + 0.17 * t) * N, N * (0.95 - 0.90 * t))
			size = N * (0.004 + 0.026 * pow(r.randf(), 3.0))
			long = r.randf_range(1.2, 3.6)
		else:
			at = Vector2(half, half) + Vector2.from_angle(r.randf() * TAU) * half * r.randf_range(0.45, 0.9)
			size = N * (0.005 + 0.020 * pow(r.randf(), 2.0))
		for y in range(maxi(1, int(at.y - size * long - 1)), mini(N - 1, int(at.y + size * long + 2))):
			for x in range(maxi(1, int(at.x - size - 1)), mini(N - 1, int(at.x + size + 2))):
				var e := Vector2(x - at.x, (y - at.y) / long).length() / size
				lies[y * N + x] = maxf(lies[y * N + x], clampf((1.0 - e) * 2.2, 0.0, 1.0))
	var colour := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	var wet := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var a := lies[y * N + x]
			var c := Color(0.080, 0.0050, 0.0038).lerp(Color(0.034, 0.0018, 0.0014), a).linear_to_srgb()
			c.a = smoothstep(0.0, 0.45, a) * 0.95
			colour.set_pixel(x, y, c)
			wet.set_pixel(x, y, Color(1.0, lerpf(0.55, 0.14, a), 0.0, 1.0))
	return [_texture(colour), _texture(wet)]

func _texture(i: Image) -> ImageTexture:
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)
