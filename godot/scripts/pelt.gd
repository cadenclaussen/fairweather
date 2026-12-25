extends RefCounted
## The fur of the bear, which Wren wears over his coat once he has taken it (wildlife.gd): seen on his sleeves. With it he loses
## his warmth half as fast (`coat` in cold.gd). Everything is static, because every scene of his arms makes its own sleeves.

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
		var last: ShaderMaterial = null
		for i in range(LAYERS - 1, -1, -1):
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/pelt.gdshader")
			m.set_shader_parameter("layer", (i + 0.05) / (LAYERS - 1.0))
			if inward:
				m.set_shader_parameter("out_of", -1.0)
				m.set_shader_parameter("strands", Vector2(230, 70)) # its picture is laid on twice as long
			m.next_pass = last
			last = m
		hair[inward] = last
	return hair[inward]
