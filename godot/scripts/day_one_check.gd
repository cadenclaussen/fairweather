extends SceneTree
## Plays Day 1 as far as it is built, by walking and pressing keys, without a window:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/day_one_check.gd
var failures := 0
var early := [] # headings that came while somebody was still talking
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
			if n > 900:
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

func _listen() -> void:
	while d.lines or d.speaking or d.busy:
		await process_frame

## Walks to the nearest branches and picks them up, always setting out from open ground by the fire
func _gather() -> void:
	var home := Vector2(5.4, 1.6)
	var tried := {}
	while w.wood.carried < 5 and tried.size() < w.wood.lying.size():
		var best: MeshInstance3D
		for b: MeshInstance3D in w.wood.lying:
			if b.visible and not tried.has(b) and (not best or b.position.distance_to(w.player.position) < best.position.distance_to(w.player.position)):
				best = b
		tried[best] = true
		var at: Vector3 = w.wood.where(best)
		_key(KEY_W, true)
		for i in 450:
			if Vector2(at.x - w.player.position.x, at.z - w.player.position.z).length() < 1.5:
				break
			_look(at + Vector3.UP * 1.6)
			await physics_frame
		_key(KEY_W, false)
		var had: int = w.wood.carried
		var said: String = await _use(at)
		print("      branch at %.0f, %.0f, %.0f m from the fire: %s" % [at.x, at.z, at.distance_to(w.fire.position), "taken" if w.wood.carried > had else "not reached from %.1f m (%s)" % [at.distance_to(w.player.position), said]])
		if w.player.position.x < 2.0 and w.player.position.z < 3.0: # round the wreck, not through it
			await _walk([Vector2(-5.0, 4.5)] if w.player.position.x < -4.0 else [])
		await _listen()
	_expect(w.wood.carried == 5 and d.step == d.LIGHT, "five branches can be gathered")
	_expect(w.wood.sticks.all(func(s: Node3D) -> bool: return s.is_visible_in_tree()), "and are seen in his arms")
	if not await _walk([Vector2(4.6, 3.4), home]):
		failures += 1

## Tomas asks for fuel, Wren finds the cut line, and they call for help
func _radio() -> void:
	await _listen()
	for i in 5:
		await process_frame
	_expect(d.hud.goal.text == "Stay by the fire with Tomas" and d.places.goal() != null, "he is told to stay by the fire (%s)" % d.hud.goal.text)
	var here: Vector3 = w.player.position
	w.player.position = w.at(5.0, 24.0, 0.1)
	var called := ""
	for i in 30 * 30:
		await process_frame
		if d.speaking and d.saying[1] in d.COME:
			called = d.saying[1]
			break
	_expect(called != "" and d.step == d.WARM, "if he wanders off, Tomas calls him to the fire (%s)" % called)
	w.wood.carry(2)
	w.player._roll()
	_expect(w.player.rolling == 0.0, "with branches in his arms he cannot roll")
	w.wood.carry(0)
	w.player.position = here
	w.player.velocity = Vector3.ZERO
	await _until(d.FUEL)
	_expect(d.step == d.FUEL, "Tomas asks him to look for fuel")
	await _listen()
	_expect(await _walk([Vector2(4.6, 3.4), Vector2(-1.5, 3.6), Vector2(-5.2, 1.6)]), "the torn end can be reached")
	var said: String = await _use(w.wreck.line.cut())
	_expect(said.contains("Look for fuel") and d.busy, "E looks for fuel (%s)" % said)
	await _listen()
	_expect(d.step == d.TELL and not w.player.held and absf(w.player.cam.fov - 62.0) < 0.1, "he finds the cut, and control comes back")
	_expect(await _walk([Vector2(-1.5, 3.6), Vector2(4.6, 3.4), Vector2(3.0, 2.2)]), "and back to Tomas")
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(said.contains("Tell him"), "E tells him (%s)" % said)
	await _listen()
	_expect(d.step == d.RADIO and not w.player.held, "he has a radio")
	w.evening._process(3600.0)
	_expect(w.evening.now < 0.73, "it is still dusk")
	w.fire.fuel = 5.0
	w.fire.set_heat(1.0)
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(said.contains("Try the radio") and d.busy, "E tries the radio (%s)" % said)
	var frames := 0
	while d.busy:
		await process_frame
		frames += 1
	_expect(d.step == d.HUNGRY and not w.player.held and absf(w.player.cam.fov - 62.0) < 0.1, "the call ends, and control comes back after %.1f s" % (frames / 30.0))
	w.evening._process(3600.0)
	_expect(w.evening.now == 1.0, "and night falls")

