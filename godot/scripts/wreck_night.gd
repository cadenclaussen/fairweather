extends Node3D
## The wreck in late autumn. wreck_day.tscn starts on a golden afternoon, and scripts/evening.gd moves the sun until night.
## wreck_night.tscn starts at night. Everything is placed by code. N skips ahead: golden light, sunset, dusk, night, afternoon.
## The world is centred on the wreck. X is east and Z is south, in metres.

const TEX := "res://assets/textures/%s/%s_%s.jpg"
const NEAR_N := 321
const NEAR_STEP := 0.5
const VAL_W := 601
const VAL_H := 521
const VAL_STEP := 4.0
const VAL_X := -1200.0
const VAL_Z := -1640.0
const HOLE := 74.0
const FIRE := Vector2(4.7, -0.6)
const CAVE := Vector2(610, -970)
const CAMP := Vector2(340, -850)
const MEADOW := Vector2(-130, -126)
const TILE := 40 # the land is drawn in squares of this many steps
const Rocks := preload("res://scripts/rocks.gd")
const DayOne := preload("res://scripts/day_one.gd")
const PATCH := 12.0 # metres: ferns and young birches are drawn in squares this wide
# open ground from docs/map/index.html: x, z, and how far the trees stay back. Meadow, camp, station, mine, cave, avalanche slope
const OPEN := [[-130.0, -126.0, 80.0], [340.0, -850.0, 44.0], [-240.0, -1270.0, 44.0], [-750.0, -760.0, 38.0], [610.0, -970.0, 32.0], [476.0, -960.0, 84.0]]
const TreeViews := preload("res://scripts/tree_views.gd")
var forest: TreeViews
const TreeBases := preload("res://scripts/tree_bases.gd")
var bases: TreeBases
# Local centres and radii measured on the three scans at ankle and chest level.
const FIR_STEMS := [
	[Vector3(0.025, 0, 0.015), Vector3(0.032, 1, 0), Vector3(0.042, 3.8, -0.02)],
	[Vector3(0.004, 0, 0), Vector3(0.022, 1, 0), Vector3(0.055, 2, -0.048), Vector3(0.13, 3.6, -0.06)],
	[Vector3(0.004, 0, 0), Vector3(0.036, 1, 0), Vector3(0.085, 2, -0.07), Vector3(0.16, 3.6, -0.08)]
]
const FIR_RADII := [0.135, 0.038, 0.038]
const Birch := preload("res://scripts/birch.gd")

@export var day := false
@export var white := false # the whole valley under the fresh snow of the Day 4 storm
var evening := preload("res://scripts/evening.gd").new()
var valley_surface: PackedFloat32Array
var near_h: PackedFloat32Array
var val_h: PackedFloat32Array
var rng := RandomNumberGenerator.new()
var fire: Node3D
var fire_light: OmniLight3D
var wood: Node3D
var branches: Array[MeshInstance3D] = [] # lying on the ground: scripts/wood.gd looks after them
var noise_tex: ImageTexture
var player: CharacterBody3D
var tomas: Node3D
var kit: Node3D # the medical kit
var wreck: Node3D
var day_one: Node
var lake: Node3D
var sound: Node
var bare := [] # near_h, val_h and valley_surface without the snow, and with it: stand_on()
var snowed := []
var tracks: Node # his footprints, when there is snow
var clock := 0.0
var env: Environment
var leaf_mat: ShaderMaterial
var ground_mat: ShaderMaterial
var groves := FastNoiseLite.new()
var stands := FastNoiseLite.new()
var glades := FastNoiseLite.new()
var rocks: Rocks
const Places := preload("res://scripts/built.gd") # what stands in the valley on the open day
const Station := preload("res://scripts/station.gd")
const Den := preload("res://scripts/den.gd")
var dens: Array[Den] = []
var fall: Node3D # the frozen waterfall, on the open day
var spring: Node3D # the hot spring
var grove: Node3D # the dead grove and its blue pool
var wade: Node3D # and Wren in it
var laid := {} # laid_snow()
var station: Node3D # the weather station
var built: Node3D # the cabin and the tower, on the open day
var dug := false # the forest was laid out before the dens were, so it is grown on the old hillside
var moon: DirectionalLight3D

func _ready() -> void:
	rng.seed = 7
	RenderingServer.global_shader_parameter_set("white", 1.0 if white else 0.0)
	groves.seed = 12
	groves.frequency = 0.011
	stands.seed = 31
	stands.frequency = 0.006
	stands.fractal_octaves = 3
	glades.seed = 8
	glades.frequency = 0.03
	glades.fractal_octaves = 2
	near_h = FileAccess.get_file_as_bytes("res://assets/made/near.bin").to_float32_array()
	val_h = FileAccess.get_file_as_bytes("res://assets/made/valley.bin").to_float32_array()
	Station.level(val_h)
	noise_tex = _noise()
	_sky()
	_land()
	bases = TreeBases.new(_soil, noise_tex)
	bases.buried = white
	add_child(bases)
	_forest()
	dug = true
	stand_on(true) # the dens are dug into the snow
	for d in dens:
		d.dress()
	if spring:
		spring.dress()
		grove.dress()
	stand_on(false)
	rng.state = 6887469726334070075 # so that changing the forest does not move the rocks and ferns
	_props()
	_wreck()
	_fire()
	_tomas()
	_falling_leaves()
	stand_on(true)
	station = Station.new(self)
	add_child(station)
	var low_plants: Node3D = preload("res://scripts/undergrowth.gd").new(self)
	add_child(low_plants)
	if white:
		built = Places.new(self)
		add_child(built)
		tracks = preload("res://scripts/tracks.gd").new(self)
		add_child(tracks)
		built.haunt.trail()
	evening.after_dark = _cave_light()
	evening.grounds = [ground_mat, forest.mat] as Array[ShaderMaterial]
	evening.frosted.append(ground_mat)
	for m: ShaderMaterial in laid.values():
		evening.grounds.append(m)
		evening.frosted.append(m)
	evening.frosted.append_array(low_plants.mats)
	evening.show_at(evening.AFTERNOON if day else evening.NIGHT)
	if white:
		evening.dawn()
	add_child(evening)
	evening.set_process(not OS.get_cmdline_user_args().has("shots")) # after add_child, which turns it on
	# the 3D picture is drawn about 1600 wide and sharpened up to the screen, to stay smooth in full screen
	# SMAA smooths edges for about 5 ms a frame less than MSAA, and flickered about the same when measured (docs/task.md 25)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	get_viewport().scaling_3d_scale = clampf(1600.0 / get_window().size.x, 0.5, 1.0)
	player = preload("res://scripts/player.gd").new()
	player.play = not OS.get_cmdline_user_args().has("shots")
	player.position = at(8.4, 12.8, 0.05)
	add_child(player)
	bases.update_around(player.position)
	forest.update_around(player.position)
	tomas.player = player
	sound = preload("res://scripts/sound.gd").new(self)
	add_child(sound)
	if spring:
		wade = preload("res://scripts/wade.gd").new(self)
		add_child(wade)
	player.rotation.y = atan2(-(18.0 - 8.4), -(-60.0 - 12.8))
	_open()

