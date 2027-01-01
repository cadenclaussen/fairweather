extends SceneTree
## Plays the scenes by the fire with the real key, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/meal_check.gd -- eat      or: eat furs own (the bear's fur on, his old knife), talks (chat.gd)
## Nothing may jump, no wrist may bend further than a wrist does, no arm may go through a leg, and each slice must reach a mouth.
var bad := 0
var most := {}
var when := {}

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1

func _note(what: String, much: float, t: float) -> void:
	if much > most.get(what, -INF):
		most[what] = much
		when[what] = t

func _initialize() -> void:
	_run()

func _use() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_E
		e.pressed = down
		Input.parse_input_event(e)

func _stand(w: Node3D, c: Node3D, at: Vector3, face: Vector3) -> void:
	var p: CharacterBody3D = w.player
	var q := c.to_global(at)
	p.global_position = Vector3(q.x, w.height(q.x, q.z) + 0.05, q.z)
	p.velocity = Vector3.ZERO
	w.bases.last = Vector2i.MAX # he may come from far away
	w.bases.update_around(p.global_position)
	for i in 30:
		await physics_frame
	var d: Vector3 = face - p.cam.global_position
	p.rotation.y = atan2(-d.x, -d.z)
	p.cam.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	for i in 3:
		await process_frame

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for i in 10:
		await process_frame
	var args := OS.get_cmdline_user_args()
	if args.has("furs"):
		preload("res://scripts/pelt.gd").wear(true)
	if args.has("talks"):
		await _talks(w)
	else:
		await _eat(w, args.has("own"))
	print("failures ", bad)
	quit(1 if bad else 0)

func _bent(elbow: Vector3, wrist: Vector3, knuckle: Vector3) -> float:
	return rad_to_deg((wrist - elbow).angle_to(knuckle - wrist))

