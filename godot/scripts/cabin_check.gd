extends SceneTree
## Lights the stove and takes the ice pick, the knife and the peaches in the trapper's cabin, with the real key:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/cabin_check.gd
var bad := 0

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1

func _use() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_E
		e.pressed = down
		Input.parse_input_event(e)

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	var p: CharacterBody3D = w.player
	var c: Node3D = w.built.cabin
	var st: Node3D = c.stove
	var look := func(from: Vector3, to: Vector3) -> void:
		p.position = c.position + from
		p.velocity = Vector3.ZERO
		for i in 25:
			await physics_frame
		var way: Vector3 = c.position + to - p.cam.global_position
		p.rotation.y = atan2(-way.x, -way.z)
		p.cam.rotation.x = atan2(way.y, Vector2(way.x, way.z).length())
		for i in 3:
			await process_frame
	# watches one of them from E until he is free: how fast his eyes and his hand go, and how far he reaches
	var watch := func(it: Node3D, most: float) -> Dictionary:
		var m := {"eyes": 0.0, "hand": 0.0, "arm": 0.0, "turn": 0.0, "seconds": 0.0}
		var last := []
		var frame := 0
		m.iron = 0.0 # how deep his glove or his sleeve goes into the front of the stove
		while m.seconds < most:
			await process_frame
			frame += 1
			if it == st and frame % 3 == 0 and st.hand.visible:
				for part: Array in [[st.hand.transform, st.hand.points()], [st.sleeve.transform, st.sleeve.mesh.surface_get_arrays(0)[0]]]:
					for q: Vector3 in part[1]:
						var a: Vector3 = (part[0] as Transform3D) * q - st.front
						if a.z > -0.012 and a.z < 0.6 and Vector2(a.x, a.y).length() < 0.4:
							m.iron = maxf(m.iron, maxf(absf(a.x) - st.HOLE.x, absf(a.y) - st.HOLE.y) if a.z < 0.03 else Vector2(a.x, a.y).length() - 0.212)
			m.seconds += 1.0 / 60.0
			var eye: Vector3 = p.cam.global_position
			var yaw: float = p.rotation.y
			var at: Vector3 = it.hand.global_position
			if it.hand.visible:
				var far: float = at.distance_to(p.to_global(Vector3(0.21, p.cam.position.y - 0.24, 0.06)))
				if far > m.arm:
					m.arm = far
					m.when = m.seconds
			if last:
				m.eyes = maxf(m.eyes, eye.distance_to(last[0]) * 60.0)
				m.turn = maxf(m.turn, absf(angle_difference(yaw, last[1])) * 60.0)
				if it.hand.visible and last[3]:
					m.hand = maxf(m.hand, at.distance_to(last[2]) * 60.0)
			last = [eye, yaw, at, it.hand.visible]
			if not p.held and m.seconds > 0.3:
				break
		return m
	var report := func(what: String, m: Dictionary, arm: float) -> void:
		print("      %s: %.1f s, eyes %.2f m/s, turning %.2f rad/s, hand %.2f m/s, arm %.2f m (after %.1f s)" % [what, m.seconds, m.eyes, m.turn, m.hand, m.arm, m.get("when", 0.0)])
		_expect(m.eyes < 3.0 and m.turn < 5.0 and m.hand < 6.0, "%s: nothing jumps" % what)
		_expect(m.arm < arm, "%s: within his reach" % what)
		_expect(not p.held, "%s: he is free again" % what)
	# how deep his glove goes into what he holds, and into the wall and the shelf behind it
	for it: Node3D in c.takes:
		for b in it.closed.size():
			it.hand.skel.set_bone_pose_rotation(b, it.closed[b])
		var g: Transform3D = it.thing.transform * it.grip
		var held := 0.0
		var wall := 0.0
		for q: Vector3 in it.hand.points():
			var l: Vector3 = it.inside.affine_inverse() * q
			if absf(l.y) < 0.055:
				held = maxf(held, it.thick - Vector2(l.x, l.z).length())
			var at: Vector3 = g * l
			var logs := INF # the nearest log of the wall
			for i in 14:
				var y: float = (0.12 if it.name_ == "knife" else 0.245) + i * c.COURSE
				for log_: Vector2 in ([Vector2(at.x + c.X, at.y - y)] if it.name_ == "knife" else [Vector2(at.z - c.Z, at.y - y)]):
					logs = minf(logs, log_.length() - c.R)
			wall = maxf(wall, -logs)
			if it.name_ == "peaches":
				wall = maxf(wall, minf(1.675 - at.y, at.z - (c.Z - c.R - 0.235)))
		_expect(held < 0.003, "%s: his glove does not go into it (%.1f mm)" % [it.name_, held * 1000.0])
		_expect(wall < 0.003, "%s: nor into the wall or the shelf (%.1f mm)" % [it.name_, wall * 1000.0])
	for it: Node3D in c.takes:
		var at: Vector3 = it.thing.transform * it.grip.origin
		var from: Vector3 = it.stands + (Vector3(0.45, 0.12, -0.45))
		await look.call(from, at)
		_expect(w.prompt.text.ends_with("Take " + it.label), "E takes %s: '%s'" % [it.label, w.prompt.text])
		_use()
		var m: Dictionary = await watch.call(it, 8.0)
		report.call(it.name_, m, 0.80)
		_expect(it.worst < 0.003, "%s: it stays in his hand (%.4f m)" % [it.name_, it.worst])
		_expect(w.built.had.has(it.name_) and not it.thing.visible and not it.ready_for(p), "%s: he has it" % it.name_)
	var here: Vector3 = c.position + Vector3(0.3, 0.2, 0.2)
	_expect(st.warmth(here) == 0.0, "the room is cold")
	await look.call(Vector3(0.9, 0.12, 0.1), st.front)
	_expect(w.prompt.text.ends_with("Light the stove"), "E lights the stove: '%s'" % w.prompt.text)
	_use()
	var m: Dictionary = await watch.call(st, 25.0)
	report.call("stove", m, 0.85)
	_expect(m.iron < 0.003, "his arm does not go through the iron (%.1f mm)" % (m.iron * 1000.0))
	_expect(st.angle < 0.001, "its door is shut")
	for k in 2:
		var l: Vector3 = st.logs[k].position - st.front
		_expect(absf(l.x) < 0.10 and l.z > 0.0 and l.y < 0.0, "log %d lies inside (%s)" % [k + 1, l])
	for i in 360:
		await process_frame
	_expect(st.fire.heat > 0.9 and st.warmth(here) > 0.65, "it burns and warms the room (%.2f, %.2f)" % [st.fire.heat, st.warmth(here)])
	_expect(st.warmth(c.position + Vector3(0, 0.1, -6.0)) == 0.0, "but not outside")
	_expect(w.fire.global_position.distance_to(st.fire.global_position) > 100.0, "the camp fire is still at the camp")
	_expect(not p.crouched, "he has got up")
	st.fire.fuel = 0.001
	st.fire.heat = 0.05
	for i in 200:
		await process_frame
	await look.call(Vector3(0.9, 0.12, 0.1), st.front)
	_expect(st.state == st.OUT and st.ready_for(p), "burned out, it can be lit again")
	# steps
	var heard: Dictionary = w.sound.heard
	for q: Array in [[c.position + Vector3(0.2, 0.15, -1.9), PI, "the cabin's floor", true], [w.built.tower.position + Vector3(2.1, 14.1, -1.5), PI, "the tower's deck", true], [w.at(850, 255, 0.1), PI * 0.5, "the snow", false]]:
		var wood: int = heard.get("step_wood", 0)
		var snow: int = heard.get("step_snow", 0)
		p.position = q[0]
		p.velocity = Vector3.ZERO
		p.rotation.y = q[1]
		for i in 10:
			await physics_frame
		wood = heard.get("step_wood", 0) if q[3] else wood
		snow = heard.get("step_snow", 0)
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = KEY_W
			e.pressed = down
			Input.parse_input_event(e)
			for i in (100 if down else 1):
				await physics_frame
		var on: int = heard.get("step_wood", 0) - wood
		var off: int = heard.get("step_snow", 0) - snow
		_expect((on if q[3] else off) > 1 and (off if q[3] else on) == 0, "steps on %s (%d on wood, %d in snow)" % [q[2], on, off])
	print("all well" if bad == 0 else "%d wrong" % bad)
	quit(bad)
