extends SceneTree
## Plays the morning of Day 2, the snare and the hare, by walking and pressing keys, without a window:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/day_two_check.gd
## With `-- saves` it instead saves and loads the game at every step of it, and with `-- knife` it tries the knife he then has.
const Save := preload("res://scripts/save.gd")
var failures := 0
var w: Node3D
var d: Node

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _key(k: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = on
	Input.parse_input_event(e)

func _look(at: Vector3) -> void:
	var to: Vector3 = at - w.player.cam.global_position
	w.player.rotation.y = atan2(-to.x, -to.z)
	w.player.cam.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())

func _walk(points: Array) -> bool:
	_key(KEY_W, true)
	for p: Vector2 in points:
		var n := 0
		while Vector2(w.player.position.x, w.player.position.z).distance_to(p) > 0.7:
			_look(w.at(p.x, p.y, 1.66))
			await physics_frame
			n += 1
			if n > 700:
				print("stuck at ", w.player.position, " on the way to ", p)
				_key(KEY_W, false)
				return false
	_key(KEY_W, false)
	return true

func _use(at: Vector3) -> String:
	_look(at)
	for i in 4:
		await process_frame
	var label: String = d.hud.prompt.text
	_key(KEY_E, true)
	await process_frame
	_key(KEY_E, false)
	await process_frame
	return label

## Waits until nobody speaks and no scene plays. How long it took, in seconds.
func _listen() -> float:
	var n := 0
	while (d.lines or d.speaking or d.busy) and n < 30 * 90:
		await process_frame
		n += 1
	return n / 30.0

func _free() -> bool:
	return not w.player.held and not d.busy and absf(w.player.cam.fov - 62.0) < 0.1 and d.hud.black.modulate.a < 0.01

func _tomas() -> Vector3:
	return w.tomas.global_position + Vector3.UP * 0.9

func _start(step: int) -> void:
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await process_frame
	d = w.day_one
	d.lines.clear()
	d.hud.black.modulate.a = 0.0
	w.tomas.set_treated(true)
	w.fire.lay(5)
	w.fire.fuel = 5.0
	w.fire.set_heat(1.0)
	w.fire.burning = true
	w.player.position = w.at(5.4, 2.4, 0.03)
	d.step = step

func _run() -> void:
	if OS.get_cmdline_user_args().has("saves"):
		await _saves()
	elif OS.get_cmdline_user_args().has("knife"):
		await _knife()
	else:
		await _play()
		var silent := ["step_snow", "wire", "cloth", "rustle", "knife", "cut", "wood", "branch", "thud", "chew"].filter(func(n: String) -> bool: return not w.sound.heard.has(n))
		_expect(silent.is_empty() and w.sound.hush == 0.0, "everything he does is heard %s" % [silent])
	print("failures: ", failures)
	quit(failures)

