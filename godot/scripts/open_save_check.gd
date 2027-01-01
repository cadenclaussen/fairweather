extends SceneTree
## Checks that the open day is remembered after it is closed (scripts/open_save.gd): tools/open_save_check.sh runs this twice, as two separate
## games. The first does a lot and is closed, the second goes on from there, and then starts over. It uses a file of its own, never the player's.
const Save := preload("res://scripts/open_save.gd")
const AT := Vector2(30.0, 14.0)
const BEAR := Vector3(46.0, 0.0, 20.0)
var failures := 0
var w: Node3D

func _initialize() -> void:
	Save.file = "user://open_save_check.dat"
	_run(OS.get_cmdline_user_args().has("second"))

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(2)

func _start() -> void:
	w = current_scene
	while not w.ready_:
		await process_frame
	await _wait(10)

func _run(second: bool) -> void:
	if not second and FileAccess.file_exists(Save.file):
		DirAccess.remove_absolute(Save.file)
	var story := FileAccess.get_modified_time("user://save.dat")
	change_scene_to_file("res://scenes/open_day.tscn")
	await _wait(3)
	await _start()
	if second:
		await _second()
	else:
		await _first()
	_expect(FileAccess.get_modified_time("user://save.dat") == story, "the save of Days 1 and 2 is not touched")
	print("all well" if not failures else "%d WRONG" % failures)
	quit(mini(failures, 1))

func _first() -> void:
	var b: Node3D = w.built
	var p: CharacterBody3D = w.player
	_expect(w.furs == 0 and b.had.is_empty() and w.fireside.talk.bottle.visible, "without a save the day begins at its beginning")
	p.position = w.at(AT.x, AT.y, 0.05)
	p.rotation.y = 1.0
	p.cam.rotation.x = -0.2
	p.breath = 0.6
	w.places.plant(Vector2(10, 20), 3)
	# what he has done
	b.had = {"knife": true, "radio": true, "heard": {"hill": true}, "names": {0: true}, "letter": true, "proof": true, "ate": true, "chatted": {"cabin": true}, "been": ["cabin", "tower"]}
	for t: Node3D in b.cabin.takes:
		if t.name_ in ["knife", "peaches"]:
			t.state = t.GONE
			t.thing.hide()
	w.fall.take.state = w.fall.take.GONE # the bridge has used it up since
	b.bridge.whole = true
	b.tower.climb.was_broken()
	b.signals.resume(1, 300.0)
	var board: Node = b.graves.names.snows[0]
	for i in 900:
		board.high[2000 + i] = 0.0
	board.removed = 1.0
	board.changed = true
	for i in 60:
		board._drop(Vector3(randf_range(-0.2, 0.2), -0.03, 0.01), Vector2(0.3, 0), randf_range(0.008, 0.022))
	w.fireside.meal.lay_empty(Transform3D(Basis.IDENTITY, w.at(12.0, 10.0)))
	var s: Node3D = b.cabin.stove
	Save._restore_stove(s, {"burns": true, "fuel": 1.5, "heat": 0.7, "empty": false})
	w.furs = 2
	w.cold.coat = w.cold.through(2)
	w.evening.show_at(0.5)
	w.evening.hold = 0.5
	w.evening.morning = false
	# a bear dies beside him
	w.new_bear()
	w.bear.position = w.at(BEAR.x, BEAR.z)
	await _wait(5)
	w.bear.hurts = 2
	w.bear.cuts[0] = Vector4(10, 80, 40, 1)
	w.bear._die()
	await _wait(2)
	_expect(not w.can_save(), "it is not saved while the bear falls")
	while w.bear.beast.fallen < 1.0:
		await process_frame
	w.bear.set_meta("skinned", true)
	w.bear.skin_it()
	p.held = true
	await _wait(2)
	_expect(not w.can_save(), "nor in a scene")
	# a long day's footprints
	for i in 30000:
		w.tracks.step(Vector2(100.0 + fmod(i * 0.7, 300.0), -900.0 - (i / 430) * 1.3), 0.4, 1.0)
	w.tracks.paw(Vector2(35, 14), 0.3, 1.14, true)
	w.cold.warmth = 0.55
	w.cold.health = 0.62
	w.cold.wet = 0.4
	p.held = false
	w.hud.kept_left = 0.0
	await _wait(60)
	_expect(FileAccess.file_exists(Save.file) and w.hud.kept_left > 0.0, "it is saved by itself, and the screen says so")
	var began := Time.get_ticks_usec()
	Save.keep(w)
	var took := (Time.get_ticks_usec() - began) / 1000.0
	_expect(took < 8.0, "saving takes %.1f ms, with %d footprints (%d KB)" % [took, 30000, FileAccess.get_file_as_bytes(Save.file).size() / 1024])
	w.cold.warmth = 0.5
	var c := FileAccess.open("user://open_save_check.txt", FileAccess.WRITE) # what it was, for the second
	c.store_var({"at": p.position, "prints": w.tracks.prints.size(), "bear": w.bear.global_position, "turn": w.bear.rotation.y, "paw": w.tracks.prints[Vector2i(7, 2)][-1], "fall": w.bear.beast.falls, "warmth": w.cold.warmth, "wet": w.cold.wet})
	c.close()
	w._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