## How near two limbs come, as lines
func _apart(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> float:
	var q := Geometry3D.get_closest_points_between_segments(a, b, c, d)
	return q[0].distance_to(q[1])

func _eat(w: Node3D, own: bool) -> void:
	var c: Node3D = w.fireside.meal
	var p: CharacterBody3D = w.player
	var had: Dictionary = w.built.had
	var ines: Node3D = w.fireside.ines
	var tomas: Node3D = w.tomas
	await _stand(w, c, Vector3(0.1, 0, 0.6), ines.eyes_at())
	_expect(w.built.near(p) != c, "without the tin there is nothing to share")
	had["peaches"] = true
	if not own:
		had["knife"] = true
	_expect(w.built.near(p) == c, "with it, looking at Ines: " + w.built.near(p).words(p))
	await _stand(w, c, Vector3(0.1, 0, 0.6), c.tomas_eyes())
	_expect(w.built.near(p) == c, "and looking at Tomas")
	w.cold.health = 0.4
	var arm0: Transform3D = tomas.skel.get_bone_global_pose(tomas.skel.find_bone("wrist.R"))
	var bone := func(h: Node3D, n: String) -> Vector3: return h.skel.global_transform * h.skel.get_bone_global_pose(h.skel.find_bone(n)).origin
	_use()
	await process_frame
	await process_frame
	_expect(c.state == "eats", "E begins it")
	var last := {}
	var lines := []
	var before := -1.0
	var near := {"leg ines": INF, "leg tomas": INF}
	var mouth := {0: INF, 1: INF}
	var tin_up := 0.0
	var seconds := 0.0
	while c.state and seconds < 45.0:
		await process_frame
		seconds += 1.0 / 60.0
		if not c.state or c.t == before:
			continue
		before = c.t
		var t: float = c.t
		if w.hud.speech.text and (lines.is_empty() or lines[-1] != w.hud.speech.text):
			lines.append(w.hud.speech.text)
		var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z * 0.4, "tin": c.tin.global_position if c.tin.visible else null, "knife": c.knife.global_position if c.knife.visible else null, "blade": c.knife.global_transform * Vector3(0, c.tip, 0) if c.knife.visible else null,
			"ines hand": bone.call(ines, "wrist.L"), "ines elbow": bone.call(ines, "lowerarm01.L"), "ines finger": bone.call(ines, "finger2-3.L"), "ines head": ines.eyes_at(),
			"tomas hand": bone.call(tomas, "wrist.R"), "tomas elbow": bone.call(tomas, "lowerarm01.R"), "tomas finger": bone.call(tomas, "finger2-3.R"), "tomas head": c.tomas_eyes()}
		for who in 2:
			now["hand %d" % who] = c.hands[who].global_position if c.hands[who].visible else null
		for i in 3:
			now["slice %d" % i] = c.tin.slices[i].global_position if c.tin.slices[i].visible else null
		for n: String in now:
			if now[n] != null and last.get(n) != null:
				_note(n, (now[n] as Vector3).distance_to(last[n]), t)
		last = now
		# wrists
		_note("wrist of ines", _bent(now["ines elbow"], now["ines hand"], bone.call(ines, "finger3-1.L")) if c.ines.left > 0.3 else 0.0, t)
		_note("wrist of tomas", _bent(now["tomas elbow"], now["tomas hand"], bone.call(tomas, "finger3-1.R")) if c._out(c.HIS) > 0.3 else 0.0, t)
		for who in 2:
			if c.hands[who].visible and p.cam.is_position_in_frustum(c.hands[who].global_position):
				var s: Node3D = c.sleeves[who]
				var h: Node3D = c.hands[who]
				if s.get("elbow") is Vector3:
					_note("wrist of his %s" % ["right", "left"][who], _bent(c.to_global(s.elbow), h.global_position, h.global_transform * h._at_joint(3, 1)), t)
		# arms and legs: each about as thick as this
		if ines.left > 0.5:
			near["leg ines"] = minf(near["leg ines"], _apart(now["ines elbow"], now["ines hand"], bone.call(ines, "upperleg01.L"), bone.call(ines, "lowerleg01.L")))
		if c._out(c.HIS) > 0.5:
			near["leg tomas"] = minf(near["leg tomas"], minf(_apart(now["tomas elbow"], now["tomas hand"], bone.call(tomas, "upperleg01.R"), bone.call(tomas, "lowerleg01.R")), _apart(now["tomas elbow"], now["tomas hand"], bone.call(tomas, "lowerleg01.R"), bone.call(tomas, "foot.R"))))
		# the slices reach the mouths
		if c.tin.slices[0].visible and t > c.HERS + 2.0:
			mouth[0] = minf(mouth[0], (c.tin.slices[0].global_transform * Vector3(0, 0.047, 0)).distance_to(ines.mouth_at() * Vector3(0, -0.014, 0.004)))
		if c.tin.slices[1].visible and t > c.HIS + 2.0:
			mouth[1] = minf(mouth[1], (c.tin.slices[1].global_transform * Vector3(0, 0.047, 0)).distance_to(tomas.global_transform * c.tomas_mouth().origin))
		if c.tin.visible and t > 2.2 and t < 25.0:
			tin_up = maxf(tin_up, rad_to_deg(c.tin.global_basis.y.angle_to(Vector3.UP)))
	var quick := {"eye": 0.035, "way": 0.03, "tin": 0.035, "knife": 0.05, "blade": 0.06, "hand 0": 0.05, "hand 1": 0.04}
	for n: String in most:
		if n.begins_with("wrist"):
			_expect(most[n] < 68.0, "%s bends at most %.0f degrees (at %.1f s)" % [n, most[n], when[n]])
		else:
			_expect(most[n] < quick.get(n, 0.035), "%s moves at most %.3f m in a picture (at %.2f s)" % [n, most[n], when[n]])
	_expect(near["leg ines"] > 0.10 and near["leg tomas"] > 0.10, "no arm goes through a leg (nearest %.2f and %.2f m)" % [near["leg ines"], near["leg tomas"]])
	_expect(mouth[0] < 0.03 and mouth[1] < 0.03, "both slices reach a mouth (%.3f and %.3f m)" % [mouth[0], mouth[1]])
	_expect(tin_up < 20.0, "the tin is never tipped over (%.0f degrees)" % tin_up)
	_expect(lines.size() == 9, "%d lines are said" % lines.size())
	_expect(c.LONG < 32.0, "it is short: %.0f s" % c.LONG)
	_expect(not had.has("peaches") and had.has("ate") and w.cold.health == 1.0, "the tin is empty and he is healed")
	_expect(not p.held and w.hud.black.modulate.a < 0.02, "he goes on, and it is light")
	_expect(arm0.origin.distance_to(tomas.skel.get_bone_global_pose(tomas.skel.find_bone("wrist.R")).origin) < 0.02, "Tomas's hand lies on his knee as before")
	var at: Vector3 = c.tin.global_position
	_expect(absf(at.y - w.height(at.x, at.z)) < 0.03 and c.tin.is_inside_tree(), "the empty tin stands in the snow")
	_expect(w.built.near(p) != c, "and it cannot be done twice")
	for i in 90:
		await process_frame
	_expect(ines.left == 0.0 and ines.is_processing(), "Ines sits by herself again")

