extends Node3D
## Tomas's hand radio as Wren holds it on the open day, close to his eyes (docs/exploring.md, 14). The one of Day 1 is hand_radio.gd: the same size
## and colour, but only ever seen from a few steps away. Zero is the middle of its foot, Y runs up it and its front is +Z.
## `pulled` draws its aerial out (0 to 1), `tune` turns the knob and moves the needle (0 to 1), and `voice` lights the dial while somebody speaks.

const Kit := preload("res://scripts/kit.gd")
const Finds := preload("res://scripts/finds.gd")
const TALL := 0.150
const WIDE := 0.062
const DEEP := 0.036
const AERIAL := Vector3(-0.0195, TALL, -0.004) # where the aerial comes out
const KNOB := Vector3(0.0150, TALL, 0.000) # the one that turns the needle
const KNOB_R := 0.0092
const KNOB_H := 0.0175
const SHUT := 0.129 # how far the aerial stands out when it is pushed in
const PART := 0.052 # and how much each of its parts draws out
const PARTS := 4
const TIP := 0.0036
var pulled := 0.0
var tune := 0.2
var voice := false
var strength := 0.0 # how clear the voice is, for the lamp
var knob := Node3D.new()
var needle := Node3D.new()
var tubes: Array[Node3D] = []
var lamp := StandardMaterial3D.new()
var glow := OmniLight3D.new()
var clock := 0.0
var bright := 0.0

