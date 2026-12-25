extends SceneTree
## Plays Day 2 from leaving to the binoculars without a window, in parts that can run at the same time:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/crossing_check.gd -- walk    all the way over the white ice
##   ... -- camp    everything in the camp, and the end       ... -- ice    falling through, and dying
##   ... -- saves   saving and loading at every step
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

func _flat() -> Vector2:
	return Vector2(w.player.position.x, w.player.position.z)

func _ground(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, maxf(w.height(p.x, p.y), w.lake.TOP) + up, p.y)

## Runs along these points. Waits while a scene plays.
func _go(points: Array, near := 1.2) -> bool:
	for p: Vector2 in points:
		var n := 0
		while _flat().distance_to(p) > near:
			var free: bool = not d.busy
			_key(KEY_W, free)
			_key(KEY_SHIFT, free)
			if free:
				_look(_ground(p, 1.66))
				n += 1
			await physics_frame
			if n > 900 or d.over:
				print("stuck at ", w.player.position, " on the way to ", p)
				_key(KEY_W, false)
				_key(KEY_SHIFT, false)
				return false
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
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

func _listen() -> float:
	var n := 0
	while (d.lines or d.speaking or d.busy) and n < 30 * 90:
		await process_frame
		n += 1
	return n / 30.0

func _free() -> bool:
	return not w.player.held and not d.busy and absf(w.player.cam.fov - 62.0) < 0.1 and d.hud.black.modulate.a < 0.01 and w.player.cam.current and w.player.is_physics_processing()

func _start(step: int) -> void:
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await process_frame
	d = w.day_one
	d.lines.clear()
	d.hud.black.modulate.a = 0.0
	w.tomas.set_treated(true)
	if step:
		w.evening.dawn()
		d.two.begin()
		d.lay_bed()
		w.fire.lay(5)
		w.fire.fuel = 5.0
		w.fire.set_heat(0.9)
		w.player.position = w.at(3.4, 2.6, 0.05)
		d.step = d.FED

## A way from here to there on a grid of 2 m, round the trees, and over white ice only
func _way(from: Vector2, to: Vector2) -> Array:
	var g := AStarGrid2D.new()
	var area := Rect2i(-130, -440, 330, 460)
	g.region = area
	g.cell_size = Vector2(2, 2)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for j in range(area.position.y, area.end.y):
		for i in range(area.position.x, area.end.x):
			var p := Vector2(i, j) * 2.0
			var h: float = w.height(p.x, p.y)
			if h > 62.0 or (w.lake.thin(p.x, p.y) > w.lake.WHITE - 0.03 if h < 0.0 else w._slope(p.x, p.y) > 0.8):
				g.set_point_solid(Vector2i(i, j))
	for cell: Array in w.bases.cells.values():
		for tree: Array in cell:
			var c := Vector2i((Vector2(tree[0].origin.x, tree[0].origin.z) / 2.0).round())
			if area.has_point(c):
				g.set_point_solid(c)
	var out := []
	for p: Vector2i in g.get_id_path(_open(g, from), _open(g, to)):
		out.append(Vector2(p) * 2.0)
	return out

func _open(g: AStarGrid2D, p: Vector2) -> Vector2i:
	var c := Vector2i((p / 2.0).round())
	for r in 12:
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				if not g.is_point_solid(c + Vector2i(i, j)):
					return c + Vector2i(i, j)
	return c

func _run() -> void:
	var part: String = OS.get_cmdline_user_args()[0]
	print("part: ", part)
	await call("_" + part)
	print("failures: ", failures)
	quit(failures)

