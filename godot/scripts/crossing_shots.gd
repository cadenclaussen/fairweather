extends SceneTree
## Pictures of the lake and the lookouts' camp (Day 2). Run it through tools/crossing_shots.sh.
var w: Node3D
var d: Node
var n := 0
var part := "lake"

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _snap(what: String, frames := 2) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/crossing_%s_%02d_%s.png" % [part, n, what])
	n += 1

## Stands here and looks at this
func _look(from: Vector3, at: Vector3, what: String, fov := 62.0, low := false) -> void:
	w.player._crouch(low)
	w.player.velocity = Vector3.ZERO
	w.player.position = from
	w.player.cam.fov = fov
	for i in 24:
		await process_frame
	d._turn(at, 0.01)
	await _snap(what, 16)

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
	w.day_one = d
	w.add_child(d)
	w.player.cam.make_current()
	d.lines.clear()
	d.hud.goal_left = 0.0
	d.hud.black.modulate.a = 0.0
	w.evening.dawn()
	w.evening.midday(d.crossing.MIDDAY)
	w.tomas.set_treated(true)
	w.fire.lay(5)
	w.fire.fuel = 9.0
	w.fire.set_heat(0.9)
	d.two.begin()
	d.lay_bed()
	d.crossing.begin()
	d.step = d.CAMP
	d.crossing.set_process(false)
	w.lake.on = false
	part = OS.get_cmdline_user_args()[1]
	await call("_" + part)
	quit()

func _on(x: float, z: float) -> Vector3:
	return Vector3(x, w.lake.TOP + 0.05, z)

func _lake() -> void:
	var c: Node3D = d.crossing.camp
	if not OS.get_cmdline_user_args().has("glance"):
		await _look(w.at(-165, -222, 0.05), _on(-60, -520), "shore")
		await _look(_on(-205, -400), _on(-60, -560) + Vector3.UP * 1.0, "middle")
		await _look(_on(-150, -520), _on(-90, -530), "edge")
		await _look(_on(-60, -530), _on(-56, -536), "clear")
		await _look(_on(-188, -520), _on(-170, -540), "white")
		w.lake.crack(_on(-60, -530), 0.6)
		await _look(_on(-60, -530), _on(-60, -531.4), "cracks")
		w.lake.crack(_on(-60, -530), 1.0)
		w.lake.hole(_on(-60, -533))
		await _look(_on(-60, -530), _on(-60, -533), "hole")
		await _look(_on(-150, -640), c.tent.position + Vector3.UP, "tent_far")
	await _look(_on(-150, -640), c.tent.position + Vector3.UP, "tent_glance", 3.4)
	await _look(w.at(0.5, -20, 0.05), c.tent.position, "from_wreck", 20.0)

func _camp() -> void:
	var c: Node3D = d.crossing.camp
	await _look(c.spot(Vector2(2, 15), 0.05), c.spot(Vector2(-1.5, -1), 0.8), "arrive")
	await _look(c.spot(Vector2(6.0, 6.0), 0.05), c.spot(Vector2(-3.0, -1.0), 0.7), "camp")
	await _look(c.tent.transform * Vector3(0.2, 0.05, 3.6), c.tent.transform * Vector3(0, 0.8, 0), "tent")
	await _look(c.tent.transform * Vector3(0.1, 0.05, 1.5), c.beds[0], "bed")
	await _look(c.spot(c.ASHES + Vector2(-1.2, 1.4), 0.05), c.spot(c.ASHES, 0.1), "ashes", 50.0)
	await _look(c.spot(c.CARDS + Vector2(-0.8, 0.9), 0.05), c.cards_at, "cards", 40.0)
	await _look(c.spot(c.BOXES + Vector2(-1.0, 3.2), 0.05), c.spot(Vector2(5.9, 0.0), 0.2), "boxes", 55.0)
	await _look(c.spot(c.HIDDEN + Vector2(-0.6, 1.5), 0.05), c.spot(c.HIDDEN + Vector2(-0.12, 0.35), 0.05), "scarf", 40.0)
	await _look(c.spot(c.TABLE + Vector2(0.3, 0.7), 0.05), c.paper.position, "map", 45.0)
	await _look(c.spot(c.TABLE + Vector2(0.3, 0.7), 0.05), c.paper.global_transform * c.on_paper(w.MEADOW), "circle", 16.0)
	await _look(c.spot(c.GLASSES + Vector2(1.6, -2.2), 0.05), c.glasses.position + Vector3.DOWN * 0.2, "glasses", 30.0)
	await _look(c.spot(c.GLASSES + Vector2(0, 0.8), 0.05), w.at(0, 0, 0), "view")

