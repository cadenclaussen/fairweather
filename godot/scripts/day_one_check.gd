extends SceneTree
## Plays Day 1 as far as it is built, by walking and pressing keys, without a window:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/day_one_check.gd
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

func _run() -> void:
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await process_frame
	d = w.day_one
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
	_expect(d.step == 3 and splint.visible and w.kit.visible, "his leg is splinted and the kit is beside him")
	_expect(not w.player.held and d.hud.black.modulate.a < 0.01, "the player can move and see again")
	_expect(w.evening.hold == 1.0, "and the sun goes on")
	# the other way round: the kit first
	d.step = 0
	w.kit.visible = false
	await _use(w.tomas.global_position + Vector3.UP * 0.9)
	_expect(d.step == 2, "finding the kit before Tomas works too")
	print("failures: ", failures)
	quit(failures)