## The light across the lake, and sleeping until morning
func _night() -> void:
	w.fire.fuel = 3.0
	w.fire.set_heat(0.95)
	await _until(d.SLEEP)
	_expect(d.step == d.SLEEP and not w.player.held and absf(w.player.cam.fov - 62.0) < 0.1, "he sees the light, and control comes back")
	_expect(not d.ration.hand.visible and d.bed.is_visible_in_tree(), "the photo is put away and there is a blanket")
	await _listen()
	await _walk([Vector2(4.6, 3.4), Vector2(5.6, 2.6)])
	w.fire.fuel = 3.0
	var said: String = await _use(w.at(d.BED.x, d.BED.y, 0.1))
	_expect(said == "The fire needs 2 more branches before you can sleep" and not d.busy and d.step == d.SLEEP, "he cannot sleep beside a low fire (%s)" % said)
	await _listen()
	w.fire.fuel = 0.0 # it has gone out, and he brings one armful
	for i in 5:
		w.fire.feed()
	w.fire.set_heat(1.0)
	for i in 30 * 20:
		await process_frame
	said = await _use(w.at(d.BED.x, d.BED.y, 0.1))
	_expect(said.ends_with("   Sleep") and d.busy, "five branches are enough, 20 seconds later too (%s)" % said)
	var frames := 0
	var snowed := false
	while d.busy:
		await process_frame
		frames += 1
		if d.speaking and d.saying[1] == "It's snowing.":
			snowed = is_instance_valid(d.snow) and d.snow.emitting and d.hud.black.modulate.a < 0.01
	_expect(snowed and not is_instance_valid(d.snow), "it snows before he falls asleep, and has stopped by morning")
	_expect(d.step == d.MORNING and w.evening.morning and not w.player.held and d.hud.black.modulate.a < 0.01, "morning comes, and control comes back after %.1f s" % (frames / 30.0))
	for i in 30:
		await process_frame
	_expect(w.player.cam.position.y > 1.5 and w.fire.heat > 0.1 and not w.evening.after_dark.visible, "he stands up, the fire is low and the light is gone")
	w.evening._process(3600.0)
	_expect(w.evening.now == w.evening.GOLD, "and the sun stays up")
	await _listen()

func _until(step: int) -> void:
	for i in 30 * 40:
		if d.step == step:
			return
		await process_frame

## Tomas thinks of food, Wren finds the ration bar and they share it
func _eat() -> void:
	d.cold.health = 0.4
	await _until(d.FETCH)
	_expect(d.step == d.FETCH, "Tomas thinks of food after a while by the fire")
	await _listen()
	_expect(await _walk([Vector2(4.2, 2.6), Vector2(1.2, 2.4), Vector2(0.4, -1.4)]), "the cabin can be reached")
	var said: String = await _use(d.ration.bar.global_position)
	_expect(said.contains("Take the ration bar") and d.step == d.SHARE and not d.ration.bar.visible, "E takes the ration bar (%s)" % said)
	_expect(await _walk([Vector2(1.2, 2.4), Vector2(3.0, 2.2)]), "and back to Tomas")
	await _listen()
	w.wood.carry(2)
	var fuel: float = w.fire.fuel
	w.fire.fuel = 0.0
	w.fire.set_heat(0.0)
	await process_frame
	await process_frame
	await _listen() # Tomas calls out that it is out
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(said.contains("Talk") and d.step == d.SHARE and not d.busy, "it is not shared without a fire (%s)" % said)
	await _listen()
	w.fire.fuel = maxf(fuel, 4.0)
	w.fire.set_heat(1.0)
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(said.contains("Share") and d.busy, "E shares it (%s)" % said)
	var frames := 0
	while d.busy:
		await process_frame
		frames += 1
	_expect(d.step == d.NIGHT and not w.player.held and d.cold.health < 0.45, "control comes back after %.1f s" % (frames / 30.0))
	_expect(d.ration.his != null and not d.ration.hand.visible, "Tomas holds his half")
	for i in 30 * 6:
		await process_frame
	_expect(absf(d.cold.health - 0.8) < 0.01, "and it gives back health, once (%.2f)" % d.cold.health)
	_expect(w.wood.carried == 2 and w.wood.load_of.visible, "he still has the wood he carried")
	w.fire.fuel = 3.0
	said = await _use(w.fire.global_position + Vector3.UP * 0.3)
	_expect(said.contains("Put wood on"), "the fire can still be fed (%s)" % said)
	await _listen()
	await _night()
	# taking the bar before he mentions it
	d.step = d.HUNGRY
	d.ration.bar.visible = false
	d.rested = 1000.0
	w.fire.fuel = 5.0
	w.fire.set_heat(1.0)
	await process_frame
	await process_frame
	_expect(d.step == d.SHARE, "taking it before he mentions it works too")
	await _listen()

