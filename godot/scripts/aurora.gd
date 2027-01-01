extends MeshInstance3D
## The northern lights on the night of the open day (docs/exploring.md, 17; night.gd): four curtains of light that fold, and light the land.
## `t` is the time since they began. `ACTS` is how they go: a faint arc low in the north, which grows, comes overhead and breaks up into folds, and sinks back.
## After the last act they go on rising and falling for as long as he watches.

const ACTS := [ # when; then for each curtain: how far north (km), how bright, how folded, how excited
	[0.0, [430, 0.0, 0.25, 0.0], [330, 0.0, 0.3, 0.0], [260, 0.0, 0.4, 0.0], [90, 0.0, 0.5, 0.0]],
	[9.0, [410, 0.6, 0.3, 0.0], [330, 0.0, 0.3, 0.0], [260, 0.0, 0.4, 0.0], [90, 0.0, 0.5, 0.0]],
	[20.0, [360, 1.0, 0.45, 0.2], [290, 0.45, 0.45, 0.1], [230, 0.0, 0.5, 0.0], [90, 0.0, 0.5, 0.0]],
	[31.0, [330, 1.0, 0.7, 0.5], [225, 1.1, 0.8, 0.55], [150, 0.3, 0.7, 0.3], [60, 0.0, 0.6, 0.2]],
	[40.0, [300, 0.8, 1.15, 0.8], [185, 1.35, 1.25, 1.0], [85, 1.2, 1.0, 0.9], [-5, 0.9, 0.9, 0.9]],
	[56.0, [310, 0.8, 1.05, 0.7], [190, 1.1, 1.15, 0.8], [90, 0.8, 1.0, 0.7], [5, 0.6, 0.95, 0.7]],
	[74.0, [350, 0.9, 0.7, 0.35], [235, 0.9, 0.85, 0.4], [130, 0.45, 0.8, 0.3], [20, 0.3, 0.8, 0.3]]]
const ROUND := 90.0 # after that: seconds from one rising to the next
const COLUMNS := 1500
const LAYERS := 8
const LONG := 1500.0
var world: Node3D
var t := 0.0
var flow := 0.0
var rush := 0.0
var much := 0.0 # how much light comes from the whole sky now, about 1 at their height
var shown := -1.0
var mat := ShaderMaterial.new()
var glow := DirectionalLight3D.new() # on the land, without shadows, as it comes from everywhere
var before := {} # the evening's own light

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	mat.shader = load("res://shaders/aurora.gdshader")
	mat.set_shader_parameter("noise_t", world.noise_tex)
	mat.render_priority = -100 # behind smoke and breath
	mesh = _strips()
	material_override = mat
	custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.light_color = Color(0.30, 1.0, 0.55)
	glow.light_specular = 0.25
	glow.rotation = Vector3(deg_to_rad(-62.0), PI, 0.0) # from high in the north
	glow.light_energy = 0.0
	glow.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(glow)
	var e: Environment = world.env
	before = {"colour": e.ambient_light_color, "energy": e.ambient_light_energy, "fog": e.fog_light_color}
	show_now()

func _strips() -> ArrayMesh:
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	for arc in 4:
		for layer in LAYERS:
			var first := points.size()
			for i in COLUMNS + 1:
				var u := i / float(COLUMNS) * 2.0 - 1.0
				var s := signf(u) * pow(absf(u), 1.35) * LONG # closer together overhead, where they are nearest
				for k in 2:
					points.append(Vector3(u, k, 0))
					uv.append(Vector2(s, k))
					uv2.append(Vector2(arc, layer - (LAYERS - 1) * 0.5))
				if i:
					var n := first + i * 2
					index.append_array([n - 2, n - 1, n, n, n - 1, n + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func soft(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## The four curtains at this moment
static func arcs_at(at: float) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var i := 0
	while i < ACTS.size() - 2 and at >= ACTS[i + 1][0]:
		i += 1
	var k := soft(inverse_lerp(ACTS[i][0], ACTS[i + 1][0], at))
	var late := maxf(0.0, at - float(ACTS[-1][0]))
	for c in 4:
		var a: Array = ACTS[i][c + 1]
		var b: Array = ACTS[i + 1][c + 1]
		var v := Vector4(a[0], a[1], a[2], a[3]).lerp(Vector4(b[0], b[1], b[2], b[3]), k)
		if late > 0.0: # they rise again, each in its own time
			var up := 0.5 - 0.5 * cos(late / ROUND * TAU * (1.0 + 0.13 * c))
			var high: Array = ACTS[4][c + 1]
			v = v.lerp(Vector4(high[0], high[1], high[2], high[3]), up * 0.8)
		out.append(v)
	return out

func step(dt: float) -> void:
	t += dt
	var act := 0.0
	for a in arcs_at(t):
		act = maxf(act, a.w)
	flow += dt * lerpf(0.35, 1.0, act)
	rush += dt * lerpf(0.5, 4.0, act)
	show_now()

func show_now() -> void:
	var all := arcs_at(t)
	mat.set_shader_parameter("arcs", all)
	mat.set_shader_parameter("flow", flow)
	mat.set_shader_parameter("rush", rush)
	much = 0.0
	var mid := 0.0
	for a in all:
		much += a.y * (0.16 + 0.14 * a.w) * (1.25 - a.x / 600.0)
		mid += a.y * a.x
	# it flickers a little, as the folds pass
	much *= 1.0 + 0.10 * sin(flow * 1.7) + 0.06 * sin(flow * 4.1 + 1.0)
	glow.light_energy = 0.050 * much
	var e: Environment = world.env
	e.ambient_light_color = (before.colour as Color).lerp(Color(0.16, 0.72, 0.46), minf(0.7, much * 0.42))
	e.ambient_light_energy = before.energy * (1.0 + 0.25 * much)
	e.fog_light_color = (before.fog as Color).lerp(Color(0.08, 0.27, 0.27), minf(0.6, much * 0.45))
	if absf(much - shown) > 0.012: # the light of the sky on the land is worked out again each time
		shown = much
		world.evening.sky.set_shader_parameter("aurora", much)

func _process(dt: float) -> void:
	step(dt)

## The sky as it was
func _exit_tree() -> void:
	var e: Environment = world.env
	e.ambient_light_color = before.colour
	e.ambient_light_energy = before.energy
	e.fog_light_color = before.fog
	world.evening.sky.set_shader_parameter("aurora", 0.0)
