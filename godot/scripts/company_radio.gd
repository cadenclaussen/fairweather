extends Node3D
## The sets in the weather station (station.gd). `Company` is the one that still works: an olive field set the raiders left switched on, which Wren
## turns up on Day 3 (hear_voice.gd). The others were the station's own, and somebody has beaten them in (`broken()`).
## Zero is the middle of its foot, Y up, its front is +Z. `tune` turns the big knob (0 to 1), `voice` lights the dial while somebody speaks.

const Kit := preload("res://scripts/kit.gd")
const Finds := preload("res://scripts/finds.gd")
const SIZE := Vector3(0.31, 0.190, 0.20)
const KNOB := Vector3(0.088, 0.066, 0.1215) # the middle of its cap
const KNOB_R := 0.0190
const SPIN := 1.35 # how far round it goes, in one turn of a hand
var tune := 0.0
var voice := false
var on := true
var clock := 0.0
var bright := 0.3
var knob := Node3D.new()
var needle := Node3D.new()
var lamp := StandardMaterial3D.new()
var glow := OmniLight3D.new()

static func mat(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func paint(c: Color) -> StandardMaterial3D:
	var m := mat(c, 0.62)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	m.normal_scale = 0.35
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 6.0
	return m

static func words(up: Node3D, what: String, at: Vector3, pixel: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = what
	l.font_size = 72
	l.pixel_size = pixel
	l.outline_size = 0
	l.modulate = c
	l.shaded = true
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.position = at
	l.rotation.x = -PI / 2.0
	up.add_child(l)

## A node whose Y points out of the front of a case this deep, and its Z down
static func face(of: Node3D, deep: float) -> Node3D:
	var f := Node3D.new()
	f.rotation.x = PI / 2.0
	f.position.z = deep * 0.5
	of.add_child(f)
	return f

func _ready() -> void:
	var olive := paint(Color(0.215, 0.235, 0.135))
	var black := mat(Color(0.014, 0.014, 0.015), 0.55)
	var rubber := mat(Color(0.026, 0.026, 0.027), 0.85)
	var steel := mat(Color(0.50, 0.50, 0.48), 0.35, 0.9)
	Kit._loft(self, olive, [[0.010, 0.006, 0.010], [0.014, 0.0, 0.012], [0.170, 0.0, 0.012], [0.174, 0.003, 0.012], [0.178, 0.003, 0.012], [SIZE.y - 0.004, 0.0, 0.012], [SIZE.y, 0.005, 0.010]], SIZE.x, SIZE.z)
	for x: float in [-0.12, 0.12]:
		for z: float in [-0.07, 0.07]:
			Kit._loft(self, rubber, [[0.0, 0.002, 0.008], [0.012, 0.0, 0.008]], 0.030, 0.030, Vector3(x, 0, z))
	# the handle on its top
	for x: float in [-0.075, 0.075]:
		Kit._loft(self, steel, [[SIZE.y - 0.002, 0.0, 0.003], [SIZE.y + 0.026, 0.0, 0.003]], 0.012, 0.016, Vector3(x, 0, 0))
	Kit._loft(self, rubber, [[SIZE.y + 0.022, 0.003, 0.005], [SIZE.y + 0.026, 0.0, 0.007], [SIZE.y + 0.034, 0.0, 0.007], [SIZE.y + 0.038, 0.003, 0.005]], 0.172, 0.022)
	var f := face(self, SIZE.z)
	Kit._loft(f, black, [[-0.002, 0.0, 0.006], [0.0020, 0.0, 0.006], [0.0030, 0.001, 0.006]], 0.282, 0.140, Vector3(0, 0, -0.092))
	for x: float in [-0.131, 0.131]:
		for y: float in [0.031, 0.153]:
			Finds.turned(_at(f, Vector3(x, 0.003, -y)), steel, [[0.0, 0.0038, 0.0038], [0.0016, 0.0036, 0.0036], [0.0022, 0.0020, 0.0020], [0.0022, 0.0001, 0.0001]], 14)
	# the speaker, behind a ring and bars
	var mouth := _at(f, Vector3(-0.072, 0.003, -0.092))
	Finds.turned(mouth, olive, [[0.0, 0.0500, 0.0500], [0.0040, 0.0490, 0.0490], [0.0050, 0.0460, 0.0460], [0.0016, 0.0440, 0.0440], [0.0006, 0.0001, 0.0001]], 48)
	for i in 9:
		var y := (i - 4) * 0.0098
		Kit._loft(mouth, black, [[0.0008, 0.0, 0.0015], [0.0036, 0.0004, 0.0015]], 2.0 * sqrt(0.0440 * 0.0440 - y * y), 0.0036, Vector3(0, 0, y))
	# the dial
	var dial := _at(f, Vector3(0.062, 0.003, -0.128))
	Kit._loft(dial, steel, [[0.0, 0.0, 0.004], [0.0026, 0.0002, 0.004], [0.0034, 0.0014, 0.004], [0.0016, 0.0030, 0.003]], 0.126, 0.040)
	lamp.albedo_color = Color(0.26, 0.19, 0.075)
	lamp.roughness = 0.6
	lamp.metallic_specular = 0.15
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.60, 0.16)
	Kit._loft(dial, lamp, [[0.0012, 0.0, 0.002], [0.0020, 0.0002, 0.002]], 0.119, 0.033)
	words(dial, "30    40    50    60    70", Vector3(0, 0.0023, -0.006), 0.00013, Color(0.03, 0.02, 0.01))
	words(dial, "| ı ı ı | ı ı ı | ı ı ı | ı ı ı |", Vector3(0, 0.0023, 0.004), 0.00013, Color(0.03, 0.02, 0.01))
	dial.add_child(needle)
	Kit._loft(needle, mat(Color(0.86, 0.84, 0.76), 0.5), [[0.0022, 0.0, 0.0006], [0.0030, 0.0001, 0.0005]], 0.0014, 0.028)
	words(f, "VOLUME", Vector3(KNOB.x, 0.0033, -0.0330), 0.00010, Color(0.60, 0.58, 0.48))
	words(f, "SITE 4", Vector3(0.020, 0.0033, -0.0330), 0.00016, Color(0.62, 0.52, 0.20))
	# the big knob, which he turns, and two small ones
	var ribs := func(_y: float, a: float) -> float: return 0.045 * signf(sin(a * 16.0))
	knob.position = KNOB
	knob.rotation.x = PI / 2.0
	add_child(knob)
	var deep := KNOB.z - SIZE.z * 0.5
	Finds.turned(knob, black, [[-deep, KNOB_R * 1.12, KNOB_R * 1.12], [-deep + 0.0060, KNOB_R * 1.12, KNOB_R * 1.12], [-deep + 0.0070, KNOB_R, KNOB_R], [0.0060, KNOB_R * 0.95, KNOB_R * 0.95], [0.0080, KNOB_R * 0.80, KNOB_R * 0.80], [0.0080, 0.0001, 0.0001]], 128, ribs)
	Kit._loft(knob, mat(Color(0.80, 0.78, 0.70), 0.6), [[0.0076, 0.0, 0.0005], [0.0084, 0.0, 0.0005]], 0.0022, 0.0110, Vector3(0, 0, -0.0085))
	for x: float in [0.020, 0.050]:
		Finds.turned(_at(f, Vector3(x, 0.003, -0.066)), black, [[0.0, 0.0090, 0.0090], [0.012, 0.0082, 0.0082], [0.0135, 0.0066, 0.0066], [0.0135, 0.0001, 0.0001]], 72, ribs)
	# its aerial leans against the wall
	var whip := _at(self, Vector3(-0.128, SIZE.y, -0.070))
	whip.rotation = Vector3(-0.07, 0, 0.16)
	Finds.turned(whip, rubber, [[-0.004, 0.0085, 0.0085], [0.014, 0.0080, 0.0080], [0.020, 0.0046, 0.0046], [0.034, 0.0040, 0.0040]], 20)
	Finds.turned(whip, steel, [[0.030, 0.0022, 0.0022], [0.62, 0.0011, 0.0011], [0.622, 0.0024, 0.0024], [0.627, 0.0001, 0.0001]], 10)
	glow.light_color = Color(1.0, 0.62, 0.24)
	glow.omni_range = 1.1
	glow.light_specular = 0.2
	glow.shadow_enabled = false
	glow.position = Vector3(0.05, 0.13, 0.20)
	add_child(glow)

func _at(up: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	up.add_child(n)
	return n

func _process(dt: float) -> void:
	clock += dt
	knob.transform.basis = Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, (0.5 - tune) * SPIN)
	needle.position.x = 0.011 # they have set it, and he leaves it
	var much := 0.35 + 0.65 * absf(sin(clock * 9.0) * sin(clock * 5.3 + 1.0)) if voice else 0.30
	bright = lerpf(bright, much if on else 0.0, 1.0 - exp(-dt * 22.0))
	lamp.emission_energy_multiplier = bright * 1.3
	glow.light_energy = bright * 0.22

## One of the station's own sets, beaten in: its front hangs loose, and its dials and wires are torn out
static func broken(r: RandomNumberGenerator, size: Vector3, colour: Color) -> Node3D:
	var n := Node3D.new()
	var shell := paint(colour)
	var black := mat(Color(0.013, 0.013, 0.014), 0.8)
	var steel := mat(Color(0.42, 0.42, 0.41), 0.45, 0.85)
	var copper := mat(Color(0.40, 0.19, 0.09), 0.45, 0.7)
	# an open box: four sides and a back, and it is dark inside
	var t := 0.004
	for q: Array in [[Vector3(0, size.y - t, 0), Vector3(size.x, t, size.z)], [Vector3(0, 0, 0), Vector3(size.x, t, size.z)], [Vector3(-size.x * 0.5 + t * 0.5, t, 0), Vector3(t, size.y - 2.0 * t, size.z)], [Vector3(size.x * 0.5 - t * 0.5, t, 0), Vector3(t, size.y - 2.0 * t, size.z)], [Vector3(0, t, -size.z * 0.5 + t * 0.5), Vector3(size.x - 2.0 * t, size.y - 2.0 * t, t)]]:
		Kit._loft(n, shell, [[0.0, 0.0006, 0.002], [0.0006, 0.0, 0.002], [q[1].y - 0.0006, 0.0, 0.002], [q[1].y, 0.0006, 0.002]], q[1].x, q[1].z, q[0])
	# what is left inside: a board with its parts
	Kit._loft(n, mat(Color(0.10, 0.085, 0.05), 0.8), [[0.0, 0.0, 0.001], [0.0016, 0.0, 0.001]], size.x * 0.86, size.z * 0.66, Vector3(0, size.y * 0.26, -size.z * 0.10))
	for i in 16:
		var at := Vector3(r.randf_range(-0.40, 0.40) * size.x, size.y * 0.26 + 0.0016, r.randf_range(-0.38, 0.18) * size.z)
		var h := r.randf_range(0.012, size.y * 0.36)
		var p := Node3D.new()
		p.position = at
		n.add_child(p)
		if i % 3:
			Kit._loft(p, [steel, black, copper][i % 3], [[0.0, 0.0, 0.002], [h, 0.0, 0.002]], r.randf_range(0.010, 0.032), r.randf_range(0.010, 0.026))
		else:
			Finds.turned(p, steel, [[0.0, 0.007, 0.007], [h, 0.007, 0.007], [h, 0.0001, 0.0001]], 14)
	# the front, bent off at the bottom and hanging out
	var front := Node3D.new()
	front.position = Vector3(r.randf_range(-0.01, 0.01), 0.004, size.z * 0.5)
	front.rotation = Vector3(r.randf_range(0.42, 0.60), r.randf_range(-0.05, 0.05), r.randf_range(-0.05, 0.05))
	n.add_child(front)
	var f := Node3D.new()
	f.rotation.x = PI / 2.0
	front.add_child(f)
	Kit._loft(f, black, [[0.0, 0.0, 0.004], [0.003, 0.0, 0.004]], size.x * 0.97, size.y * 0.94, Vector3(0, 0, -size.y * 0.5))
	for i in 3:
		var at := Vector3([-0.33, -0.10, 0.27][i] * size.x, 0.003, -size.y * [0.70, 0.62, 0.66][i])
		var ring := Node3D.new()
		ring.position = at
		f.add_child(ring)
		Finds.turned(ring, steel, [[0.0, 0.030, 0.030], [0.004, 0.029, 0.029], [0.005, 0.026, 0.026], [0.001, 0.025, 0.025]], 32)
		if i == 2: # the others have been knocked right out
			Finds.turned(ring, mat(Color(0.34, 0.33, 0.27), 0.7), [[0.0015, 0.025, 0.025], [0.0016, 0.0001, 0.0001]], 32)
			Kit._loft(ring, black, [[0.0018, 0.0, 0.0002], [0.0022, 0.0, 0.0002]], 0.0012, 0.020, Vector3(0.004, 0, 0.004))
		if i:
			var k := Node3D.new()
			k.position = Vector3([0.0, 0.05, 0.34][i] * size.x, 0.003, -size.y * 0.24)
			f.add_child(k)
			Finds.turned(k, black, [[0.0, 0.012, 0.012], [0.014, 0.010, 0.010], [0.014, 0.0001, 0.0001]], 18)
	# wires from the inside to the front and out over its edge
	for i in 9:
		var a := Vector3(r.randf_range(-0.36, 0.36) * size.x, size.y * r.randf_range(0.30, 0.62), -size.z * 0.05)
		var b := front.transform * Vector3(a.x + r.randf_range(-0.04, 0.04), size.y * r.randf_range(0.35, 0.80), -0.002)
		if i > 5:
			b = Vector3(a.x + r.randf_range(-0.05, 0.05), r.randf_range(0.006, 0.03), size.z * r.randf_range(0.62, 0.86))
		wire(n, a, b, r.randf_range(0.02, 0.06) * (1.0 if i > 5 else -0.4), [mat(Color(0.30, 0.25, 0.06), 0.6), mat(Color(0.05, 0.10, 0.20), 0.6), black][i % 3])
	return n

static func wire(up: Node3D, a: Vector3, b: Vector3, rise: float, m: Material, r := 0.0016) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := a.lerp(b, 0.3) + Vector3.UP * rise
	var e := a.lerp(b, 0.75) + Vector3.UP * rise
	const MANY := 14
	const SIDES := 6
	for i in MANY + 1:
		var u := i / float(MANY)
		var p := a.bezier_interpolate(c, e, b, u)
		var way := (a.bezier_interpolate(c, e, b, minf(u + 0.01, 1.0)) - a.bezier_interpolate(c, e, b, maxf(u - 0.01, 0.0))).normalized()
		var x := way.cross(Vector3(0.31, 0.2, 0.9)).normalized()
		var y := way.cross(x)
		for k in SIDES + 1:
			var n := x * cos(k * TAU / SIDES) + y * sin(k * TAU / SIDES)
			st.set_normal(n)
			st.add_vertex(p + n * r)
	for i in MANY:
		for k in SIDES:
			var q := i * (SIDES + 1) + k
			for j: int in [q, q + 1, q + SIDES + 1, q + 1, q + SIDES + 2, q + SIDES + 1]:
				st.add_index(j)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	m = m.duplicate()
	(m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	up.add_child(mi)
