extends Node3D
## The morning fog of Day 3 (docs/story.md): it lies on the lake, and when the sun reaches it, it rolls in over the meadow and up over
## the cliff, and glows. `front` is how far south it has come. What it looks like is shaders/mist.gdshader. This also changes the
## light in it, and knows how deep in it somebody is (`deep()`).

const FAR := -330.0 # only over the lake
const FULL := 60.0 # everywhere it goes
var w: Node3D
var mat := ShaderMaterial.new()
var front := FAR
var clears := 0.0
var inside := 0.0 # how deep in it he is, from 0 to 1
var was := -1.0

func _init(world: Node3D) -> void:
	w = world

func _ready() -> void:
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	mat.shader = load("res://shaders/mist.gdshader")
	mat.render_priority = 100 # over everything else that can be seen through
	mat.set_shader_parameter("noise_t", w.noise_tex)
	quad.material_override = mat
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)
	process_priority = 10 # after the sun
	_light(0.0)

## How high it reaches here, without its billows (top_at() in mist.gdshader)
func top(x_: float, z: float) -> float:
	var full := lerpf(46.0, 31.0, smoothstep(-175.0, -70.0, z)) - 20.0 * clears
	return lerpf(-9.0, full, smoothstep(front + 55.0, front - 55.0, z))

func deep(p: Vector3) -> float:
	return smoothstep(-1.0, 9.0, top(p.x, p.z) - p.y) * (1.0 - clears)

func _process(dt: float) -> void:
	_light(dt)

func _light(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var to := deep(cam.global_position) if cam else 0.0
	inside = to if dt <= 0.0 else move_toward(inside, to, dt * 0.6)
	mat.set_shader_parameter("front", front)
	mat.set_shader_parameter("clears", clears)
	mat.set_shader_parameter("sun_dir", w.evening.sun_at())
	if absf(inside - was) < 0.002:
		return
	was = inside
	w.evening.show_at(w.evening.now)
	dress()

## The light in it: no sharp shadows and no blue sky, and a warm glow from all sides. Called after evening.gd has set the hour.
func dress() -> void:
	var e: Environment = w.env
	var k := inside
	w.evening.lamp.light_energy *= lerpf(1.0, 0.55, k)
	e.ambient_light_sky_contribution = lerpf(e.ambient_light_sky_contribution, 0.06, k)
	e.ambient_light_color = Color("4a68b0").lerp(Color("f0b566"), k)
	e.ambient_light_energy = lerpf(e.ambient_light_energy, 1.05, k)
	e.fog_density *= 1.0 - k
	e.volumetric_fog_density = lerpf(e.volumetric_fog_density, 0.012, k) # the sun between the trees
	e.volumetric_fog_anisotropy = lerpf(e.volumetric_fog_anisotropy, 0.75, k)

func _exit_tree() -> void:
	w.env.ambient_light_color = Color("4a68b0")
