extends SceneTree
## Checks the strip and the paper map without a window, by pressing keys. It never touches the player's save:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/map_check.gd
const Settings := preload("res://scripts/settings.gd")
const Save := preload("res://scripts/save.gd")
var failures := 0

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _press(k: int) -> void:
	for on: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		e.keycode = k as Key
		e.pressed = on
		Input.parse_input_event(e)
		await _wait(2)

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _menu() -> Node:
	for c in current_scene.get_children():
		if c.get_script() == load("res://scripts/menu.gd"):
			return c
	return null

func _run() -> void:
	Save.file = "user://map_check.dat"
	change_scene_to_file("res://scenes/wreck_day.tscn")
	await _wait(4)
	var w: Node3D = current_scene
	var m: Node = _menu()
	var key: int = Settings.keys.map
	await _press(key)
	_expect(m.now == m.TITLE, "there is no map on the title")
	await _wait(70)
	Save.clear()
	await m._new_game()
	await _wait(5)
	var d: Node = w.day_one
	while d.busy: # he wakes first
		await process_frame
	var p: Node = d.places
	var strip: Control = d.hud.strip
	# directions
	w.player.rotation.y = 0.0
	_expect(absf(strip.side(p.here() + Vector2(0, -100))) < 0.001 and strip.side(p.here() + Vector2(100, 0)) > 1.5 and strip.side(p.here() + Vector2(-100, 0)) < -1.5, "facing north, east is on the right and west on the left")
	w.player.rotation.y = -PI / 2.0
	_expect(absf(strip.side(p.here() + Vector2(100, 0))) < 0.001, "turning to the right brings east to the middle")
	# every point goes on the paper and back
	m.paper.sheet.size = Vector2(1000, 875)
	_expect(m.paper.on_land(m.paper.on_paper(Vector2(340, -850))).distance_to(Vector2(340, -850)) < 0.01 and m.paper.on_paper(Vector2.ZERO).is_equal_approx(Vector2(1000.0 * 1280 / 2560, 875.0 * 1720 / 2240)), "places land where they are on the paper")
	_expect(p.shown().is_empty(), "nothing has been found at the start")
	# open it
	await _press(key)
	var before: Array = [w.evening.now, d.line_left, w.clock]
	await _wait(60)
	_expect(m.now == m.MAP and paused and before == [w.evening.now, d.line_left, w.clock], "the map opens and the game stops")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(300, 300)
	m.paper._touched(click)
	_expect(p.marks.size() == 1 and Vector2(p.marks[0].x, p.marks[0].y).distance_to(m.paper.on_land(Vector2(300, 300))) < 1.0 and p.marks[0].z == 0.0, "a click puts a flag down")
	click.position = Vector2(305, 303)
	m.paper._touched(click)
	_expect(p.marks.is_empty(), "and a click on it takes it away")
	for i in 8:
		click.position = Vector2(i % 4 + 0.5, i / 4 + 0.5) * m.paper.BOX
		m.paper._choose(click)
		click.position = Vector2(200 + i * 60, 600)
		m.paper._touched(click)
	_expect(range(8).all(func(i: int) -> bool: return p.marks[i].z == i) and p.marks.size() == 8, "each of the eight flags can be chosen")
	p.marks.clear()
	click.position = Vector2(500, 200)
	m.paper._touched(click)
	await _press(key)
	_expect(m.now == m.NONE and not paused and Engine.time_scale == 1.0, "the same key closes it")
	await _press(key)
	await _press(KEY_ESCAPE)
	_expect(m.now == m.NONE and not paused, "and so does Esc")
	# the goal at every step of the story
	var ok := true
	for s in d.FED + 1: # the later ones are far away, and in crossing_check.gd
		d.step = s
		var g: Variant = p.goal()
		ok = ok and (g == null or (g as Vector2).distance_to(p.home()) < 60.0)
	_expect(ok, "every step up to the meal has a goal near the camp, or none")
	d.step = d.SLEEP
	_expect(p.shown().size() == 1 and p.shown()[0][0] == "The light", "the light across the lake is on the map once he has seen it")
	d.step = d.MORNING
	w.player.position = w.at(-130.0, -126.0, 0.1)
	await _wait(5)
	_expect(p.found.has("The meadow") and d.hud.goal.text == "The meadow", "walking into the meadow finds it")
	# a cutscene
	d._see_lake()
	await _wait(20)
	_expect(strip.modulate.a < 0.05, "the strip goes away in a cutscene")
	await _press(key)
	_expect(m.now == m.NONE and not paused, "and the map stays shut")
	var n := 0
	while d.busy and n < 900:
		await process_frame
		n += 1
	await _wait(20)
	_expect(strip.modulate.a > 0.95, "the strip comes back afterwards")
	# saved
	var kept: Array = p.marks.duplicate()
	Save.keep(d)
	p.found = {}
	p.marks.clear()
	Save.restore(d)
	_expect(p.marks == kept and kept.size() == 1 and p.found.has("The meadow"), "places and marks are saved")
	var old := Save.read()
	old.now.marks = [Vector2(5, 6)]
	Save._write(old)
	_expect(Save.restore(d) and p.marks == ([Vector3(5, 6, 0)] as Array[Vector3]), "marks saved as crosses become flags")
	old.now.erase("found")
	old.now.erase("marks")
	Save._write(old)
	_expect(Save.restore(d) and p.marks.is_empty(), "a save from before the map still loads")
	Save.clear()
	print("failures: ", failures)
	quit(failures)
