extends SceneTree
## Pictures of the title, Esc and settings screens. Run it through tools/menu_shots.sh.
var w: Node3D
var m: Node
var n := 0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _snap(what: String, frames := 30) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/menu_%02d_%s.png" % [n, what])
	n += 1

func _run() -> void:
	for i in 100:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	w = (load("res://scenes/wreck_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	w.player.cam.make_current()
	m = load("res://scripts/menu.gd").new(w)
	w.add_child(m)
	await create_timer(3.0).timeout
	await _snap("title")
	m._settings()
	await _snap("title_settings")
	m._back()
	await m._new_game()
	while w.day_one.busy: # he wakes first
		await process_frame
	await create_timer(1.0).timeout
	w.day_one.say("Tomas", "There's a medical kit in the tail. It tore off uphill, behind us.")
	await create_timer(3.0).timeout
	await _snap("game", 2)
	m._pause()
	await _snap("esc_1", 4) # on its way out of focus
	await _snap("esc")
	m._settings()
	await _snap("picture")
	m._show_tab("Sound")
	await _snap("sound", 4)
	m._show_tab("Controls")
	await _snap("controls", 4)
	m._show(m.NONE)
	await _snap("still", 30)
	var a := root.get_texture().get_image()
	await create_timer(1.0, true, false, true).timeout
	await _snap("still_later", 2)
	print("moved while stopped (0 is nothing): ", a.compute_image_metrics(root.get_texture().get_image(), false))
	quit()
