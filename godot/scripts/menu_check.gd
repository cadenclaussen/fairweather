extends SceneTree
## Checks the title, Esc and settings screens without a window, by pressing keys. It does not touch the saved settings:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/menu_check.gd
const Settings := preload("res://scripts/settings.gd")
const Save := preload("res://scripts/save.gd")
var failures := 0

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _press(k: Key) -> void:
	for on: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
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
	Save.file = "user://menu_check.dat"
	if FileAccess.file_exists(Save.file):
		DirAccess.remove_absolute(Save.file)
	var kept := FileAccess.get_file_as_bytes(Settings.FILE) if FileAccess.file_exists(Settings.FILE) else PackedByteArray()
	if kept:
		DirAccess.remove_absolute(Settings.FILE)
	change_scene_to_file("res://scenes/wreck_day.tscn")
	await _wait(4)
	var w: Node3D = current_scene
	var m: Node = _menu()
	_expect(m.now == m.TITLE and not w.day_one and is_equal_approx(w.evening.now, 0.72), "it opens on the title, at dusk, before the day has begun")
	await _wait(80)
	_expect(w.fire.heat == 1.0 and m.black.modulate.a < 0.01, "the fire is burning and the black has gone")
	await _press(KEY_ESCAPE)
	_expect(m.now == m.TITLE, "Esc does nothing on the title")
	m._settings()
	await _wait(2)
	_expect(m.now == m.SETTINGS and not m.blur.visible and not paused, "settings open over the title, without a blur")
	await _press(KEY_ESCAPE)
	_expect(m.now == m.TITLE, "and Esc goes back to it")
	await m._new_game()
	await _wait(4)
	_expect(w.day_one != null and absf(w.evening.now - w.evening.AFTERNOON) < 0.01 and w.fire.heat == 0.0 and w.player.held and m.now == m.NONE, "New game begins Day 1 in the afternoon, with no fire, and he wakes")
	while w.day_one.busy:
		await process_frame
	await _wait(150)
	# in the middle of a cutscene
	w.kit.visible = true
	w.day_one._take_kit()
	await _wait(30)
	await _press(KEY_ESCAPE)
	var before: Array = [w.player.rotation, w.player.cam.fov, w.day_one.line_left, w.evening.now, w.clock]
	await _wait(150)
	_expect(m.now == m.ESC and before == [w.player.rotation, w.player.cam.fov, w.day_one.line_left, w.evening.now, w.clock], "Esc stops everything, in a cutscene too")
	_expect(m.blur.visible and m.soft == 1.0, "and the picture is out of focus")
	m._settings()
	await _wait(20)
	_expect(not m.blur.visible and m.pages[m.SETTINGS].visible and paused, "settings take the blur away, and the game still waits")
	m._show_tab("Sound")
	var row: Array = m.rows.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Off")
	_expect(row.size() == 1 and not Settings.marks, "the marks for sounds are off at the start")
	row[0].pressed.emit()
	_expect(Settings.marks and row[0].text == "On", "and can be turned on")
	m._show_tab("Controls")
	m.waiting = "use"
	await _press(KEY_F)
	_expect(Settings.keys.use == KEY_F and Settings.key_name("use") == "F", "a key can be changed")
	m.waiting = "crouch"
	await _press(KEY_F)
	_expect(Settings.keys.crouch == KEY_F and Settings.keys.use == KEY_C, "a key that is taken changes places")
	m.waiting = "run"
	await _press(KEY_ESCAPE)
	_expect(Settings.keys.run == KEY_SHIFT and m.now == m.SETTINGS, "Esc keeps the old key")
	Settings.give("use", KEY_E)
	Settings.give("crouch", KEY_C)
	Settings.subtitles = "Large"
	Settings.brightness = 0.7
	Settings.quality = "Smooth"
	Settings.apply(w)
	_expect(w.day_one.hud.speech.get_theme_font_size("normal_font_size") == 33 and w.env.adjustment_brightness > 1.2 and not w.env.ssao_enabled, "subtitles, brightness and quality change at once")
	await _press(KEY_ESCAPE)
	await _wait(20)
	_expect(m.now == m.ESC and m.blur.visible, "Esc goes back, and the blur returns")
	Settings.subtitles = "Medium"
	Settings.brightness = 0.5
	Settings.marks = false
	Settings.read()
	_expect(Settings.marks and Settings.subtitles == "Large" and is_equal_approx(Settings.brightness, 0.7) and Settings.keys == Settings.KEYS, "the settings are remembered")
	await _press(KEY_ESCAPE)
	_expect(m.now == m.NONE and not paused and Engine.time_scale == 1.0, "Esc again goes on")
	var n := 0
	while (w.day_one.busy or w.player.held) and n < 900:
		await process_frame
		n += 1
	_expect(n > 20 and n < 900 and absf(w.player.cam.fov - 62.0) < 0.1, "and the cutscene plays to its end")
	await _wait(20)
	var marks: ColorRect = w.day_one.hud.marks
	w.sound.play("growl", w.player.global_position + Vector3(4, 1, 0))
	await _wait(6)
	_expect(marks.visible and marks.modulate.a > 0.9 and marks.marks.size() >= 1, "a growl in the story now has a mark")
	await _press(KEY_ESCAPE)
	m._again(true)
	await _wait(6)
	m = _menu()
	_expect(current_scene.day_one != null and m.now == m.NONE and not paused and Engine.time_scale == 1.0, "Restart the day goes straight into the day")
	await _press(KEY_ESCAPE)
	m._again(false)
	await _wait(6)
	m = _menu()
	_expect(m.now == m.TITLE and not current_scene.day_one, "Quit to title goes to the title")
	Save.clear()
	DirAccess.remove_absolute(Settings.FILE)
	if kept:
		FileAccess.open(Settings.FILE, FileAccess.WRITE).store_buffer(kept)
	print("failures: ", failures)
	quit(failures)