## A picture every 2 seconds of a scene
func _film(play: Callable, most := 45) -> void:
	play.call()
	var a := Time.get_ticks_msec()
	var i := 1
	while d.busy and Time.get_ticks_msec() - a < most * 1000:
		if Time.get_ticks_msec() - a > i * 2000:
			await _snap("%ds" % (i * 2), 1)
			i += 1
		await process_frame

func _scarf() -> void:
	var c: Node3D = d.crossing.camp
	await _look(c.spot(c.HIDDEN + Vector2(-0.6, 1.6), 0.05), c.spot(c.HIDDEN, 0.1), "before")
	d.crossing._scarf()
	while d.busy and n < 80: # three pictures a second: the tool runs it at 30 a second
		await _snap("", 10)

func _men() -> void:
	var c: Node3D = d.crossing.camp
	d.step = d.GLASSES
	await _look(c.spot(c.GLASSES + Vector2(0.4, -1.2), 0.05), c.glasses.position, "before")
	await _film(d.crossing._glasses, 30)

func _fall() -> void:
	await _look(_on(-60, -530), _on(-60, -540), "before")
	await _film(d.crossing._fall, 28)

## How many pictures a second, by the wreck and in the new places
func _rate() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var c: Node3D = d.crossing.camp
	for v: Array in [["wreck", w.at(6, 9, 0.05), w.at(0, 0, 1.0)], ["shore", w.at(-165, -222, 0.05), _on(-60, -520)], ["clear ice", _on(-60, -530), _on(-56, -536)],
			["tent far", _on(-150, -640), c.tent.position], ["camp", c.spot(Vector2(6, 6), 0.05), c.spot(Vector2(-3, -1), 0.7)], ["view", c.spot(c.GLASSES + Vector2(0, 0.8), 0.05), w.at(0, 0, 0)]]:
		w.player.position = v[1]
		await create_timer(0.8).timeout
		d._turn(v[2], 0.01)
		await create_timer(0.7).timeout
		var a := Time.get_ticks_usec()
		var frames := Engine.get_frames_drawn()
		await create_timer(2.5).timeout
		print("RATE %-10s %.0f a second" % [v[0], (Engine.get_frames_drawn() - frames) * 1e6 / (Time.get_ticks_usec() - a)])

## Sliding over the ice (R): four pictures a second, looking ahead, then down at his boots, then in a turn
func _slide() -> void:
	d.crossing.seen = {"ice": true, "fish": true, "slid": true, "smooth": true}
	w.lake.on = true
	w.player.play = true
	w.player.position = _on(-52, -262)
	d._turn(_on(60, -345) + Vector3.UP * 1.0, 0.01)
	for i in 30:
		await process_frame
	var e := InputEventKey.new()
	e.physical_keycode = KEY_R
	e.pressed = true
	Input.parse_input_event(e)
	for i in 36:
		if i == 14:
			create_tween().tween_property(w.player.cam, "rotation:x", -1.15, 0.5)
		if i == 25:
			create_tween().tween_property(w.player.cam, "rotation:x", -0.12, 0.4)
		if i > 27:
			create_tween().tween_property(w.player, "rotation:y", w.player.rotation.y + 0.22, 0.25)
		await _snap("", 15)
	e.pressed = false
	Input.parse_input_event(e)

## What he sees when the picture comes back at the edge of the ice, on the way there and on the way back
func _edges() -> void:
	await _look(w.at(d.crossing.SHORE.x, d.crossing.SHORE.y, 0.05), Vector3(-40, 2, -420), "there")
	w.evening.midday(0.5)
	w.lake.soften()
	for i in 30:
		await process_frame
	await _look(w.at(d.crossing.BEACH.x, d.crossing.BEACH.y, 0.05), Vector3(60, 2, -560), "back")
