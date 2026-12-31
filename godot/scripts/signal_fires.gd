extends Node3D
## The three signal fires (docs/exploring.md, 15). The station's crew built them on three mountains, for the day their radio would fail: one fire is
## a camp, three are a call for help. He can light each (light_fire.gd), and it burns for the rest of the day (pyre.gd).
## The lookouts see them too: after each one an amber flare goes up behind the eastern mountain, where the avalanche cut them off.
## In built.had: "fires" is which burn, and how long already. The ending asks burning() how many.

const Timber := preload("res://scripts/timber.gd")
const Pyre := preload("res://scripts/pyre.gd")
const Fire := preload("res://scripts/fire.gd")
const LightFire := preload("res://scripts/light_fire.gd")
## Each: the middle, on a point of the land's grid; how high the land is made there; the way its opening looks, into the wind; how many courses of
## logs, and whether poles stand on it. The lookouts have taken wood from the third for their own fire, down in their camp.
const ALL := [[Vector2(-596, 176), 130.4, Vector2(-1.0, 0.12), 9, true], [Vector2(-576, -1020), 127.3, Vector2(-0.90, -0.42), 9, true], [Vector2(432, -992), 126.8, Vector2(-0.45, -0.90), 7, false]]
const CLEAR := [Vector3(-596, 176, 13.0), Vector3(-586, 170, 9.0), Vector3(-576, -1020, 14.0), Vector3(-566, -1012, 11.0), Vector3(-586, -1026, 8.0), Vector3(432, -992, 13.0)] # no trees: x, z, how far round
const STUMPS := [[Vector2(-7.0, 2.5), Vector2(-5.2, 5.6)], [Vector2(6.2, 1.8), Vector2(4.4, 5.8), Vector2(-6.6, 4.4), Vector2(-5.0, -5.2)], []] # what they cut for it, from the middle of each
const BOARD := Vector2(-2.35, 1.15) # beside the opening, in the pyre's own space
const SIZE := Vector3(0.72, 0.48, 0.026)
const FLARE_FROM := Vector2(720, -900)
const SEES := 38.0 # seconds from the first flame until they answer
var world: Node3D
var pyres: Array[Node3D] = []
var scenes: Array[Node3D] = []
var flare := Node3D.new()
var flare_t := -1.0
var flare_light := OmniLight3D.new()
var trail: GPUParticles3D
var star := MeshInstance3D.new()
var answered := {} # which fires they have answered
var told := false # Wren has said what the flare is

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	for i in ALL.size():
		var p := Pyre.new(world, i, ALL[i][3], ALL[i][4])
		var at: Vector2 = ALL[i][0]
		p.position = Vector3(at.x, ALL[i][1], at.y)
		p.rotation.y = atan2(ALL[i][2].x, ALL[i][2].y)
		add_child(p)
		pyres.append(p)
		_board(p, i)
		var s := LightFire.new(self, p)
		p.add_child(s)
		scenes.append(s)
	_flare()

## How many burn: with all three another aircraft sees them (docs/story.md, Day 6)
func burning() -> int:
	return world.built.had.get("fires", {}).size()

## He has lit this one
func lit(i: int) -> void:
	if not world.built.had.has("fires"):
		world.built.had["fires"] = {}
	world.built.had["fires"][i] = 0.0

## One that he lit earlier, so many seconds ago (for a saved game)
func resume(i: int, seconds: float) -> void:
	lit(i)
	world.built.had["fires"][i] = seconds
	answered[i] = true
	told = true
	pyres[i].lid.transform = scenes[i].lid_down
	pyres[i].box.hide()
	scenes[i].match_.hide()
	pyres[i].been(seconds)

func warmth(at: Vector3) -> float:
	var most := 0.0
	for p in pyres:
		if p.age >= 0.0:
			most = maxf(most, p.warmth(at))
	return most

func _process(dt: float) -> void:
	for i in pyres.size():
		var p := pyres[i]
		if p.age < 0.0:
			continue
		if world.built.had.has("fires") and world.built.had["fires"].has(i):
			world.built.had["fires"][i] = p.age
		if p.age > SEES and p.age < SEES + 60.0 and not answered.has(i) and flare_t < 0.0 and not world.player.held:
			answered[i] = true
			fly()
	if flare_t >= 0.0:
		flare_t += dt
		show_flare()

