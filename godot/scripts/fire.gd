extends Node3D
## The camp fire: a ring of stones, the wood in it, flames, coals, sparks, smoke and the light it gives.
## `heat` runs from 0 (cold) to 1 (burning well) and sets all of it. lay() puts branches in, and kindle() lets it catch.
## From then on it burns its `fuel`, counted in branches, and shrinks and goes out unless feed() adds more.

const PIECES := 10 # every branch is broken in two
const CATCHING := 15.0 # seconds from the first smoke to a full fire
const BRANCH := 75.0 # seconds one branch burns
const MOST := 10.0 # branches it can hold
const DIR := "res://assets/effects/"
# x, z, width, height, first frame, frames a second, and how hot the fire is before this flame shows
const FLAMES := [
	[0.02, 0.0, 0.66, 1.16, 0.0, 25.0, 0.10], [0.15, 0.10, 0.46, 0.72, 23.0, 29.0, 0.38], [-0.16, 0.06, 0.48, 0.80, 41.0, 27.0, 0.30],
	[0.03, -0.17, 0.50, 0.86, 12.0, 23.0, 0.46], [-0.05, 0.19, 0.38, 0.52, 52.0, 31.0, 0.56], [0.20, -0.09, 0.34, 0.50, 33.0, 30.0, 0.62]]

var world: Node3D
var heat := 0.0
var laid := 0
var catching := false
var burning := false # it only burns down once it has been lit with kindle()
var fuel := 0.0
var shown := 0.0 # the fuel the wood was last drawn for
var charred := 0.0 # the hottest this wood has been
var used := 0.0 # the hottest this ring has been: ash and soot stay
var set_down: Array[Array] = [] # how each piece lies: its basis, its middle, and the middle of its mesh
var clock := 0.0
var light := OmniLight3D.new()
var flames: Array[MeshInstance3D] = []
var pieces: Array[MeshInstance3D] = []
var hot: Array[ShaderMaterial] = [] # the wood and the coals
var coals: MultiMeshInstance3D
var sparks: GPUParticles3D
var smoke: GPUParticles3D
var smoke_mat := ShaderMaterial.new()
var waver := FastNoiseLite.new()
var r := RandomNumberGenerator.new()

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	r.seed = 41
	waver.frequency = 1.0
	position = world.at(world.FIRE.x, world.FIRE.y)
	var stones := MeshInstance3D.new()
	stones.mesh = world.meshes("res://assets/models/stone_fire_pit/stone_fire_pit.gltf")[0]
	stones.position.y = -0.05
	stones.rotation.y = 0.4
	stones.scale = Vector3.ONE * 0.85
	add_child(stones)
	_wood()
	_coals()
	_flames()
	_sparks()
	_smoke()
	light.light_color = Color("ff9240")
	light.omni_range = 22.0
	light.omni_attenuation = 1.55
	light.shadow_enabled = true
	light.shadow_blur = 2.5
	light.light_volumetric_fog_energy = 1.6
	add_child(light)
	lay(5)
	set_heat(1.0)

## Puts out the fire and takes the wood away, leaving the cold ring
func clear() -> void:
	catching = false
	burning = false
	fuel = 0.0
	used = 0.0
	lay(0)
	set_heat(0.0)

## Shows the wood of this many branches
func lay(branches: int) -> void:
	laid = branches
	if heat <= 0.0:
		charred = 0.0
		set_heat(0.0)
	_draw_wood(branches)

## Each piece gets thinner and shorter as it burns, and sinks into the coals
func _draw_wood(branches: float) -> void:
	shown = branches
	for i in pieces.size():
		var k := clampf(branches * 2.0 - i, 0.0, 1.0)
		pieces[i].visible = k > 0.04
		var b: Basis = set_down[i][0] * Basis.from_scale(Vector3(k, k, lerpf(0.45, 1.0, k)) if k > 0.04 else Vector3.ONE)
		pieces[i].transform = Transform3D(b, set_down[i][1] * Vector3(1.0, lerpf(0.35, 1.0, k), 1.0) - b * set_down[i][2])

func kindle() -> void:
	catching = true
	burning = true
	fuel = laid

## Puts one more branch on while it burns or glows
func feed() -> void:
	fuel = minf(MOST, fuel + 1.0)
	laid = ceili(fuel)
	_draw_wood(fuel)

## After a night: this much wood is left, and it burns as low as that
func burn_to(branches: float) -> void:
	catching = false
	burning = true
	fuel = branches
	laid = ceili(fuel)
	_draw_wood(fuel)
	set_heat(_most_heat() * 0.7)

## How hot this much wood burns
func _most_heat() -> float:
	return clampf(0.35 + fuel * 0.2, 0.0, 1.0) if fuel > 0.0 else 0.0

