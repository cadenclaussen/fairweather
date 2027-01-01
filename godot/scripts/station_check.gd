extends "res://scripts/over_check.gd"
## Plays the weather station (station_day.gd) without a window, with the real keys, in parts that can run at the same time:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/station_check.gd -- climb    up the marked way, through the door, and round the room
##   ... -- play   the notes, the radio, the torn page, the view and the fire
##   ... -- hands  his hands, wrists and arms while he reads and turns the knob, measured
##   ... -- saves  saving and loading at each step

const S := preload("res://scripts/station.gd")

func _run() -> void:
	Save.file = "user://station_check_%s.dat" % OS.get_cmdline_user_args()[0]
	await call("_" + OS.get_cmdline_user_args()[0])
	Save.on = true
	Save.clear()
	Save.on = false
	print("failures: ", failures)
	quit(failures)

func _there(step: int, at := Vector3(0.4, S.F + 0.03, 0.4)) -> Node:
	await _day(D.FOG_END)
	d.step = D.OVER_ICE
	d.three.over.begin()
	d.step = step
	d.next_goal = ""
	d.three.visit.resume({})
	w.player.position = w.station.to_global(at)
	w.player.velocity = Vector3.ZERO
	if not w.station.has(w.player.position): # out of doors: on the ground
		w.player.position = w.at(w.player.position.x, w.player.position.z, 0.05)
	for i in 20:
		await physics_frame
	return d.three.visit

func _in(x: float, z: float) -> Vector2:
	return S.AT + Vector2(x, z)

func _climb() -> void:
	await _there(D.STATION, Vector3(40, 0, 60))
	var ledge: Vector2 = d.three.over.LEDGE
	w.player.position = w.at(ledge.x, ledge.y, 0.03)
	for i in 10:
		await physics_frame
	var n := 0
	var steepest := 0.0
	for q: Vector2 in S.WAY:
		if await _walk_to(q, 1.2, 1500):
			n += 1
		steepest = maxf(steepest, w._slope(q.x, q.y))
	_expect(n == S.WAY.size(), "he walks up the marked way (%d of %d, slope %.2f)" % [n, S.WAY.size(), steepest])
	for i in 15:
		await physics_frame
	_expect(d.step == D.STATION and w.player.is_on_floor(), "and the story waits for him to go in")
	var came := await _walk_to(_in(0.55, 4.2), 0.35) and await _walk_to(_in(0.55, 2.4), 0.35, 300) and await _walk_to(_in(0.5, 1.2), 0.35, 300)
	_expect(came and w.station.has(w.player.position), "up the steps and through the door (%s)" % w.station.to_local(w.player.position).snapped(Vector3.ONE * 0.01))
	_expect(d.step == D.SEARCH, "he sees what has happened here")
	await _listen()
	for q: Vector2 in [Vector2(0.2, 0.3), Vector2(0.7, -1.5), Vector2(-0.3, -1.6), Vector2(-1.0, -1.5), Vector2(-0.1, -1.4), Vector2(0.3, 0.6), Vector2(-1.0, 1.0), Vector2(-2.37, 1.35), Vector2(-3.4, 1.1), Vector2(-4.0, 0.0), Vector2(-3.9, 0.8), Vector2(-2.4, 1.3), Vector2(-1.0, 1.0), Vector2(0.4, 0.74), Vector2(1.9, 0.74), Vector2(2.6, 0.1), Vector2(1.9, 0.74), Vector2(0.5, 0.9), Vector2(0.55, 2.3), Vector2(0.55, 4.2)]:
		_expect(await _walk_to(_in(q.x, q.y), 0.35, 300), "he can walk to %s" % q)
	# and he cannot go through anything
	for q: Array in [[Vector2(-2.5, 4.2), Vector2(-2.5, 0.0)], [Vector2(-6.4, 0.0), Vector2(0, 0)], [Vector2(0, -4.0), Vector2(0, 0)], [Vector2(6.4, 0.8), Vector2(0, 0.8)]]:
		var from: Vector2 = _in(q[0].x, q[0].y)
		w.player.position = Vector3(from.x, w.height(from.x, from.y) + 1.0, from.y)
		for i in 30:
			await physics_frame
		await _walk_to(_in(q[1].x, q[1].y), 0.4, 120)
		_expect(not w.station.has(w.player.position), "not through the wall from %s" % q[0])
	w.player.position = w.station.to_global(Vector3(0.9, S.F + 0.05, -0.9)) # nor from one room into the other but through the way between them
	for i in 10:
		await physics_frame
	await _walk_to(_in(2.6, -0.9), 0.4, 90)
	_expect(w.station.to_local(w.player.position).x < S.PART, "nor through the wall between the rooms")
	# nothing stands in the air
	for t: Array in [[w.station.pad, 0.765], [w.station.radio, 0.80]]:
		_expect(absf(t[0].position.y - S.F - t[1]) < 0.002, "it stands on its table")
	var low := INF
	for x: float in [-5.2, 0.0, 5.2]:
		for z: float in [-2.7, 0.0, 2.7]:
			low = minf(low, w.height(S.AT.x + x, S.AT.y + z) - S.GROUND)
	_expect(low > -0.05 and low < 0.05, "the ground under it is level (%.3f)" % low)

