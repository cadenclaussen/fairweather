extends SceneTree
## Films him lighting the stove, as he sees it, into shots/stove_*.png: tools/open_shots.sh stove [late]
const AT := [1.2, 1.5, 1.8, 1.97, 2.1, 2.25, 3.3, 4.3, 4.6, 4.95, 5.15, 5.3]
const LATE := [9.0, 9.35, 9.60, 9.95, 10.3, 10.45, 10.75, 11.4, 15.6]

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
	var c: Node3D = w.built.cabin
	var it: Node3D = c.stove
	var times: Array = LATE if OS.get_cmdline_user_args().has("late") else AT
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	p.position = c.position + Vector3(1.0, 0.12, 0.1)
	var to: Vector3 = c.to_global(it.front) - p.position
	p.rotation.y = atan2(-to.x, -to.z)
	for i in 40:
		await process_frame
	it.set_process(false)
	it.use(p)
	var t := 0.0
	for k in times.size():
		while t < times[k] - 0.001:
			t += 1.0 / 60.0
			it._process(1.0 / 60.0)
			if int(t * 60.0) % 4 == 0: # his knees and the light go on in real time
				await physics_frame
		for i in 6:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/stove_%02d.png" % k)
	quit()