## Level ground under each, made by those who built it (built.gd). `under` is how deep the snow lies on it, for the ground below.
static func level(h: PackedFloat32Array, under := 0.0) -> void:
	for f: Array in ALL:
		for j in range(-1, 2):
			for i in range(-1, 2):
				h[(int((f[0].y + 1640.0) / 4.0) + j) * 601 + int((f[0].x + 1200.0) / 4.0) + i] = f[1] - under
	for i in 3: # a knoll beside the first, where they stood and worked
		var k := (int((ALL[0][0].y + 1640.0) / 4.0) + 2) * 601 + int((ALL[0][0].x + 1200.0) / 4.0) - i
		h[k] = minf(h[k], ALL[0][1] - under + 0.15)

## What it is for, painted on a board from the station
func _board(p: Node3D, i: int) -> void:
	var t := Timber.new(world, 340 + i)
	var node := Node3D.new()
	p.add_child(node)
	var body := StaticBody3D.new()
	node.add_child(body)
	var land: float = world._soil(p.to_global(Vector3(BOARD.x, 0, BOARD.y)).x, p.to_global(Vector3(BOARD.x, 0, BOARD.y)).z) - p.position.y
	node.transform = Transform3D(Basis(Vector3.UP, 0.42) * Basis(Vector3.BACK, [0.03, -0.045, 0.06][i]) * Basis(Vector3.RIGHT, -0.05), Vector3(BOARD.x, land, BOARD.y))
	var mid := Vector3(0, 1.28, 0)
	for s: float in [-1.0, 1.0]:
		t.rod("bark", Vector3(s * 0.27, -0.6, -0.052), Vector3(s * 0.26, 1.60 + 0.05 * s, -0.050), 0.036, 0.032, 10, 0.7, "end", 5)
	for k in 3:
		var y := mid.y + (k - 1) * SIZE.y / 3.0
		t.board("pale", Vector3(-SIZE.x * 0.5, y, 0), Vector3(SIZE.x * 0.5, y, 0), Vector3.BACK, SIZE.y / 3.0 - 0.003, SIZE.z, 0.0)
	var n := t.noise
	t.sheet("snow", 30, 8, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.0, 1.0, u)
		var w := lerpf(-1.0, 1.0, v)
		var full := sqrt(maxf(1.0 - pow(absf(a), 6.0), 0.0)) * sqrt(maxf(1.0 - w * w, 0.0))
		return mid + Vector3(a * (SIZE.x * 0.5 - 0.01), SIZE.y * 0.5 - 0.004 + full * (0.045 + 0.018 * n.get_noise_2d(a * 2.5 + i * 9.0, w)), w * 0.024 - 0.002))
	t.finish(node)
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(SIZE.x, SIZE.y) * Vector2(0.993, 0.985)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/signal_%d.png" % (i + 1))
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/signal_%d_n.png" % (i + 1))
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	q.material = m
	face.mesh = q
	face.position = mid + Vector3(0, 0, SIZE.z * 0.5 + 0.001)
	node.add_child(face)
	Timber.solid(body, Vector3(0, 0.8, -0.03), Vector3(SIZE.x, 1.6, 0.12))
	# the stumps of the trees they cut
	var stump: Mesh = world.meshes("res://assets/models/tree_stump_01/tree_stump_01.gltf")[0]
	for k in STUMPS[i].size():
		var at: Vector2 = ALL[i][0] + STUMPS[i][k]
		var mi := MeshInstance3D.new()
		mi.mesh = stump.duplicate()
		world.whiten_mesh(mi.mesh)
		var box := stump.get_aabb()
		var size: float = (0.62 + 0.12 * (k % 3)) / box.size.x
		mi.basis = Basis(Vector3.UP, k * 2.1 + i).scaled(Vector3.ONE * size)
		world.stand_on(false)
		var y: float = world._soil(at.x, at.y)
		world.stand_on(true)
		mi.position = Vector3(at.x, y - 0.04, at.y)
		mi.visibility_range_end = 160.0
		add_child(mi)

