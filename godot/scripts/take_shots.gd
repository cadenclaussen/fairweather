extends SceneTree
## Films him taking something in the cabin, as he sees it, into shots/take_*.png: tools/open_shots.sh take [knife|peaches]
const AT := [0.02, 0.55, 0.75, 0.94, 1.15, 1.35, 1.65, 2.1, 2.6, 3.1, 3.8, 4.0]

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
	var it: Node3D = c.takes[0]
	if OS.get_cmdline_user_args().has("rope"):
		it = w.fall.take
	for n: Node3D in c.takes:
		if OS.get_cmdline_user_args().has(n.name_):
			it = n
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	p.position = (w.fall.position if it == w.fall.take else c.position) + it.stands + Vector3(0.45, 0.12, -0.35)
	var to: Vector3 = (it as Node3D).to_global(it.thing.position) - p.position
	p.rotation.y = atan2(-to.x, -to.z)
	for i in 40:
		await process_frame
	it.set_process(false)
	it.use(p)
	var t := 0.0
	for k in AT.size():
		while t < AT[k] - 0.001:
			t += 1.0 / 60.0
			it._process(1.0 / 60.0)
		for i in 6:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/take_%02d.png" % k)
	quit()
