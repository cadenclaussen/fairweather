extends SceneTree
## Climbs the lookout tower's ladder with the real keys, up and down again:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/climb_check.gd
var bad := 0

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1

func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	var p: CharacterBody3D = w.player
	var t: Node3D = w.built.tower
	var c: Node3D = t.climb
	var foot: Vector3 = c._at(c.low)
	p.position = t.position + foot + Vector3(0.15, 0.1, -0.35)
	p.rotation.y = PI
	for i in 30:
		await physics_frame
	_expect(p.is_on_floor(), "he stands at the foot of it (%s)" % (p.position - t.position))
	_expect(w.prompt.text.ends_with("Climb the ladder"), "E climbs it: '%s'" % w.prompt.text)
	var m := {"jump": 0.0, "hand": 0.0, "reach": 0.0, "elbow": 0.0, "both": 0, "top": 0, "seconds": 0.0}
	var last := {}
	var watch := func(until: Callable, most: float) -> bool:
		var clock := 0.0
		while clock < most:
			await process_frame
			clock += 1.0 / 60.0
			m.seconds = clock
			var eye: Vector3 = p.cam.global_position
			if last.has("eye"):
				m.jump = maxf(m.jump, eye.distance_to(last.eye) * 60.0)
			last.eye = eye
			var loose := 0
			for i in 2:
				var h: Node3D = c.hands[i][0]
				if h.visible and c.state == c.CLIMBS:
					var at := h.global_position
					m.reach = maxf(m.reach, at.distance_to(p.cam.to_global(Vector3(0.21 if i == 1 else -0.21, -0.24, 0.05))) if absf(angle_difference(p.rotation.y, PI)) < 0.1 and absf(p.cam.rotation.x) < 0.5 else 0.0)
					if last.has(i):
						m.hand = maxf(m.hand, at.distance_to(last[i]) * 60.0)
					last[i] = at
					m.top = maxi(m.top, c._hold(i)[0] + (2 if c._hold(i)[1] > 0.0 else 0))
					loose += 1 if c._hold(i)[1] > 0.0 else 0
				else:
					last.erase(i)
			m.both += 1 if loose == 2 else 0
			if until.call():
				return true
		return false
	var report := func(what: String) -> void:
		print("      %s: %.1f s, eyes at most %.2f m/s, a hand %.2f m/s, arm %.2f m" % [what, m.seconds, m.jump, m.hand, m.reach])
		_expect(m.jump < 3.2, "%s: his eyes never jump (%.2f m/s)" % [what, m.jump])
		_expect(m.hand < 4.0, "%s: nor his hands (%.2f m/s)" % [what, m.hand])
		_expect(m.reach < 0.80, "%s: every rung is within his reach (%.2f m)" % [what, m.reach])
		_expect(m.both == 0, "%s: one hand always holds" % what)
		m.merge({"jump": 0.0, "hand": 0.0, "reach": 0.0, "both": 0}, true)
	_key(KEY_E, true)
	_key(KEY_E, false)
	await watch.call(func() -> bool: return c.state == c.CLIMBS, 2.0)
	_expect(c.state == c.CLIMBS and p.held, "he takes hold")
	_key(KEY_W, true)
	await watch.call(func() -> bool: return c.s > 4.0, 20.0)
	_key(KEY_W, false)
	await watch.call(func() -> bool: return false, 1.5)
	_expect(c.speed == 0.0 and c._hold(0)[1] == 0.0 and c._hold(1)[1] == 0.0, "when he stops, both hands hold a rung")
	var before: float = c.s
	await watch.call(func() -> bool: return false, 1.0)
	_expect(c.s == before, "and he hangs still")
	_key(KEY_S, true)
	await watch.call(func() -> bool: return c.s < 3.0, 5.0)
	_key(KEY_S, false)
	_expect(c.s < 3.0, "he can turn back on the way")
	_key(KEY_W, true)
	await watch.call(func() -> bool: return c.broke >= 0.0, 30.0)
	_expect(c.broke >= 0.0, "the rung breaks under him")
	report.call("up")
	var lowest := 0.0
	for i in 110:
		await watch.call(func() -> bool: return true, 1.0)
		lowest = maxf(lowest, c.fall)
	_expect(lowest > 0.18 and c.fall == 0.0 and c.state == c.CLIMBS, "he drops %.2f m, hangs on and goes on" % lowest)
	print("      arm %.2f m, his is %.2f" % [m.reach, c.hands[1][1].upper + c.hands[1][1].lower])
	m.jump = 0.0
	m.hand = 0.0
	m.reach = 0.0
	var top: bool = await watch.call(func() -> bool: return c.state == c.AWAY, 30.0)
	_key(KEY_W, false)
	report.call("on to the deck")
	for i in 30:
		await physics_frame
	var at := p.position - t.position
	_expect(top and p.is_on_floor() and absf(at.y - t.DECK) < 0.08 and not p.held, "he stands on the deck (%s)" % at)
	p.rotation.y = atan2(at.x, at.z - t.HATCH.get_center().y)
	p.cam.rotation.x = -0.5
	for i in 5:
		await process_frame
	_expect(w.prompt.text.ends_with("Climb down"), "E climbs down: '%s'" % w.prompt.text)
	last.clear()
	_key(KEY_E, true)
	_key(KEY_E, false)
	_key(KEY_S, true)
	await watch.call(func() -> bool: return c.state != c.AWAY, 1.0)
	var down: bool = await watch.call(func() -> bool: return c.state == c.AWAY, 45.0)
	_key(KEY_S, false)
	report.call("down")
	for i in 30:
		await physics_frame
	at = p.position - t.position
	_expect(down and p.is_on_floor() and at.y < 3.0 and not p.held, "he stands on the snow again (%s)" % at)
	_expect(m.top == c.rungs - 1, "he never takes a rung that is not there (%d of %d)" % [m.top + 1, c.rungs])
	_expect(c.worst < 0.004, "his closed hands stay on the rungs (%.4f m off)" % c.worst)
	print("all well" if bad == 0 else "%d wrong" % bad)
	quit(bad)
