extends MeshInstance3D
## The light that blinks across the lake at night. It is Ines, signalling with a covered lamp (docs/story.md).
## Three short, three long, three short, and a long wait: a player who knows Morse can read it.

const SHORT := 0.35
const LONG := 1.1
const GAP := 0.45
const WAIT := 4.0
var signals: Array[Vector2] = [] # when each flash starts and ends
var round_trip := 0.0
var clock := 0.0
var power := 0.0
var mat := ShaderMaterial.new()

func _init() -> void:
	for i in 9:
		var on := LONG if i / 3 == 1 else SHORT
		signals.append(Vector2(round_trip, round_trip + on))
		round_trip += on + GAP + (0.5 if i % 3 == 2 else 0.0)
	round_trip += WAIT
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 30.0
	mesh = q
	mat.shader = preload("res://shaders/beacon.gdshader")
	material_override = mat
	extra_cull_margin = 40.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func lit() -> bool:
	return signals.any(func(s: Vector2) -> bool: return clock >= s.x and clock < s.y)

func _process(dt: float) -> void:
	clock = fmod(clock + dt, round_trip)
	power = move_toward(power, 1.0 if lit() else 0.0, dt * 9.0)
	mat.set_shader_parameter("power", power)
