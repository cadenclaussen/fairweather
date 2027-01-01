extends MeshInstance3D
## The snow caked on the front of a board at the graves (graves.gd), which hides the name until Wren wipes it off (names.gd).
## It is a sheet of small cells, each with its own height in a picture that the shader reads. `wipe()` presses it down under a hand to exactly
## where the glove is, so the glove never goes into it, and what is pushed off falls as crumbs. X runs along the board, Y up, Z out of it.

const CELL := 0.004
const N := Vector2i(150, 44)
const CRUMBS := 340
var world: Node3D
var high := PackedFloat32Array() # metres, cell by cell
var picture: Image
var shown: ImageTexture
var crumbs := MultiMesh.new() # in the space of the graves
var fall := [] # each crumb that falls: [number, where from, how fast, since when, where it lands, how it is turned, how big]
var next := 0
var clock := 0.0
var puff := GPUParticles3D.new()
var puffs := 0.0 # seconds that it still blows
var rng := RandomNumberGenerator.new()
var ground := Callable() # how high the snow lies under a crumb, in the space of the parent
var removed := 0.0 # litres, all together
var loose := 0.0 # what has been pushed off and has not fallen yet
var changed := false

func _init(w: Node3D, seed_: int, to: float) -> void:
	world = w
	rng.seed = seed_
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 1.0
	high.resize(N.x * N.y)
	for j in N.y:
		for i in N.x:
			var p := place(i, j)
			var ragged := 0.022 * noise.get_noise_2d(p.x * 22.0, p.y * 22.0) + 0.009 * noise.get_noise_2d(p.x * 75.0, p.y * 75.0)
			var rim := minf(minf(p.x + 0.303, to - p.x), minf(0.083 - p.y, p.y + 0.079)) + ragged
			if p.y > 0.05 and p.x < to: # it hangs together with the snow on top
				rim = maxf(rim, minf(p.x + 0.300, to - p.x) + ragged)
			var h := 0.021 * smoothstep(0.0, 0.034, rim)
			h *= 0.86 + 0.32 * noise.get_noise_2d(p.x * 9.0 + 40.0, p.y * 14.0) + 0.10 * noise.get_noise_2d(p.x * 45.0, p.y * 45.0)
			high[j * N.x + i] = maxf(0.0, h - 0.0012)
	picture = Image.create_from_data(N.x, N.y, false, Image.FORMAT_RF, high.to_byte_array())
	shown = ImageTexture.create_from_image(picture)
	mesh = _sheet()
	var base: ShaderMaterial = w.laid_snow(false)
	var s := Shader.new()
	s.code = base.shader.code.replace("void vertex() {", """uniform sampler2D high_t : filter_linear, repeat_disable;
uniform vec2 cells;
varying float thick;
float high_(vec2 uv) { return textureLod(high_t, uv, 0.0).r; }
void vertex() {
	thick = high_(UV);
	vec2 e = 1.0 / cells;
	vec2 up_ = vec2(high_(UV + vec2(e.x, 0.0)) - high_(UV - vec2(e.x, 0.0)), high_(UV + vec2(0.0, e.y)) - high_(UV - vec2(0.0, e.y))) / %.5f;
	VERTEX.z += thick - 0.0006;
	NORMAL = normalize(vec3(-up_, 1.0));
	""" % (CELL * 2.0)).replace("wn = NORMAL; }", "wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }").replace("void fragment() {", "void fragment() {\n\tif (thick < 0.0007 + 0.0010 * texture(noise_t, UV * vec2(3.0, 0.9)).r) discard;")
	var m := ShaderMaterial.new()
	m.shader = s
	for q: Dictionary in base.shader.get_shader_uniform_list():
		m.set_shader_parameter(q.name, base.get_shader_parameter(q.name))
	m.set_shader_parameter("high_t", shown)
	m.set_shader_parameter("cells", Vector2(N))
	material_override = m
	custom_aabb = AABB(Vector3(-0.35, -0.12, -0.02), Vector3(0.7, 0.24, 0.08))
	visibility_range_end = 70.0

static func place(i: int, j: int) -> Vector2:
	return Vector2(i - (N.x - 1) * 0.5, j - (N.y - 1) * 0.5) * CELL

func _sheet() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var t := PackedInt32Array()
	for j in N.y:
		for i in N.x:
			var p := place(i, j)
			v.append(Vector3(p.x, p.y, 0))
			n.append(Vector3.BACK)
			u.append((Vector2(i, j) + Vector2(0.5, 0.5)) / Vector2(N))
			c.append(Color.WHITE)
			if i < N.x - 1 and j < N.y - 1:
				var k := j * N.x + i
				t.append_array([k, k + N.x, k + 1, k + 1, k + N.x, k + N.x + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = t
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

func _ready() -> void:
	var lump := SphereMesh.new()
	lump.radius = 0.5
	lump.height = 1.0
	lump.radial_segments = 7
	lump.rings = 4
	lump.material = world.laid_snow(false)
	crumbs.transform_format = MultiMesh.TRANSFORM_3D
	crumbs.use_colors = true
	crumbs.mesh = lump
	crumbs.instance_count = CRUMBS
	for i in CRUMBS:
		crumbs.set_instance_color(i, Color.WHITE)
		crumbs.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3(0, -2, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = crumbs
	mi.custom_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 6, 10))
	mi.visibility_range_end = 25.0
	get_parent().add_child.call_deferred(mi)
	_powder()

## The finest of it hangs in the air for a moment
func _powder() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.05, 0.05, 0.006)
	pm.direction = Vector3(0.5, 0.0, 1.0)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.32
	pm.gravity = Vector3(0.05, -0.55, 0.0)
	pm.damping_min = 0.3
	pm.damping_max = 0.8
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	var fades := Curve.new()
	fades.add_point(Vector2(0, 0.6))
	fades.add_point(Vector2(0.15, 1.0))
	fades.add_point(Vector2(1, 0.0))
	var ft := CurveTexture.new()
	ft.curve = fades
	pm.scale_curve = ft
	puff.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.0024, 0.0024)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.93, 0.96, 1.0, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	g.width = 16
	g.height = 16
	m.albedo_texture = g
	m.roughness = 1.0
	q.material = m
	puff.draw_pass_1 = q
	puff.amount = 220
	puff.lifetime = 1.1
	puff.local_coords = false
	puff.emitting = false
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff)

