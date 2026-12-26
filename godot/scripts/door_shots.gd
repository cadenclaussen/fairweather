extends SceneTree
## Films the cabin door as he sees it, frame by frame, into shots/door_*.png: tools/open_shots.sh door [in]
## "in" opens it from inside.
const AT := [0.20, 0.38, 0.50, 0.60, 0.85, 1.05, 1.20, 1.35, 1.60, 1.95, 3.4, 4.0]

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
	var from_inside := OS.get_cmdline_user_args().has("in")
	var c: Node3D = w.built.cabin
	var side := 1.0 if from_inside else -1.0
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	p.position = c.position + Vector3(-0.5, 0.12, -c.Z + side * 1.25)
	p.rotation.y = 0.0 if from_inside else PI
	for i in 40:
		await process_frame
	c.door.use(p)
	c.door.set_process(false)
	c.door._process(0.0)
	var t := 0.0
	for k in AT.size():
		while t < AT[k] - 0.001:
			t += 1.0 / 60.0
			c.door._process(1.0 / 60.0)
			await physics_frame
		for i in 6: # the light settles
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/door_%02d.png" % k)
	quit()