func _open() -> void:
	if player.play and get_tree().current_scene == self:
		add_child(preload("res://scripts/menu.gd").new(self)) # it begins the day after the title screen
	elif player.play:
		begin_day() # the checks go straight in

func begin_day() -> void:
	if day:
		day_one = DayOne.new(self)
		add_child(day_one)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_N:
		evening.skip()

func _process(dt: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var view_position := eye.global_position if eye else player.position
	bases.update_around(view_position if not player.play else player.position)
	forest.update_around(view_position)
	clock += dt

func _grid(h: PackedFloat32Array, w: int, n: int, ox: float, oz: float, step: float, x: float, z: float) -> float:
	var u := clampf((x - ox) / step, 0.0, w - 1.001)
	var v := clampf((z - oz) / step, 0.0, n - 1.001)
	var i := int(u)
	var j := int(v)
	var a := lerpf(h[j * w + i], h[j * w + i + 1], u - i)
	return lerpf(a, lerpf(h[(j + 1) * w + i], h[(j + 1) * w + i + 1], u - i), v - j)

# Interpolate on the same diagonal as _terrain, including the overlapping
# edge of the two grids. Bilinear interpolation can leave roots in the air.
func _triangle(h: PackedFloat32Array, w: int, u: float, v: float) -> float:
	var k := int(v) * w + int(u)
	var x := u - int(u)
	var z := v - int(v)
	if x + z <= 1.0:
		return h[k] * (1.0 - x - z) + h[k + 1] * x + h[k + w] * z
	return h[k + w + 1] * (x + z - 1.0) + h[k + 1] * (1.0 - z) + h[k + w] * (1.0 - x)

func _soil(x: float, z: float) -> float:
	if dug:
		for d in dens:
			if d.has(x, z):
				return d.height(x, z)
		if fall and fall.has(x, z):
			return fall.height(x, z)
		if spring and spring.has(x, z):
			return spring.height(x, z)
		if grove and grove.has(x, z):
			return grove.height(x, z)
	var y := _triangle(valley_surface, VAL_W, (x - VAL_X) / VAL_STEP, minf((z - VAL_Z) / VAL_STEP, VAL_H - 1.001))
	if maxf(absf(x), absf(z)) < 80.0:
		y = maxf(y, _triangle(near_h, NEAR_N, (x + 80) / NEAR_STEP, (z + 80) / NEAR_STEP))
	return y

func height(x: float, z: float) -> float:
	if dug:
		for d in dens:
			if d.has(x, z):
				return d.height(x, z)
		if fall and fall.has(x, z):
			return fall.height(x, z)
		if spring and spring.has(x, z):
			return spring.height(x, z)
		if grove and grove.has(x, z):
			return grove.height(x, z)
	if absf(x) < 79.0 and absf(z) < 79.0:
		return _grid(near_h, NEAR_N, NEAR_N, -80, -80, NEAR_STEP, x, z)
	return _grid(val_h, VAL_W, VAL_H, VAL_X, VAL_Z, VAL_STEP, x, z)

func at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + up, z)

func _slope(x: float, z: float) -> float:
	return Vector2(height(x + 2, z) - height(x - 2, z), height(x, z + 2) - height(x, z - 2)).length() / 4.0

func _noise() -> ImageTexture:
	var f := FastNoiseLite.new()
	f.seed = 5
	f.frequency = 0.012
	f.fractal_octaves = 5
	var img := f.get_seamless_image(512, 512)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func tex(n: String, k: String) -> Texture2D:
	return load(TEX % [n, n, k])

func _sky() -> void:
	# what changes with the hour is set in scripts/evening.gd
	var e := Environment.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("noise_t", noise_tex)
	var s := Sky.new()
	s.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_color = Color("4a68b0")
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_hdr_threshold = 1.1
	e.ssao_enabled = true
	e.ssao_radius = 0.7
	e.ssao_intensity = 2.2
	e.fog_enabled = true
	e.fog_sky_affect = 0.0
	e.volumetric_fog_enabled = true
	e.volumetric_fog_length = 48.0
	e.volumetric_fog_ambient_inject = 0.05
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	env = e
	moon = DirectionalLight3D.new()
	moon.light_angular_distance = 0.5 # costs 2 ms a frame, but without it the shade by day is dark and heavy
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 120.0
	moon.shadow_blur = 1.2
	# the usual filter draws a weave into soft shadows, which shows on the pale stone of the hot spring. The best one costs 0.4 ms
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA if white else ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))
	add_child(moon)
	evening.env = e
	evening.lamp = moon
	evening.sky = sm

