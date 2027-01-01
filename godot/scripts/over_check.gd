extends "res://scripts/three_check.gd"
## Plays the crossing in the fog (over_ice.gd) without a window, with the real keys, in parts that can run at the same time:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/over_check.gd -- hide     he lies down, hears them, goes round the one who waits, and ashore
##   ... -- stand   he stays on his feet, and is shot     ... -- slide    he slides at them      ... -- idle    he never gets off the flags
##   ... -- sneak   he creeps up behind the one who waits, with the knife      ... -- feet     their boots, hands and turns, measured
##   ... -- alarm  he walks towards them while they talk, and lies down again
##   ... -- far     he runs away from them                 ... -- saves    saving and loading

func _run() -> void:
	Save.file = "user://over_check_%s.dat" % OS.get_cmdline_user_args()[0]
	await call("_" + OS.get_cmdline_user_args()[0])
	Save.on = true
	Save.clear()
	Save.on = false
	print("failures: ", failures)
	quit(failures)

func _out(s := -1.0, step := -1) -> void:
	await _day(D.FOG_END)
	d.step = D.OVER_ICE if step < 0 else step
	d.three.over.begin()
	d.next_goal = ""
	var o: Node = d.three.over
	var at: Vector2 = o.flags.at(o.FROM if s < 0.0 else s)
	w.player.position = o._on(at) + Vector3.UP * 0.03
	for i in 10:
		await physics_frame

func _walk_to(p: Vector2, near := 1.0, most := 2400, low := false) -> bool:
	var n := 0
	_key(KEY_C, low)
	while _flat().distance_to(p) > near and n < most and not d.over and not d.three.over.shot:
		_key(KEY_W, not d.busy)
		_look(_ground(p, 1.2))
		await physics_frame
		n += 1
	_key(KEY_W, false)
	return n < most

func _hide() -> void:
	await _day(D.FOG_END)
	w.player.position = w.at(3.4, 2.6, 0.05)
	for i in 10:
		await physics_frame
	var said := await _use(w.tomas.global_position + Vector3.UP * 0.9)
	var took := await _listen()
	var o: Node = d.three.over
	_expect(d.step == d.OVER_ICE and _free() and w.lake.is_ice(w.player.position), "%s: he is out on the ice (%.0f s)" % [said.strip_edges(), took])
	_expect(o.flags.near(w.player.position)[0] < 2.0 and o.flags.get_child_count() > 40, "beside the flags (%d)" % o.flags.get_child_count())
	_expect(d.three.mist.inside > 0.9 or d.three.mist.deep(w.player.position) > 0.9, "in the fog")
	var n := 0
	var clock := 0
	var s: float = o.FROM
	while d.step == d.OVER_ICE and n < 60:
		s += 6.0
		await _walk_to(o.flags.at(s))
		n += 1
	_expect(d.step == d.DOWN and o.men.size() == 2, "the men come (at %.0f m)" % s)
	_expect(o._far(o.men[0]) > o.LOST, "out of the fog, not out of nothing (%.0f m)" % o._far(o.men[0]))
	_expect(not d.can_save(), "and it does not save now")
	var side: Vector2 = o.flags.ahead(s)
	var bush := _flat() + Vector2(-side.y, side.x) * 7.5
	await process_frame
	await process_frame
	_expect("Get down" in d.hud.prompt.text, "the screen says how to get down (%s)" % d.hud.prompt.text.strip_edges())
	await _walk_to(bush, 0.8)
	_key(KEY_C, true)
	var least := INF
	var most_sure := 0.0
	var lines := {}
	n = 0
	while d.step == d.DOWN and n < 30 * 150 and not d.over:
		await process_frame
		if o.men:
			least = minf(least, o._far(o.men[0]))
			_look(o.men[0].position + Vector3.UP)
		most_sure = maxf(most_sure, o.sure)
		if d.speaking:
			lines[d.saying[1]] = true
		n += 1
	_expect(d.step == d.ONWARD, "they go on, and so can he (%.0f s)" % (n / 30.0))
	_expect(least > o.LOW[0] + 1.0 and least < 12.0, "they came near enough to be seen and heard (%.1f m)" % least)
	_expect(most_sure < 0.35, "and noticed nothing (%.2f)" % most_sure)
	_expect(lines.has("So she's alive.") and lines.has("The ice. It does that all day."), "he has heard that she is alive (%d lines)" % lines.size())
	_key(KEY_C, false)
	await _listen()
	_expect(o.men.size() == 1, "one of them is left")
	# on along the flags until he is seen
	n = 0
	s = o.flags.near(w.player.position)[1]
	while d.step == d.ONWARD and n < 90:
		s += 5.0
		await _walk_to(o.flags.at(s))
		n += 1
	_expect(d.step == d.AROUND and not o.shot, "he sees him before he is seen (%.0f m)" % o._far(o.men[0]))
	_expect(o.sure < 0.3, "in time (%.2f)" % o.sure)
	var a: Vector2 = o.flags.ahead(s)
	side = Vector2(-a.y, a.x)
	for q: Array in [[0.0, 16.0], [18.0, 18.0], [38.0, 15.0]]:
		_expect(await _walk_to(o.flags.at(s + q[0]) + side * q[1], 1.2), "round him, %.0f m to the side (sure %.2f, ice %.2f)" % [q[1], o.sure, w.lake.strain])
	n = 0
	while d.step != d.STATION and n < 60 and not o.shot:
		s = o.flags.near(w.player.position)[1]
		await _walk_to(o.flags.at(s + 8.0))
		n += 1
	await _listen()
	n = 0
	while not _free() and n < 900:
		await process_frame
		n += 1
	_expect(d.step == d.STATION and _free() and w.player.position.y > 60.0, "and he is ashore, out of the fog (%.0f m up, fog %.2f)" % [w.player.position.y, d.three.mist.inside])