func _ready() -> void:
	var shell := ShaderMaterial.new()
	shell.shader = preload("res://shaders/radio.gdshader")
	var grain := FastNoiseLite.new()
	grain.seed = 9
	grain.frequency = 0.03
	grain.fractal_octaves = 5
	var im := grain.get_seamless_image(256, 256)
	im.generate_mipmaps()
	shell.set_shader_parameter("noise_t", ImageTexture.create_from_image(im))
	shell.set_shader_parameter("grain_n", load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg"))
	var rubber := _mat(Color(0.026, 0.026, 0.027), 0.82)
	var black := _mat(Color(0.012, 0.012, 0.013), 0.55)
	var steel := _mat(Color(0.56, 0.56, 0.54), 0.30, 0.9)
	var brass := _mat(Color(0.45, 0.36, 0.20), 0.42, 0.85)
	# the case, with a rubber foot and shoulders, and the seam where the battery comes off
	Kit._loft(self, shell, [[0.004, 0.003, 0.005], [0.006, 0.0014, 0.006], [0.0400, 0.0012, 0.006], [0.0406, 0.0020, 0.006], [0.0414, 0.0020, 0.006], [0.0420, 0.0012, 0.006], [TALL - 0.010, 0.0012, 0.006], [TALL - 0.004, 0.0030, 0.006], [TALL - 0.002, 0.012, 0.004]], WIDE, DEEP)
	Kit._loft(self, rubber, [[0.0, 0.0030, 0.005], [0.001, 0.0004, 0.007], [0.010, 0.0000, 0.007], [0.0125, 0.0012, 0.006]], WIDE, DEEP)
	Kit._loft(self, rubber, [[TALL - 0.0150, 0.0012, 0.006], [TALL - 0.0130, 0.0, 0.007], [TALL - 0.0040, 0.0, 0.007], [TALL - 0.0008, 0.0022, 0.006], [TALL, 0.0050, 0.005], [TALL, 0.016, 0.001]], WIDE, DEEP)
	# its face: a frame with the speaker behind bars, and the dial over it
	var front := Node3D.new()
	front.rotation.x = PI / 2.0
	front.position.z = DEEP / 2.0 - 0.0014
	add_child(front) # Y points out of it, and Z down
	var on := func(m: Material, rows: Array, w: float, h: float, x: float, y: float) -> void:
		Kit._loft(front, m, rows, w, h, Vector3(x, 0, -y))
	on.call(black, [[0.0, 0.0, 0.004], [0.0016, 0.0002, 0.004], [0.0022, 0.0012, 0.003], [0.0022, 0.0030, 0.002], [0.0008, 0.0036, 0.002], [0.0008, 0.018, 0.001]], 0.0500, 0.0500, 0.0, 0.0670)
	for i in 8:
		on.call(black, [[0.0004, 0.0, 0.0011], [0.0016, 0.0003, 0.0010], [0.0020, 0.0009, 0.0005]], 0.0436, 0.0028, 0.0, 0.0670 + (i - 3.5) * 0.0053)
	on.call(steel, [[0.0, 0.0, 0.0035], [0.0020, 0.0002, 0.0035], [0.0026, 0.0010, 0.003], [0.0026, 0.0022, 0.002], [0.0014, 0.0026, 0.002]], 0.0500, 0.0250, 0.0, 0.1155)
	lamp.albedo_color = Color(0.26, 0.19, 0.075)
	lamp.roughness = 0.6
	lamp.metallic_specular = 0.15
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.60, 0.16)
	on.call(lamp, [[0.0010, 0.0, 0.002], [0.0016, 0.0001, 0.002], [0.0016, 0.009, 0.001]], 0.0455, 0.0205, 0.0, 0.1155)
	for q: Array in [["118    122    126    130", 0.0040, 20, 0.00014], ["|  ı  ı  |  ı  ı  |  ı  ı  |", -0.0012, 22, 0.00014], ["MHz          AIR", -0.0066, 15, 0.00014]]:
		_words(front, q[0], Vector3(0, 0.0019, -0.1155 - q[1]), q[2], q[3], Color(0.03, 0.02, 0.01))
	_words(front, "RESCUE CH. 121.5", Vector3(0, 0.0021, -0.0295), 17, 0.00015, Color(0.62, 0.60, 0.50))
	_words(front, "TOMAS", Vector3(-0.004, 0.0021, -0.0215), 30, 0.00016, Color(0.72, 0.70, 0.62), true)
	front.add_child(needle)
	Kit._loft(needle, _mat(Color(0.86, 0.84, 0.76), 0.5), [[0.0020, 0.0, 0.0004], [0.0025, 0.0001, 0.0003]], 0.0009, 0.0170, Vector3(0, 0, -0.1155))
	var glass := _mat(Color(0.9, 0.95, 1.0, 0.07), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic_specular = 0.12
	on.call(glass, [[0.0029, 0.0, 0.002], [0.0031, 0.0006, 0.002], [0.0031, 0.009, 0.001]], 0.0450, 0.0200, 0.0, 0.1155)
	for x: float in [-0.0262, 0.0262]:
		for y: float in [0.0220, 0.0965]:
			var s := Node3D.new()
			s.position = Vector3(x, 0, -y)
			s.rotation.y = x * 90.0 + y * 40.0
			front.add_child(s)
			Finds.turned(s, brass, [[0.0, 0.0023, 0.0023], [0.0020, 0.0022, 0.0022], [0.0024, 0.0014, 0.0014], [0.0024, 0.0001, 0.0001]], 14)
			Kit._loft(s, black, [[0.0022, 0.0, 0.0002], [0.00255, 0.0, 0.0002]], 0.0034, 0.0005)
	# the button to speak, on the side of his thumb. He never presses it
	var side := Node3D.new()
	side.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(-WIDE / 2.0 + 0.001, 0.106, 0))
	add_child(side)
	Kit._loft(side, black, [[0.0, 0.0, 0.004], [0.0016, 0.0004, 0.004], [0.0018, 0.0014, 0.003]], 0.0190, 0.0440)
	Kit._loft(side, rubber, [[0.0010, 0.0, 0.003], [0.0034, 0.0004, 0.003], [0.0040, 0.0016, 0.002]], 0.0140, 0.0370)
	for i in 6:
		Kit._loft(side, rubber, [[0.0036, 0.0, 0.0006], [0.0047, 0.0003, 0.0004]], 0.0110, 0.0016, Vector3(0, 0, (i - 2.5) * 0.0050))
	# the clip on its back
	var back := Node3D.new()
	back.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)), Vector3(0, 0, -DEEP / 2.0))
	add_child(back)
	Kit._loft(back, steel, [[-0.001, 0.0, 0.002], [0.0032, 0.0, 0.002], [0.0036, 0.0006, 0.002]], 0.0200, 0.0120, Vector3(0, 0, -0.1200))
	Kit._loft(back, steel, [[0.0026, 0.0, 0.003], [0.0040, 0.0, 0.003], [0.0044, 0.0006, 0.003]], 0.0170, 0.0560, Vector3(0, 0, -0.0980))
	# on its top: the aerial's socket, the loudness, and the knob that tunes it
	var ribs := func(_y: float, a: float) -> float: return 0.055 * signf(sin(a * 14.0))
	var foot := Node3D.new()
	foot.position = AERIAL
	add_child(foot)
	Finds.turned(foot, rubber, [[-0.002, 0.0074, 0.0074], [0.008, 0.0070, 0.0070], [0.0105, 0.0052, 0.0052], [0.016, 0.0046, 0.0046], [0.0165, 0.0030, 0.0030]], 24)
	for i in PARTS + 1:
		var tube := Node3D.new()
		foot.add_child(tube)
		tubes.append(tube)
		var r := 0.0030 - i * 0.00042
		var ends := SHUT - 0.012 + i * 0.0012
		Finds.turned(tube, steel, [[0.004, r, r], [ends - 0.0016, r, r], [ends - 0.0012, r * 1.16, r * 1.16], [ends, r * 1.16, r * 1.16], [ends + 0.0003, r * 0.6, r * 0.6]], 14)
		if i == PARTS:
			Finds.turned(tube, steel, [[ends, 0.0012, 0.0012], [SHUT - 2.0 * TIP, TIP * 0.7, TIP * 0.7], [SHUT - TIP, TIP, TIP], [SHUT - TIP * 0.3, TIP * 0.7, TIP * 0.7], [SHUT, 0.0001, 0.0001]], 14)
	add_child(knob)
	knob.position = KNOB
	Finds.turned(knob, black, [[-0.001, KNOB_R * 1.04, KNOB_R * 1.04], [0.0020, KNOB_R * 1.04, KNOB_R * 1.04], [0.0026, KNOB_R * 0.94, KNOB_R * 0.94], [KNOB_H - 0.0016, KNOB_R * 0.90, KNOB_R * 0.90], [KNOB_H, KNOB_R * 0.74, KNOB_R * 0.74], [KNOB_H, 0.0001, 0.0001]], 112, ribs)
	Kit._loft(knob, _mat(Color(0.80, 0.78, 0.70), 0.6), [[KNOB_H - 0.0004, 0.0, 0.0003], [KNOB_H + 0.0002, 0.0, 0.0003]], 0.0012, 0.0052, Vector3(0, 0, 0.0042))
	glow.light_color = Color(1.0, 0.62, 0.24)
	glow.omni_range = 0.34
	glow.light_specular = 0.2
	glow.shadow_enabled = false
	glow.position = Vector3(0, 0.1155, 0.055)
	add_child(glow)
	for m: Node in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	show_so(0.0)

