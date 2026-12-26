extends SceneTree
## Climbs the frozen waterfall with the real keys, takes the rope and climbs down again:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/ice_check.gd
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
	p.position = Vector3(-791.6, 136.9, -302.2)
	p.rotation.y = PI
	for i in 30:
		await physics_frame
	var c: Node3D = w.fall.climb
	# what is kept is still what the ice looks like
	var off := 0.0
	for j in range(0, c.ROWS, 9):
		for i in range(1, c.WIDE, 5):
			var y: float = c.LOW + j * c.CELL
			var x: float = c._line(y) + (i - c.WIDE / 2) * c.CELL
			off = maxf(off, absf(c._ray(Vector3(x, y, -304.5), Vector3(x, y, -294.0)).z - c.front[j * c.WIDE + i]))
	_expect(off < 0.01, "the plan fits the ice (%.3f m off): or run tools/icefall/climb.gd" % off)
	_expect(c.looked == c.ROWS + c.DEEP, "and is not made during the game")
	# the holds
	var most := {"out": 0.0, "deep": 0.0, "arm": 0.0, "shaft": 0.0, "palm": -1.0, "gap": 0.0, "toe": 0.0}
	for n in c.strides + 1:
		var a: Transform3D = c.picks[n]
		var tip: Vector3 = a * c.POINT
		var out: Vector3 = a.basis.z
		var ice: Vector3 = c._ray(tip + out * 0.5, tip - out * 0.3)
		var depth := (ice - tip).dot(out)
		most.out = maxf(most.out, 0.065 - depth)
		most.deep = maxf(most.deep, depth)
		for d in 12:
			var s: Vector3 = a * Vector3(0, 0.22 - d * 0.045, 0)
			most.shaft = maxf(most.shaft, (c._ray(s + out * 0.5, s - out * 0.3) - s).dot(out))
		# his glove on the ice: nothing far in, and it touches
		c.left.transform = c.palms[n][0]
		for b in c.open.size():
			c.left.skel.set_bone_pose_rotation(b, c.palms[n][1][b])
		var least := INF
		var o: Vector3 = c.palms[n][2]
		var pts: PackedVector3Array = c.left.points()
		for i in range(0, pts.size(), 5):
			var q: Vector3 = c.left.global_transform * pts[i]
			least = minf(least, (q - c._ray(q + o * 0.4, q - o * 0.3)).dot(o))
		most.palm = maxf(most.palm, -least)
		most.gap = maxf(most.gap, least)
	for j in c.eyes.size():
		most.arm = maxf(most.arm, c.reach(j).max())
	_expect(most.out <= 0.0 and most.deep < 0.125, "the pick is deep in the ice at every hold (%.3f to %.3f m)" % [0.065 - most.out, most.deep])
	_expect(most.shaft < 0.003, "and its shaft never (%.3f m)" % most.shaft)
	_expect(most.palm < 0.016 and most.gap < 0.006, "his left hand lies on it (%.3f m in, %.3f m off)" % [most.palm, most.gap])
	_expect(most.arm < 0.90, "every hold is within his reach (%.2f m)" % most.arm)
	# without the pick
	_expect(w.prompt.text == "Too steep for bare hands" or c.bare(p) or c._end(p) == 0, "without the pick he cannot start: '%s'" % w.prompt.text)
	_key(KEY_W, true) # up the mound to the wall, on his own feet
	for i in 200:
		p.rotation.y = atan2(-(c.STARTS.x - p.position.x), -(c.STARTS.z + 0.3 - p.position.z))
		await physics_frame
		if Vector2(p.position.x - c.STARTS.x, p.position.z - c.STARTS.z).length() < 0.4:
			break
	_key(KEY_W, false)
	p.rotation.y = PI
	for i in 20:
		await physics_frame
	_expect(p.is_on_floor() and w.prompt.text == "Too steep for bare hands" and not c.ready_for(p), "he walks up to the wall (%s), and needs the pick: '%s'" % [p.position, w.prompt.text])
	w.built.had["pick"] = true
	await process_frame
	await process_frame
	_expect(w.prompt.text.ends_with("Climb the ice"), "with it E climbs: '%s'" % w.prompt.text)
	var m := {"eye": 0.0, "hand": 0.0, "push": 0.0, "loose": 0, "seconds": 0.0, "slip": 0.0, "spin": 0.0, "foot": 0.0, "knee": 0.0, "high": -9.0}
	var last := {}
	var watch := func(until: Callable, time: float) -> bool:
		var clock := 0.0
		while clock < time:
			await process_frame
			clock += 1.0 / 60.0
			m.seconds = clock
			if last.has("eye"):
				var v: Vector3 = (p.cam.global_position - last.eye) * 60.0
				m.eye = maxf(m.eye, v.length())
				if last.has("v"):
					if v.distance_to(last.v) * 60.0 > 45.0:
						print("      a jolt at ", c.k, " state ", c.state, " way ", c.way, " clock ", c.clock)
					m.push = maxf(m.push, v.distance_to(last.v) * 60.0)
				last.v = v
			last.eye = p.cam.global_position
			if c.state == c.CLIMBS:
				for i in 2: # his boots, and how his shins turn
					var sk: Skeleton3D = c.body.skel
					var foot: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(["foot.L", "foot.R"][i])).origin
					var knee: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(["lowerleg01.L", "lowerleg01.R"][i])).origin
					var hip: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(["upperleg01.L", "upperleg01.R"][i])).origin
					var key := "foot%d" % i
					if last.has(key):
						var fast: float = foot.distance_to(last[key][0]) * 60.0
						var turn: float = (foot - knee).angle_to(last[key][1]) * 60.0
						if fast > 4.0 or turn > 13.0:
							print("      a foot at ", c.k, " way ", c.way, " side ", i, " %.1f m/s %.0f rad/s" % [fast, turn])
						m.foot = maxf(m.foot, fast)
						m.knee = maxf(m.knee, turn)
					m.high = maxf(m.high, foot.y - hip.y)
					last[key] = [foot, foot - knee]
				for i in 2:
					var h: Node3D = [c.left, c.right][i]
					if last.has(i):
						m.hand = maxf(m.hand, h.global_position.distance_to(last[i].origin) * 60.0)
						m.spin = maxf(m.spin, h.global_basis.get_rotation_quaternion().angle_to(last[i].basis.get_rotation_quaternion()) * 60.0)
					last[i] = h.global_transform
				# one move at a time: what does not move stays where it is
				var held: Array = c._held(c.k)
				var move: int = -1 if c.way == 0 else (c.k if c.way > 0 else c.k - 1) % 4
				if move != 3:
					m.slip = maxf(m.slip, c.left.position.distance_to(c.palms[held[3]][0].origin))
				if move != 0:
					m.slip = maxf(m.slip, (c.pick.transform * c.POINT as Vector3).distance_to(c.picks[held[0]] * c.POINT))
			else:
				last.erase(0)
				last.erase(1)
			if until.call():
				return true
		return false
	var report := func(what: String) -> void:
		print("      %s: %.1f s, eyes %.2f m/s, changing %.0f m/s2, a hand %.1f m/s and %.0f rad/s" % [what, m.seconds, m.eye, m.push, m.hand, m.spin])
		_expect(m.eye < 3.0 and m.push < 45.0, "%s: his eyes move evenly" % what)
		_expect(m.hand < 9.0 and m.spin < 28.0, "%s: his hands never jump" % what)
		_expect(m.foot < 4.0 and m.knee < 13.0 and m.high < 0.10, "%s: nor do his feet (%.1f m/s, shins %.0f rad/s, %.2f m under his hips)" % [what, m.foot, m.knee, -m.high])
		_expect(m.slip < 0.002, "%s: what holds him never slips (%.4f m)" % [what, m.slip])
		m.merge({"eye": 0.0, "hand": 0.0, "push": 0.0, "slip": 0.0, "spin": 0.0, "foot": 0.0, "knee": 0.0, "high": -9.0}, true)
		last.clear()
	_key(KEY_E, true)
	_key(KEY_E, false)
	await watch.call(func() -> bool: return c.state == c.CLIMBS, 3.0)
	_expect(c.state == c.CLIMBS and p.held, "he gets on")
	_key(KEY_W, true)
	await watch.call(func() -> bool: return c.k == 13, 20.0)
	_key(KEY_W, false)
	await watch.call(func() -> bool: return c.way == 0, 1.5)
	var k: int = c.k
	await watch.call(func() -> bool: return false, 1.0)
	_expect(c.k == k and c.eye_v.length() < 0.01, "he stops after a move and hangs still (%d, %d, %.4f m/s)" % [k, c.k, c.eye_v.length()])
	_key(KEY_S, true)
	await watch.call(func() -> bool: return c.k == k - 4, 5.0)
	_key(KEY_S, false)
	_expect(c.k == k - 4, "he can turn back on the way")
	await watch.call(func() -> bool: return c.way == 0, 1.5)
	_key(KEY_W, true)
	var up: bool = await watch.call(func() -> bool: return c.state == c.AWAY, 60.0)
	_key(KEY_W, false)
	report.call("up")
	for i in 40:
		await physics_frame
	_expect(up and p.is_on_floor() and not p.held and p.position.y > 147.0, "he stands on the ledge (%s)" % p.position)
	# into the hollow, and the rope
	var walk := func(to: Vector2) -> void:
		for i in 400:
			var d := to - Vector2(p.position.x, p.position.z)
			if d.length() < 0.12:
				break
			p.rotation.y = atan2(-d.x, -d.y)
			if i == 0:
				_key(KEY_W, true)
			await physics_frame
		_key(KEY_W, false)
		for i in 15:
			await physics_frame
	await walk.call(Vector2(-792.65, -293.4))
	await walk.call(Vector2(-793.8, -292.7))
	var t: Node3D = w.fall.take
	var to: Vector3 = w.fall.ROPE - p.cam.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.cam.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	for i in 5:
		await process_frame
	_expect(w.prompt.text.ends_with("Take the rope"), "E takes the rope: '%s' (%s)" % [w.prompt.text, p.position])
	_key(KEY_E, true)
	_key(KEY_E, false)
	last.clear()
	await watch.call(func() -> bool: return t.state == t.GONE, 8.0)
	print("      the rope: %.1f s, eyes %.2f m/s, changing %.0f m/s2" % [m.seconds, m.eye, m.push])
	_expect(t.state == t.GONE and w.built.had.has("rope") and not p.held and p.is_physics_processing(), "he has it")
	_expect(m.eye < 2.5 and t.worst < 0.003, "and it stays in his hand (%.4f m)" % t.worst)
	m.eye = 0.0
	m.push = 0.0
	for i in 30:
		await physics_frame
	_expect(absf(p.cam.position.y - 1.66) < 0.03, "he stands up straight again")
	await walk.call(Vector2(-792.65, -293.4))
	var top: Vector3 = c._top()
	await walk.call(Vector2(top.x, top.z + 0.3))
	p.rotation.y = 0.1
	p.cam.rotation.x = -0.45
	for i in 5:
		await process_frame
	_expect(w.prompt.text.ends_with("Climb down"), "E climbs down: '%s' (%s)" % [w.prompt.text, p.position])
	last.clear()
	_key(KEY_E, true)
	_key(KEY_E, false)
	_key(KEY_S, true)
	await watch.call(func() -> bool: return c.state != c.AWAY, 1.0)
	var down: bool = await watch.call(func() -> bool: return c.state == c.AWAY, 70.0)
	_key(KEY_S, false)
	report.call("down")
	for i in 40:
		await physics_frame
	_expect(down and p.is_on_floor() and not p.held and p.position.y < 138.5, "he stands on the snow again (%s)" % p.position)
	print("all well" if bad == 0 else "%d wrong" % bad)
	quit(bad)
