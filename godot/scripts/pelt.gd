extends RefCounted
## The fur of the bear, which Wren wears over his coat once he has taken it (wildlife.gd): seen on his sleeves. Each one
## slows his loss of warmth (`coat` in cold.gd). Everything is static, because every scene of his arms makes its own sleeves.

const LAYERS := 11
static var worn := false
static var sleeves: Array[Array] = [] # [cloth, whether its mesh faces inwards]
static var hair := {}

## Every sleeve's cloth comes here when it is made. `inward`: those of arms.gd face inwards.
static func over(cloth: StandardMaterial3D, inward := false) -> void:
	sleeves = sleeves.filter(func(s: Array) -> bool: return s[0].get_ref() != null)
	sleeves.append([weakref(cloth), inward])
	cloth.next_pass = _fur(inward) if worn else null

static func wear(on: bool) -> void:
	worn = on
	for s in sleeves:
		var cloth: StandardMaterial3D = s[0].get_ref()
		if cloth:
			cloth.next_pass = _fur(s[1]) if on else null

static func _fur(inward: bool) -> ShaderMaterial:
	if not hair.has(inward):
		# the picture of arms.gd is laid on twice as long
		hair[inward] = make(Vector2(230, 70) if inward else Vector2(230, 250), -1.0 if inward else 1.0)[0]
	return hair[inward]

## All its layers, the skin first: each is the next pass of the one before
static func make(strands: Vector2, out_of := 1.0) -> Array[ShaderMaterial]:
	var all: Array[ShaderMaterial] = []
	for i in LAYERS:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pelt.gdshader")
		m.set_shader_parameter("layer", (i + 0.05) / (LAYERS - 1.0))
		m.set_shader_parameter("out_of", out_of)
		m.set_shader_parameter("strands", strands)
		if i > 0:
			all[i - 1].next_pass = m
		all.append(m)
	return all
