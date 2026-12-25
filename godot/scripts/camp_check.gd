extends SceneTree
## Checks how far the player can go from the fire on Day 1, by running away in 12 directions, without a window:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/camp_check.gd
var failures := 0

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

func _run() -> void:
	var w: Node3D = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await process_frame
	var d: Node = w.day_one
	var p: CharacterBody3D = w.player
	var fire := Vector2(w.fire.position.x, w.fire.position.z)
	_expect(d.from_fire() < d.HOME, "he starts near the camp (%.0f m)" % d.from_fire())
	_expect(Vector2(w.kit.position.x, w.kit.position.z).distance_to(fire) < d.HOME, "the medical kit is inside")
	_expect(w.wood.lying.all(func(b: Node3D) -> bool: return Vector2(b.position.x, b.position.z).distance_to(fire) < d.HOME), "and so is every branch")
	while d.lines or d.speaking:
		await process_frame
	w.evening.set_process(false)
	w.evening.show_at(0.35)
	var turned := 0
	for i in 13:
		d.step = d.GATHER if i else d.FIND_TOMAS
		d.lines.clear()
		d.call_wait = 0.0
		d.cold.warmth = 1.0
		var way := Vector2.from_angle(i * TAU / 12.0)
		var from := fire + way * 36.0
		p.position = w.at(from.x, from.y, 0.05)
		p.velocity = Vector3.ZERO
		p.rotation.y = atan2(-way.x, -way.y)
		_key(KEY_SHIFT, true)
		_key(KEY_W, true) # held down all the way through
		var called := ""
		var furthest := 0.0
		var back := false
		for n in 30 * 11:
			await physics_frame
			furthest = maxf(furthest, d.from_fire())
			if d.speaking and d.saying[0] == "Tomas" and not called:
				called = d.saying[1]
			if d.busy:
				back = true
				break
		_key(KEY_W, false)
		_key(KEY_SHIFT, false)
		while d.busy:
			await process_frame
			furthest = maxf(furthest, d.from_fire())
		if back:
			turned += 1
		var to_fire := Vector3(fire.x, p.position.y, fire.y) - p.position
		var facing := rad_to_deg((-p.global_basis.z).angle_to(to_fire))
		_expect(furthest < d.TURN + 2.0 and (furthest < d.CALL or called) and (not back or d.from_fire() < d.HOME + 0.5 and facing < 2.0 and not p.held and d.hud.black.modulate.a < 0.01), "%3d degrees: %.0f m out, %s \"%s\"" % [i * 30, furthest, "brought back." if back else "stopped by the land.", called])
	_expect(turned > 6, "%d of 13 times he turned back" % turned)
	print("failures: ", failures)
	quit(failures)