func at(p: Vector2) -> float:
	var c := Vector2i((p / CELL + Vector2(N - Vector2i.ONE) * 0.5).round())
	return high[c.y * N.x + c.x] if c.x >= 0 and c.y >= 0 and c.x < N.x and c.y < N.y else 0.0

## Presses the snow down under a hand. `hand` is where the hand's flat is, in the space of the board, `under` its shape: [place, how far off the flat].
## `goes` is how it moves, in metres a second.
func wipe(hand: Transform3D, under: Array, goes: Vector2) -> void:
	var got := 0.0
	var mid := Vector3.ZERO
	var mine := {}
	for q: Vector3 in under:
		var p := hand * Vector3(q.x, q.y, -q.z)
		var z := p.z
		if z > 0.03:
			continue
		var x := p.x / CELL + (N.x - 1) * 0.5
		var y := p.y / CELL + (N.y - 1) * 0.5
		for c: Vector2i in [Vector2i(floori(x), floori(y)), Vector2i(ceili(x), floori(y)), Vector2i(floori(x), ceili(y)), Vector2i(ceili(x), ceili(y))]:
			if c.x < 0 or c.y < 0 or c.x >= N.x or c.y >= N.y:
				continue
			var k := c.y * N.x + c.x
			mine[k] = true
			var to := maxf(z, 0.0)
			if high[k] > to:
				got += high[k] - to
				mid += Vector3(c.x, c.y, 0) * (high[k] - to)
				high[k] = to
				changed = true
	if got > 0.0:
		mid = Vector3((mid.x / got - (N.x - 1) * 0.5) * CELL, (mid.y / got - (N.y - 1) * 0.5) * CELL, 0.02)
		var litres := got * CELL * CELL * 1000.0
		removed += litres
		loose += litres
		puff.position = mid
		puffs = 0.12
		# some of it is pushed up in front of the hand, and breaks off a moment later
		if goes.length() > 0.05:
			var ahead := goes.normalized()
			for k: int in mine:
				var c := Vector2i(k % N.x, k / N.x)
				for far: int in [2, 4]:
					var d := c + Vector2i((ahead * far).round())
					var m := d.y * N.x + d.x
					if d.x >= 0 and d.y >= 0 and d.x < N.x and d.y < N.y and not mine.has(m) and high[m] > 0.002 and high[m] < 0.030:
						high[m] += 0.0011 * rng.randf()
		while loose > 0.0: # it breaks into lumps, a few of them big, and the rest is powder
			var size := 0.006 + 0.021 * pow(rng.randf(), 2.8)
			loose -= maxf(size * size * size * 3400.0, 0.0035)
			_drop(mid + Vector3(rng.randf_range(-0.03, 0.05), rng.randf_range(-0.05, 0.05), rng.randf_range(0.0, 0.015)), goes, size)

func _drop(from: Vector3, goes: Vector2, size: float) -> void:
	var up := get_parent() as Node3D
	var p := transform * from
	var v := transform.basis * Vector3(goes.x * rng.randf_range(0.2, 0.75), goes.y * 0.4 + rng.randf_range(-0.1, 0.15), rng.randf_range(0.10, 0.42))
	# where it comes down
	var t := 0.0
	var land := p
	while t < 1.2:
		t += 0.01
		land = p + v * t + Vector3.DOWN * 4.9 * t * t
		if land.y <= ground.call(land.x, land.z):
			break
	fall.append([next % CRUMBS, p, v, clock, t, Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU), Vector3(size, size * rng.randf_range(0.6, 0.9), size * rng.randf_range(0.7, 1.1)), up])
	next += 1

## For the saved game: the snow that is left, and the lumps that lie below
func keep() -> Dictionary:
	return {"high": high, "crumbs": crumbs.buffer, "next": next} if removed > 0.0 else {}

func restore(was: Dictionary) -> void:
	if not was:
		return
	high = was.high
	next = was.next
	removed = 0.001
	changed = true
	if was.crumbs and was.crumbs.size() == crumbs.buffer.size():
		crumbs.buffer = was.crumbs

func _process(dt: float) -> void:
	clock += dt
	puffs = maxf(0.0, puffs - dt)
	if puff.emitting != (puffs > 0.0):
		puff.emitting = puffs > 0.0
	for i in range(fall.size() - 1, -1, -1):
		var f: Array = fall[i]
		var t := minf(clock - f[3], f[4])
		var spin := Basis((f[5] as Basis).x, t * 7.0) * (f[5] as Basis)
		crumbs.set_instance_transform(f[0], Transform3D(spin.scaled_local(f[6]), (f[1] as Vector3) + (f[2] as Vector3) * t + Vector3.DOWN * 4.9 * t * t))
		if t >= f[4]:
			fall.remove_at(i)
	if changed:
		changed = false
		picture.set_data(N.x, N.y, false, Image.FORMAT_RF, high.to_byte_array())
		shown.update(picture)
