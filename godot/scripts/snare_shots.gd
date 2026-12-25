extends SceneTree
## Pictures of the morning of Day 2: the tracks, the snare, the hare and what he holds. Run it through tools/snare_shots.sh.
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
	root.get_texture().get_image().save_png("res://shots/snare_%s_%02d_%s.png" % [part, n, what])
	n += 1

var part := "props"

func _look(from: Vector3, at: Vector3, what: String, fov := 62.0, low := false) -> void:
	w.player._crouch(low)
	for i in 30 :
		await process_frame
	w.player.position = from
	w.player.cam.fov = fov
	await process_frame
	d._turn(at, 0.01)
	await _snap(what, 20)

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
	w.evening.dawn()
	w.tomas.set_treated(true)
	w.fire.lay(5)
	w.fire.fuel = 5.0
	w.fire.set_heat(0.9)
	d.step = d.MORNING
	d.two.begin()
	for p in ["teach", "set", "wait", "take", "eat"]:
		if OS.get_cmdline_user_args().has(p):
			part = p
			await _scene()
	if part == "props":
		await _props()
	quit()

func _scene() -> void:
	var gap: Vector3 = d.two.snare.gap()
	d.step = {"teach": d.LEARN, "set": d.FOLLOW, "wait": d.WAIT, "take": d.CHECK, "eat": d.COOK}[part]
	d.two.resume()
	if part in ["set", "take"]:
		w.player.position = gap - d.two.tracks.way * 1.9
		w.player.position.y = w.height(w.player.position.x, w.player.position.z) + 0.03
	else:
		w.player.position = w.at(3.4, 2.2, 0.03)
	await process_frame
	d._turn(gap if part in ["set", "take"] else w.fire.global_position, 0.01)
	await _snap("before", 60)
	{"teach": d.two._teach, "set": d.two._set_it, "wait": d.two._wait, "take": d.two._finish, "eat": d.two.cook}[part].call()
	var a := Time.get_ticks_msec()
	var i := 1
	while d.busy and Time.get_ticks_msec() - a < 60000:
		if Time.get_ticks_msec() - a > i * 2000:
			await _snap("%ds" % (i * 2), 1)
			i += 1
		if d.asked:
			await _snap("asked", 30)
			d.asked = ""
		await process_frame
	await _snap("after", 60)

func _props() -> void:
	var tracks: Node3D = d.two.tracks
	var s: Node3D = d.two.snare
	for i in 4:
		var a: Vector2 = tracks.PATH[i]
		var b: Vector2 = tracks.PATH[i + 1]
		await _look(w.at(a.x, a.y, 0.03), w.at(b.x, b.y), "tracks")
	await _look(w.at(9.0, -9.5, 0.03), w.at(12.5, -11.2), "start")
	await _look(w.at(12.0, -10.0, 0.03), w.at(12.8, -11.1), "print", 40.0)
	var gap: Vector3 = s.gap()
	s.show_trap(true)
	await _look(gap - tracks.way * 2.5 + Vector3.DOWN * 0.1, gap, "gap")
	await _look(gap - tracks.way * 1.2, gap, "trap", 30.0, true)
	s.show_trap(true, true, true)
	await _look(gap - tracks.way * 2.0 + Vector3.DOWN * 0.1, gap + Vector3.DOWN * 0.1, "hare")
	await _look(gap - tracks.way * 1.0, gap + Vector3.DOWN * 0.1, "hare", 40.0, true)
	var cut: Vector3 = s.loose.global_position
	await _look(w.at(cut.x - 1.4, cut.z + 0.8, 0.03), cut, "wire", 40.0)
	w.player.position = w.at(3.1, 1.25, 0.03)
	s.hand_over(d.ration)
	d._turn(w.fire.global_position + Vector3.UP * 0.4, 0.01)
	for i in range(3, 7):
		d.ration.hold(i)
		await create_timer(1.1).timeout
		await _snap("held%d" % i)
	d.ration.hand.visible = false
	s.cook(false)
	print("fire ", w.fire.global_position, " meat ", s.meat[0].global_transform)
	await _snap("raw", 20)
	s.cook(true)
	await _look(w.at(3.4, 1.0, 0.03), w.fire.global_position + Vector3.UP * 0.4, "cooked", 40.0, true)