func _caught(what: String) -> void:
	var o: Node = d.three.over
	_expect(o.shot, what)
	var n := 0
	while not d.over and n < 200:
		await process_frame
		n += 1
	_expect(d.over and d.killed != "", "%s (%s, rifle up %.1f)" % ["and it is over", d.killed, o.men[0].aim])

func _meet_them() -> Node:
	await _out()
	var o: Node = d.three.over
	await _walk_to(o.flags.at(o.MEETS + 2.0))
	_expect(d.step == d.DOWN, "the men come")
	return o

func _stand() -> void:
	var o := await _meet_them()
	var warned := -1
	var n := 0
	while not o.shot and n < 3000:
		await process_frame
		n += 1
		if o.startled and warned < 0:
			warned = n
			print("note: noticed at %.1f m" % o._far(o.men[0]))
	_expect(warned > 0 and n - warned > 45, "first there is a warning (%.1f s before)" % ((n - warned) / 30.0))
	await _caught("standing on the flags he is seen")

func _slide() -> void:
	var o := await _meet_them()
	_look(_ground(o.flags.at(o.MEETS + 30.0), 1.2))
	_key(KEY_R, true)
	var n := 0
	while not o.shot and n < 900:
		await process_frame
		n += 1
	_key(KEY_R, false)
	_expect(w.sound.heard.get("push", 0) > 0, "he slides")
	await _caught("sliding he is heard")

func _idle() -> void:
	var o := await _meet_them()
	_key(KEY_C, true)
	var n := 0
	while not o.shot and d.step == d.DOWN and n < 30 * 120:
		await process_frame
		n += 1
	print("note: lying in the middle of the way: ", "shot" if o.shot else "not noticed", ", sure ", o.sure)
	_expect(o.shot or d.step == d.ONWARD, "it goes on, one way or the other (%.0f s)" % (n / 30.0))

func _far() -> void:
	var o := await _meet_them()
	_key(KEY_SHIFT, true)
	await _walk_to(o.flags.at(20.0), 2.0, 3000)
	_key(KEY_SHIFT, false)
	_key(KEY_C, true)
	var n := 0
	while not o.shot and d.step == d.DOWN and n < 30 * 200:
		await process_frame
		n += 1
	_expect(o.shot or d.step == d.ONWARD, "running away does not stop the story (%s, %.0f s)" % ["shot" if o.shot else "they have talked", n / 30.0])

func _sneak() -> void:
	await _out(440.0, D.ONWARD)
	var o: Node = d.three.over
	o._post()
	for i in 20:
		await process_frame
	var m: Node3D = o.men[0]
	_expect(absf(o.flags.near(m.position)[1] - o.POST) < 1.0, "he waits at his flag")
	# behind him, wherever he looks now
	var back := Vector2(m.position.x, m.position.z) - Vector2(sin(m.rotation.y), cos(m.rotation.y)) * 7.0
	w.player.position = o._on(back) + Vector3.UP * 0.03
	_key(KEY_C, true)
	for i in 30:
		await process_frame
	await _listen()
	_look(m.position + Vector3.UP * 1.3)
	d._slash()
	for i in 30:
		await process_frame
	_expect(d.saying.size() > 1 and "One shot" in d.saying[1] and not d.knife.out, "he says why he does not use the knife")
	await _listen()
	var n := 0
	while not o.shot and n < 900:
		_key(KEY_W, true)
		_look(m.position + Vector3.UP * 1.0)
		await physics_frame
		n += 1
	_key(KEY_W, false)
	_expect(o._far(m) > 1.2, "he is heard before he can touch him (%.1f m)" % o._far(m))
	await _caught("creeping up on him")

