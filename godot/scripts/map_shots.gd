extends SceneTree
## Pictures of the strip and the paper map. Run it through tools/map_shots.sh.
var w: Node3D
var m: Node
var n := 0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _snap(what: String, frames := 20) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/map_%02d_%s.png" % [n, what])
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
	await m._new_game()
	while w.day_one.busy: # he wakes first
		await process_frame
	await create_timer(1.0).timeout
	await _snap("strip_start", 2)
	m._open_map()
	await _snap("paper_start")
	m._resume()
	var d: Node = w.day_one
	var p: Node = d.places
	d.lines.clear()
	d.step = d.SLEEP
	for f: String in ["The meadow", "The camp", "Weather station", "flags", "hint"]:
		p.found[f] = true
	for i in 8:
		p.plant([Vector2(-420, 260), Vector2(180, -330), Vector2(420, 120), Vector2(-560, -420), Vector2(-20, -1050), Vector2(700, -420), Vector2(300, 330), Vector2(60, -820)][i], i)
	m.paper.colour = 4
	d.step = d.LIGHT
	await _snap("strip_at_fire", 6)
	d.step = d.MORNING
	w.player.position = w.at(-31.0, -186.0, 0.1)
	w.player.rotation.y = atan2(-91.0, 234.0)
	await create_timer(1.5).timeout
	d.hud.goal_left = 0.0
	await _snap("strip_later", 2)
	m._open_map()
	await _snap("paper_later")
	quit()
