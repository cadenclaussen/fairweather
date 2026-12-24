extends SceneTree
## Pictures of the ration bar in the cabin and of the scene where it is shared. Run it through tools/ration_shots.sh.
var w: Node3D
var n := 0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _snap(what: String, frames := 2) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/ration_%02d_%s.png" % [n, what])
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
	w.player.play = false
	var d: Node = load("res://scripts/day_one.gd").new(w)
	w.add_child(d)
	w.player.cam.make_current()
	d.lines.clear()
	d.hud.black.modulate.a = 0.0
	w.evening.hold = 1.0
	w.evening.set_process(false)
	w.tomas.set_treated(true)
	w.fire.lay(5)
	w.fire.fuel = 5.0
	w.fire.set_heat(1.0)
	var lies: Vector3 = d.ration.bar.global_position
	for hour: float in [0.5, 1.0]:
		w.evening.show_at(hour)
		w.player.position = w.at(0.4, -1.4, 0.03)
		w.player.held = true
		await process_frame
		d._turn(lies, 0.05)
		await _snap("cabin", 40)
	d.ration.bar.visible = false
	d.step = d.SHARE
	d.lines.clear()
	d.hud.goal_left = 0.0
	d._share()
	var a := Time.get_ticks_msec()
	var i := 0
	while d.busy and Time.get_ticks_msec() - a < 60000:
		if Time.get_ticks_msec() - a > 1000 + i * 1000:
			i += 1
			await _snap("%ds" % i, 1)
		await process_frame
	await _snap("after", 40)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.near = 0.05
	root.add_child(cam)
	cam.position = d.ration.his.global_position + Vector3(0.9, 0.40, 0.75)
	cam.look_at(d.ration.his.global_position + Vector3.UP * 0.05)
	cam.make_current()
	d.hud.visible = false
	await _snap("his_half", 10)
	quit()