func _talks(w: Node3D) -> void:
	var c: Node3D = w.fireside.chat
	var p: CharacterBody3D = w.player
	w.built.had = {"bottle": true, "radio": true} # nothing else to talk about
	await _stand(w, c, Vector3(0.1, 0, 0.6), w.fireside.ines.eyes_at())
	_expect(w.built.near(p) == null, "with nothing found there is nothing to tell")
	# finding the cabin and the tower by being there
	var was := p.global_position
	p.set_physics_process(false)
	for at: Vector3 in [w.built.cabin.to_global(Vector3(0, 0.5, 0)), w.built.tower.to_global(Vector3(1.8, w.built.tower.DECK + 0.1, 1.8))]:
		p.global_position = at
		for i in 70:
			await process_frame
	p.global_position = was
	p.set_physics_process(true)
	_expect(w.built.had.get("been", []) == ["cabin", "tower"], "he remembers the cabin and the tower: %s" % [w.built.had.get("been")])
	w.built.had["been"] = c.TALKS.keys()
	for k in c.TALKS.size():
		await _stand(w, c, Vector3(0.1, 0, 0.6), w.fireside.ines.eyes_at() if k % 2 else c.tomas_eyes())
		var it: Node3D = w.built.near(p)
		if not it:
			print("   ", c.to_local(p.global_position), " ", p.held, p.rolling, p.crouched, " busy ", w.fireside.busy(), " next ", c._next(), " eye ", p.cam.rotation)
		_expect(it == c, "E: " + (it.words(p) if it else "nothing"))
		_use()
		await process_frame
		await process_frame
		var eye: Vector3 = p.cam.global_position
		var way: Vector3 = p.cam.global_basis.z
		var step := 0.0
		var spin := 0.0
		var said := 0
		var text := ""
		var long: float = c.ends
		while c.state:
			await process_frame
			step = maxf(step, eye.distance_to(p.cam.global_position))
			spin = maxf(spin, way.angle_to(p.cam.global_basis.z) * 60.0)
			eye = p.cam.global_position
			way = p.cam.global_basis.z
			if w.hud.speech.text != text:
				text = w.hud.speech.text
				said += 1 if c.lines.any(func(q: Array) -> bool: return text.contains(q[2])) else 0
		_expect(said == c.TALKS[c.about].size() and long < 15.0 and step < 0.035 and spin < 3.0, "%s: %d lines in %.1f s, his eyes at most %.3f m in a picture, turning %.1f a second" % [c.about, said, long, step, spin])
	_expect(w.built.near(p) == null, "each is told once")
