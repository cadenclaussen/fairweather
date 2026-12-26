extends SceneTree
## Pictures of Ines in the snow beside the wreck, into shots/ines_*.png. tools/ines_shots.sh [names]
const VIEWS := { # from where and at what (she stands at zero and looks along +Z), how wide, with the scarf, smiling
	"face": [Vector3(0.30, 1.58, 0.95), Vector3(0.0, 1.50, 0.0), 27.0, true, false],
	"bare": [Vector3(-0.42, 1.56, 0.92), Vector3(0.01, 1.47, 0.0), 30.0, false, false],
	"smile": [Vector3(0.05, 1.56, 0.80), Vector3(0.0, 1.50, 0.0), 30.0, true, true],
	"side": [Vector3(1.05, 1.52, 0.35), Vector3(0.0, 1.46, 0.0), 30.0, false, false],
	"back": [Vector3(-0.45, 1.65, -1.15), Vector3(0.02, 1.42, 0.0), 32.0, false, false],
	"top": [Vector3(-0.25, 2.05, 0.62), Vector3(0.0, 1.56, 0.0), 26.0, false, false],
	"half": [Vector3(0.75, 1.45, 1.55), Vector3(0.02, 1.22, 0.0), 34.0, true, false],
	"full": [Vector3(0.9, 1.25, 2.9), Vector3(0.0, 0.86, 0.0), 38.0, true, false],
	"away": [Vector3(-1.4, 1.35, -2.6), Vector3(0.0, 0.86, 0.0), 38.0, true, false],
	"nape": [Vector3(0.35, 1.55, -0.75), Vector3(0.05, 1.40, 0.0), 30.0, false, false],
	"hand": [Vector3(0.62, 0.95, 0.62), Vector3(0.24, 0.80, 0.05), 28.0, true, false],
	"boots": [Vector3(0.55, 0.45, 0.95), Vector3(0.0, 0.10, 0.05), 30.0, true, false],
	"tomas": [Vector3(0, 0, 0), Vector3(0, 0, 0), 40.0, true, false]} # she stands beside him
const BEHIND := ["back", "away", "nape"] # turned round for these, so that the sun is on her back

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _run() -> void:
	for i in 200:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	w.evening.midday(0.4)
	var at := Vector3(7.0, 0, 9.0)
	at.y = w._soil(at.x, at.z)
	w.player.set_physics_process(false)
	w.player.position = at + Vector3(0, 0, -12)
	var her: Node3D = load("res://scripts/ines.gd").new()
	w.add_child(her)
	her.position = at
	her.rotation.y = 2.75 # the sun on her left cheek
	var cam := Camera3D.new()
	cam.near = 0.02
	cam.far = 6000.0
	root.add_child(cam)
	cam.make_current()
	var wanted := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return VIEWS.has(a))
	for n: String in (wanted if wanted else VIEWS.keys()):
		var v: Array = VIEWS[n]
		her.scarf(v[3])
		her.express(her.CALM)
		if v[4]:
			her.express(her.SMILE)
		her.position = at
		her.rotation.y = 2.75 + (PI if n in BEHIND else 0.0)
		cam.position = her.transform * (v[0] as Vector3)
		if n != "tomas":
			cam.look_at(her.transform * (v[1] as Vector3))
		cam.fov = v[2]
		if n == "tomas":
			var he: Vector3 = w.tomas.global_position
			her.position = he + Vector3(1.15, 0, -0.15)
			her.position.y = w._soil(her.position.x, her.position.z)
			her.rotation.y = 0.35
			cam.position = he + Vector3(1.6, 1.4, 3.6)
			cam.look_at(he + Vector3(0.5, 0.75, 0.3))
		for i in 14:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/ines_%s.png" % n)
	quit()