func _press(what: String, most := 600) -> bool:
	var n := 0
	while not d.asked and n < most:
		await process_frame
		n += 1
	var right: bool = d.asked == what
	if not right:
		print("note: it says '%s', not '%s'" % [d.asked, what])
	for i in 20:
		await process_frame
	d.asked = ""
	return right

func _over_(what: int, most := 3000) -> float:
	var n := 0
	while (d.step != what or d.busy) and n < most:
		await process_frame
		n += 1
	return n / 30.0

## Everything that decides how the lake looks, except the ripples that the wind moves
func _lake() -> Array:
	var all := []
	for q: Dictionary in RenderingServer.get_shader_parameter_list(w.lake.mat.shader.get_rid()):
		all.append(w.lake.mat.get_shader_parameter(q.name))
	return all

func _play() -> void:
	var v := await _there(D.SEARCH, Vector3(-2.37, S.F + 0.03, 1.3))
	var wide: float = w.player.cam.fov
	_expect("notes" in await _use(w.station.to_global(S.PAD + Vector3(0, 0, 0.07))), "he can read her notes")
	_expect(await _press("Turn the page"), "he reads the first page, and turns it")
	_expect(await _press("Stop reading"), "and the second")
	var long := await _over_(D.VOICE)
	_expect(d.step == D.VOICE and _free() and w.evening.noon == 1.0, "the radio crackles, and it is afternoon (%.0f s)" % long)
	_expect(w.station.pad.turned == ([1.0, 0.0, 0.0, 0.0] as Array[float]), "the second page lies open")
	_expect(not d.three.mist.visible, "the fog is gone")
	_expect(d.three.visit.hiss() > 0.0 and w.sound != null, "the radio can be heard")
	for q: Vector2 in [Vector2(-1.0, 1.0), Vector2(0.3, 0.4), Vector2(0.0, -1.55)]:
		await _walk_to(_in(q.x, q.y), 0.3, 300)
	_expect("radio" in await _use(w.station.to_global(S.RADIO + Vector3(0, 0.1, 0.1))), "he can turn it up")
	var lines := {}
	var n := 0
	while d.step == D.VOICE and n < 2400:
		await process_frame
		n += 1
		if d.speaking:
			lines[d.saying[1]] = true
	_expect(lines.has("Four of us, in three days.") and lines.has("Collect the case. Nobody walks out."), "he hears the voice (%.0f s)" % (n / 30.0))
	_expect(d.step == D.TORN and _free(), "and then he can read on")
	for q: Vector2 in [Vector2(0.3, 0.4), Vector2(-1.0, 1.0), Vector2(-2.3, 1.3)]:
		await _walk_to(_in(q.x, q.y), 0.3, 300)
	_expect("Read on" in await _use(w.station.to_global(S.PAD + Vector3(0, 0, 0.07))), "the last pages")
	_expect(await _press("Turn the page"), "he reads of the two men and of Viktor's cave")
	_expect(await _press("Stop reading"), "and the page she tore")
	_expect(w.station.pad.turned == ([1.0, 1.0, 1.0, 0.0] as Array[float]), "which lies open")
	long = await _over_(D.OUTSIDE)
	_expect(d.step == D.OUTSIDE and _free(), "and goes out (%.0f s)" % long)
	for q: Vector2 in [Vector2(-1.0, 1.0), Vector2(0.5, 1.2), Vector2(0.55, 2.4), Vector2(0.55, 4.2)]:
		await _walk_to(_in(q.x, q.y), 0.4, 300)
	for i in range(S.WAY.size() - 1, S.WAY.size() - 6, -1):
		if d.busy:
			break
		await _walk_to(S.WAY[i], 1.2, 900)
	n = 0
	while not d.busy and n < 60:
		await process_frame
		n += 1
	_expect(d.busy and d.step == D.OUTSIDE, "the view stops him on his way down")
	var seen := _lake()
	var same := true
	var jump := 0.0
	var was: Vector3 = w.player.cam.global_position
	n = 0
	lines = {}
	while d.step == D.OUTSIDE and n < 1800:
		await process_frame
		n += 1
		same = same and _lake() == seen
		jump = maxf(jump, was.distance_to(w.player.cam.global_position))
		was = w.player.cam.global_position
		if d.speaking:
			lines[d.saying[1]] = true
	_expect(same and lines.size() == 2, "he understands the blue lake, which stays as it is (%.0f s)" % (n / 30.0))
	_expect(jump < 0.15, "he is not thrown about (%.2f m in a frame)" % jump)
	n = 0
	while d.busy and n < 2400:
		await process_frame
		n += 1
		if d.speaking:
			lines[d.saying[1]] = true
	for i in 200: # the picture comes back
		await physics_frame
	_expect(lines.has("That's why I said no.") and _free(), "he tells Tomas, and the day is over (%.0f s)" % (n / 30.0))
	_expect(d.from_fire() < 6.0 and w.evening.now == 1.0 and not w.evening.morning, "by the fire, at night")
	_expect(absf(w.player.cam.fov - wide) < 0.1 and absf(w.player.cam.position.y - 1.66) < 0.1, "and he sees as before (%.0f, %.2f)" % [w.player.cam.fov, w.player.cam.position.y])