func _land() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	ground_mat = m
	for q in [["snow", "snow_02"], ["soil", "forest_leaves_02"], ["leaf", "forest_leaves_03"], ["rock", "rock_face_03"]]:
		m.set_shader_parameter(q[0] + "_c", tex(q[1], "diffuse"))
		m.set_shader_parameter(q[0] + "_n", tex(q[1], "nor_gl"))
	m.set_shader_parameter("leaf_h", tex("forest_leaves_03", "displacement"))
	m.set_shader_parameter("noise_t", noise_tex)
	m.set_shader_parameter("fire_at", Vector3(FIRE.x, 0, FIRE.y))
	if white:
		_snow_over()
	var low := val_h.duplicate()
	for j in VAL_H:
		for i in VAL_W:
			if absf(VAL_X + i * VAL_STEP) < HOLE and absf(VAL_Z + j * VAL_STEP) < HOLE:
				low[j * VAL_W + i] -= 3.0
	valley_surface = low
	_terrain(near_h, NEAR_N, NEAR_N, -80, -80, NEAR_STEP, m, true)
	# each den has finer ground of its own, and the valley goes under it
	var drawn := low.duplicate()
	var marks: Array[Vector4] = []
	for q: Array in Den.SITES:
		var d := Den.new(self, q[0], q[1])
		dens.append(d)
		add_child(d)
		d.ground()
		marks.append(d.mark())
		for j in VAL_H:
			for i in VAL_W:
				if d.has(VAL_X + i * VAL_STEP, VAL_Z + j * VAL_STEP):
					drawn[j * VAL_W + i] -= 6.0
	m.set_shader_parameter("den_at", marks)
	if white:
		fall = preload("res://scripts/icefall.gd").new(self)
		add_child(fall)
		fall.ground()
		for j in VAL_H:
			for i in VAL_W:
				if fall.has(VAL_X + i * VAL_STEP, VAL_Z + j * VAL_STEP):
					drawn[j * VAL_W + i] -= 42.0 # below the cleft the water comes from
		spring = preload("res://scripts/spring.gd").new(self)
		add_child(spring)
		spring.ground()
		for j in VAL_H:
			for i in VAL_W:
				if spring.has(VAL_X + i * VAL_STEP, VAL_Z + j * VAL_STEP):
					drawn[j * VAL_W + i] -= 6.0
		grove = preload("res://scripts/grove.gd").new(self)
		add_child(grove)
		grove.ground()
		for j in VAL_H:
			for i in VAL_W:
				if grove.has(VAL_X + i * VAL_STEP, VAL_Z + j * VAL_STEP):
					drawn[j * VAL_W + i] -= 6.0
	_terrain(drawn, VAL_W, VAL_H, VAL_X, VAL_Z, VAL_STEP, m, false, low)
	lake = preload("res://scripts/lake.gd").new(self)
	add_child(lake)
	if white:
		snowed = [near_h, val_h, valley_surface]
		stand_on(false) # everything that was there before the storm is planted on the ground under the snow

const DEEP := 0.44 # metres of snow, up to the knee

## How deep the snow lies here, in metres. It drifts, slides off what is steep, and is dug away round the fire and Tomas.
func depth(x: float, z: float) -> float:
	var h := height(x, z)
	if h < 0.2:
		return 0.0
	var d := DEEP * (1.0 + 0.42 * glades.get_noise_2d(x * 1.7 + 300.0, z * 1.7)) * smoothstep(0.2, 2.2, h) * (1.0 - smoothstep(0.65, 1.0, _slope(x, z)))
	var p := Vector2(x, z)
	if p.length() < 14.0:
		d *= smoothstep(3.0, 4.3, p.distance_to(Vector2(3.2, 0.0)) + glades.get_noise_2d(x * 9.0, z * 9.0) * 0.5)
		# nor does it fill the cabin of the wreck
		var q := p - Vector2(-1.6, -2.8)
		var out := maxf(absf(q.dot(Vector2(0.778, -0.628))) - 2.6, absf(q.dot(Vector2(0.628, 0.778))) - 0.8)
		d *= lerpf(0.15, 1.0, smoothstep(0.0, 0.9, out))
	d *= smoothstep(6.5, 11.0, p.distance_to(Station.AT)) # it does not come up through its floor
	return d

## Lays the snow of the storm over the land: a real layer, so that grass, stones and the feet of trees lie buried in it
func _snow_over() -> void:
	bare = [near_h, val_h]
	var near := near_h.duplicate()
	var far := val_h.duplicate()
	for j in NEAR_N:
		for i in NEAR_N:
			near[j * NEAR_N + i] += depth(-80 + i * NEAR_STEP, -80 + j * NEAR_STEP)
	for j in VAL_H:
		for i in VAL_W:
			far[j * VAL_W + i] += depth(VAL_X + i * VAL_STEP, VAL_Z + j * VAL_STEP)
	var low := val_h.duplicate()
	for j in VAL_H:
		for i in VAL_W:
			if absf(VAL_X + i * VAL_STEP) < HOLE and absf(VAL_Z + j * VAL_STEP) < HOLE:
				low[j * VAL_W + i] -= 3.0
	bare.append(low)
	Places.level(far)
	for i in [1, 2]: # and the ground under that snow
		var under: PackedFloat32Array = bare[i]
		Places.level_crest(under, DEEP)
		bare[i] = under
	near_h = near
	val_h = far