## Both men walk, stop, turn and take aim: no boot slides, none is in the ice or above it, the legs reach them, and the hands stay on the rifle
func _feet() -> void:
	await _start(1)
	for which in 2:
		most.clear()
		when.clear()
		var m: Node3D = preload("res://scripts/lookout.gd").new(which)
		w.add_child(m)
		m.stand(Vector3(100, w.lake.TOP, -500), 0.4)
		var was := {}
		var t := 0.0
		for q: Array in [[0.5, {}], [6.0, {"head_for": Vector2(130, -470), "want": 1.35}], [3.0, {"want": 0.0}], [3.5, {"face": -1.9}], [3.0, {"face": 2.0}], [1.5, {"aims_to": 1.0}], [1.5, {"aims_to": 0.0}], [5.0, {"head_for": Vector2(60, -520), "want": 1.55}], [0.4, {"want": 0.0}], [3.0, {"want": 1.35}], [2.5, {"want": 0.0}]]:
			for k: String in q[1]:
				m.set(k, q[1][k])
			for i in int(q[0] * 30.0):
				await process_frame
				t += 1.0 / 30.0
				var now := {}
				for j in 2:
					var side: String = [".L", ".R"][j]
					var b: Dictionary = m.boots[j]
					var ankle: Vector3 = m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone("foot" + side)).origin
					var should: Vector3 = m.global_transform * m._feet()[j].origin
					now["ankle" + side] = ankle
					now["hand" + side] = m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone("wrist" + side)).origin
					now["sole" + side] = Vector3(b.x, 0, b.z)
					now["down" + side] = b.up < 0.0
					_note("reach", ankle.distance_to(should), t)
					_note("low", m.position.y + 0.07 - ankle.y, t)
				if was:
					for k: String in now:
						if k.begins_with("down"):
							continue
						var moved: float = (now[k] as Vector3).distance_to(was[k])
						var side := k.right(2)
						if k.begins_with("sole") and now["down" + side] and was["down" + side]:
							_note("slides", moved, t)
						elif k.begins_with("hand"):
							_note("hand", moved * 30.0, t)
						elif k.begins_with("ankle"):
							_note("ankle", moved * 30.0, t)
				was = now
		print("note: ", ["first", "second"][which], " man")
		_most("slides", 0.002, "no boot slides on the ice (m)")
		_most("reach", 0.03, "his legs reach his boots (m)")
		_most("ankle", 6.5, "his feet never jump (m/s)")
		_most("hand", 3.6, "nor his hands (m/s)")
		m.queue_free()

func _saves() -> void:
	Save.on = true
	await _out(200.0)
	d.keep_now()
	_expect(Save.read().now.step == "OVER_ICE" and Save.read().mark == "OVER_ICE", "it is saved out on the ice")
	await _again()
	var o: Node = d.three.over
	_expect(d.step == d.OVER_ICE and o.flags != null and w.lake.is_ice(w.player.position), "after loading he is by the flags")
	_expect(d.three.mist.front == d.three.mist.FULL and w.lake.softer and w.lake.on, "in the fog, on the same ice")
	d.step = d.ONWARD
	w.player.position = o._on(o.flags.at(300.0)) + Vector3.UP * 0.03
	o._post()
	for i in 20:
		await physics_frame
	d.keep_now()
	_expect(Save.read().mark == "ONWARD", "and after the two have gone")
	await _again()
	_expect(d.step == d.ONWARD and d.three.over.men.size() == 1 and d.three.over.stage == 4, "one of them waits ahead")
	Save.restart_day()
	await _again()
	_expect(d.step == d.ONWARD and w.player.position.distance_to(d.three.over.men[0].position) > 60.0, "dying leads back to here, far enough from him")
	Save.on = false

## The game is closed and opened again
func _again() -> void:
	w.free()
	await _start(0)
	_expect(Save.restore(d), "it loads")
	for i in 40:
		await physics_frame

func _alarm() -> void:
	var o := await _meet_them()
	_key(KEY_C, true)
	var a: Vector2 = o.flags.ahead(o.MEETS)
	await _walk_to(_flat() + Vector2(-a.y, a.x) * 7.0, 0.8, 900, true)
	var lines := {}
	var up := -1
	var n := 0
	while d.step == d.DOWN and not o.shot and n < 30 * 160:
		await process_frame
		n += 1
		if o.stage == 2 and d.speaking:
			_expect(not o.startled or "there" in d.saying[1] or d.saying[1] == "...Nothing.", "nobody chats while they listen") if o.startled and not lines.has("_") else null
			if o.startled:
				lines["_"] = true
			lines[d.saying[1]] = true
			if up < 0 and "alive" in d.saying[1]:
				up = n
				_key(KEY_C, false)
		if up > 0 and not lines.has("_"): # a few steps towards them, until they hear him
			_look(o.men[0].position + Vector3.UP)
			_key(KEY_W, true)
		elif up > 0:
			_key(KEY_W, false)
			_key(KEY_C, true)
	_expect(up > 0 and lines.has("Who's there?") and not o.shot, "he walks up to them, they hear it, and he gets down again in time")
	_expect(lines.has("...Nothing.") and lines.has("Then listen for her. You take the shore. I'll go back up the flags and wait.") and d.step == d.ONWARD, "they calm down and finish what they were saying")
