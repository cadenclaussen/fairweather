extends Node3D
## The three high places where the hand radio hears the company (docs/exploring.md, 14), and what stands there: an old heap of stones above the camp,
## nothing new on the lookout tower, and the lookouts' own relay mast on the crest above the gorge, which is why it hears best of all there.
## `listen.gd` is Wren listening, and the hiss that leads him to a place.

const Timber := preload("res://scripts/timber.gd")
const Kit := preload("res://scripts/kit.gd")
const Finds := preload("res://scripts/finds.gd")
const HILL := Vector2(126.0, 242.0) # where he stands
const CREST := Vector2(631.4, -313.2)
const MAST := Vector2(632.0, -316.0) # a point of the land's grid, the top of the crest
const MEADOW := Vector2(-130, -126)
const CLEAR := [Vector3(126, 242, 9.0), Vector3(118, 232, 9.0), Vector3(110, 221, 10.0), Vector3(103, 210, 10.0), Vector3(632, -315, 9.0), Vector3(622, -312, 8.0)] # no trees: x, z, how far round
const TALL := 6.2 # the mast
const SIDE := 0.24 # how far apart its three tubes are
var world: Node3D
var body := StaticBody3D.new()
var lamp := StandardMaterial3D.new()
var light := OmniLight3D.new()
var clock := 0.0
var rng := RandomNumberGenerator.new()

func _init(w: Node3D) -> void:
	world = w
	rng.seed = 41

func _ready() -> void:
	add_child(body)
	_cairn()
	_mast()

## The way he looks as he stands on the hill
static func ahead() -> Vector2:
	return (MEADOW - HILL).normalized()

## Hunters piled it up long ago, to find the way back over the ridge
func _cairn() -> void:
	var a := ahead()
	var p := HILL + a * 0.75 + Vector2(-a.y, a.x) * 1.95
	var y: float = world._soil(p.x, p.y)
	var high := 0.0
	var turn := 0.0
	for q: Array in [[0.47, 7, 0.44, 0.17], [0.40, 6, 0.42, 0.17], [0.33, 5, 0.40, 0.16], [0.26, 5, 0.36, 0.15], [0.19, 4, 0.33, 0.15], [0.12, 3, 0.31, 0.14], [0.0, 1, 0.36, 0.13], [0.0, 1, 0.24, 0.12]]:
		for k: int in q[1]:
			var w: float = turn + TAU * k / float(q[1]) + rng.randf_range(-0.16, 0.16)
			var c := p + Vector2.from_angle(w) * (float(q[0]) + rng.randf_range(-0.02, 0.02))
			_stone(Vector3(c.x, y - 0.10 + high + rng.randf_range(-0.012, 0.012), c.y), float(q[2]) * rng.randf_range(0.92, 1.12), float(q[3]) * rng.randf_range(0.95, 1.1), w)
		if q[1] > 3: # and what fills it
			_stone(Vector3(p.x, y - 0.10 + high, p.y), float(q[0]) * 1.5, q[3], turn)
		high += float(q[3]) * 0.86
		turn += 0.55
	var c := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 0.52
	round_.height = 1.3
	c.shape = round_
	c.position = Vector3(p.x, y + 0.5, p.y)
	body.add_child(c)

func _stone(at: Vector3, wide: float, thick: float, turn: float) -> void:
	var mesh: Mesh = world.rocks.kinds[rng.randi() % world.rocks.kinds.size()]
	var box := mesh.get_aabb()
	var s := wide / maxf(box.size.x, box.size.z)
	var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, rng.randf_range(-0.07, 0.07))
	b = b.scaled_local(Vector3(s, thick / box.size.y, s))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(b, at + Vector3.UP * thick * 0.5 - b * box.get_center())
	mi.visibility_range_end = 220.0
	add_child(mi)