## Whether height() and _soil() mean the top of the snow, or the ground under it
func stand_on(snow: bool) -> void:
	if white:
		var to: Array = snowed if snow else bare
		near_h = to[0]
		val_h = to[1]
		valley_surface = to[2]

func _terrain(h: PackedFloat32Array, w: int, n: int, ox: float, oz: float, step: float, m: Material, shadow: bool, seen := PackedFloat32Array()) -> void:
	var g := seen if seen else h # it is shaded as if nothing were sunk, or the edges beside a finer piece of ground look like cliffs
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	v.resize(w * n)
	nn.resize(w * n)
	for j in n:
		for i in w:
			var k := j * w + i
			v[k] = Vector3(ox + i * step, h[k], oz + j * step)
			var l := g[k - 1] if i > 0 else g[k]
			var r := g[k + 1] if i < w - 1 else g[k]
			var u := g[k - w] if j > 0 else g[k]
			var d := g[k + w] if j < n - 1 else g[k]
			nn[k] = Vector3(l - r, 2.0 * step, u - d).normalized()
	# drawn in squares, so that the ones out of sight, and out of reach of a shadow, are skipped
	for tj in range(0, n - 1, TILE):
		for ti in range(0, w - 1, TILE):
			var wide := mini(TILE, w - 1 - ti) + 1
			var deep := mini(TILE, n - 1 - tj) + 1
			var tv := PackedVector3Array()
			var tn := PackedVector3Array()
			var id := PackedInt32Array()
			for j in deep:
				var from := (tj + j) * w + ti
				tv.append_array(v.slice(from, from + wide))
				tn.append_array(nn.slice(from, from + wide))
			for j in deep - 1:
				for i in wide - 1:
					var k := j * wide + i
					id.append_array([k, k + 1, k + wide, k + 1, k + wide + 1, k + wide])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = tv
			a[Mesh.ARRAY_NORMAL] = tn
			a[Mesh.ARRAY_INDEX] = id
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			mesh.surface_set_material(0, m)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
	var hs := HeightMapShape3D.new()
	hs.map_width = w
	hs.map_depth = n
	var hh := PackedFloat32Array()
	hh.resize(h.size())
	for k in h.size():
		hh[k] = h[k] / step
	hs.map_data = hh
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3.ONE * step
	cs.position = Vector3(ox + (w - 1) * step * 0.5, 0, oz + (n - 1) * step * 0.5)
	var sb := StaticBody3D.new()
	sb.add_child(cs)
	add_child(sb)

func meshes(path: String) -> Array:
	var root: Node = (load(path) as PackedScene).instantiate()
	var out := []
	for c: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		out.append(c.mesh)
	root.free()
	return out