func _run() -> void:
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await process_frame
	d = w.day_one
	process_frame.connect(func() -> void: # a heading must wait until nobody is talking
		if is_instance_valid(d) and d.hud.goal_left > 6.98 and d.hud.goal.text in d.GOALS and (d.speaking or d.lines):
			early.append(d.hud.goal.text))
	_expect(absf(w.evening.now - w.evening.AFTERNOON) < 0.01, "it starts late in the afternoon (%.2f)" % w.evening.now)
	_expect(d.hud.black.size == d.hud.ice.size and d.hud.black.size.x > 0.0, "the black covers the whole screen when it fades")
	var splint: Node3D = w.tomas.find_child("stick1", true, false)
	_expect(not splint.visible, "his leg has no splint at the start")
	await _listen()
	var said: String = await _use(w.tomas.global_position + Vector3.UP)
	_expect(said == "" and d.step == 0, "nothing can be used from far away")
	_expect(await _walk([Vector2(4.6, 3.4), Vector2(3.0, 2.2)]), "Tomas can be reached")
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(said.contains("Check on Tomas") and d.step == 1, "E finds him (%s)" % said)
	await _listen()
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(said.contains("Talk") and not splint.visible, "he cannot be treated without the kit (%s)" % said)
	await _listen()
	var up := [Vector2(4, 8), Vector2(4, 16), Vector2(0, 20), Vector2(-3, 24), Vector2(-5, 28), Vector2(-5.6, 30.4)]
	_expect(await _walk(up), "the tail can be reached")
	said = await _use(w.kit.global_position)
	_expect(said.contains("Take") and not w.kit.visible and w.player.held, "E takes the kit and the cutscene starts (%s)" % said)
	var stood: Vector3 = w.player.position
	_key(KEY_W, true) # a player who keeps walking
	var frames := 0
	var turn := 0.0 # the furthest the view jumps in one frame
	var saw := ""
	var last: Vector3 = w.player.cam.global_basis.z
	while d.busy:
		await process_frame
		frames += 1
		turn = maxf(turn, last.angle_to(w.player.cam.global_basis.z))
		last = w.player.cam.global_basis.z
		if d.speaking and not saw:
			_expect(d.hud.goal.modulate.a == 0.0 and d.hud.prompt.text == "", "no goal or prompt over the cutscene")
			saw = "%.1f" % rad_to_deg((-last).angle_to(d.LAKE - w.player.cam.global_position))
	_key(KEY_W, false)
	await process_frame
	_expect(stood.distance_to(w.player.position) < 0.5, "he stands still in the cutscene")
	_expect(saw != "" and float(saw) < 1.0, "the view is on the lake when he speaks (%s degrees off)" % saw)
	_expect(turn < 0.16 and last.angle_to(w.player.cam.global_basis.z) < 0.01, "the view turns without a jump")
	_expect(d.step == 2 and not w.player.held and absf(w.player.cam.fov - 62.0) < 0.1, "and control comes back after %.1f s" % (frames / 30.0))
	w.evening._process(3600.0)
	_expect(w.evening.now <= 0.4, "the sun waits at golden light (%.2f)" % w.evening.now)
	up.reverse()
	_expect(await _walk(up + [Vector2(4.6, 3.4), Vector2(3.0, 2.2)]), "and back to Tomas")
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(said.contains("Bandage"), "E treats him (%s)" % said)
	await _listen()
	_expect(d.step == d.GATHER and splint.visible and w.kit.visible, "his leg is splinted and the kit is beside him")
	_expect(not w.player.held and d.hud.black.modulate.a < 0.01, "the player can move and see again")
	_expect(w.fire.heat == 0.0 and not w.fire_light.visible, "there is no fire yet")
	w.evening._process(3600.0)
	_expect(w.evening.now > 0.4 and w.evening.now <= 0.56, "the sun goes on, and waits at sunset (%.2f)" % w.evening.now)
	said = await _use(w.fire.global_position)
	_expect(said == "", "the fire cannot be lit without wood")
	await _gather()
	said = await _use(w.fire.global_position)
	_expect(said.contains("Light the fire"), "the wood can be brought back and the fire lit (%s)" % said)
	stood = w.player.position
	_key(KEY_W, true)
	while d.busy:
		await process_frame
	_key(KEY_W, false)
	_expect(d.cold.health == 1.0 and d.cold.warmth > 0.3, "the cold has not hurt him by the time the fire is lit (warmth %.2f)" % d.cold.warmth)
	_expect(w.fire.laid == 5 and w.wood.carried == 0, "the wood is in the ring and not in his arms")
	_expect(d.step == 5 and w.fire.heat > 0.1 and w.fire.heat < 0.6, "it has caught, but is still small (%.2f)" % w.fire.heat)
	for i in 30 * 14:
		await process_frame
	_expect(w.fire.heat == 1.0 and w.fire_light.light_energy > 3.0, "and grows to a full fire")
	_expect(not w.player.crouched and not w.player.held and w.player.position.distance_to(w.fire.position) > 1.0, "he stands up beside it")
	w.evening._process(3600.0)
	_expect(is_equal_approx(w.evening.now, w.evening.DUSK), "the sky waits at dusk (%.2f)" % w.evening.now)
	await _radio()
	await _eat()
	# the other way round: the kit first
	await _walk([Vector2(4.6, 3.4), Vector2(3.0, 2.2)])
	await _listen()
	d.step = 0
	w.kit.visible = false
	await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(d.step == 2, "finding the kit before Tomas works too")
	var silent := ["step_grass", "box", "tear", "cloth", "branch", "wood", "catch", "flare", "metal", "click", "paper", "wrapper", "chew"].filter(func(n: String) -> bool: return not w.sound.heard.has(n))
	_expect(silent.is_empty(), "everything he does is heard %s" % [silent])
	_expect(early.is_empty(), "no heading came before it was explained %s" % [early])
	print("failures: ", failures)
	quit(failures)
