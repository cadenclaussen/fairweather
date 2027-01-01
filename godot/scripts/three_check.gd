extends "res://scripts/crossing_check.gd"
## Plays the morning of Day 3 without a window, with the real keys, in parts that can run at the same time:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/three_check.gd -- dawn     waking up, and the fog
##   ... -- hunt    along the trail to the elk, its death and the meal       ... -- edge    the sound at the cliff, and walking over it
##   ... -- knife   he creeps up on it and cuts it before the cliff
##   ... -- hands   the last scene, measured, from all round                 ... -- saves   saving and loading at every step
var D: Dictionary = load("res://scripts/day_one.gd").get_script_constant_map() # the steps
var most := {}
var when := {}

func _note(what: String, much: float, t: float) -> void:
	if much > most.get(what, -INF):
		most[what] = much
		when[what] = t

func _most(what: String, at_most: float, words: String) -> void:
	_expect(most.get(what, INF) <= at_most, "%s: %.3f (at %.1f s)" % [words, most.get(what, INF), when.get(what, 0.0)])

func _day(step: int, stop := 0) -> void:
	await _start(1)
	d.crossing.seen = {"scarf": true}
	w.tomas.beat()
	d.step = step
	d.three.begin(stop)
	d.cold.health = 0.5
	if step > d.DAWN:
		d.three.mist.front = d.three.mist.FULL
	for i in 5:
		await process_frame

func _dawn() -> void:
	await _start(1)
	w.tomas.beat()
	d.step = d.DAY_END
	w.player.position = w.at(d.BED.x + 1.0, d.BED.y + 1.0, 0.05)
	var said := await _use(w.at(d.BED.x, d.BED.y, 0.1))
	var took := await _listen()
	_expect(d.step == d.DAWN and _free() and w.evening.morning, "%s: he wakes on Day 3 (%.0f s)" % [said.strip_edges(), took])
	_expect(d.three.mist.front == d.three.mist.FAR and d.three.trail.reach > 120.0, "the fog lies on the lake, and there is a trail (%.0f m)" % d.three.trail.reach)
	_expect(Save.where() == "" , "and no save is touched")
	w.player.position = w.at(3.4, 2.6, 0.05)
	for i in 10:
		await physics_frame
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	took = await _listen()
	_expect(d.step == d.SIGNS and _free() and d.three.mist.front == d.three.mist.FULL, "%s: the fog has come in (%.0f s)" % [said.strip_edges(), took])
	_expect(w.fire.heat > 0.3 and d.cold.his_life == 1.0, "the fire burns (%.2f)" % w.fire.heat)
	_expect(d.places.goal() != null, "the strip shows where the trail is")