## The lookouts' mast: three thin tubes braced to each other, held by wires, with the box and its panel at the foot
func _mast() -> void:
	var on := Node3D.new()
	add_child(on)
	on.position = Vector3(MAST.x, world._soil(MAST.x, MAST.y), MAST.y)
	on.rotation.y = atan2(CREST.x - MAST.x, CREST.y - MAST.y) # its front is to where he stands
	var t := Timber.new(world, 77)
	t.mask = func(_p: Vector3) -> float: return 0.55
	var zinc := StandardMaterial3D.new()
	zinc.albedo_color = Color(0.46, 0.48, 0.49)
	zinc.metallic = 0.65
	zinc.roughness = 0.48
	zinc.normal_enabled = true
	zinc.normal_scale = 0.4
	zinc.normal_texture = world.tex("rusty_metal_02", "nor_gl")
	t.mats["zinc"] = world.whiten(zinc)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.022, 0.022, 0.024)
	black.roughness = 0.75
	t.mats["rubber"] = black
	var foot: Array[Vector3] = []
	for k in 3:
		foot.append(Vector3(0, 0, SIDE / sqrt(3.0)).rotated(Vector3.UP, k * TAU / 3.0 + PI / 3.0))
	var land := func(p: Vector3) -> float:
		var q := on.to_global(p)
		return world._soil(q.x, q.z) - on.global_position.y
	for k in 3:
		var a := foot[k]
		var b := foot[(k + 1) % 3]
		t.rod("zinc", a - Vector3.UP * 0.5, a + Vector3.UP * TALL, 0.0135, 0.0135, 8, 0.0, "zinc")
		for y: float in [2.02, 4.10]: # where its lengths are bolted together
			t.rod("zinc", a + Vector3.UP * (y - 0.05), a + Vector3.UP * (y + 0.05), 0.020, 0.020, 8, 0.0, "zinc")
		var n := 20
		for i in n:
			var y0 := 0.10 + (TALL - 0.16) * i / n
			var y1 := 0.10 + (TALL - 0.16) * (i + 1) / n
			t.rod("zinc", (a if i % 2 else b) + Vector3.UP * y0, (b if i % 2 else a) + Vector3.UP * y1, 0.0055, -1.0, 5, 0.0, "")
		t.rod("zinc", a + Vector3.UP * (TALL - 0.03), b + Vector3.UP * (TALL - 0.03), 0.008, -1.0, 6, 0.0, "")
		# the wire that holds it on this side, down to a peg in the rock
		var out := a.normalized() * 3.1
		out.y = land.call(out)
		var top := a + Vector3.UP * 4.7
		t.rod("zinc", top, out + Vector3.UP * 0.16, 0.0032, -1.0, 5, 0.0, "")
		t.rod("zinc", out + Vector3.UP * 0.16, out + (top - out).normalized() * 0.62, 0.0095, 0.0095, 7, 0.0, "zinc") # what tightens it
		t.rod("iron", out - Vector3.UP * 0.35 - a.normalized() * 0.05, out + Vector3.UP * 0.20 + a.normalized() * 0.03, 0.016, 0.014, 8, 0.0, "iron")
		t.rod("zinc", top - a.normalized() * 0.02, top + a.normalized() * 0.025, 0.012, 0.012, 7, 0.0, "zinc")
	# on top: the long aerial, two bent ones on an arm, and the lamp
	t.rod("zinc", Vector3(0, TALL - 0.7, 0), Vector3(0, TALL + 0.35, 0), 0.017, 0.017, 9, 0.0, "zinc")
	t.rod("rubber", Vector3(0, TALL + 0.33, 0), Vector3(0, TALL + 2.05, 0), 0.011, 0.007, 8, 0.0, "rubber")
	for y: float in [TALL - 0.42, TALL - 1.45]:
		var arm := Vector3(0.62, y, 0.0)
		t.rod("zinc", Vector3(-0.05, y, 0), arm, 0.011, 0.011, 7, 0.0, "zinc")
		var loop: Array[Vector3] = []
		for i in 25: # a loop, longer than wide
			var w := TAU * i / 24.0
			loop.append(arm + Vector3(0.05 * cos(w), 0.30 * signf(sin(w)) * pow(absf(sin(w)), 0.35), 0))
		for i in 24:
			t.rod("zinc", loop[i], loop[i + 1], 0.0065, -1.0, 6, 0.0, "")
	# the cable down one of its tubes, and the box
	var pts: Array[Vector3] = [Vector3(0.02, TALL + 0.10, 0.03)]
	for i in 12:
		pts.append(foot[0] * 0.80 + Vector3(0.012 * sin(i * 2.1), lerpf(TALL - 0.2, 1.55, i / 11.0), 0.012 * cos(i * 1.7)))
	pts.append_array([Vector3(0.10, 1.10, 0.22), Vector3(0.12, 0.84, 0.28), Vector3(0.12, 0.72, 0.27)])
	for i in pts.size() - 1:
		t.rod("rubber", pts[i], pts[i + 1], 0.0075, -1.0, 6, 0.0, "")
	for i in 5:
		var y := 1.7 + i * 0.95
		t.rod("rubber", foot[0] * 1.12 + Vector3(-0.012, y, 0), foot[0] * 0.72 + Vector3(0.012, y, 0.004), 0.004, -1.0, 5, 0.0, "")
	# the panel stands on its own two legs beside it, to the south, where the sun is
	var south := on.global_basis.inverse() * Vector3(0.0, 0, 1.0)
	var panel := Node3D.new()
	on.add_child(panel)
	var at := Vector3(-1.02, 0, 0.10)
	at.y = land.call(at)
	panel.position = at + Vector3.UP * 0.72
	panel.basis = Basis(Vector3.UP, atan2(south.x, south.z)) * Basis(Vector3.RIGHT, deg_to_rad(38.0)) # Y out of its face
	var cells := ShaderMaterial.new()
	cells.shader = preload("res://shaders/sun_panel.gdshader")
	cells.set_shader_parameter("noise_t", world.noise_tex)
	Kit._loft(panel, zinc, [[-0.030, 0.0, 0.004], [0.002, 0.0, 0.004], [0.004, 0.002, 0.004], [0.004, 0.012, 0.003], [0.0, 0.013, 0.003]], 0.86, 0.60)
	Kit._loft(panel, cells, [[0.0005, 0.012, 0.002], [0.001, 0.0125, 0.002], [0.001, 0.29, 0.001]], 0.86, 0.60)
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.25, 0.25]:
			var from := panel.transform * Vector3(x, -0.02, z)
			var to := Vector3(from.x, 0, from.z)
			to.y = float(land.call(to)) - 0.3
			t.rod("zinc", from, to, 0.012, 0.012, 7, 0.0, "zinc")
	t.rod("rubber", panel.transform * Vector3(0.1, -0.03, 0.0), at + Vector3(0.35, 0.06, 0.05), 0.006, -1.0, 6, 0.0, "")
	t.rod("rubber", at + Vector3(0.35, 0.06, 0.05), Vector3(-0.12, 0.52, 0.27), 0.006, -1.0, 6, 0.0, "")
	# the box, strapped to the mast
	var box := Node3D.new()
	on.add_child(box)
	box.position = Vector3(0, 0.50, 0.245)
	box.rotation.x = PI / 2.0 # Y is out of its door
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.33, 0.35, 0.35)
	paint.roughness = 0.6
	paint.normal_enabled = true
	paint.normal_scale = 0.3
	paint.normal_texture = world.tex("rusty_metal_02", "nor_gl")
	paint.uv1_triplanar = true
	paint.uv1_scale = Vector3.ONE * 2.0
	Kit._loft(box, paint, [[-0.11, 0.004, 0.012], [-0.105, 0.0, 0.014], [0.085, 0.0, 0.014], [0.086, -0.006, 0.016], [0.098, -0.006, 0.016], [0.102, -0.002, 0.014], [0.102, 0.10, 0.004]], 0.40, 0.56)
	for z: float in [-0.17, 0.17]:
		Kit._loft(box, zinc, [[0.096, 0.0, 0.003], [0.112, 0.0, 0.003], [0.114, 0.002, 0.003]], 0.030, 0.046, Vector3(0.203, 0, z))
	Kit._loft(box, zinc, [[0.100, 0.0, 0.004], [0.116, 0.001, 0.004], [0.118, 0.004, 0.003]], 0.034, 0.072, Vector3(-0.165, 0, 0.0))
	for q: Array in [["R - 2", Vector3(0.01, 0.1032, -0.150), 90, Color(0.72, 0.60, 0.16)], ["RELAY\nDO NOT TOUCH", Vector3(0.01, 0.1032, 0.02), 34, Color(0.70, 0.71, 0.68)]]:
		var l := Label3D.new()
		l.text = q[0]
		l.font_size = q[2]
		l.pixel_size = 0.0009
		l.outline_size = 0
		l.modulate = q[3]
		l.shaded = true
		l.position = q[1]
		l.rotation.x = -PI / 2.0
		box.add_child(l)
	# snow on the box and the panel's upper edge
	var s := Timber.new(world, 78)
	s.sheet("snow", 22, 14, func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0)
		var z := (v * 2.0 - 1.0)
		var e := sqrt(maxf(0.0, 1.0 - pow(maxf(absf(x), absf(z)), 6.0)))
		return Vector3(x * 0.208, 0.776 + 0.075 * e * (1.0 + 0.3 * s.noise.get_noise_2d(x * 1.5, z)), 0.240 + z * 0.112))
	var tilt := panel.transform
	s.sheet("snow", 40, 26, func(u: float, v: float) -> Vector3: # it has slid down the panel, and lies on its lower half
		var x := (u * 2.0 - 1.0)
		var e := sqrt(maxf(0.0, 1.0 - pow(maxf(absf(x), absf(v * 2.0 - 1.0)), 8.0)))
		var up := 0.02 + 0.12 * s.noise.get_noise_1d(x * 1.6)
		return tilt * Vector3(x * 0.425, 0.0035 + 0.042 * e * (0.8 + 0.4 * s.noise.get_noise_2d(x * 2.0, v * 2.0)), lerpf(up, 0.300, v)))
	t.finish(on)
	s.finish(on)
	for q: Array in [[Vector3(0, TALL * 0.5, 0), Vector3(0.30, TALL, 0.30)], [Vector3(0, 0.45, 0.22), Vector3(0.44, 1.0, 0.30)], [at + Vector3.UP * 0.6, Vector3(0.90, 1.3, 0.62)]]:
		Timber.solid(body, on.transform * (q[0] as Vector3), q[1], on.basis)
	lamp.albedo_color = Color(0.30, 0.12, 0.02)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.50, 0.08)
	var globe := Node3D.new()
	on.add_child(globe)
	globe.position = foot[1] + Vector3.UP * (TALL + 0.01)
	Finds.turned(globe, black, [[-0.02, 0.026, 0.026], [0.012, 0.026, 0.026], [0.014, 0.022, 0.022]], 16)
	Finds.turned(globe, lamp, [[0.013, 0.021, 0.021], [0.036, 0.021, 0.021], [0.048, 0.015, 0.015], [0.053, 0.0001, 0.0001]], 16)
	light.light_color = Color(1.0, 0.55, 0.15)
	light.omni_range = 5.0
	light.position = globe.position + Vector3.UP * 0.05
	on.add_child(light)
	for m: Node in on.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).visibility_range_end = 500.0

## The lamp blinks slowly: it has power, and somebody uses it
func _process(dt: float) -> void:
	clock += dt
	var on := smoothstep(0.0, 0.08, fmod(clock, 3.2)) * smoothstep(0.62, 0.30, fmod(clock, 3.2))
	lamp.emission_energy_multiplier = 0.1 + 7.0 * on
	light.light_energy = 0.5 * on
