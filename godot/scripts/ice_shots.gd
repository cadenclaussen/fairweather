extends SceneTree
## Films him on the frozen waterfall as he sees it into shots/ice_*.png:
##   tools/open_shots.sh ice [on|up|over|top|down|side] [look]      side: from beside him, look: he looks down at himself
const EACH := {"on": 0.16, "up": 0.13, "over": 0.42, "top": 0.20, "down": 0.18, "side": 0.13}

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
	w.evening.midday(0.4)
	var part := "up"
	var args := OS.get_cmdline_user_args()
	for a in args:
		if EACH.has(a):
			part = a
	var p: CharacterBody3D = w.player
	var c: Node3D = w.fall.climb
	p.cam.make_current()
	p.set_physics_process(false)
	w.built.had["pick"] = true
	p.position = Vector3(c.STARTS.x - 0.2, 137.3, c.STARTS.z - 0.25)
	p.rotation.y = PI
	while c.eyes.is_empty():
		c._physics_process(0.0)
		if c.looked % 60 == 0:
			await process_frame
	c.set_process(false)
	var top: bool = part in ["top", "down"]
	if top:
		p.position = c._top() + Vector3(0.1, 0.03, 0.35)
		p.rotation.y = 0.2
		p.cam.rotation.x = -0.5
	p.velocity = Vector3.ZERO
	for i in 40:
		await process_frame
	c.use(p)
	var press := func() -> void: # again and again: a window that is not in front lets go of its keys
		if part != "on":
			var e := InputEventKey.new()
			e.physical_keycode = KEY_S if top else KEY_W
			e.pressed = true
			Input.parse_input_event(e)
			Input.flush_buffered_events()
	var run := func(seconds: float) -> void:
		press.call()
		for i in roundi(seconds * 60.0):
			c._process(1.0 / 60.0)
	if part in ["up", "side"]:
		while c.k < 24:
			run.call(1.0 / 60.0)
	elif part == "over":
		while c.k < c.strides * 4 - 17:
			run.call(1.0 / 60.0)
	elif part == "down":
		while c.k > 28:
			run.call(1.0 / 60.0)
	var beside := Camera3D.new()
	beside.fov = 50
	if part == "side" or args.has("beside"):
		root.add_child(beside)
		beside.make_current()
	for k in 24:
		run.call(EACH[part])
		if args.has("look"):
			p.cam.rotation.x = -0.95
			p.rotation.y = PI - 0.25
		beside.position = c.eye + Vector3(2.3, 0.1, -1.3)
		beside.look_at(c.eye + Vector3(0, -0.35, 0.2))
		for i in 3:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/ice_%02d.png" % k)
	quit()