func _walk() -> void:
	await _start(1)
	_expect(d.places.goal() != null, "the strip leads to Tomas")
	var said: String = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(said.contains("leaving") and d.busy, "he tells Tomas that he is going (%s)" % said)
	var took := await _listen()
	_expect(d.step == d.ICE and _free(), "Tomas gives in after %.0f s" % took)
	_expect(not d.bed.visible and w.evening.height() > 18.0, "the blanket is hidden, and the sun is high (%.0f)" % w.evening.height())
	var path := _way(Vector2(6.0, 9.0), Vector2(322, -830))
	var on_ice := path.filter(func(p: Vector2) -> bool: return w.lake.is_ice(_ground(p))).size()
	_expect(on_ice > 150, "there is a way to the camp over the white ice (%d m, %d of them on it)" % [path.size() * 2, on_ice * 2])
	var straight := 0
	for i in 200:
		var p: Vector2 = Vector2(-60, -250).lerp(Vector2(340, -850), i / 199.0)
		straight += 1 if w.lake.is_ice(_ground(p)) and w.lake.thin(p.x, p.y) > 0.5 else 0
	_expect(straight > 20, "and thin ice in the straight way (%d of 200 points)" % straight)
	w.lake.broke.connect(func() -> void: print("it broke at ", w.player.position))
	w.player.position = w.at(6.0, 9.0, 0.05)
	var frames := Engine.get_process_frames()
	var ok := await _go(path, 1.6)
	_expect(ok and d.crossing.falls == 0, "he runs all the way, and the ice holds (%.0f s)" % ((Engine.get_process_frames() - frames) / 30.0))
	_expect(d.crossing.seen.has("fish") and d.step >= d.TENT, "halfway he misses the fish and sees the tent (step %d)" % d.step)
	await _listen()
	_expect(ok and d.step == d.CAMP and _free(), "he climbs to the camp")
	_expect(d.cold.warmth > 0.5 and d.cold.health > 0.9, "and the day has not frozen him (%.2f)" % d.cold.warmth)
	_expect(w.tomas.position.distance_to(w.player.position) > 800.0, "Tomas is far away")
	# not to the cave yet
	d.busy = false
	w.player.position = w.at(480, -900, 0.05)
	for i in 5:
		await physics_frame
	await _go([Vector2(470, -920)], 200.0)
	w.player.position = w.at(500, -930, 0.05)
	for i in 10:
		await physics_frame
	_expect(d.busy, "near the cave he turns back")
	await _listen()
	_expect(_free() and _flat().distance_to(Vector2(610, -970)) > 150.0, "and is further away again")

func _camp() -> void:
	await _start(1)
	d.crossing.begin()
	d.step = d.TENT
	w.evening.midday(0.1)
	var c: Node3D = d.crossing.camp
	w.player.position = c.spot(Vector2(-1.0, 3.0), 0.05)
	for i in 30:
		await physics_frame
	await _listen()
	_expect(d.step == d.CAMP, "he is in the camp")
	w.player.position = c.spot(c.GLASSES + Vector2(0.4, -1.2), 0.05)
	var said: String = await _use(c.glasses.position)
	_expect(said.contains("binoculars"), "the binoculars can be tried at once (%s)" % said)
	await _listen()
	_expect(d.step == d.CAMP and _free(), "but the story waits for the map and the scarf")
	for t: Array in [["ashes", c.ASHES + Vector2(-1.4, 0.9), c.spot(c.ASHES, 0.15)], ["cards", c.CARDS + Vector2(-1.1, 1.0), c.cards_at], ["ammo", c.BOXES + Vector2(1.3, 0.9), c.spot(c.BOXES + Vector2(0.12, 0.15), 0.15)],
			["beds", (func() -> Vector2: var q: Vector3 = c.tent.transform * Vector3(0.35, 0, 1.9); return Vector2(q.x, q.z) - c.CAMP).call(), c.beds[0]], ["scarf", c.HIDDEN + Vector2(-0.5, 1.4), c.spot(c.HIDDEN + Vector2(-0.12, 0.3), 0.15)], ["map", c.TABLE + Vector2(0.6, 0.9), c.paper.position]]:
		w.player.position = c.spot(t[1], 0.05)
		w.player.velocity = Vector3.ZERO
		for i in 4:
			await physics_frame
		said = await _use(t[2])
		var took := await _listen()
		_expect(d.crossing.seen.has(t[0]) and _free(), "%s: %s (%.0f s)" % [t[0], said.strip_edges(), took])
	_expect(d.places.found.has("flags") and not c.scarf.visible and not d.ration.hand.visible, "the flags are on his map, and the scarf is gone")
	for i in 10:
		await process_frame
	await _listen()
	_expect(d.step == d.GLASSES, "now the binoculars matter")
	w.player.position = c.spot(c.GLASSES + Vector2(0.4, -1.2), 0.05)
	said = await _use(c.glasses.position)
	for i in 60:
		await process_frame
	_expect(d.crossing.men.size() == 2 and d.hud.rings.visible and not w.player.cam.current, "two men stand at the wreck")
	await _listen()
	_expect(_free() and not d.hud.rings.visible and d.crossing.men.is_empty() and w.sound.hush == 0.0, "after the end the player is free")