func _hunt() -> void:
	await _day(D.SIGNS)
	var t: Node3D = d.three.trail
	var e: Node3D = d.three.stag
	w.player.position = w.at(-20, -46, 0.05)
	_expect(await _go([t.at(1.0)]), "he gets to the trail")
	_expect(d.step == d.STALK, "and sees it")
	var steps := []
	for s in range(4, int(t.long - t.LOST) - 1, 4):
		steps.append(t.at(float(s)))
	steps.append(t.at(t.long - t.LOST + 1.0))
	# walking, not running: then it lets him come nearer
	var ok := true
	var least := INF
	var slid := 0.0
	var was: Array = e.beast.paws.duplicate()
	var breaths: int = w.sound.heard.get("elk_breath", 0)
	var frames := 0
	var hid := 0 # how often it was lost in the fog after they had met
	var lifted := [1.0, 1.0, 1.0, 1.0]
	for p: Vector2 in steps:
		var n := 0
		while _flat().distance_to(p) > 1.2 and n < 600:
			_key(KEY_W, not d.busy)
			_look(_ground(p, 1.66))
			await physics_frame
			n += 1
			frames += 1
			least = minf(least, w.player.position.distance_to(e.position))
			if e.stop > hid and w.player.position.distance_to(e.position) > 32.0:
				hid = e.stop
			for i in 4:
				if e.beast.stepping[i] <= 0.0 and lifted[i] <= 0.0 and i < was.size():
					var a: Vector3 = e.beast.paws[i]
					slid = maxf(slid, Vector2(a.x - was[i].x, a.z - was[i].z).length())
			lifted = e.beast.stepping.duplicate()
			was = e.beast.paws.duplicate()
		ok = ok and n < 600
	_key(KEY_W, false)
	_expect(ok, "he can follow it all the way (%.0f s at a walk)" % (frames / 60.0))
	_expect(e.stop == 3 and d.three.told.has("first") and d.three.told.has("second"), "it went on twice as he came near (stop %d)" % e.stop)
	_expect(least > 4.0, "and never let him reach it (%.1f m)" % least)
	_expect(slid < 0.02, "its feet stand still on the ground (%.3f m)" % slid)
	_expect(w.sound.heard.get("elk_breath", 0) == breaths and w.sound.heard.get("elk_step", 0) > 20, "its steps are heard, its breath not from so far (%d, %d)" % [w.sound.heard.get("elk_step", 0), w.sound.heard.get("elk_breath", 0)])
	_expect(hid == 3, "each time it got out of his sight (%d)" % hid)
	_expect(w.sound.fog > 0.9, "the wind is quiet in the fog")
	for i in 30:
		await physics_frame
	_expect(d.step == d.BLOOD, "the tracks end")
	_expect(t.prints.filter(func(q: Decal) -> bool: return q.visible).size() > 8, "there were prints up to here")
	var n := 0
	while d.step == d.BLOOD and n < 1500:
		_key(KEY_W, not d.busy and w.player.position.distance_to(e.position) > 6.0)
		_look(_ground(Vector2(e.position.x, e.position.z), 1.0))
		await physics_frame
		n += 1
	_key(KEY_W, false)
	_expect(d.step == d.MERCY, "at the cliff it can go no further (%.0f s)" % (n / 60.0))
	_expect(w.sound.edge > 0.2 and w.sound.heard.get("echo", 0) > 3, "the sounds come back from the edge (%.2f, %d)" % [w.sound.edge, w.sound.heard.get("echo", 0)])
	_expect(w.sound.heard.get("stone", 0) == 1, "a stone has slipped over it (%.0f m, he stands at %.0v)" % [d.three.drop, w.player.position])
	while w.player.position.distance_to(e.position) > 1.9 and n < 2200:
		_key(KEY_W, true)
		_look(e.position + Vector3.UP * 0.7)
		await physics_frame
		n += 1
	_key(KEY_W, false)
	for i in 90:
		await physics_frame
	var said := await _use(e.position + Vector3.UP * 0.7)
	_expect(d.three.mercy != null, "%s: he kneels" % said.strip_edges())
	n = 0
	while d.asked == "" and n < 900:
		await process_frame
		n += 1
	_expect(d.asked == "Use the knife", "the knife waits for E (%.0f s)" % (n / 30.0))
	_key(KEY_E, true)
	await process_frame
	_key(KEY_E, false)
	n = 0
	while d.step != d.FOG_END and n < 30 * 80:
		await process_frame
		n += 1
	await _listen()
	_expect(d.step == d.FOG_END and _free(), "it is dead, and they have eaten (%.0f s)" % (n / 30.0))
	_expect(d.cold.health > 0.9 or d.cold.food > 0.3, "it gives him back his health (%.2f and %.2f)" % [d.cold.health, d.cold.food])
	_expect(w.sound.hush == 0.0 and not e.visible and w.sound.edge < 0.01, "and it is over")
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	await _listen()
	_expect(_free(), "he can go on")

## He creeps up on it, rushes at it, and cuts it, at every stop. It runs, and bleeds more, and lies down at the cliff all the same
func _knife() -> void:
	await _day(D.STALK)
	var t: Node3D = d.three.trail
	var e: Node3D = d.three.stag
	var got := []
	for stop in 3:
		if e.stop != stop:
			e.put(stop)
			_expect(false, "it waits at stop %d" % stop)
		var from: Vector2 = t.at(e.s - 15.0)
		w.player.position = w.at(from.x, from.y, 0.05)
		w.player.velocity = Vector3.ZERO
		_key(KEY_C, true)
		for i in 40:
			await physics_frame
		var n := 0
		while e.state == e.STANDS and n < 900:
			_key(KEY_W, true)
			_look(e.position + Vector3.UP * 1.1)
			await physics_frame
			n += 1
		got.append(w.player.position.distance_to(e.position))
		_key(KEY_C, false)
		_key(KEY_SHIFT, true)
		var was: int = e.hits.size()
		n = 0
		while e.hits.size() == was and n < 240:
			_look(e.position + Vector3.UP * 1.1)
			if n % 8 == 0 and e.middle().distance_to(w.player.cam.global_position) < 2.6:
				w.player.cam.get_children().filter(func(c: Node) -> bool: return c == d.knife)[0].cut()
			await physics_frame
			n += 1
		_key(KEY_SHIFT, false)
		_key(KEY_W, false)
		_expect(e.hits.size() == was + 1, "stop %d: he creeps to %.1f m, and cuts it (%.1f s)" % [stop, got[-1], n / 60.0])
		var s0: float = e.s
		for i in 120:
			await physics_frame
		_expect(e.s - s0 > 7.0 and e.state == e.GOES, "it runs (%.1f m in 2 s)" % (e.s - s0))
		n = 0
		while e.state == e.GOES and n < 3600:
			await physics_frame
			n += 1
	_expect(w.sound.heard.get("elk_snort", 0) == 3 and t.bled.size() == 3, "it snorts, and bleeds more after each")
	for i in 3:
		var q: Array = e.spots[e.hits[i][0]]
		_expect((q[0] as Vector3).y > e.beast.size * 0.7, "the wound is on its body")
	d.step = d.BLOOD
	var near: Vector2 = t.at(e.s - 10.0)
	w.player.position = w.at(near.x, near.y, 0.05)
	var n := 0
	while e.state != e.LIES and n < 600:
		await physics_frame
		n += 1
	w.player.position = e.position + e.global_basis * Vector3(1.9, 0.15, 0.0)
	_expect(e.state == e.LIES, "it lies down at the cliff")
	await physics_frame
	d._slash()
	n = 0
	while d.three.mercy == null and n < 400:
		await physics_frame
		n += 1
	_expect(d.three.mercy != null, "a click while it lies down counts: he kneels (%.1f s later)" % (n / 60.0))