func _play() -> void:
	await _start(6)
	_expect(w.wreck.line.cable.bare.is_visible_in_tree(), "the copper is there on Day 1 already")
	d.step = d.SLEEP
	d.lay_bed()
	d._sleep()
	await _listen()
	_expect(d.step == d.MORNING and d.two.tracks != null, "he wakes on Day 2, and there are tracks in the frost")
	var trunks := []
	for cell: Array in w.bases.cells.values():
		for t: Array in cell:
			trunks.append(t[0].origin)
	var near := INF
	for p: Vector3 in d.two.tracks.prints:
		for t: Vector3 in trunks:
			near = minf(near, Vector2(p.x - t.x, p.z - t.z).length())
	_expect(near > 0.5, "no track runs through a tree (%.2f m)" % near)
	var hit := 0
	for p: Vector3 in d.two.tracks.prints:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 0.5)
		q.exclude = [w.player.get_rid()]
		var got: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(q)
		hit += 0 if got and absf(got.position.y - p.y) < 0.08 else 1
	_expect(hit == 0, "or a rock (%d prints covered)" % hit)
	await _walk([Vector2(4.8, 3.2), Vector2(3.0, 2.2)])
	var said: String = await _use(_tomas())
	_expect(said.contains("Talk") and d.step == d.WIRE, "Tomas asks for wire (%s)" % said)
	await _listen()
	_expect(await _walk([Vector2(4.6, 3.4), Vector2(-1.5, 3.6), Vector2(-5.2, 1.0)]), "the torn end can be reached")
	said = await _use(d.two.snare.loose.global_position + Vector3.DOWN * 0.12)
	_expect(said.contains("Pull out the copper wire") and d.step == d.LEARN and not d.two.snare.loose.visible and w.wreck.line.cable.is_visible_in_tree(), "E takes the wire (%s)" % said)
	await _listen()
	await _walk([Vector2(-1.5, 3.6), Vector2(4.6, 3.4), Vector2(3.0, 2.2)])
	await _listen() # he may be calling out about the fire
	said = await _use(_tomas())
	_expect(said.contains("Show him the wire") and d.busy, "E shows him the wire (%s)" % said)
	var took := await _listen()
	_expect(d.step == d.TRACKS and _free() and not d.ration.hand.visible, "he learns how, and control comes back after %.1f s" % took)
	_expect(await _walk([Vector2(4.6, 3.4), Vector2(9.5, 3.8), Vector2(9.6, -1.5), Vector2(10.0, -9.0), Vector2(11.6, -10.6)]), "the tracks can be reached")
	await process_frame
	_expect(d.step == d.FOLLOW and d.two.goal() == null, "he notices them, and they show the way")
	var run: Array = d.two.tracks.PATH.slice(1, 6)
	_expect(await _walk(run), "they can be followed")
	await _walk([Vector2(19.3, 2.4)])
	said = await _use(d.two.snare.gap())
	_expect(said.contains("Set the snare") and d.busy, "E sets the snare in the gap (%s)" % said)
	took = await _listen()
	_expect(d.step == d.WAIT and _free() and d.two.snare.trap.visible and not d.two.snare.hare, "it is set, and control comes back after %.1f s" % took)
	said = await _use(d.two.snare.gap())
	_expect(said == "Leave it alone for now" and d.step == d.WAIT and not d.busy, "it cannot be used yet (%s)" % said)
	await _walk([Vector2(20.2, 0.6), Vector2(18.9, -6.0), Vector2(16.2, -8.6), Vector2(13.6, -10.9), Vector2(10.0, -9.0), Vector2(9.6, -1.5), Vector2(9.5, 3.8), Vector2(4.6, 3.4), Vector2(3.0, 2.2)])
	for i in 30 * 12:
		if d.busy:
			break
		await process_frame
	_expect(d.busy, "he sits down with Tomas by himself after a while")
	took = await _listen()
	_expect(d.step == d.CHECK and _free() and is_equal_approx(w.evening.now, d.two.LATER), "an hour passes, and control comes back after %.1f s" % took)
	_expect(d.two.snare.hare.is_visible_in_tree() and d.two.snare.hare.alive, "the first snare has caught a hare")
	await _walk([Vector2(4.6, 3.4), Vector2(9.5, 3.8), Vector2(9.6, -1.5), Vector2(10.0, -9.0), Vector2(13.6, -10.9), Vector2(16.2, -8.6), Vector2(18.9, -6.0), Vector2(20.2, 0.6), Vector2(19.3, 2.4)])
	said = await _use(d.two.snare.gap())
	_expect(said.contains("Use your knife") and d.busy, "he kneels beside it (%s)" % said)
	var waited := 0
	while not d.asked and waited < 30 * 30:
		await process_frame
		waited += 1
	for i in 60:
		await process_frame
	_expect(d.asked == "Use the knife" and d.two.snare.hare.dying < 0.0 and d.hud.prompt.text.contains("Use the knife"), "nothing happens until E is pressed")
	_key(KEY_E, true)
	await process_frame
	_key(KEY_E, false)
	for i in 45:
		await process_frame
	_expect(d.two.snare.hare.dying > 0.5 and d.two.kill.holding.visible and d.two.kill.cutting.visible, "then he does it, with both hands")
	took = await _listen()
	_expect(d.step == d.COOK and _free() and not d.two.snare.hare.visible and d.ration.hand.visible, "he takes the hare, and control comes back after %.1f s" % took)
	_expect(d.two.snare.bled == 1.0 and w.ground_mat.get_shader_parameter("blood") == 1.0, "the blood stays in the frost")
	await d._take_branch(w.wood.lying[1])
	await process_frame
	await process_frame
	_expect(d.two.hare_at == "belt" and not d.ration.hand.visible and w.wood.load_of.visible and w.wood.carried == 1, "with the first branch the hare goes on his belt")
	w.wood.carry(0)
	for i in 10:
		await process_frame
	_expect(not d.ration.hand.visible, "and it does not come back by itself")
	await _walk([Vector2(20.2, 0.6), Vector2(18.9, -6.0), Vector2(16.2, -8.6), Vector2(13.6, -10.9), Vector2(10.0, -9.0), Vector2(9.6, -1.5), Vector2(9.5, 3.8), Vector2(6.0, 3.6), Vector2(5.0, 1.4)])
	w.fire.burn_to(0.3)
	await _listen()
	said = await _use(w.fire.global_position + Vector3.UP * 0.3)
	_expect(said == "The fire needs 3 more branches before you can cook" and d.step == d.COOK and not d.busy, "it cannot be cooked on a low fire (%s)" % said)
	w.fire.set_heat(1.0) # still high flames, but hardly any wood
	_expect(not d.two.can_cook(), "nor on high flames with no wood under them")
	w.wood.carry(3)
	w.fire.set_heat(0.4)
	d.warned = 0
	d.quiet = 0.0
	d._watch_fire(0.0)
	_expect(d.lines.any(func(l: Array) -> bool: return "low" in l[1]), "Tomas says that the fire is low")
	said = await _use(w.fire.global_position + Vector3.UP * 0.3)
	_expect(said.contains("Put wood on") and d.lines.is_empty(), "wood can be put on, and he says no more of it (%s)" % said)
	_expect(d._fire_label() != "Cook the hare", "it cannot be cooked while the wood is still in his hands")
	while d.busy:
		await process_frame
	_expect(d.two.hare_at == "laid" and d.two.snare.rest.is_visible_in_tree() and w.wood.carried == 0 and not w.player.held, "and he lays the hare down by the fire")
	w.wood.carry(1)
	w.fire.fuel += 1.0
	_expect(d._fire_label() == "Put wood on the fire", "wood in his hands goes on first")
	w.wood.carry(0)
	w.fire.fuel -= 1.0
	for i in 30 * 15:
		await process_frame
	d.cold.health = 0.3
	said = await _use(w.fire.global_position + Vector3.UP * 0.3)
	_expect(said.contains("Cook the hare") and d.busy, "and then it can (%s, heat %.2f)" % [said, w.fire.heat])
	took = await _listen()
	_expect(d.step == d.FED and _free() and not d.ration.hand.visible and d.two.snare.meat.is_empty(), "they eat, and control comes back after %.1f s" % took)
	for i in 30 * 9:
		await process_frame
	_expect(d.cold.health > 0.99, "and all his health comes back (%.2f)" % d.cold.health)
	said = await _use(w.fire.global_position + Vector3.UP * 0.3)
	_expect(not said.contains("Cook"), "it is eaten only once (%s)" % said)
	said = await _use(_tomas())
	_expect(d.step == d.FED, "Tomas can still be talked to (%s)" % said)

