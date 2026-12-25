extends SceneTree
## Checks that the game is remembered after it is closed: tools/save_check.sh runs this twice, as two separate games.
## The first plays a little, the second presses Continue. It uses a file of its own, never the player's save.
const Save := preload("res://scripts/save.gd")
var failures := 0

func _initialize() -> void:
	Save.file = "user://save_check.dat"
	_run(OS.get_cmdline_user_args().has("second"))

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _open() -> Node:
	change_scene_to_file("res://scenes/wreck_day.tscn")
	await _wait(4)
	return _menu()

## A new game begins with Wren coming round
func _awake(d: Node) -> void:
	while d.busy:
		await process_frame

func _menu() -> Node:
	for c in current_scene.get_children():
		if c.get_script() == load("res://scripts/menu.gd"):
			return c
	return null

func _words(m: Node) -> Array:
	return m.pages[m.TITLE].find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)

func _run(second: bool) -> void:
	if not second and FileAccess.file_exists(Save.file):
		DirAccess.remove_absolute(Save.file)
	var m: Node = await _open()
	var w: Node3D = current_scene
	if second:
		_expect(_words(m) == ["Continue", "New game", "Settings", "Quit"], "after closing the game the title has Continue")
		_expect(Save.where().begins_with("Day 1: Build up the fire, then sleep"), "and says where it goes on (%s)" % Save.where())
		await _wait(70)
		await m._start()
		await _wait(3)
		var d: Node = w.day_one
		_expect(d.step == d.SLEEP and d.hud.goal.text == d.GOALS[d.SLEEP], "the story is where it was")
		_expect(w.player.position.distance_to(w.at(7.0, 3.0)) < 0.3 and absf(w.player.rotation.y - 1.0) < 0.01, "he stands where he stood")
		_expect(absf(w.fire.fuel - 3.0) < 0.2 and w.fire.heat > 0.8 and w.fire.burning, "the fire burns with the wood it had (%.2f)" % w.fire.fuel)
		_expect(absf(w.evening.now - 0.95) < 0.02 and w.evening.after_dark.visible, "it is as late as it was")
		_expect(w.wood.carried == 2 and not w.wood.lying[1].visible and not w.wood.lying[2].visible, "he has the branches he carried")
		_expect(absf(d.cold.warmth - 0.6) < 0.03 and absf(d.cold.health - 0.7) < 0.01, "he is as cold and as hurt as he was")
		_expect(d.bed != null and d.radio != null and not d.ration.bar.visible and w.kit.visible, "the blanket, the radio and the kit are there, and the ration bar is gone")
		var splint: Node3D = w.tomas.find_child("stick1", true, false)
		_expect(splint.visible and not w.player.held and not d.busy, "Tomas is bandaged, and the player has control")
		# the morning of Day 2, then dying
		d.cold.health = 1.0
		w.evening.dawn()
		w.fire.burn_to(0.5)
		d.step = d.MORNING
		await _wait(3)
		w.player.position = w.at(10.0, 6.0, 0.05)
		await _wait(300)
		d.cold.warmth = 0.0
		d.cold.health = 0.0
		await _wait(420)
		w = current_scene
		d = w.day_one
		_expect(d != null and d.step == d.MORNING and w.evening.morning and d.cold.health > 0.9 and w.player.position.distance_to(w.at(7.0, 3.0)) < 0.5, "dying on Day 2 goes back to that morning")
		# dying on Day 1
		_menu()._again(false)
		await _wait(4)
		m = _menu()
		await _wait(70)
		await m._new_game()
		await _wait(5)
		d = current_scene.day_one
		await _awake(d)
		_expect(d.step == d.FIND_TOMAS, "New game starts from the beginning")
		d.step = d.GATHER
		await _wait(5)
		_expect(Save.read().now.step == "GATHER", "and is saved as the story goes on")
		_expect(d.hud.kept_left > 0.0, "and the screen says so")
		# between the saves every few seconds
		var where: Vector3 = current_scene.at(9.0, 5.0, 0.05)
		d.lines.clear()
		d.speaking = false
		await _wait(5)
		d.save_wait = 1000.0
		d.player.position = where
		d.say("Wren", "Hm.")
		await _wait(120)
		_expect(Save.read().now.at.distance_to(where) < 0.5, "it saves after they have talked")
		d.player.position = current_scene.at(7.0, 3.0, 0.05)
		await _wait(10)
		_menu()._pause()
		_menu()._resume()
		_expect(Save.read().now.at.distance_to(d.player.position) < 0.1, "it saves when the game is paused")
		d.player.position = where
		await _wait(10)
		d.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		_expect(Save.read().now.at.distance_to(d.player.position) < 0.1, "it saves when the window is closed")
		d.cold.health = 0.0
		await _wait(420)
		_expect(current_scene.day_one.step == 0, "dying on Day 1 starts the day again")
		FileAccess.open(Save.file, FileAccess.WRITE).store_string("not a saved game")
		_expect(not Save.exists(), "a broken save is ignored")
		Save.clear()
	else:
		_expect(_words(m) == ["New game", "Settings", "Quit"], "with no save there is no Continue")
		await _wait(70)
		await m._new_game()
		var d: Node = w.day_one
		await _awake(d)
		await _wait(150)
		w.evening.show_at(0.95)
		w.evening.hold = 1.0
		w.fire.lay(3)
		w.fire.fuel = 3.0
		w.fire.burning = true
		w.fire.set_heat(0.95)
		w.wood.take(w.wood.lying[1])
		w.wood.take(w.wood.lying[2])
		d.ration.bar.visible = false
		d.cold.warmth = 0.6
		d.cold.health = 0.7
		w.player.position = w.at(7.0, 3.0, 0.03)
		w.player.rotation.y = 1.0
		await _wait(10)
		d.step = d.SLEEP
		await _wait(5)
		_expect(FileAccess.file_exists(Save.file), "the game saves by itself")
	print("failures: ", failures)
	quit(failures)