var worst := {}
func _note_(what: String, x: float, t: float) -> void:
	if not worst.has(what) or x > worst[what][0]:
		worst[what] = [x, t]

func _wrist(c: Node3D, who: int) -> float:
	var h: Node3D = c.hands[who]
	return rad_to_deg((-h.basis.z).angle_to(h.position - c.sleeves[who].elbow))

## How each hand moves, and whether any of it goes into the desk, the page or the radio
func _watch(c: Node3D, what: String) -> void:
	var was := [Vector3.INF, Vector3.INF]
	while c.on:
		await process_frame
		if d.asked and randf() < 0.1:
			d.asked = ""
		for who in 2:
			var h: Node3D = c.hands[who]
			if not h.visible:
				if was[who] != Vector3.INF:
					var q: Vector3 = w.player.cam.global_transform.affine_inverse() * c.to_global(was[who])
					var half := tan(deg_to_rad(w.player.cam.fov * 0.5))
					_note_("gone in sight", 1.0 if q.z < 0.0 and absf(q.y / q.z) < half + 0.12 and absf(q.x / q.z) < half * 1.78 + 0.12 else 0.0, c.t)
				was[who] = Vector3.INF
				continue
			if c.eye.y < 1.4:
				_note_(what + " wrist %d" % who, _wrist(c, who), c.t)
				if Engine.get_process_frames() % 9 == 0 and OS.get_cmdline_user_args().has("all"):
					print("note: %s %.2f hand %d wrist %.0f at %.2v" % [what, c.t, who, _wrist(c, who), h.position])
			if was[who] != Vector3.INF:
				_note_(what + " step %d" % who, was[who].distance_to(h.position) * 1000.0, c.t)
			was[who] = h.position
			if Engine.get_process_frames() % 5 == 0:
				for q: Vector3 in h.points():
					var p: Vector3 = h.transform * q
					if what == "radio":
						var r: Vector3 = c.box.affine_inverse() * p
						var k := Vector2(r.x - 0.088, r.y - 0.066)
						if absf(r.x) < 0.155 and r.y > 0.0 and r.y < 0.19:
							_note_("in the front", (0.1005 - r.z) * 1000.0, c.t)
						if r.y < 0.0 and absf(r.x) < 0.5 and r.z < 0.31:
							_note_("in the table", -r.y * 1000.0, c.t)
						if r.z > 0.104 and r.z < 0.126 and c.t > c.TAKES and c.t < c.TURNS[1]:
							_note_("in the knob", (0.019 - k.length()) * 1000.0, c.t)
							if k.length() < 0.0165 and OS.get_cmdline_user_args().has("all"):
								print("note: deep at %.2f %.3v in the hand %.3v" % [c.t, r, q])
					elif p.z < -0.50 and p.y > 0.60:
						_note_("in the desk", (0.765 - p.y) * 1000.0, c.t)
						_note_("in the desk, hand %d" % who, (0.765 - p.y) * 1000.0, c.t)

