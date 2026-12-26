extends SceneTree
## Films Wren in the hot spring as he sees it, into shots/wade_*.png: tools/open_shots.sh wade [in|deep|soak|out|high|turn|down|left|right|side]
## in: he walks into the big pool looking down. deep: he stands and walks in it. soak: he sinks in. out: he climbs out, wet.
## left, right: he steps sideways. high: in a small pool further up. side: from beside him. "dusk" is the evening, "fur" with the bear's fur on. Every picture's numbers are in the log.
const FILM := { # where he starts, which way he looks, how far down, the keys, seconds before the first picture and between two
	"in": [Vector2(-666.6, -387.4), PI / 2.0, -0.95, [KEY_W], 0.35, 0.42],
	"deep": [Vector2(-670.6, -387.2), PI / 2.0, -0.62, [KEY_W], 0.5, 0.40],
	"soak": [Vector2(-672.6, -386.6), PI / 2.0 - 0.3, -0.42, [KEY_C], 0.2, 0.32],
	"out": [Vector2(-670.2, -387.2), -PI / 2.0, -0.95, [KEY_W], 0.3, 0.55],
	"high": [Vector2(-686.0, -389.6), -PI / 2.0, -0.90, [KEY_S], 0.5, 0.25],
	"down": [Vector2(-667.6, -387.4), PI / 2.0, -1.40, [KEY_W], 0.5, 0.42],
	"turn": [Vector2(-672.6, -386.6), 0.0, -0.80, [], 0.6, 0.20],
	"left": [Vector2(-671.0, -386.0), PI / 2.0, -1.15, [KEY_A], 0.4, 0.12],
	"right": [Vector2(-668.4, -386.4), PI / 2.0, -1.15, [KEY_D], 0.4, 0.12],
	"side": [Vector2(-666.6, -387.4), PI / 2.0, -0.5, [KEY_W], 0.3, 0.42]}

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
	var args := OS.get_cmdline_user_args()
	if args.has("fur"): # he wears the bear's
		load("res://scripts/pelt.gd").wear(true)
	if args.has("dusk"):
		w.evening.show_at(w.evening.DUSK)
	else:
		w.evening.midday(0.4)
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	var parts := Array(args).filter(func(a: String) -> bool: return FILM.has(a))
	for n: String in parts if parts else ["in"]:
		var f: Array = FILM[n]
		p.velocity = Vector3.ZERO
		p.position = w.at(f[0].x, f[0].y, 0.05)
		p.rotation.y = f[1]
		p.cam.rotation.x = 0.0
		for i in 50:
			await process_frame
		p.cam.rotation.x = f[2]
		var beside: Camera3D
		if n == "side":
			beside = Camera3D.new()
			beside.fov = 50
			root.add_child(beside)
			beside.make_current()
		_keys(f[3], true)
		await create_timer(f[4]).timeout
		for k in 12:
			var end: float = f[5]
			while end > 0.0:
				await process_frame
				end -= root.get_process_delta_time()
				if n == "turn":
					p.rotation.y += root.get_process_delta_time() * (1.6 if k < 6 else -2.6)
				if beside:
					beside.position = p.global_position + Vector3(-0.6, 0.75, 3.0)
					beside.position.y = maxf(beside.position.y, w.wade.level + 0.45)
					beside.look_at(p.global_position + Vector3(0, 0.75, 0))
			await RenderingServer.frame_post_draw # a picture as the game draws it
			paused = true # saving it takes a while
			root.get_texture().get_image().save_png("res://shots/wade_%s_%02d.png" % [n, k])
			paused = false
			print("%s %d  at %.2f %.2f  deep %.2f  speed %.2f  eyes over the water %.2f  wet %.2f" % [n, k, p.position.x, p.position.z, w.wade.depth, p.velocity.length(), p.cam.global_position.y - w.wade.level, w.wade.wet])
		_keys(f[3], false)
		if beside:
			p.cam.make_current()
			beside.queue_free()
	print("worst ", w.wade.worst)
	quit()

func _keys(all: Array, on: bool) -> void:
	for k: Key in all:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = on
		Input.parse_input_event(e)