func _ice() -> void:
	await _start(1)
	d.crossing.begin()
	d.step = d.ICE
	w.evening.midday(0.1)
	var l: Node3D = w.lake
	d.crossing.seen = {"ice": true, "fish": true}
	var thin := Vector3(0, l.TOP + 0.05, -530)
	_expect(l.thin(0, -530) > 0.8, "the middle is thin (%.2f)" % l.thin(0, -530))
	var times := []
	d.step = d.CAMP # no scene in the middle of this
	for how: String in ["stand", "walk", "run"]:
		w.player.position = thin
		l.strain = 0.0
		_key(KEY_W, how != "stand")
		_key(KEY_SHIFT, how == "run")
		var n := 0
		while l.strain < 0.95 and n < 60 * 40:
			w.player.position = Vector3(thin.x, w.player.position.y, thin.z)
			await physics_frame
			n += 1
		times.append(n / float(Engine.physics_ticks_per_second))
		_key(KEY_W, false)
		_key(KEY_SHIFT, false)
		l.strain = 0.0
	_expect(times[0] > 15.0 and times[1] > 5.0 and times[1] < 12.0 and times[2] < 4.0, "it holds %.0f s standing, %.0f walking and %.1f running" % times)
	_expect(w.sound.heard.has("groan") and w.sound.heard.has("ice_crack"), "it groans and cracks first")
	d.cold.warmth = 1.0
	w.player.position = thin
	l.strain = 1.0
	await process_frame
	await process_frame
	_expect(d.busy and d.crossing.falls == 1, "he falls through")
	var took := await _listen()
	var p: Vector3 = w.player.position
	_expect(_free() and l.thin(p.x, p.z) < l.WHITE and absf(p.y - l.TOP) < 0.1, "he climbs out on white ice after %.0f s" % took)
	_expect(d.cold.wet > 0.8 and d.cold.warmth <= 0.36 and d.cold.health < 0.9 and d.cold.health > 0.7, "soaked, cold and hurt (%.2f, %.2f)" % [d.cold.warmth, d.cold.health])
	var n := 0
	while d.cold.health > 0.0 and n < 30 * 400:
		d.cold._process(1.0 / 30.0)
		n += 1
	_expect(n > 30 * 150 and n < 30 * 260, "wet, he has %.0f s left" % (n / 30.0))
	d.cold.health = 0.8
	d.cold.warmth = 0.1
	d.cold.wet = 1.0
	w.player.position = d.crossing.camp.spot(d.crossing.camp.ASHES + Vector2(1.0, 0.2), 0.05)
	for i in 30 * 60:
		d.cold._process(1.0 / 30.0)
	_expect(d.cold.wet < 0.05 and d.cold.warmth > 0.8, "the warm ashes dry him (%.2f, %.2f)" % [d.cold.wet, d.cold.warmth])
	while d.busy or d.lines or d.speaking:
		await process_frame
	w.player.position = thin
	l.strain = 1.0
	for i in 30 * 6:
		await process_frame
	_expect(d.over and d.crossing.drowned, "the second time he drowns")
	_expect(d.hud.goal.text == "The lake took you" or d.over, "and the screen says so (%s)" % d.hud.goal.text)

func _saves() -> void:
	Save.file = "user://crossing_check.dat"
	Save.on = true
	Save.clear()
	await _start(1)
	Save.keep(d)
	d.crossing.begin()
	var goals := []
	for step: int in [d.ICE, d.TENT, d.GLASSES]:
		d.step = step
		var g: Variant = d.places.goal()
		goals.append(g != null and (g as Vector2).distance_to(w.CAMP) < (400.0 if step == d.ICE else 60.0))
	_expect(goals == [true, true, true], "the strip leads over the lake to the camp %s" % [goals])
	d.step = d.FED
	w.evening.midday(0.1)
	for step: String in ["ICE", "TENT", "CAMP", "GLASSES"]:
		var n: int = d.get_script().get_script_constant_map()[step]
		d.step = n
		if step == "ICE":
			w.player.position = w.at(3.0, 4.0, 0.05)
		else:
			w.player.position = Vector3(-190, w.lake.TOP + 0.05, -500)
			d.crossing.falls = 1
			d.crossing.hole = Vector3(-150, 0, -520)
			d.cold.wet = 0.6
		if step == "GLASSES":
			d.crossing.seen = {"map": true, "scarf": true}
			d.places.found["flags"] = true
		Save.keep(d)
		w.free()
		await _start(0)
		_expect(Save.restore(d), "%s: it loads" % step)
		d._process(0.0)
		await process_frame
		var c: Node = d.crossing
		_expect(d.step == n and c.camp != null and w.lake.on and not d.bed.visible and w.evening.morning and absf(w.evening.noon - 0.5) < 0.01, "%s: the camp is there, the bed is hidden and it is midday" % step)
		_expect(step == "ICE" or c.falls == 1 and d.cold.wet > 0.5 and absf(w.player.position.y - w.lake.TOP) < 0.15, "%s: he is as wet as he was, on the ice (%.2f)" % [step, w.player.position.y])
		_expect(c.camp.scarf.visible == (step != "GLASSES") and Save.where().begins_with("Day 2"), "%s: the scarf (%s)" % [step, Save.where()])
	Save.restart_day()
	w.free()
	await _start(0)
	_expect(Save.restore(d) and d.step == d.ICE and _flat().distance_to(Vector2(3, 4)) < 0.5 and d.crossing.falls == 0, "dying leads back to when he left")
	Save.clear()
	Save.on = false
