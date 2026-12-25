extends SceneTree
## Pictures of the wild animals on an empty stage, to judge how they look: tools/animal_shots.sh
var flat: Node3D

class Flat extends Node3D:
	func height(_x: float, _z: float) -> float:
		return 0.0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _run() -> void:
	flat = Flat.new()
	root.add_child(flat)
	await process_frame
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.50, 0.55)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.75, 0.9)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = e
	flat.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.70, 2.35, 0)
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 2.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	flat.add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(900, 900)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.30, 0.30, 0.24)
	floor_.material_override = g
	flat.add_child(floor_)
	var a := OS.get_cmdline_user_args()
	for k in a[1].split(","):
		for n: String in a.slice(2) if a.size() > 2 else PackedStringArray(["stand", "front", "walk", "run", "eat", "sit"]):
			_show(k, n)
	for i in 4:
		await process_frame
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var wide := int(a.size() - 2 if a.size() > 2 else 6)
	if wide < 4:
		wide = mini(6, views.size())
	var out := Image.create_empty(CELL.x * wide, CELL.y * ceili(views.size() / float(wide)), false, Image.FORMAT_RGB8)
	for i in views.size():
		var one := views[i].get_texture().get_image()
		one.convert(Image.FORMAT_RGB8)
		out.blit_rect(one, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % wide, i / wide) * CELL)
	out.save_jpg("res://shots/animals.jpg", 0.92)
	quit()

const CELL := Vector2i(400, 300)
var views: Array[SubViewport] = []

## Each move in a row: name -> [what it wants, how fast it goes, seconds, how far round the camera stands]
const MOVES := {
	"stand": [{}, 0.0, 1.0, 1.25], "front": [{}, 0.0, 1.0, 0.35], "back": [{}, 0.0, 1.0, 2.5], "sideface": [{}, 0.0, 1.0, 1.35], "walk": [{}, 0.35, 1.4, 1.45], "trot": [{}, 0.95, 1.4, 1.45], "run": [{}, 2.3, 1.2, 1.45],
	"eat": [{"eat": 1.0}, 0.0, 1.5, 1.2], "sit": [{"sit": 1.0, "hands": 1.0}, 0.0, 1.5, 0.9], "up": [{"sit": 1.0, "alarm": 1.0}, 0.0, 1.5, 0.9], "wash": [{"sit": 1.0, "wash": 1.0}, 0.0, 1.5, 0.7],
	"scratch": [{"sit": 0.4, "scratch": 1.0}, 0.0, 1.5, 1.2], "lie": [{"lie": 1.0}, 0.0, 1.6, 1.1], "crouch": [{"crouch": 1.0, "low": 1.0, "ears": 1.0}, 0.0, 1.0, 1.2], "roar": [{"jaw": 1.0}, 0.0, 1.0, 0.5], "face": [{}, 0.0, 1.0, 0.45],
	"peck": [{"peck": 1.0}, 0.0, 1.0, 1.2], "preen": [{"preen": 1.0, "fluff": 0.5}, 0.0, 1.0, 1.0], "fly": [{"fly": 1.0, "flap": 1.0}, 1.0, 1.0, 1.1], "glide": [{"fly": 1.0, "flap": 0.0}, 1.0, 1.0, 1.0],
	"above": [{"fly": 1.0, "flap": 0.0}, 1.0, 1.0, 2.9, 1.6], "below": [{"fly": 1.0, "flap": 0.0}, 1.0, 1.0, 0.5, -1.6], "brake": [{"fly": 1.0, "flap": 1.0, "brake": 1.0}, 1.0, 1.0, 0.9]}

func _show(k: String, n: String) -> void:
	var phase := 0
	if n[-1].is_valid_int(): # run0 to run5: a sixth of a stride apart
		phase = int(n[-1]) + 1
		n = n.left(-1)
	var how: Array = MOVES[n]
	var here := Vector3((views.size() % 12) * 24.0, 0, (views.size() / 12) * 60.0 - 300.0 * float(views.size() % 2))
	var bird: bool = k in preload("res://scripts/bird.gd").KINDS
	var b: Node3D = load("res://scripts/bird.gd" if bird else "res://scripts/beast.gd").new(k, flat)
	b.position = here
	flat.add_child(b)
	b.clock = 3.0 + phase * 0.05
	b.stride = 0.0
	if bird:
		b.beat = 0.0
	for w: String in how[0]:
		b.want[w] = how[0][w]
		b.has[w] = how[0][w]
	var v: float = how[1] * sqrt(9.8 * b.size)
	var left := 200 if v > 0.0 else 40
	if n in ["fly", "glide", "above", "below", "brake"]:
		v = 3.0
		b.position.y = 3.0
		left = 200
	while left > 0: # until it is at this moment of its stride
		left -= 1
		b.global_position.z -= v / 60.0
		b.live(1.0 / 60.0, 0.0)
		if phase and left < 60 and absf((b.beat if n in ["fly", "brake"] else b.stride) - (phase - 1) / 6.0) < 0.11:
			break
	var mid: Vector3 = b.global_position + Vector3.UP * b.size * 0.95
	var wide: float = (b.long + b.size) * 2.1 if not bird else b.size * {"raven": 1.15, "chickadee": 1.25, "eagle": 1.0, "owl": 1.7, "grouse": 1.1, "goose": 0.9}[k] * (6.0 if n in ["fly", "glide", "above", "below", "brake"] else 3.6)
	if bird and k in ["eagle", "goose"]:
		wide *= 1.3
	if n in ["face", "sideface"]:
		mid = b.where("head") + b.global_basis.z * -b.size * 0.15
		wide = (b.long + b.size) * 0.9 if not bird else wide * 0.45
	var view := SubViewport.new()
	view.size = CELL
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	view.world_3d = root.world_3d
	root.add_child(view)
	var c := Camera3D.new()
	c.fov = 30.0
	c.near = 0.02
	c.position = mid + Vector3(sin(how[3]), how[4] if how.size() > 4 else 0.22, -cos(how[3])) * wide * 1.35
	view.add_child(c)
	c.look_at(mid)
	c.make_current()
	views.append(view)
