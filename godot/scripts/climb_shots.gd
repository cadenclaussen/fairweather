extends SceneTree
## Films the tower's ladder as he sees it into shots/climb_*.png: tools/open_shots.sh climb [break|over|down]
const EACH := {"up": 0.16, "break": 0.13, "over": 0.17, "down": 0.17}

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
	for a in OS.get_cmdline_user_args():
		if EACH.has(a):
			part = a
	var p: CharacterBody3D = w.player
	var t: Node3D = w.built.tower
	var c: Node3D = t.climb
	p.cam.make_current()
	p.position = t.position + (c._at(c.low) + Vector3(0.1, 0.1, -0.35) if part != "down" else Vector3(0.98, t.DECK + 0.02, -2.4))
	p.rotation.y = PI if part != "down" else PI * 0.5
	p.cam.rotation.x = 0.0 if part != "down" else -0.6
	for i in 40:
		await process_frame
	c.set_process(false)
	c.use(p)
	var run := func(seconds: float) -> void:
		for i in roundi(seconds * 60.0):
			c._process(1.0 / 60.0)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W if part != "down" else KEY_S
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	if part == "break":
		while c.broke < 0.0:
			run.call(1.0 / 60.0)
		p.cam.rotation.x = -0.45
	elif part == "over":
		while c.state != c.OUT:
			run.call(1.0 / 60.0)
	for k in 12:
		run.call(EACH[part])
		for i in 6:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/climb_%02d.png" % k)
	quit()