# ---------- the lookouts' flare

func _flare() -> void:
	add_child(flare)
	flare.position = Vector3(FLARE_FROM.x, world._soil(FLARE_FROM.x, FLARE_FROM.y), FLARE_FROM.y)
	var q := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flare.gdshader")
	q.material = m
	star.mesh = q
	star.extra_cull_margin = 60.0
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flare.add_child(star)
	flare_light.light_color = Color("ffb648")
	flare_light.omni_range = 420.0
	flare_light.omni_attenuation = 0.8
	flare_light.light_energy = 0.0
	flare_light.light_volumetric_fog_energy = 0.0
	flare.add_child(flare_light)
	trail = GPUParticles3D.new()
	trail.amount = 260
	trail.lifetime = 16.0
	trail.emitting = false
	trail.local_coords = false
	trail.visibility_aabb = AABB(Vector3(-160, -420, -160), Vector3(320, 560, 320))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3(0.10, -0.01, 0.02)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.anim_offset_max = 1.0
	pm.scale_min = 15.0
	pm.scale_max = 24.0
	pm.scale_curve = Fire._curve([Vector2(0, 0.14), Vector2(0.3, 0.45), Vector2(1, 1)])
	pm.color_ramp = Fire._ramp([[0.0, Color(0.95, 0.66, 0.36, 0.0)], [0.03, Color(0.95, 0.66, 0.36, 0.85)], [0.5, Color(0.84, 0.72, 0.60, 0.50)], [1.0, Color(0.8, 0.8, 0.8, 0.0)]])
	trail.process_material = pm
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/smoke.gdshader")
	sm.set_shader_parameter("sheet", load("res://assets/effects/smoke.webp"))
	var tq := QuadMesh.new()
	tq.material = sm
	trail.draw_pass_1 = tq
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flare.add_child(trail)
	flare.hide()

## Where it is after so many seconds: up fast and slower, and then it sinks and drifts with the wind
static func flare_at(t: float) -> Vector3:
	var up := 310.0 * (1.0 - exp(-t * 0.62))
	return Vector3(0.9 * maxf(0.0, t - 3.0) + 7.0 * (1.0 - exp(-t)), up - 3.2 * maxf(0.0, t - 4.0), 0.3 * maxf(0.0, t - 3.0))

const FLARE_BURNS := 21.0

func fly() -> void:
	flare_t = 0.0
	flare.show()
	trail.restart()
	trail.emitting = true
	show_flare()

func show_flare() -> void:
	var at := flare_at(flare_t)
	star.position = at
	flare_light.position = at
	trail.position = at
	var bright := smoothstep(0.0, 0.25, flare_t) * lerpf(0.45, 1.0, smoothstep(2.2, 2.8, flare_t)) * (1.0 - smoothstep(FLARE_BURNS - 4.0, FLARE_BURNS, flare_t))
	bright *= 0.86 + 0.10 * sin(flare_t * 23.0) + 0.06 * sin(flare_t * 41.0)
	(star.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("bright", bright / sqrt(world.env.tonemap_exposure))
	flare_light.light_energy = 9.0 * bright
	trail.emitting = flare_t < FLARE_BURNS - 3.0
	trail.amount_ratio = 1.0 if flare_t < 3.0 else 0.45
	var far: float = flare.global_position.distance_to(world.player.global_position)
	if flare_t > far / 340.0 and not flare.has_meta("heard"): # the sound comes after the light
		flare.set_meta("heard", true)
		if world.sound:
			world.sound._far("flare_shot", (flare.global_position - world.player.global_position).normalized() * 160.0, 4.0)
	if flare_t > 5.0 and not flare.has_meta("said"):
		flare.set_meta("said", true)
		if world.get("cold"):
			world.cold.say.call("Wren", ["A flare. That's not for me. They've seen the smoke.", "Another flare. They know where I am.", "They're watching. Let them. So is everyone else now."][clampi(answered.size() - 1, 0, 2)])
	if flare_t > FLARE_BURNS + 14.0:
		flare_t = -1.0
		flare.remove_meta("heard")
		flare.remove_meta("said")
		flare.hide()
