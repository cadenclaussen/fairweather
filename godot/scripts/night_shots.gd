extends SceneTree
## Pictures of the light across the lake, of lying down to sleep and of the morning. Run it through tools/night_shots.sh.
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
	root.get_texture().get_image().save_png("res://shots/night_%02d_%s.png" % [n, what])
	n += 1

## A picture every so many seconds until the scene is over
func _film(what: String, every: float) -> void:
	var a := Time.get_ticks_msec()
	var i := 1
	while d.busy and Time.get_ticks_msec() - a < 60000:
		if Time.get_ticks_msec() - a > i * every * 1000.0:
			await _snap("%s_%ds" % [what, int(i * every)], 1)
			i += 1
		await process_frame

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
	d.hud.goal_left = 0.0
	d.hud.black.modulate.a = 0.0
	w.evening.set_process(false)
	w.evening.show_at(1.0)
	w.tomas.set_treated(true)
	w.fire.lay(5)
	w.fire.fuel = 6.0
	w.fire.set_heat(1.0)
	w.player.position = w.at(3.6, 1.9, 0.03)
	var part := OS.get_cmdline_user_args()
	if not part.has("sleep"):
		await process_frame
		d._turn(w.evening.after_dark.global_position, 0.05)
		w.evening.after_dark.clock = 0.0
		await _snap("wide", 14)
		d._see_light()
		await _film("light", 2.0)
		d.lines.clear()
		await _snap("blanket", 20)
	if not part.has("light"):
		if not d.bed:
			d.bed = load("res://scripts/blanket.gd").new(w, d.BED, 0.35)
			d.add_child(d.bed)
		w.player.position = w.at(6.0, 3.0, 0.03)
		await process_frame
		d._turn(w.at(d.BED.x, d.BED.y, 0.1), 0.05)
		await _snap("bed", 30)
		d._sleep()
		await _film("sleep", 2.0)
		print("the scene is over")
		await _snap("morning", 30)
		for at: Vector3 in [w.at(-20, -30, 2), w.at(1.7, 0.5, 0.6), w.at(8, -1, 0)]:
			d._turn(at, 0.05)
			await _snap("morning", 30)
	quit()