func place(mesh: Mesh, p: Vector3, yaw: float, s := 1.0, lod := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	mi.lod_bias = lod
	add_child(mi)
	return mi

func _clear(x: float, z: float) -> bool:
	# the open ground round the wreck, and the gap that shows the far mountain
	if Vector2(x - 2, z).length() < 17.0 or (Vector2(x, z) - Vector2(-9, 36)).length() < 6.0:
		return true
	return z < 0 and z > -150 and absf(x - (4.0 - z * 0.42)) < 14.0 - z * 0.3

## The lane the crash tore through the trees, from the tail down past the wreck. It opens the climb, and from the tail it shows the lake.
## Trees in it are left out one by one, after all the random numbers are drawn, so the rest of the forest does not move.
func _torn(p: Vector3, tall: float) -> bool:
	if white: # nor where something stands on the open day
		for q: Vector3 in Places.CLEAR + Places.Graves.CLEAR + Places.Crewman.CLEAR + Places.OldLair.CLEAR + Places.Signals.CLEAR + Places.RadioSpots.CLEAR + spring.CLEAR + grove.CLEAR:
			if Vector2(p.x - q.x, p.z - q.y).length() < q.z:
				return true
		if Places.Crewman.path(p.x, p.z).x < 3.4:
			return true
		# nor before the steam of the hot spring, seen from the tower over the ridge between them
		var eye := Places.TOWER
		var there: Vector2 = spring.POOL - eye
		var on := (Vector2(p.x, p.z) - eye).dot(there) / there.length_squared()
		if on > 0.0 and on < 0.9 and absf((Vector2(p.x, p.z) - eye).cross(there) / there.length()) < 8.0 + 6.0 * on and p.y + tall > lerpf(_soil(eye.x, eye.y) + 15.0, spring.TOP + 36.0, on):
			return true
	for d in dens: # nor may any stand in the mouth of a den
		if d.clears(p):
			return true
	var from: Vector2 = DayOne.KIT + Vector2(1.0, -1.7)
	var way := Vector2(0.122, -0.993)
	var to := Vector2(p.x, p.z) - from
	var d := to.dot(way)
	if d < -3.0 or absf(to.cross(way)) > 4.5 + maxf(0.0, d - 50.0) * 0.16:
		return false
	# further down only what stands taller than the line of sight to the near edge of the lake
	return d < 40.0 or p.y + tall > (height(from.x, from.y) + 1.6) * (1.0 - d / 490.0)

## The view from the lookouts' camp down to the lake and over to the wreck. Trees that stand in it are left out, as in _torn().
func _in_sight(p: Vector3, tall: float) -> bool:
	var from := CAMP + (Vector2(-14.5, 31.0) if p.z > CAMP.y + 31.0 else Vector2(-24.5, 8.5)) # the binoculars, and the tent
	var to := Vector2(p.x, p.z) - from
	var d := to.length()
	var home := Vector2(1.0, 0.5) - from # and all the way to Tomas, so that nothing hides him in the binoculars
	var on := to.dot(home) / home.length_squared()
	if p.z > CAMP.y + 31.0 and on > 0.0 and on < 0.997 and (to - home * on).length() < 5.5 and p.y + tall > lerpf(height(from.x, from.y) + 1.2, 41.0, on):
		return true
	if d < 8.0 or d > 330.0:
		return false
	var a := to.angle_to(-from)
	var eye := height(from.x, from.y) + 1.2
	# a wide fan, from the wreck round to the western ice, from which the tent is first seen
	return a < 0.30 + 5.0 / d and a > -1.05 - 5.0 / d and p.y + tall > eye - d * eye / 330.0

func _woods(x: float, z: float) -> float:
	# how thick the forest is here, from 0 (open ground) to 1 (trunks close together)
	var g := glades.get_noise_2d(x, z)
	var home := 0.22 * smoothstep(170.0, 60.0, Vector2(x, z).length()) # the wreck lies in the woods, not on a bare hill
	var thick := smoothstep(-0.24, 0.17, stands.get_noise_2d(x, z) + g * 0.4 + home)
	thick = 0.03 + 0.97 * thick * thick
	for o: Array in OPEN:
		var d: float = Vector2(x - o[0], z - o[1]).length() / o[2] + g * 0.45 # the noise makes the edge ragged
		if d < 1.0:
			return 0.0
		if d < 1.5:
			# a thicker belt of trees round the open ground
			thick = maxf(thick, 0.7 * smoothstep(1.0, 1.12, d) * smoothstep(1.5, 1.3, d))
	return thick

func _steep(x: float, z: float) -> bool:
	# trees thin out as the ground gets steeper, instead of stopping at a line
	return _slope(x, z) > rng.randf_range(0.6, 1.0)

func _room(taken: Dictionary, x: float, z: float, gap: float) -> bool:
	# true, and the place is taken, if no other trunk is closer than `gap` (at most 3 m)
	var c := Vector2i(floori(x / 3.0), floori(z / 3.0))
	for j in range(-1, 2):
		for i in range(-1, 2):
			for q: Vector2 in taken.get(c + Vector2i(i, j), []):
				if q.distance_to(Vector2(x, z)) < gap:
					return false
	if not taken.has(c):
		taken[c] = []
	taken[c].append(Vector2(x, z))
	return true

func _forest() -> void:
	var kinds := []
	var parts := {}
	for n in ["fir_big", "fir_mid", "fir_small"]:
		kinds.append(n)
		for v in ["", "_mid"]:
			parts[n + v] = meshes("res://assets/models/%s/%s%s.gltf" % [n, n, v])[0]
	for key: String in parts:
		# Full scans use individual needles. Reduced meshes use curved sprays
		# and need a cutout texture instead of the scan's opaque JPEG atlas.
		var mesh: Mesh = parts[key]
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as BaseMaterial3D
			if key == "fir_big_mid" and i == 3:
				# This scan has no trunk UVs. Use the local bark projection
				# on every tree, independent of its world position or scale.
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * 1.4
			if i == 1 and key.count("_") > 1:
				m = StandardMaterial3D.new()
				m.albedo_texture = preload("res://assets/made/fir_spray.png")
				m.roughness = 0.86
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.38
				m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
				mesh.surface_set_material(i, m)
			elif m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.35
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if white and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				mesh.surface_set_material(i, _white_needles(m))
			elif white and not m.uv1_triplanar:
				mesh.surface_set_material(i, whiten(m))
	var spots := [[-13.0, -11.0, 0, 1.25], [-17.5, -6.0, 0, 1.0], [22.0, -11.0, 0, 1.3], [26.5, -7.0, 0, 1.1], [19.5, -15.5, 1, 1.1], [-15.0, 5.0, 1, 1.0], [24.0, 3.0, 2, 1.0]]
	# larches: the same shapes with gold needles
	for n in ["fir_mid", "fir_small"]:
		for v in ["", "_mid"]:
			var gold: Mesh = parts[n + v].duplicate()
			for i in gold.get_surface_count():
				var m := gold.surface_get_material(i) as BaseMaterial3D
				if white and i == 1:
					var needles := gold.surface_get_material(i) as ShaderMaterial
					var g := ShaderMaterial.new()
					g.shader = load("res://shaders/larch.gdshader")
					g.set_shader_parameter("twig_t", needles.get_shader_parameter("twig_t"))
					g.set_shader_parameter("cut", needles.get_shader_parameter("cut"))
					gold.surface_set_material(i, g)
				elif m and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					var g := ShaderMaterial.new()
					g.shader = load("res://shaders/larch.gdshader")
					g.set_shader_parameter("twig_t", m.albedo_texture)
					g.set_shader_parameter("cut", m.alpha_scissor_threshold)
					gold.surface_set_material(i, g)
			parts["larch_" + n + v] = gold
	# The same branches stay visible at every walking distance. Only
	# individual needles are added within arm's reach of the crown.
	for kind in ["fir_big", "fir_mid", "fir_small", "larch_fir_mid", "larch_fir_small"]:
		var scan: ArrayMesh = parts[kind]
		var needles := ArrayMesh.new()
		needles.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, scan.surface_get_arrays(1))
		needles.surface_set_material(0, scan.surface_get_material(1))
		parts[kind] = needles
	var bark := ShaderMaterial.new()
	bark.shader = load("res://shaders/birch_bark.gdshader")
	bark.set_shader_parameter("noise_t", noise_tex)
	leaf_mat = _leaf_mat("birch_spray", 0.05)
	var birches: Array[Mesh] = []
	for i in 5:
		var tall: float = [13.0, 11.0, 14.5, 9.5, 12.0][i]
		birches.append(Birch.grow(i + 1, tall, bark, leaf_mat, 9))
	var variants: Array[Mesh] = [parts["fir_big_mid"], parts["fir_mid_mid"], parts["fir_small_mid"]]
	variants.append_array(birches)
	variants.append_array([parts["larch_fir_mid_mid"], parts["larch_fir_small_mid"]])
	var casters: Array[Mesh] = []
	for n in ["fir_big", "fir_mid", "fir_small"]:
		var thin: Mesh = meshes("res://assets/models/%s/%s_far.gltf" % [n, n])[0]
		var sprays: Mesh = meshes("res://assets/models/%s/%s_low.gltf" % [n, n])[0]
		casters.append(_caster([[thin.surface_get_arrays(0), thin.surface_get_material(0)], [sprays.surface_get_arrays(1), parts[n + "_mid"].surface_get_material(1)]]))
	for b in birches:
		var trunk: Array = b.surface_get_arrays(0)
		trunk[Mesh.ARRAY_INDEX] = PackedInt32Array(range(14 * 9 * 6)) # the trunk is the first tube Birch makes: 14 joints, 9 sides
		casters.append(_caster([[trunk, bark], [b.surface_get_arrays(1), leaf_mat]]))
	casters.append_array([casters[1], casters[2]])
	forest = TreeViews.new(variants, casters)
	add_child(forest)
	var young: Array[Mesh] = [Birch.grow(21, 1.7, bark, leaf_mat, 3, 4), Birch.grow(22, 2.6, bark, leaf_mat, 3, 4), Birch.grow(23, 1.2, bark, leaf_mat, 3, 4)]
	var taken := {}
	for s in [[-10.5, -14.0, 0], [-9.0, -15.8, 1], [-15.5, -1.5, 2], [20.5, -8.0, 4], [23.5, -13.5, 2], [18.0, 7.5, 3], [19.6, 9.0, 0], [-13.5, 9.5, 1]]:
		_room(taken, s[0], s[1], 0.0)
		_birch(s[2], at(s[0], s[1]), rng.randf_range(0.9, 1.15))
	for s in spots:
		_tree(parts, kinds[s[2]], at(s[0], s[1]), s[3])
	for q in spots:
		_room(taken, q[0], q[1], 0.0)
	for i in 1100:
		var x := rng.randf_range(-62, 62)
		var z := rng.randf_range(-62, 62)
		var thick := _woods(x, z)
		if rng.randf() > thick * 0.46 or _clear(x, z) or _steep(x, z) or not _room(taken, x, z, 2.2):
			continue
		var r := rng.randf()
		# old wide trees stand alone, and the thick woods hold trees of every age
		var s := rng.randf_range(0.75, 1.3) if thick > 0.4 else rng.randf_range(1.0, 1.45)
		if rng.randf() < _grove(x, z):
			if r < 0.8:
				# birches often come up several from one root
				for n in (1 if rng.randf() < 0.55 else rng.randi_range(2, 4)):
					var bx := x + (rng.randf_range(-2.4, 2.4) if n > 0 else 0.0)
					var bz := z + (rng.randf_range(-2.4, 2.4) if n > 0 else 0.0)
					if n > 0 and (_clear(bx, bz) or not _room(taken, bx, bz, 1.2)):
						continue
					var k := rng.randi() % 5
					_birch(k, at(bx, bz), s * rng.randf_range(0.75, 1.0))
			else:
				_tree(parts, "larch_fir_mid" if r < 0.93 else "larch_fir_small", at(x, z), s)
			continue
		_tree(parts, kinds[0 if r < 0.3 else (1 if r < 0.8 else 2)], at(x, z), s)
	for k in 3:
		var small: Array[Transform3D] = []
		for i in 200:
			var x := rng.randf_range(-48, 48)
			var z := rng.randf_range(-48, 48)
			if Vector2(x - 2, z).length() > 11.0 and Vector2(x - 8.4, z - 12.8).length() > 3.0 and rng.randf() < (_grove(x, z) + 0.15) * (_woods(x, z) * 0.8 + 0.08):
				var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), Vector3(x, _soil(x, z), z))
				if not _room(taken, x, z, 0.95):
					continue
				if _torn(t.origin, 2.0) or _in_sight(t.origin, 2.0):
					continue
				small.append(t)
				_register_birch(young[k], t, false)
		_many(young[k], small)
	# Keep the same seeded layout around the wreck and meadow.
	for i in 200000:
		var x := rng.randf_range(-1150, 1150)
		var z := rng.randf_range(-1600, 400)
		var thick := _woods(x, z)
		if rng.randf() > thick or maxf(absf(x), absf(z)) < 62.0:
			continue
		var h := height(x, z)
		if h < 3.0 + rng.randf() * 5.0 or h > 145.0 + rng.randf() * 35.0 or _clear(x, z) or _steep(x, z):
			continue
		var s := rng.randf_range(0.65, 1.4) if thick > 0.4 else rng.randf_range(0.9, 1.6)
		var golden := rng.randf() < _grove(x, z) * clampf((150.0 - h) / 50.0, 0.0, 1.0)
		# round the wreck and the meadow, where the player walks, trees have real branches
		var p := Vector2(x, z)
		var detailed := p.length() < (200.0 if golden else 170.0) or p.distance_to(MEADOW) < 190.0
		if not _room(taken, x, z, 1.8 if detailed else 0.95):
			continue
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s)), Vector3(x, h - 0.2, z))
		var variant := rng.randi() if detailed else absi(hash(p))
		var snowy := false
		if _torn(t.origin, (12.0 if golden else 9.0) * s) or _in_sight(t.origin, (12.0 if golden else 9.0) * s):
			continue
		var id := (3 + variant % 5) if golden else variant % 3
		if golden:
			t.origin.y = _soil(x, z)
			_register_birch(birches[id - 3], t)
		else:
			t = _plant_fir(t, id)
			snowy = not detailed and h > 150.0 + rng.randf() * 20.0
		forest.plant(t, id, snowy)
	for d in dens:
		if d.kind == "tree": # the one the den is dug under
			var p := d.flat(Den.TREE.x, Den.TREE.y)
			forest.plant(_plant_fir(Transform3D(Basis(Vector3.UP, 1.0).scaled(Vector3.ONE * Den.TREE_SIZE), Vector3(p.x, 0, p.y)), 0), 0, false)
	forest.finish()

