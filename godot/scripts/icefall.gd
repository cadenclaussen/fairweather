extends Node3D
## The frozen waterfall (docs/exploring.md): a bay in the cliff, the ice that fills it, and the hollow behind the upper curtain with the rope.
## The water came out of a cleft above it, which bends away into the mountain (user: it must not come from nowhere).
## The rock and the ice are made by tools/icefall/make.py out of the real cliff. The valley's own ground is sunk beneath the finer rock
## (_land() in wreck_night.gd), as at the dens, and height() there comes from assets/made/icefall.bin.

const ORIGIN := Vector3(-794, 136, -300)
const FROM := Vector2(-816, -324) # the finer ground
const TO := Vector2(-772, -272)
const STEP := 0.25
const N := 177 # from west to east
const DEEP := 209 # from north to south
const FLOOR := 147.6 # of the hollow
const ROPE := Vector3(-794.75, 147.6, -291.95)
var world: Node3D
var h: PackedFloat32Array
var ice: MeshInstance3D
var rope: Node3D
var glow := OmniLight3D.new()
var take: Node3D # he takes the rope
var hollow := Hollow.new()
var climb: Node3D # Wren on the ice
var mat := ShaderMaterial.new()
## How he takes the rope: by its wrapping, kneeling down to it
var rope_how := {"grip": Transform3D(Basis(Vector3(0.447, 0.894, 0), Vector3(0, 0, 1), Vector3(0.894, -0.447, 0)), Vector3(0.243, 0.032, 0)), "thick": 0.043, "slant": 0.05, "low": 0.82, "hangs": Vector3(-0.243, 0, 0),
	"stands": Vector3(-0.08, 11.6, 7.55), "off": Vector3(0, 0.10, 0), "sound": "cloth", "shows": _grip(Vector3(0.30, -0.05, 0.95), Vector3(-1, 0.05, 0.25), Vector3(0.05, -0.01, -0.62))}

static func _grip(x: Vector3, y: Vector3, at: Vector3) -> Transform3D:
	y = y.normalized()
	x = (x - y * x.dot(y)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)

## What take.gd asks of the room a thing is in
class Hollow extends Node3D:
	const FLOOR := 11.6
	const HANDS := 1
	const SLEEVE := Color(0.19, 0.18, 0.175) # the blue light in there makes it dark
	var w: Node3D
	func holds(p: Vector3) -> bool:
		return p.x > -796.5 and p.x < -791.5 and p.z > -295.0 and p.z < -290.5 and absf(p.y - 147.6) < 1.0

var bodies := {} # what he walks into: "rock" and "ice"

func _init(w: Node3D) -> void:
	world = w
	position = ORIGIN
	h = FileAccess.get_file_as_bytes("res://assets/made/icefall.bin").to_float32_array()

func has(x: float, z: float) -> bool:
	return x > FROM.x and x < TO.x and z > FROM.y and z < TO.y

## The top of the rock and the snow, not the floor of the hollow
func height(x: float, z: float) -> float:
	return world._triangle(h, N, minf((x - FROM.x) / STEP, N - 1.001), minf((z - FROM.y) / STEP, DEEP - 1.001))

func ground() -> void:
	_show("rock", world.ground_mat).lod_bias = 1000.0 # a coarser copy would leave gaps at its edges
	mat.shader = preload("res://shaders/icefall.gdshader")
	var noise := Image.create_from_data(512, 512, false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes("res://assets/made/ice_noise.bin"))
	noise.generate_mipmaps()
	mat.set_shader_parameter("noise_t", ImageTexture.create_from_image(noise))
	mat.set_shader_parameter("snow_n", world.tex("snow_02", "nor_gl"))
	ice = _show("ice", mat)
	rope = preload("res://scripts/finds.gd").rope()
	rope.position = ROPE - ORIGIN
	rope.rotation.y = 0.7
	(rope.material_override as ShaderMaterial).set_shader_parameter("noise_t", world.noise_tex)
	add_child(rope)
	# daylight that has come through the ice, on the rock and the rope behind it
	glow.position = Vector3(-794.6, 149.3, -293.7) - ORIGIN
	glow.light_color = Color("7cc4e6")
	glow.omni_range = 5.0
	glow.omni_attenuation = 0.8
	glow.light_specular = 0.2
	add_child(glow)
	hollow.w = world
	add_child(hollow)
	take = preload("res://scripts/take.gd").new(hollow, "rope", "the rope", rope, rope_how)
	add_child(take)
	climb = preload("res://scripts/ice_climb.gd").new(world)
	add_child(climb)
	_process(0.0)

func _process(_dt: float) -> void:
	var day := smoothstep(-6.0, 9.0, world.evening.height())
	mat.set_shader_parameter("day", day)
	glow.light_energy = day * 1.05
	glow.visible = day > 0.01

func _show(n: String, m: Material) -> MeshInstance3D:
	var mesh: Mesh = world.meshes("res://assets/models/icefall/%s.glb" % n)[0]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	add_child(mi)
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := mesh.create_trimesh_shape()
	s.backface_collision = true
	c.shape = s
	body.add_child(c)
	add_child(body)
	bodies[n] = body
	return mi