## Pictures of what came back, into shots/saved_*.png. Needs a window.
func _look() -> void:
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 50.0
	w.player.set_physics_process(false)
	w.words.hide()
	var b: Node3D = w.built
	var talk: Node3D = w.fireside.talk
	var board: Node3D = b.graves.names.snows[0]
	var middle: Vector3 = w.bear.middle()
	var tin: Vector3 = w.fireside.meal.tin.global_position
	for q: Array in [["case", talk.to_global(Vector3(-0.1, 1.15, 1.35)), talk.to_global(Vector3(-0.5, 0.45, 0.42))], ["bear", middle + Vector3(2.2, 1.9, 2.2), middle], ["tin", tin + Vector3(0.3, 0.45, 0.45), tin],
		["stove", b.cabin.stove.to_global(b.cabin.stove.front + Vector3(-0.5, 0.7, -1.7)), b.cabin.stove.to_global(b.cabin.stove.front)], ["name", board.to_global(Vector3(0.1, 0.35, 1.1)), board.to_global(Vector3(0, -0.15, 0))],
		["fire", b.signals.pyres[1].to_global(Vector3(3, 3, 12)), b.signals.pyres[1].to_global(Vector3(0, 2, 0))], ["rung", b.tower.climb.to_global(b.tower.climb.rung(b.tower.climb.WEAK) + b.tower.climb.back * 2.0), b.tower.climb.to_global(b.tower.climb.rung(b.tower.climb.WEAK))]]:
		w.player.position = Vector3(q[1].x, q[1].y - 1.0, q[1].z)
		w.bases.update_around(q[1])
		cam.look_at_from_position(q[1], q[2])
		cam.make_current()
		await _wait(50)
		root.get_texture().get_image().save_png("res://shots/saved_%s.png" % q[0])
	w.player.cam.make_current()
	cam.queue_free()
	w.player.position = w.at(AT.x, AT.y, 0.05)
	w.player.set_physics_process(true)
	await _wait(20)