func _words(on: Node3D, what: String, at: Vector3, size: int, pixel: float, c: Color, pen := false) -> void:
	var l := Label3D.new()
	l.text = what
	l.font_size = size * 4
	l.pixel_size = pixel / 4.0
	l.outline_size = 0
	l.modulate = c
	l.shaded = true
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if pen: # Tomas scratched his letters into it
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Bradley Hand", "Segoe Print", "Ink Free", "cursive"])
		l.font = f
	l.position = at
	l.rotation.x = -PI / 2.0
	on.add_child(l)

func _mat(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

## The end of the aerial, in this node's space
func tip() -> Vector3:
	return AERIAL + Vector3.UP * (SHUT - TIP + PART * PARTS * pulled)

func show_so(dt: float) -> void:
	clock += dt
	for i in tubes.size(): # the thinnest comes out first, as they do
		var out := 0.0
		for k in range(1, i + 1):
			out += clampf(pulled * PARTS - (PARTS - k), 0.0, 1.0) * PART
		tubes[i].position.y = out
	knob.rotation.y = -tune * 4.6
	needle.position.x = lerpf(-0.0195, 0.0195, tune)
	var much := 0.32 + strength * 0.68 * absf(sin(clock * 9.0) * sin(clock * 5.3 + 1.0)) if voice else 0.26
	bright = lerpf(bright, much, 1.0 - exp(-dt * 22.0)) if dt > 0.0 else much
	lamp.emission_energy_multiplier = bright * 0.75
	glow.light_energy = bright * 0.05