func _edge() -> void:
	Save.file = "user://three_check.dat"
	Save.on = true
	Save.clear()
	await _day(D.BLOOD, 3)
	w.player.position = w.at(47, -200, 0.05)
	for i in 20:
		await physics_frame
	Save.clear() # what was kept before he stood here
	Save.keep(d)
	_expect(w.sound.edge < 0.15, "hardly an echo away from the cliff (%.2f)" % w.sound.edge)
	w.player.position = w.at(58, -214, 0.05)
	var n := 0
	var first := 0.0
	while not d.over and n < 2400:
		_key(KEY_W, true)
		_look(w.player.position + Vector3(0, 1.6, -5))
		if first == 0.0 and w.sound.edge > 0.5:
			first = w.player.position.z
		await physics_frame
		n += 1
	_key(KEY_W, false)
	_expect(first > -236.0 and first < 0.0, "the echo warns him before the edge (at z %.0f, he fell at %.0f)" % [first, w.player.position.z])
	_expect(d.over, "he falls")
	await create_timer(3.0).timeout
	_expect(d.hud.goal.text == "You walked over the edge", "the screen says so (%s)" % d.hud.goal.text)
	w.free()
	await _start(0)
	_expect(Save.restore(d), "he goes on where the tracks end: %s" % Save.where())
	_expect(d.step == d.BLOOD and absf(w.player.position.z + 200.0) < 2.0 and d.cold.health > 0.85 and d.three.stag.stop == 3, "all as it was (%.0f, health %.2f, stop %d)" % [w.player.position.z, d.cold.health, d.three.stag.stop])
	Save.clear()
	Save.on = false

func _saves() -> void:
	Save.file = "user://three_check2.dat"
	Save.on = true
	Save.clear()
	for q: Array in [["DAWN", 0], ["SIGNS", 0], ["STALK", 2], ["BLOOD", 3], ["MERCY", 3], ["FOG_END", 3]]:
		var n: int = D[q[0]]
		if w:
			w.free()
		await _day(n, q[1])
		w.player.position = w.at(3.4, 2.6, 0.05) if n < d.STALK or n == d.FOG_END else w.at(49, -206, 0.05)
		d.three.told = {"first": true}
		if d.three.stag:
			d.three.stag.scars([[30, Vector3.DOWN, 130.0]])
		Save.keep(d)
		w.free()
		await _start(0)
		var ok := Save.restore(d)
		for i in 40:
			await physics_frame
		var e: Node3D = d.three.stag
		_expect(ok and d.step == n and e.stop == q[1] and e.hits.size() == 1 and d.three.trail.bled.size() == 1 and d.three.told.has("first") and d.three.mist.front == (d.three.mist.FAR if n == d.DAWN else d.three.mist.FULL) and e.visible == (n != d.FOG_END), "%s: as it was (%s)" % [q[0], Save.where()])
		if n == d.MERCY:
			w.player.position = e.position + Vector3(0, 0.1, 1.9)
			for i in 10:
				await physics_frame
			_look(e.position + Vector3.UP * 0.7)
			for i in 4:
				await process_frame
			_expect(d.hud.prompt.text.contains("Kneel"), "and he can kneel beside it (%s)" % d.hud.prompt.text)
	Save.clear()
	Save.on = false

# ---------- the last scene

func _wrist(c: Node3D, who: int) -> float:
	var h: Node3D = c.hands[who]
	return rad_to_deg((-h.basis.z).angle_to(h.position - c.sleeves[who].elbow))