func set_heat(to: float) -> void:
	heat = to
	charred = maxf(charred, heat)
	used = maxf(used, heat)
	for i in flames.size():
		var from: float = FLAMES[i][6]
		var up := smoothstep(from, from + 0.40, heat)
		flames[i].visible = up > 0.0
		flames[i].scale = Vector3(FLAMES[i][2] * lerpf(0.30, 1.0, up), FLAMES[i][3] * lerpf(0.16, 1.0, up), 1.0)
		(flames[i].material_override as ShaderMaterial).set_shader_parameter("heat", smoothstep(0.0, 0.25, up))
	for m in hot:
		m.set_shader_parameter("burnt", smoothstep(0.05, 0.75, charred))
		m.set_shader_parameter("heat", smoothstep(0.12, 1.0, heat))
	coals.visible = used > 0.12
	coals.position.y = lerpf(-0.10, 0.0, smoothstep(0.12, 0.8, used))
	sparks.emitting = heat > 0.35
	sparks.amount_ratio = smoothstep(0.35, 1.0, heat)
	smoke.emitting = heat > 0.0
	# wood smokes most just before it catches
	smoke_mat.set_shader_parameter("amount", lerpf(1.0, 0.34, smoothstep(0.25, 0.8, heat)) * smoothstep(0.0, 0.05, heat))
	light.visible = heat > 0.04
	world.ground_mat.set_shader_parameter("fire_heat", smoothstep(0.1, 1.0, used))

func _process(dt: float) -> void:
	clock += dt
	if catching:
		# slow at first, then faster as one branch lights the next
		set_heat(minf(1.0, heat + dt / CATCHING * lerpf(0.65, 1.7, heat)))
		catching = heat < _most_heat()
	elif burning:
		fuel = maxf(0.0, fuel - dt / BRANCH)
		laid = ceili(fuel)
		if absf(fuel - shown) > 0.02 or fuel == 0.0 and shown > 0.0:
			_draw_wood(fuel)
		var to := _most_heat()
		if heat != to:
			set_heat(move_toward(heat, to, dt * (0.07 if to > heat else 0.022)))
		burning = fuel > 0.0 or heat > 0.0
	if heat <= 0.0:
		return
	for f in flames:
		(f.material_override as ShaderMaterial).set_shader_parameter("clock", clock)
		# the picture is made brighter after dark, and the flames would turn pale
		(f.material_override as ShaderMaterial).set_shader_parameter("power", 0.95 / world.env.tonemap_exposure)
	for m in hot:
		m.set_shader_parameter("clock", clock)
	# slow swells and quick flutters, never a steady beat
	var swell := waver.get_noise_1d(clock * 1.3)
	var flutter := waver.get_noise_1d(100.0 + clock * 6.5)
	var strong := smoothstep(0.04, 1.0, heat)
	light.light_energy = 6.0 * strong * (1.0 + swell * 0.24 + flutter * 0.20 * lerpf(2.0, 1.0, strong))
	light.light_color = Color("ff7a2c").lerp(Color("ff9647"), clampf(strong + swell * 0.4, 0.0, 1.0))
	# always above the wood and stones, and hardly moving: from lower down their shadows swept over the whole camp
	light.position = Vector3(waver.get_noise_1d(200.0 + clock * 1.6) * 0.02, 0.80, waver.get_noise_1d(300.0 + clock * 1.6) * 0.02)

func _burning(material: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/burning_wood.gdshader")
	if material:
		m.set_shader_parameter("colour_t", material.albedo_texture)
		m.set_shader_parameter("normal_t", material.normal_texture)
	m.set_shader_parameter("noise_t", world.noise_tex)
	m.set_shader_parameter("middle", position)
	m.set_shader_parameter("coal", 0.0 if material else 1.0)
	hot.append(m)
	return m

## Branches leaning together over the middle, with two lying across the bottom
func _wood() -> void:
	var kinds: Array = world.meshes("res://assets/models/dry_branches_medium_01/dry_branches_medium_01.gltf")
	var bark := _burning(kinds[0].surface_get_material(0))
	for i in PIECES:
		var a := i * TAU * 0.381 + r.randf_range(-0.2, 0.2) # neighbours are laid on opposite sides
		var out := Vector3(cos(a), 0.0, sin(a))
		var foot := out * r.randf_range(0.36, 0.44) + Vector3.UP * 0.02
		var top := -out * r.randf_range(0.02, 0.10) + Vector3(0.0, r.randf_range(0.36, 0.50), 0.0) + out.rotated(Vector3.UP, 1.6) * r.randf_range(-0.06, 0.06)
		if i < 3:
			foot = out * 0.40 + Vector3.UP * (0.04 + i * 0.03)
			top = -out * 0.34 + Vector3.UP * (0.07 + i * 0.03)
		var mi := MeshInstance3D.new()
		mi.mesh = kinds[i % kinds.size()]
		mi.material_override = bark
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # the flames all round it leave no shadow
		var box := mi.mesh.get_aabb()
		var thick := 0.072 / minf(box.size.x, box.size.y) * r.randf_range(0.9, 1.25)
		var b := Basis.looking_at(top - foot, out.cross(Vector3.UP)) * Basis(Vector3.BACK, r.randf() * TAU)
		b = b * Basis.from_scale(Vector3(thick, thick, foot.distance_to(top) * 1.12 / box.size.z))
		mi.transform = Transform3D(b, (foot + top) * 0.5 - b * box.get_center())
		add_child(mi)
		pieces.append(mi)
		set_down.append([b, (foot + top) * 0.5, box.get_center()])

func _coals() -> void:
	var lump := SphereMesh.new()
	lump.radius = 0.5
	lump.height = 1.0
	lump.radial_segments = 7
	lump.rings = 3
	lump.material = _burning(null)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lump
	mm.instance_count = 130
	for i in mm.instance_count:
		var far := sqrt(r.randf()) * 0.36
		var a := r.randf() * TAU
		var b := Basis(Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5).normalized(), r.randf() * TAU)
		b = b * Basis.from_scale(Vector3(r.randf_range(0.03, 0.075), r.randf_range(0.025, 0.05), r.randf_range(0.03, 0.06)))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * far, 0.055 * (1.0 - far / 0.38) + r.randf_range(0.0, 0.02), sin(a) * far)))
	coals = MultiMeshInstance3D.new()
	coals.multimesh = mm
	coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(coals)