func _second() -> void:
	var was: Dictionary = FileAccess.open("user://open_save_check.txt", FileAccess.READ).get_var()
	var b: Node3D = w.built
	var p: CharacterBody3D = w.player
	_expect(p.position.distance_to(was.at) < 0.1 and absf(p.rotation.y - 1.0) < 0.01 and absf(p.cam.rotation.x + 0.2) < 0.01 and not p.held and p.is_on_floor(), "he stands where he stood, and can walk")
	_expect(absf(w.cold.warmth - was.warmth) < 0.02 and absf(w.cold.wet - was.wet) < 0.02 and absf(w.cold.health - 0.62) < 0.01, "as warm, as wet and as hurt")
	_expect(w.furs == 2 and is_equal_approx(w.cold.coat, w.cold.through(2)) and preload("res://scripts/pelt.gd").worn, "he wears two furs")
	_expect(b.had.size() == 10 and b.had.names.has(0) and b.had.heard.has("hill") and b.had.chatted.has("cabin"), "he has all he had, and has done what he did")
	_expect(absf(w.evening.now - 0.5) < 0.01 and not w.evening.morning, "it is as late as it was")
	_expect(b.bridge.whole and b.bridge.coil.visible and b.tower.climb.broke > 1.5 and not b.tower.climb.weak[1].visible, "the bridge is mended, and the rung is broken")
	for t: Node3D in b.cabin.takes + [w.fall.take]:
		_expect((t.state == t.GONE) == (t.name_ != "pick") and t.thing.visible == (t.name_ == "pick"), "%s: %s" % [t.name_, "gone" if t.state == t.GONE else "there"])
	_expect(b.cabin.stove.state == b.cabin.stove.BURNS and b.cabin.stove.fire.heat > 0.5 and b.cabin.stove.fire.fuel > 1.0, "the stove burns")
	_expect(b.signals.burning() == 1 and b.signals.pyres[1].age > 299.0 and b.signals.pyres[0].age < 0.0 and b.signals.answered.has(1) and b.signals.flare_t < 0.0, "one signal fire burns, and nobody answers it again")
	var board: Node = b.graves.names.snows[0]
	_expect(board.high[2400] == 0.0 and board.high[1000] > 0.0 and b.graves.names.snows[1].high[2400] > 0.0, "the snow is off one name only")
	var talk: Node3D = w.fireside.talk
	_expect(talk.bottle.visible and talk.bottle.full > 0.5 and talk.page.visible and talk.page.transform.is_equal_approx(talk.kept), "the water and the note are in Ines's case")
	_expect(not w.fireside.lend.radio.visible, "Tomas's radio is not beside him")
	var tin: Node3D = w.fireside.meal.tin
	_expect(tin.global_position.distance_to(w.at(12.0, 10.0)) < 0.01 and tin.full == 0.0 and tin.open > 1.5, "the empty tin stands in the snow")
	_expect(w.bear.state == w.bear.DEAD and w.bear.has_meta("skinned") and w.bear.global_position.distance_to(was.bear) < 0.05 and w.bear.beast.falls == was.fall and w.bear.hurts == 2 and absf(angle_difference(w.bear.rotation.y, was.turn)) < 0.01, "the dead bear lies where it fell, without its fur")
	_expect(w.old.state != w.old.DEAD and w.old.naps(), "the old bear sleeps")
	_expect(w.tracks.prints.size() == was.prints and w.tracks.prints[Vector2i(7, 2)][-1].size() == 6 and absf(w.tracks.prints[Vector2i(7, 2)][-1][2] - was.paw[2]) < 0.001 and w.tracks.drawn.has(Vector2i(7, 2)), "every footprint is there, and drawn")
	_expect(w.places.marks.size() == 1 and w.places.marks[0] == Vector3(10, 20, 3), "and his mark on the map")
	if OS.get_cmdline_user_args().has("look"):
		await _look()
	# and it goes on from here
	w.tracks.step(Vector2(31, 14), 0.2, 1.0)
	b.had["pick"] = true
	w.hud.kept_left = 0.0
	await _wait(60)
	_expect(w.hud.kept_left > 0.0 and Save.read().had.has("pick"), "it goes on saving")
	await _press(KEY_BACKSPACE)
	_expect(w.words.text.begins_with("Backspace again"), "Backspace asks first")
	await _press(KEY_BACKSPACE)
	await _wait(5)
	await _start()
	_expect(w.built.had.is_empty() and w.furs == 0 and not w.built.bridge.whole and not preload("res://scripts/pelt.gd").worn and w.fireside.talk.bottle.full == 0.0, "and the second time the day starts over")