func _hands() -> void:
	for turn in 6:
		if w:
			w.free()
		await _day(D.MERCY, 3)
		d.step = d.MERCY
		var e: Node3D = d.three.stag
		e.lie()
		var a := turn * TAU / 6.0 + 0.3
		var on: Vector3 = e.position + e.global_basis * Vector3(sin(a) * 1.5, 0, cos(a) * 2.4)
		w.player.position = w.at(on.x, on.z, 0.05)
		for i in 60:
			await physics_frame
		d.three._kneel()
		var c: Node3D = d.three.mercy
		var was := {}
		var n := 0
		var mine: Array = []
		for m: MeshInstance3D in e.beast.find_children("*", "MeshInstance3D", true, false):
			mine.append(m)
		while is_instance_valid(c) and c.is_inside_tree() and n < 30 * 60 and d.three.mercy == c and c.after() < c.ENDS - 1.0:
			await process_frame
			n += 1
			if d.asked:
				d.asked = ""
			var t: float = c.t
			var eye: Vector3 = w.player.cam.global_position
			var now := {"eye": eye}
			for who in 2:
				if c.hands[who].visible:
					now["hand%d" % who] = c.hands[who].global_position
					_note("wrist%d" % who, _wrist(c, who), t)
					_note("arm%d" % who, c.hands[who].position.distance_to(c.shoulder(who)), t)
			for k: String in was:
				if now.has(k):
					_note(k, (now[k] as Vector3).distance_to(was[k]) * 30.0, t)
			was = now
			# he never comes too near to its antlers, its head or its back
			if turn == 0 or t < c.walk + 2.0:
				for q: Array in e.spots if n % 6 == 0 else []:
					_note("near", -eye.distance_to(e.skin_at(q)[0]), t)
			if turn == 0 and n % 5 == 0:
				_touch(c, e, t)
		_expect(c.held_at < INF, "from %.0f degrees: it plays to the end (%.0f s)" % [rad_to_deg(a), c.t])
	_most("eye", 2.6, "his eyes never jump (m/s)")
	_most("hand1", 2.2, "his left hand never jumps (m/s)")
	_most("hand0", 2.9, "his right hand never jumps, not even in the thrust (m/s)")
	_most("wrist0", 65.0, "his right wrist bends no more than it can")
	_most("wrist1", 62.0, "his left wrist bends no more than it can")
	_most("arm0", 0.71, "his right arm reaches it")
	_most("arm1", 0.70, "his left arm reaches it")
	_most("near", -0.28, "his face stays off it (m)")
	_most("deep", 0.03, # measured against the skin: between its points that bulges less than this takes it to
		 "his left hand does not sink in (m)")
	_most("off", 0.03, "and it does not float (m)")
	_most("tip", 0.03, "the knife goes in where the wound is (m)")
	_most("under", 0.03, "its head lies on the ground, not in it (m)")
	_most("over", 0.06, "and not above it (m)")

func _touch(c: Node3D, e: Node3D, t: float) -> void:
	var u: float = c.u
	if u > c.RESTS[1] + 0.2 and c.hands[1].visible:
		# the skin round his hand, and every point of the glove against the nearest plane of it
		var near := []
		for q: Array in e.spots:
			var k: Array = e.skin_at(q)
			if k[0].distance_to(c.hands[1].to_global(Vector3(0, 0, -0.09))) < 0.22:
				near.append([c.to_local(k[0]), c.global_basis.inverse() * (k[1] as Vector3)])
		var least := INF
		for p: Vector3 in c.hands[1].points():
			if p.z > 0.01:
				continue
			var at: Vector3 = c.hands[1].transform * p
			var all := 0.0
			var sum := 0.0
			for q: Array in near:
				var k := exp(-at.distance_squared_to(q[0]) / 0.003)
				sum += k * (at - (q[0] as Vector3)).dot(q[1])
				all += k
			least = minf(least, sum / maxf(all, 1e-9))
		_note("deep", -least, t)
		_note("off", least, t)
	if c.inside > 0.9:
		var tip: Vector3 = c.hands[0].transform * (c.grips[0].knife[0] as Transform3D) * Vector3(0, c.BLADE, 0)
		var cut: Vector3 = c._patch(c.on_cut).origin
		var off: Vector3 = tip - cut
		_note("tip", (off - c.into * off.dot(c.into)).length(), t)
	if c.after() > c.SINKS[1] + 0.5:
		var low := INF
		for q: Array in e.spots:
			if (q[2][0] as int) == e.beast.spine[-1]:
				var p: Vector3 = e.skin_at(q)[0]
				low = minf(low, p.y - w._soil(p.x, p.z))
		_note("under", -low, t)
		_note("over", low, t)