## Needles that carry snow
func _white_needles(from: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fir_white.gdshader")
	m.set_shader_parameter("twig_t", from.albedo_texture)
	m.set_shader_parameter("cut", from.alpha_scissor_threshold)
	m.set_shader_parameter("noise_t", noise_tex)
	return m

## The same material, with snow on whatever looks up. Without the snow it is left as it is.
func whiten(from: Material, amount := 1.0) -> Material:
	if not white or not from is BaseMaterial3D:
		return from
	var b := from as BaseMaterial3D
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/snowcap.gdshader")
	m.set_shader_parameter("colour", b.albedo_color)
	m.set_shader_parameter("amount", amount)
	m.set_shader_parameter("noise_t", noise_tex)
	m.set_shader_parameter("snow_n", tex("snow_02", "nor_gl"))
	for q: Array in [["colour_t", b.albedo_texture], ["normal_t", b.normal_texture if b.normal_enabled else null], ["orm_t", b.roughness_texture]]:
		if q[1]:
			m.set_shader_parameter(q[0], q[1])
	return m

func whiten_mesh(mesh: Mesh, amount := 1.0) -> Mesh:
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, whiten(mesh.surface_get_material(i), amount))
	return mesh

## The snow that lies on roofs and against walls: the ground's own shader, so that it looks the same as the snow beside it.
## `trodden` also shows his footprints.
func laid_snow(trodden: bool) -> ShaderMaterial:
	if not laid.has(trodden):
		var m: ShaderMaterial = ground_mat.duplicate()
		var s := Shader.new()
		s.code = ground_mat.shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;\n#define LAID").replace('#include "', '#include "res://shaders/')
		m.shader = s
		laid[trodden] = m
	return laid[trodden]

