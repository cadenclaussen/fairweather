extends SceneTree
## Pictures of the cut fuel line, of telling Tomas and of the radio call. Run it through tools/call_shots.sh.
var w: Node3D
var d: Node
var n := 0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _snap(what: String, frames := 2) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/call_%02d_%s.png" % [n, what])
	n += 1

## A picture every so many seconds until the scene is over
func _film(what: String, every: float) -> void:
	var a := Time.get_ticks_msec()
	var i := 1
	while d.busy and Time.get_ticks_msec() - a < 70000:
		if Time.get_ticks_msec() - a > i * every * 1000.0:
			print("%s %d s: eyes %.2f, tipped %.2f" % [what, int(i * every), w.player.cam.position.y, w.player.cam.rotation.x])
			await _snap("%s_%ds" % [what, int(i * every)], 1)
			i += 1
		await process_frame
	d.lines.clear()
	d.line_left = 0.0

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
	w.player.play = false
	d = load("res://scripts/day_one.gd").new(w)
	w.add_child(d)
	w.player.cam.make_current()
	d.lines.clear()
	d.hud.black.modulate.a = 0.0
	w.evening.set_process(false)
	w.evening.show_at(0.60)
	w.tomas.set_treated(true)
	w.fire.lay(5)
	w.fire.fuel = 5.0
	w.fire.set_heat(1.0)
	var part := OS.get_cmdline_user_args()
	if not part.has("radio"):
		var end: Vector3 = w.wreck.line.cut()
		var by: Vector3 = end + w.wreck.line.way() * 1.9
		w.player.position = w.at(by.x, by.z, 0.03)
		d.hud.goal_left = 0.0
		d.step = d.FUEL
		await process_frame
		d._turn(end, 0.05)
		await _snap("torn_end", 40)
		d._find_cut()
		await _film("cut", 1.5)
	if not part.has("cut"):
		w.evening.show_at(0.72)
		w.player.position = w.at(3.2, 1.6, 0.03)
		await process_frame
		d._turn(w.tomas.global_position + Vector3.UP * 0.7, 0.05)
		d._tell()
		await _film("tell", 3.0)
		d._call()
		await _film("radio", 2.0)
	quit()
