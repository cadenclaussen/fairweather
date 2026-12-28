extends Node3D
## Ines, Wren's sister. So far she only stands there: the user sees her before she is animated (docs/exploring.md).
## The model is made by tools/ines/ (Blender and MakeHuman), with the same face shapes and bones as Tomas, and four bones for her
## braid. She looks along +Z, and her zero is between her feet.

const DIR := "res://assets/characters/ines/"
const PLAIN := {"browDownLeft": 0.0, "browDownRight": 0.0, "mouthFrownLeft": 0.0, "mouthFrownRight": 0.0, "mouthPressLeft": 0.0, "mouthPressRight": 0.0} # what only GRIEF changes
const CALM := {"browInnerUp": 0.12, "eyeSquintLeft": 0.10, "eyeSquintRight": 0.10, "mouthSmileLeft": 0.10, "mouthSmileRight": 0.08}
const KIND := {"browInnerUp": 0.16, "eyeSquintLeft": 0.22, "eyeSquintRight": 0.22, "mouthSmileLeft": 0.34, "mouthSmileRight": 0.29, "cheekSquintLeft": 0.18, "cheekSquintRight": 0.18}
const GRIEF := {"browInnerUp": 0.62, "browDownLeft": 0.10, "browDownRight": 0.10, "eyeSquintLeft": 0.30, "eyeSquintRight": 0.30, "mouthSmileLeft": 0.0, "mouthSmileRight": 0.0, "mouthFrownLeft": 0.34, "mouthFrownRight": 0.30, "mouthPressLeft": 0.22, "mouthPressRight": 0.22, "cheekSquintLeft": 0.0, "cheekSquintRight": 0.0}
const SMILE := {"browInnerUp": 0.05, "eyeSquintLeft": 0.55, "eyeSquintRight": 0.55, "cheekSquintLeft": 0.7, "cheekSquintRight": 0.7, "mouthSmileLeft": 0.95, "mouthSmileRight": 0.88, "mouthUpperUpLeft": 0.22, "mouthUpperUpRight": 0.22, "mouthLowerDownLeft": 0.10, "mouthLowerDownRight": 0.10}
var skel: Skeleton3D
var parts := {}

func _ready() -> void:
	var body: Node3D = (load(DIR + "ines.glb") as PackedScene).instantiate()
	add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for c: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var n := str(c.name)
		parts[n] = c
		c.material_override = _material(n)
		if n in ["boots", "jacket"]:
			c.mesh = load(DIR + n + ".res") # mended by tools/tomas/clothes.gd
	scarf(true)
	express(CALM)

## With her scarf or without: the braid goes under it, so there is one braid for each
func scarf(on: bool) -> void:
	for n: String in parts:
		if n == "scarf" or n.begins_with("braid2"):
			parts[n].visible = on
		elif n.begins_with("braid"):
			parts[n].visible = not on

func express(what: Dictionary) -> void:
	for n: String in parts:
		var m: MeshInstance3D = parts[n]
		for w: String in what:
			var i := m.find_blend_shape_by_name(w)
			if i >= 0:
				m.set_blend_shape_value(i, what[w])

func _material(n: String) -> Material:
	var m := StandardMaterial3D.new()
	var t := func(f: String) -> Texture2D: return load(DIR + f + ".png")
	if n in ["face", "hands"]:
		m.albedo_texture = t.call("head_color" if n == "face" else "hands_color")
		m.roughness = 0.55
		if n == "face":
			m.normal_enabled = true
			m.normal_texture = t.call("head_normal")
			m.roughness = 1.0
			m.roughness_texture = t.call("head_rough")
		m.metallic_specular = 0.42
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.18
		m.subsurf_scatter_skin_mode = true
	elif n == "eyes":
		m.albedo_texture = t.call("eyes_color")
		m.albedo_color = Color(0.84, 0.82, 0.80)
		m.roughness = 0.14
		m.metallic_specular = 0.12
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	elif n in ["hair", "brows", "lashes"] or n.ends_with("_loose"):
		var h := ShaderMaterial.new()
		h.shader = load("res://shaders/ines_hair.gdshader")
		h.set_shader_parameter("strands", t.call("lashes_color" if n == "lashes" else "hair"))
		h.set_shader_parameter("rough", 0.52)
		h.set_shader_parameter("plain", n == "lashes")
		h.set_shader_parameter("tint", Color(0.040, 0.026, 0.018))
		return h
	elif n in ["braid", "braid2"]:
		m.albedo_texture = t.call("braid_color")
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(0.82, 0.80, 0.80)
		m.normal_enabled = true
		m.normal_texture = t.call("braid_normal")
		m.roughness = 0.62
		m.metallic_specular = 0.20
	elif n.ends_with("_cord"):
		m.albedo_color = Color(0.20, 0.17, 0.13)
		m.roughness = 0.95
	elif n == "scarf":
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/scarf.gdshader")
		var noise := NoiseTexture2D.new()
		noise.seamless = true
		noise.generate_mipmaps = true
		noise.noise = FastNoiseLite.new()
		(noise.noise as FastNoiseLite).frequency = 0.03
		s.set_shader_parameter("noise_t", noise)
		return s
	else:
		m.albedo_texture = t.call(n + "_color")
		m.normal_enabled = true
		m.normal_texture = t.call(n + "_normal")
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = {"jacket": 0.86, "pants": 0.95, "boots": 0.55, "sweater": 1.0}[n]
		m.albedo_color = {"jacket": Color.WHITE, "pants": Color(0.80, 0.74, 0.66), "boots": Color(0.55, 0.42, 0.32), "sweater": Color(0.62, 0.58, 0.52)}[n]
	return m