func _flames() -> void:
	var q := QuadMesh.new()
	q.center_offset = Vector3(0, 0.44, 0) # the picture has a little empty room under the flame
	for f: Array in FLAMES:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/flame.gdshader")
		m.set_shader_parameter("sheet", load(DIR + "flame.webp"))
		m.set_shader_parameter("start", f[4])
		m.set_shader_parameter("speed", f[5])
		m.set_shader_parameter("flip", 1.0 if flames.size() % 2 == 0 else -1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.position = Vector3(f[0], 0.07, f[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.0
		add_child(mi)
		flames.append(mi)

static func _curve(points: Array) -> CurveTexture:
	var c := Curve.new()
	for p: Vector2 in points:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t

static func _ramp(stops: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(s: Array) -> float: return s[0]))
	g.colors = PackedColorArray(stops.map(func(s: Array) -> Color: return s[1]))
	var t := GradientTexture1D.new()
	t.gradient = g
	t.use_hdr = true
	return t

func _sparks() -> void:
	sparks = GPUParticles3D.new()
	sparks.amount = 34
	sparks.lifetime = 2.4
	sparks.randomness = 0.8
	sparks.position.y = 0.25
	sparks.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	sparks.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 16.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 2.1
	pm.gravity = Vector3(0.10, 0.25, 0.04)
	pm.damping_min = 0.1
	pm.damping_max = 0.5
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.2
	pm.turbulence_noise_scale = 2.2
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.16
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.17
	pm.lifetime_randomness = 0.6
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.scale_curve = _curve([Vector2(0, 1), Vector2(0.7, 0.8), Vector2(1, 0)])
	pm.color_ramp = _ramp([[0.0, Color(7.0, 3.6, 1.0)], [0.35, Color(5.0, 1.5, 0.2)], [0.8, Color(1.6, 0.2, 0.02)], [1.0, Color(0.2, 0.01, 0.0)]])
	sparks.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.0035, 0.014)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	q.material = m
	sparks.draw_pass_1 = q
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)

func _smoke() -> void:
	smoke = GPUParticles3D.new()
	smoke.amount = 26
	smoke.lifetime = 6.5
	smoke.position.y = 0.55
	smoke.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 11, 8))
	smoke.draw_order = GPUParticles3D.DRAW_ORDER_REVERSE_LIFETIME
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 7.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0.05, 0.05, 0.02)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.06
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.10
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -9.0
	pm.angular_velocity_max = 9.0
	pm.anim_offset_max = 1.0
	pm.scale_curve = _curve([Vector2(0, 0.22), Vector2(0.4, 0.65), Vector2(1, 1.0)])
	pm.scale_min = 1.4
	pm.scale_max = 2.1
	pm.color_ramp = _ramp([[0.0, Color(0.50, 0.49, 0.48, 0.0)], [0.12, Color(0.50, 0.49, 0.48, 0.30)], [0.5, Color(0.55, 0.55, 0.56, 0.16)], [1.0, Color(0.6, 0.6, 0.62, 0.0)]])
	smoke.process_material = pm
	smoke_mat.shader = load("res://shaders/smoke.gdshader")
	smoke_mat.set_shader_parameter("sheet", load(DIR + "smoke.webp"))
	var q := QuadMesh.new()
	q.material = smoke_mat
	smoke.draw_pass_1 = q
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
