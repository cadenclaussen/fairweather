extends SceneTree
## Checks the cold and the fire burning down, by running the clock fast, without a window:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/cold_check.gd
var failures := 0
var w: Node3D
var d: Node

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

## Passes this many seconds for the cold and the fire only, half a second at a time
func _pass(seconds: float) -> void:
	for i in int(seconds * 2.0):
		w.fire._process(0.5)
		d.cold._process(0.5)

func _listen() -> void:
	while d.lines or d.speaking or d.busy:
		await process_frame

func _look(at: Vector3) -> void:
	var to: Vector3 = at - w.player.cam.global_position
	w.player.rotation.y = atan2(-to.x, -to.z)
	w.player.cam.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())

func _use(at: Vector3) -> String:
	_look(at)
	for i in 4:
		await process_frame
	var label: String = d.hud.prompt.text
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await process_frame
	return label

func _run() -> void:
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await process_frame
	d = w.day_one
	var c: Node = d.cold
	await _listen()
	_expect(c.mine.strength == 0.0 and not d.hud.ice.visible, "no breath and no frost in the afternoon")
	w.evening.set_process(false)
	w.evening.show_at(0.56)
	c.warmth = 1.0
	c.paused = false
	_pass(180)
	_expect(c.warmth > 0.5 and c.health == 1.0, "three minutes at sunset leave him chilly but unhurt (%.2f)" % c.warmth)
	_expect(c.mine.strength > 0.5 and c.his.strength > 0.5 and d.hud.ice.visible, "breath shows, and the first frost")
	w.evening.show_at(1.0)
	c.warmth = 1.0
	var t := 0
	while c.warmth > 0.0 and t < 900:
		_pass(1)
		t += 1
	_expect(t > 240 and t < 300, "at night he is frozen in %d s" % t)
	_expect(w.player.pace < 0.7, "then he walks slowly (%.2f)" % w.player.pace)
	_pass(30)
	_expect(c.health < 0.7 and c.health > 0.6, "and his health falls (%.2f)" % c.health)
	# the fire
	var hurt: float = c.health
	await _listen()
	d.step = d.WARM
	w.player.position = w.at(6.0, 1.2, 0.03)
	w.fire.lay(5)
	w.fire.kindle()
	_pass(60)
	_expect(w.fire.heat == 1.0 and c.warmth > 0.85 and w.player.pace == 1.0, "a minute by the fire warms him (%.2f)" % c.warmth)
	_pass(180)
	_expect(c.warmth == 1.0 and c.health <= hurt and c.health > hurt - 0.15, "but does not heal him (%.2f, was %.2f)" % [c.health, hurt])
	_expect(w.fire.fuel < 2.5 and w.fire.heat < 1.0 and w.fire.heat > 0.4, "the fire shrinks (%.1f branches left, heat %.2f)" % [w.fire.fuel, w.fire.heat])
	await _listen()
	w.fire.fuel = 0.4
	d.quiet = 0.0
	d._watch_fire(0.0)
	_expect(d.lines.any(func(l: Array) -> bool: return "low" in l[1]), "Tomas says that it is low")
	await _listen()
	w.wood.carry(3)
	var had: float = w.fire.fuel
	var said: String = await _use(w.fire.global_position + Vector3.UP * 0.3)
	while d.busy:
		await process_frame
	_expect(said.contains("Put wood on") and w.wood.carried == 0 and w.fire.fuel > had + 2.7, "wood can be put on it (%s, %.1f)" % [said, w.fire.fuel])
	_pass(20)
	_expect(w.fire.heat > 0.95, "and it burns up again (%.2f)" % w.fire.heat)
	# standing in it
	c.health = 1.0
	await _listen()
	d.say("Wren", "A line that is cut off.")
	await process_frame
	await process_frame
	w.player.position = w.fire.position + Vector3(0.3, 0.1, 0.0)
	for i in 30:
		await process_frame
	_expect(c.health < 0.85 and c.health > 0.6 and d.hud.flare.visible, "a second in the fire burns him badly (%.2f)" % c.health)
	_expect(d.speaking and d.saying[0] == "Tomas" and "fire" in d.saying[1], "and Tomas shouts at once (%s)" % d.saying[1])
	w.player.position = w.at(6.0, 1.2, 0.03)
	for i in 30:
		await process_frame
	had = c.health
	for i in 30:
		await process_frame
	_expect(c.health == had and not d.hud.flare.visible, "it stops when he steps out")
	_expect(d.lines.any(func(l: Array) -> bool: return "cut off" in l[1]), "and the line he cut off is said again")
	await _listen()
	c.health = 1.0
	w.player.position = w.at(w.FIRE.x, w.FIRE.y + 1.8, 0.03)
	for i in 10:
		await process_frame
	_look(w.fire.global_position + Vector3.UP * 1.6)
	d.shout_wait = 0.0
	w.player._roll()
	for i in 60:
		await process_frame
	_expect(w.player.position.z < w.FIRE.y - 0.7, "he can roll through the fire (from 1.8 m before it to %.1f m past it)" % (w.FIRE.y - w.player.position.z))
	_expect(c.health < 0.92 and c.health > 0.7 and c.burning == 0.0, "which burns him for a moment (%.2f)" % c.health)
	_expect(d.saying[0] == "Tomas", "and Tomas shouts (%s)" % d.saying[1])
	w.player.position = w.at(6.0, 1.2, 0.03)
	await _listen()
	_pass(360)
	_expect(w.fire.heat == 0.0 and not w.fire.light.visible and not w.fire.burning, "left alone it goes out")
	_expect(w.fire.pieces.all(func(p: Node3D) -> bool: return not p.visible) and w.fire.coals.visible, "and leaves only charcoal")
	c.warmth = 1.0
	await process_frame
	await _listen()
	said = await _use(w.fire.global_position + Vector3.UP * 0.3)
	_expect(said == "", "it cannot be lit without wood")
	w.wood.carry(2)
	said = await _use(w.fire.global_position + Vector3.UP * 0.3)
	_expect(said.contains("Light the fire"), "with wood it can be lit again (%s)" % said)
	await _listen()
	_pass(20)
	_expect(d.step == d.WARM and w.fire.heat > 0.5 and w.fire.laid <= 2 and not w.player.held, "and burns with two branches (%.2f)" % w.fire.heat)
	# wood never runs out
	for b: Node3D in w.wood.lying:
		b.visible = false
	var fair := true
	for i in 12:
		var before: Array = w.wood.lying.filter(func(b: Node3D) -> bool: return b.visible)
		w.wood._more()
		for b: Node3D in w.wood.lying:
			if b.visible and b not in before and w.player.cam.is_position_in_frustum(b.global_position):
				fair = false
	var there: int = w.wood.lying.filter(func(b: Node3D) -> bool: return b.visible).size()
	_expect(there == w.wood.ENOUGH and fair, "more wood turns up out of sight (%d)" % there)
	# the end
	c.warmth = 0.0
	c.health = 0.001
	w.player.position = w.at(20, 20, 0.03)
	for i in 30 * 7:
		await process_frame
	_expect(d.over and w.player.held and d.hud.black.modulate.a == 1.0, "frozen, he falls asleep and the screen goes dark")
	for i in 30 * 5:
		await process_frame
	print("failures: ", failures)
	quit(failures)