## A tree that is never seen and only casts a shadow, for the trees further off
func _caster(surfaces: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s: Array in surfaces:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s[0])
		mesh.surface_set_material(mesh.get_surface_count() - 1, s[1])
	return mesh

func _leaf_mat(picture: String, sway: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/leaves.gdshader")
	m.set_shader_parameter("leaf_t", load("res://assets/made/%s.png" % picture))
	m.set_shader_parameter("sway", sway)
	return m

func _grove(x: float, z: float) -> float:
	# how golden the forest is here, from 0 to 1: birches and larches grow in groves among the firs
	return smoothstep(-0.16, 0.22, groves.get_noise_2d(x, z)) * 0.85 + 0.06

func _birch(variant: int, p: Vector3, s: float) -> void:
	p.y = _soil(p.x, p.z)
	var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p)
	var tall: float = forest.models[3 + variant].get_aabb().end.y * s
	if _torn(p, tall) or _in_sight(p, tall):
		return
	_register_birch(forest.models[3 + variant], t)
	forest.plant(t, 3 + variant, false)

func _register_birch(mesh: Mesh, t: Transform3D, roots := true) -> void:
	bases.register(t, mesh.get_meta("stem"), mesh.get_meta("radius"), roots)

func _plant_fir(t: Transform3D, kind: int) -> Transform3D:
	var p := t.origin
	var y := _soil(p.x, p.z)
	# The large scan includes a sloping patch of the original forest floor.
	# Bury its outer edge on the downhill side as well as the centre.
	if kind == 0:
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8) * 0.70 * t.basis.x.length()
			y = minf(y, _soil(p.x + d.x, p.z + d.y))
	t.origin.y = y - (0.29 if kind == 0 else 0.10) * t.basis.y.length()
	bases.register(t, PackedVector3Array(FIR_STEMS[kind]), FIR_RADII[kind])
	return t

func _falling_leaves() -> void:
	# the leaves still coming down; those on the ground are in scripts/undergrowth.gd
	var p := GPUParticles3D.new()
	p.amount = 30 if white else 90
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.position = at(4, 0, 9.0)
	p.visibility_aabb = AABB(Vector3(-30, -16, -30), Vector3(60, 24, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 2.5, 24)
	pm.direction = Vector3.DOWN
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0.03, -0.02, 0.01)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.particle_flag_rotate_y = true
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -120.0
	pm.angular_velocity_max = 120.0
	p.process_material = pm
	var falling := QuadMesh.new()
	falling.size = Vector2(0.07, 0.07)
	falling.orientation = PlaneMesh.FACE_Y
	falling.material = _leaf_mat("birch_leaf", 0.06)
	p.draw_pass_1 = falling
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

