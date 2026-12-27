extends Node3D
## One of Ines's sample bottles (docs/exploring.md, 5): clear, with a white screw cap and a paper label. It stands on its own zero, Y up.
## `full` is how much water is in it. The water stays level however he holds it, and swings a little (`live()`).

const TALL := 0.196
const WIDE := 0.034
const CAP := 0.182 # the middle of the cap
const LID := 0.0225 # half as wide as the cap is
const SIDE := [[0.0, 0.029], [0.0035, 0.0330], [0.009, 0.0340], [0.134, 0.0340], [0.144, 0.0328], [0.152, 0.0290], [0.159, 0.0228], [0.164, 0.0190], [0.190, 0.0185]]
var full := 0.0
var glass: MeshInstance3D
var water: MeshInstance3D
var lid := Node3D.new()
var tip := Vector3.ZERO # how the water leans, and how fast that changes
var tips := Vector3.ZERO
var was := Vector3.INF
var went := Vector3.ZERO

func _init() -> void:
	const Finds := preload("res://scripts/finds.gd")
	var clear := ShaderMaterial.new()
	clear.shader = preload("res://shaders/bottle.gdshader")
	clear.render_priority = 2
	glass = Finds.turned(self, clear, SIDE.map(func(q: Array) -> Array: return [q[0], q[1], q[1]]), 40)
	var blue := ShaderMaterial.new()
	blue.shader = preload("res://shaders/bottle_water.gdshader")
	blue.render_priority = 1
	var inner := SIDE.map(func(q: Array) -> Array: return [q[0] + (0.003 if q[0] < 0.005 else 0.0), q[1] - 0.0014, q[1] - 0.0014])
	inner.push_front([0.003, 0.0001, 0.0001])
	inner.append([0.190, 0.0001, 0.0001])
	water = Finds.turned(self, blue, inner, 40)
	var foot := StandardMaterial3D.new()
	foot.albedo_color = Color(0.86, 0.90, 0.92, 0.30)
	foot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foot.roughness = 0.2
	Finds.turned(self, foot, [[0.0035, 0.0001, 0.0001], [0.0035, 0.022, 0.022], [0.0, 0.029, 0.029]], 40)
	var plastic := StandardMaterial3D.new()
	plastic.albedo_color = Color(0.83, 0.84, 0.83)
	plastic.roughness = 0.42
	add_child(lid)
	lid.position.y = CAP
	Finds.turned(lid, plastic, [[-0.0135, LID - 0.0018, LID - 0.0018], [-0.0140, LID, LID], [-0.0105, LID, LID], [-0.0100, LID - 0.0006, LID - 0.0006], [0.0105, LID - 0.0006, LID - 0.0006], [0.0135, LID - 0.0024, LID - 0.0024], [0.0140, LID - 0.0050, LID - 0.0050], [0.0134, LID - 0.0060, LID - 0.0060], [0.0134, 0.0001, 0.0001]], 160,
		func(y: float, a: float) -> float: return -0.030 * (0.5 + 0.5 * cos(a * 40.0)) if y > -0.0102 and y < 0.011 else 0.0) # the ribs his fingers hold on to
	var under := StandardMaterial3D.new()
	under.albedo_color = Color(0.62, 0.64, 0.65)
	under.cull_mode = BaseMaterial3D.CULL_DISABLED
	Finds.turned(lid, under, [[-0.0135, LID - 0.0018, LID - 0.0018], [0.010, LID - 0.0022, LID - 0.0022], [0.010, 0.0001, 0.0001]], 40)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://assets/textures/bottle_label.png")
	paper.roughness = 0.8
	paper.albedo_color = Color(0.80, 0.80, 0.78)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.backlight_enabled = true # light comes through it
	paper.backlight = Color(0.55, 0.55, 0.52)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 30
	for i in SIDES:
		for j: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i, 1), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var a := PI * 0.5 + (0.5 - j.x / SIDES) * 2.7
			var way := Vector3(cos(a), 0, sin(a))
			st.set_normal(way)
			st.set_uv(Vector2(j.x / SIDES, j.y))
			st.add_vertex(way * (WIDE + 0.0002) + Vector3(0, lerpf(0.090, 0.040, j.y), 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = paper
	add_child(mi)

## How wide it is at this height, with its cap on
static func wide(y: float) -> float:
	if y > 0.196 or y < 0.0:
		return 0.0
	if y > 0.166:
		return LID
	for i in range(1, SIDE.size()):
		if y <= SIDE[i][0]:
			return lerpf(SIDE[i - 1][1], SIDE[i][1], (y - SIDE[i - 1][0]) / (SIDE[i][0] - SIDE[i - 1][0]))
	return LID

## The water finds its level. Call it once for each picture, after it has moved.
func live(dt: float) -> void:
	water.visible = full > 0.002
	var now := global_transform * Vector3(0, 0.07, 0)
	if was == Vector3.INF or dt <= 0.0:
		was = now
		went = Vector3.ZERO
	dt = clampf(dt, 0.001, 0.05)
	var speed := (now - was) / dt
	var push := ((speed - went) / dt).limit_length(12.0)
	was = now
	went = speed
	for i in 4: # it swings to and fro in the bottle, and soon stops
		tips += (-tip * 190.0 - tips * 5.0 + Vector3(push.x, 0, push.z) * 6.0) * dt / 4.0
		tip += tips * dt / 4.0
	tip = tip.limit_length(0.35)
	var up := global_basis.y.normalized()
	var half := absf(up.y) * 0.079 + WIDE * sqrt(maxf(0.0, 1.0 - up.y * up.y))
	var middle := global_transform * Vector3(0, 0.082, 0)
	var m := water.material_override as ShaderMaterial
	m.set_shader_parameter("top", middle + Vector3.UP * half * (2.0 * full - 1.0))
	m.set_shader_parameter("up", (Vector3.UP + tip).normalized())

## In the grove the part under the water is seen through it
func dips(level: float) -> void:
	for m: MeshInstance3D in [glass, water]:
		(m.material_override as ShaderMaterial).set_shader_parameter("pool", level)
