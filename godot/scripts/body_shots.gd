extends SceneTree
## Films how a new game begins, and takes pictures of the valley's edge and of Tomas getting weaker (tools/body_shots.sh)
var w: Node3D
var d: Node
var n := 0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _shot(what: String) -> void:
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/body_%02d_%s.png" % [n, what])
	n += 1

func _run() -> void:
	for i in 60:
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	w.begin_day()
	d = w.day_one
	d.wake()
	var t := 0.0
	var next := 0.5
	while d.busy and t < 25.0:
		await process_frame
		t += root.get_process_delta_time()
		if t > next:
			next += 1.2
			_shot("wake")
	d.step = d.WARM
	d.lines.clear()
	d.hud.goal_left = 0.0
	w.fire.lay(5)
	w.fire.burn_to(1.0)
	w.fire.burning = true
	w.player.position = w.tomas.global_position + (w.fire.global_position - w.tomas.global_position).rotated(Vector3.UP, 0.9) * 0.9
	w.player.position.y = w.at(w.player.position.x, w.player.position.z, 0.05).y
	w.evening.show_at(0.9)
	d.cold.set_process(false)
	w.player.held = true
	for i in 40:
		await process_frame
	await d._turn(w.tomas.global_position + Vector3.UP * 0.7, 0.05, 40.0)
	for weak: float in [0.0, 1.0]:
		w.tomas.weak = weak
		for i in 60:
			await process_frame
		_shot("tomas_%d" % int(weak))
	d.step = d.FED
	w.evening.midday(0.1)
	w.player.cam.fov = 62.0
	for x: float in [960.0, 1060.0]:
		w.player.position = w.at(x, -600.0, 0.05)
		d._turn(w.at(1190.0, -640.0, 20.0), 0.05)
		for i in 160:
			await process_frame
		_shot("edge_%d" % int(x))
	quit()