## Saves at each step, and loads it into a new game
func _saves() -> void:
	Save.file = "user://day_two_check.dat"
	Save.on = true
	Save.clear()
	await _start(6)
	w.evening.dawn()
	d.two.begin()
	for step: String in ["MORNING", "WIRE", "LEARN", "TRACKS", "FOLLOW", "WAIT", "CHECK", "COOK", "FED"]:
		var n: int = d.get(step) if d.get(step) != null else d.get_script().get_script_constant_map()[step]
		d.step = n
		Save.keep(d)
		w.free()
		await _start(0)
		_expect(Save.restore(d), "%s: it loads" % step)
		d._process(0.0)
		await process_frame
		var s: Node3D = d.two.snare
		var right: bool = d.step == n and w.evening.morning and s.loose.visible == (n <= d.WIRE) and s.trap.visible == (n >= d.WAIT)
		right = right and (s.hare != null and s.hare.visible) == (n == d.CHECK) and d.ration.hand.visible == (n == d.COOK)
		_expect(right, "%s: the wire, the snare, the hare and his hand are as they were" % step)
	for where: String in ["belt", "laid"]:
		d.step = d.COOK
		d.two.hare_at = where
		Save.keep(d)
		w.free()
		await _start(0)
		Save.restore(d)
		d._process(0.0)
		await process_frame
		await process_frame
		var laid: Node3D = d.two.snare.rest
		_expect(d.two.hare_at == where and not d.ration.hand.visible and (laid != null and laid.visible) == (where == "laid") and d.two.snare.bled == 1.0, "COOK: the hare is still where he put it (%s)" % where)
	Save.restart_day()
	w.free()
	await _start(0)
	_expect(Save.restore(d) and d.step == d.MORNING, "dying goes back to that morning, from the last step too")
	Save.clear()
	Save.on = false

func _click() -> void:
	for on: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = on
		Input.parse_input_event(e)
	for i in 3:
		await process_frame

func _wait(seconds: float) -> void:
	for i in roundi(seconds * 30):
		await process_frame

## The knife, which he has from the hare onwards
func _knife() -> void:
	await _start(0)
	d.step = d.CHECK
	d.two.begin()
	await _click()
	await _wait(1.0)
	_expect(not d.knife.out and d.knife.swings == 0, "before the hare a click does nothing")
	d.step = d.COOK
	d.two._carry()
	d.hud.goal_left = 0.0
	await _wait(0.2)
	_expect(d.hud.goal.text.contains("knife"), "the game says which button it is (%s)" % d.hud.goal.text)
	await _click()
	await _listen()
	_expect(d.two.hare_at == "belt" and not d.ration.hand.visible, "the hare goes on his belt first")
	await _wait(1.0)
	_expect(d.knife.swings == 1 and d.knife.out and d.knife.hand.visible, "and he draws the knife and slashes")
	d._take_branch(w.wood.lying[0])
	await _wait(0.2)
	_expect(w.wood.carried == 1 and not d.knife.out and not d.knife.hand.visible, "picking up a branch puts it away")
	await _click()
	await _wait(0.8)
	_expect(w.wood.carried == 0 and d.knife.out, "slashing drops the branch")
	w.player._roll()
	await _wait(0.3)
	_expect(not d.knife.hand.visible, "it is out of sight in a roll")
	await _wait(1.2)
	_expect(d.knife.hand.visible, "and back after it")
	d.busy = true
	await _wait(0.2)
	await _click()
	_expect(not d.knife.out and d.knife.swings == 2, "a scene puts it away, and a click does nothing in it")
	d.busy = false
	d.step = d.CAMP
	await _click()
	await _wait(0.8)
	_expect(d.knife.out, "he still has it at the camp")
	await _wait(9.0)
	_expect(not d.knife.out and not d.knife.hand.visible, "left alone, he puts it away")