func _hands() -> void:
	var v := await _there(D.SEARCH, Vector3(-2.37, S.F + 0.03, 1.3))
	v.read.read(false)
	d.busy = true
	await _watch(v.read, "pad")
	v.read.read(true)
	await _watch(v.read, "pad")
	w.player.position = w.station.to_global(Vector3(0.0, S.F + 0.03, -1.5))
	w.player.rotation.y = 0.0
	v.hear.begin()
	await _watch(v.hear, "radio")
	for k: String in worst:
		print("note: %s %.1f at %.2f s" % [k, worst[k][0], worst[k][1]])
	for who in 2:
		_expect(worst["pad wrist %d" % who][0] < 65.0, "his wrist %d bends as one can (%.0f)" % [who, worst["pad wrist %d" % who][0]])
		_expect(worst["pad step %d" % who][0] < 45.0, "and it does not jump (%.0f mm)" % worst["pad step %d" % who][0])
	_expect(worst["radio wrist 0"][0] < 65.0 and worst["radio step 0"][0] < 45.0, "nor at the radio (%.0f, %.0f mm)" % [worst["radio wrist 0"][0], worst["radio step 0"][0]])
	_expect(worst["gone in sight"][0] == 0.0, "no hand disappears before his eyes")
	for k: String in ["in the desk", "in the front", "in the table", "in the knob"]:
		_expect(worst.get(k, [0.0])[0] < 3.0, "no part of it is %s (%.1f mm)" % [k, worst.get(k, [0.0])[0]])

func _saves() -> void:
	for step: int in [D.STATION, D.SEARCH, D.VOICE, D.TORN, D.OUTSIDE, D.THREE_END]:
		await _there(step, Vector3(0.4, S.F + 0.03, 0.4) if step not in [D.STATION, D.THREE_END] else Vector3(0.55, 0.3, 4.8))
		if step > D.SEARCH:
			w.evening.afternoon(0.45)
		d.lines.clear()
		d.speaking = false
		Save.on = true
		_expect(d.can_save(), "it can save at %s" % D.GOALS[step])
		Save.keep(d)
		Save.on = false
		await _day(D.FIND_TOMAS)
		Save.on = true
		_expect(Save.restore(d) and d.step == step, "and comes back to it (%s)" % Save.where().get_slice("·", 0).strip_edges())
		Save.on = false
		for i in 10:
			await physics_frame
		_expect(w.player.is_on_floor(), "on his feet")
		if step in [D.SEARCH, D.VOICE, D.TORN, D.OUTSIDE]:
			_expect(w.station.has(w.player.position), "in the room, %s" % ("with the fog gone" if step > D.SEARCH else "early"))
			_expect(step == D.SEARCH or not d.three.mist.visible, "as it was")