func _tree(parts: Dictionary, kind: String, p: Vector3, s: float) -> void:
	var yaw := rng.randf() * TAU
	if _torn(p, 9.0 * s):
		return
	var id := 0 if kind == "fir_big" else (1 if kind.ends_with("_mid") else 2)
	var t := _plant_fir(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p), id)
	forest.plant(t, id + 7 if kind.begins_with("larch") else id, false)
	var needles := place(parts[kind], t.origin, yaw, s)
	needles.visibility_range_end = 9.0
	needles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _many(mesh: Mesh, list: Array[Transform3D], shadows := false) -> void:
	var squares := {}
	for t in list:
		var key := Vector2i((Vector2(t.origin.x, t.origin.z) / PATCH).floor())
		if not squares.has(key):
			squares[key] = [] as Array[Transform3D]
		squares[key].append(t)
	for spots: Array[Transform3D] in squares.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, spots[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.extra_cull_margin = 0.6
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		# The headless dummy renderer does not keep MultiMesh transforms.
		if DisplayServer.get_name() == "headless":
			mm.set_meta("planting", spots)

func _props() -> void:
	var M := "res://assets/models/%s/%s.gltf"
	rocks = Rocks.new(self)
	add_child(rocks)
	rocks.by_fire()
	for i in 60:
		var x := rng.randf_range(-45, 45)
		var z := rng.randf_range(-45, 45)
		var p := Vector2(x, z)
		if p.distance_to(Vector2(2, 0)) < 8.0 or p.distance_to(Vector2(8.4, 12.8)) < 3.0:
			continue
		# Draw all three before filtering to keep the ferns and branches in place.
		var mesh: Mesh = rocks.kinds[rng.randi() % rocks.kinds.size()]
		var yaw := rng.randf() * TAU
		var size := rng.randf_range(0.25, 0.9)
		if p.distance_to(Vector2(-9, 36)) < 6.0 or p.distance_to(DayOne.KIT) < 4.0:
			continue
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(4, 16), DayOne.KIT)) < 3.0:
			continue
		rocks.cluster(mesh, p, yaw, size * 1.35)
	place(whiten_mesh(meshes(M % ["dead_tree_trunk", "dead_tree_trunk"])[0]), at(7.3, 1.6, 0.12), 0.5, 1.0)
	place(whiten_mesh(meshes(M % ["tree_stump_01", "tree_stump_01"])[0]), at(12.0, -5.0, -0.05), 2.0, 0.8)
	for b in meshes(M % ["dry_branches_medium_01", "dry_branches_medium_01"]):
		for i in 5:
			branches.append(place(b, at(rng.randf_range(0, 12), rng.randf_range(2, 9), 0.03), rng.randf() * TAU, rng.randf_range(0.7, 1.1)))
	var box: Node3D = (load(M % ["medical_box", "medical_box"]) as PackedScene).instantiate()
	add_child(box)
	kit = box
	var spot: Vector2 = DayOne.KIT
	var lie := Vector3(height(spot.x - 0.3, spot.y) - height(spot.x + 0.3, spot.y), 0.6, height(spot.x, spot.y - 0.3) - height(spot.x, spot.y + 0.3)).normalized()
	box.position = at(spot.x, spot.y)
	box.basis = Basis(Quaternion(Vector3.UP, lie)) * Basis(Vector3.UP, 2.6)
	var ground := ImageTexture.create_from_image(Image.create_from_data(NEAR_N, NEAR_N, false, Image.FORMAT_RF, near_h.to_byte_array()))
	var fern := ShaderMaterial.new()
	fern.shader = preload("res://shaders/plant.gdshader")
	fern.set_shader_parameter("wreck_t", ground)
	fern.set_shader_parameter("colour_t", preload("res://assets/models/fern_02/textures/fern_02_diff_1k.jpg"))
	fern.set_shader_parameter("shape_t", preload("res://assets/models/fern_02/textures/fern_02_alpha_1k.png"))
	var occupied := {}
	for items: Array in bases.cells.values():
		for item: Array in items:
			var p: Vector3 = item[0].origin
			if maxf(absf(p.x), absf(p.z)) < 38:
				_room(occupied, p.x, p.z, 0)
	var ferns := meshes(M % ["fern_02", "fern_02"])
	var young: Array[Mesh] = []
	for f: Mesh in ferns:
		f.surface_set_material(0, fern)
		if f.get_aabb().size.y < 0.30:
			young.append(f)
	for f: Mesh in ferns:
		var spots: Array[Transform3D] = []
		for i in 110:
			var x := rng.randf_range(-34, 36)
			var z := rng.randf_range(-34, 34)
			if Vector2(x - 2, z).length() <= 7.0 or Vector2(x - 8.4, z - 12.8).length() <= 1.5:
				continue
			var yaw := rng.randf() * TAU
			var scale_factor := rng.randf_range(0.87, 1.30)
			if white or _slope(x, z) > 0.8 or not _room(occupied, x, z, 0.48): # they lie under the snow
				continue
			spots.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_factor), Vector3(x, _soil(x, z) - 0.009, z)))
		# The two sparse young scans share a crown. Stagger their fronds
		# around the same root so the small plants also read well side-on.
		if f in young:
			var inner: Array[Transform3D] = []
			for t in spots:
				inner.append(Transform3D(t.basis.rotated(Vector3.UP, 1.91).scaled(Vector3.ONE * 0.74), t.origin))
			var other: Mesh = young[(young.find(f) + 1) % young.size()]
			_many(other, inner)
		_many(f, spots, true)

func _wreck() -> void:
	wreck = preload("res://scripts/wreck.gd").new(self)
	wreck.snow = 1.0 if white else 0.0
	add_child(wreck)

func _fire() -> void:
	fire = preload("res://scripts/fire.gd").new(self)
	add_child(fire)
	fire_light = fire.light
	wood = preload("res://scripts/wood.gd").new(self)
	add_child(wood)

func _tomas() -> void:
	tomas = preload("res://scripts/tomas.gd").new()
	tomas.position = at(1.75, 0.55, -0.02)
	tomas.rotation.y = atan2(FIRE.x - 1.75, FIRE.y - 0.55) + 0.22
	tomas.fire = at(FIRE.x, FIRE.y, 0.5)
	add_child(tomas)

func _cave_light() -> MeshInstance3D:
	var l: MeshInstance3D = preload("res://scripts/beacon.gd").new()
	l.position = at(CAVE.x, CAVE.y, 9.0)
	add_child(l)
	return l
