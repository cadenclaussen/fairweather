extends SceneTree
## Plays the scenes of the missing crewman with the real key, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/crewman_check.gd -- bench     or: furs (the same with the bear's fur on), ways, fire
## bench: he sits down beside him, reads the note and gets up. ways: E from all round, and he can walk up there. fire: Ines gets the note.
## Nothing may jump, no hand or paper goes into anything, and no sleeve ends in the air.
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
	for i in 5:
		await process_frame
	var args := OS.get_cmdline_user_args()
	if args.has("furs"):
		preload("res://scripts/pelt.gd").wear(true)
	if args.has("ways"):
		await _ways(w)
	elif args.has("fire"):
		await _fire(w)
	else:
		await _bench(w)
	print("failures ", bad)
	quit(1 if bad else 0)

func _put(w: Node3D, at: Vector3, to: Vector3) -> void:
	var p: CharacterBody3D = w.player
	p.global_position = Vector3(at.x, w.height(at.x, at.z) + 0.05, at.z)
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(at.x - to.x, at.z - to.z)
	p.cam.rotation.x = -0.3
	for i in 30:
		await physics_frame

func _hands(c: Node3D, p: CharacterBody3D, t: float) -> void:
	for who in 2:
		if not c.hands[who].visible:
			continue
		_note("arm", c.hands[who].position.distance_to(c.shoulder(who)), t)
		var cloth: PackedVector3Array = c.sleeves[who].mesh.surface_get_arrays(0)[0]
		var body: bool = c.get("body") and c.body.visible
		for q in cloth.slice(cloth.size() - 19): # the open end of the sleeve
			if not body and p.cam.is_position_in_frustum(c.to_global(q)):
				_note("cut", 1.0, t)

func _moves(last: Dictionary, now: Dictionary, t: float) -> void:
	for k: Variant in last:
		if last[k] != null and now.get(k) != null:
			_note("%s" % k, (now[k] as Vector3).distance_to(last[k]) * 60.0, t)

# ---------- how deep something is in him: below zero is outside

var near := {}
func _learn(mesh: Mesh, round_: Vector3) -> void:
	for i in mesh.get_surface_count():
		if mesh.surface_get_name(i) in ["snow", "beard", "brows", "lashes"]:
			continue
		var a := mesh.surface_get_arrays(i)
		for k in a[Mesh.ARRAY_VERTEX].size():
			var v: Vector3 = a[Mesh.ARRAY_VERTEX][k]
			if v.distance_to(round_) < 0.30:
				var c := Vector3i((v / 0.012).floor())
				if not near.has(c):
					near[c] = []
				near[c].append([v, a[Mesh.ARRAY_NORMAL][k], mesh.surface_get_name(i)])

## How deep something is in his own legs, as thick as those of climb_body.gd
func _own(c: Node3D, points: PackedVector3Array, on: Transform3D) -> float:
	var out := -INF
	for i in 2:
		for limb: Array in [[c.hips[i], c.knees[i], 0.085, 0.064], [c.knees[i], c.ANKLES[1 - i], 0.062, 0.045]]:
			var d: Vector3 = limb[1] - limb[0]
			for q in points:
				var at := on * q
				var u := clampf((at - (limb[0] as Vector3)).dot(d) / d.length_squared(), 0.0, 1.0)
				out = maxf(out, lerpf(limb[2], limb[3], u) - at.distance_to(limb[0] + d * u))
	return out

## How far his wrist is bent, from the way his forearm runs to the way his hand points
func _wrist(c: Node3D, who: int) -> float:
	var h: Node3D = c.hands[who]
	return rad_to_deg((-h.basis.z).angle_to(h.position - c.sleeves[who].elbow))

func _deep(p: Vector3) -> float:
	var c := Vector3i((p / 0.012).floor())
	var least := 0.011
	var out := -INF
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				for q: Array in near.get(c + Vector3i(x, y, z), []):
					var d: float = p.distance_to(q[0])
					if d < least:
						least = d
						out = -(p - (q[0] as Vector3)).dot(q[1])
	return out

func _bench(w: Node3D) -> void:
	var c: Node3D = w.built.crewman.bench
	var p: CharacterBody3D = w.player
	_learn(w.built.crewman.body.mesh, c.on_leg.origin)
	# the grips themselves: fingers on one side of the sheet and the thumb on the other
	for q: Array in [[1, "strip", false], [0, "flap", true], [0, "corner", false]]:
		var h: Node3D = c.hands[q[0]]
		var g: Array = c.grips[q[0]][q[1]]
		for b in g[1].size():
			h.skel.set_bone_pose_rotation(b, g[1][b])
		h.points()
		var through := -INF
		var off := INF
		for bone: int in h.skin:
			var n: String = h.skel.get_bone_name(bone)
			if not n.begins_with("finger") or q[2] and not (n.begins_with("finger1") or n.begins_with("finger2")):
				continue
			for v: Vector3 in h.skin[bone]:
				var r: Vector3 = (g[0] as Transform3D).affine_inverse() * (h.skel.get_bone_global_pose(bone) * v)
				if n.begins_with("finger1-3"):
					off = minf(off, r.z)
				if r.y > -0.012:
					through = maxf(through, -r.z if n.begins_with("finger1") else r.z)
		_expect(through < 0.0012 and off < 0.002, "%s: the paper is between thumb and fingers (%.1f mm through it, thumb %.1f mm off it)" % [q[1], through * 1000.0, off * 1000.0])
	for told: bool in [true, false]:
		most = {}
		when = {}
		w.built.had = {"told": true} if told else {}
		await _put(w, c.to_global(Vector3(1.0, 0, 1.6) if told else Vector3(-0.9, 0, 1.0)), c.to_global(Vector3(0.1, 0, 0.1)))
		p.cam.rotation.x = -0.45
		_expect(w.built.near(p) == c and c.words(p) == "Sit down beside him", "E sits down beside him")
		_use()
		await process_frame
		await process_frame
		_expect(c.state == "sits", "the scene begins")
		var last := {}
		var seconds := 0.0
		var before := -1.0
		var waited := false
		while c.state and seconds < 70.0:
			await process_frame
			seconds += 1.0 / 60.0
			if not c.state:
				break
			if c.waits:
				waited = true
				if c.waited > 2.0:
					_expect(w.built.near(p) == c and c.words(p) == "Fold it up", "he reads for as long as one likes, and E folds it up")
					var all := true # the whole page is in sight
					for x: float in [-0.062, 0.062]:
						for y: float in [0.10, -0.08]:
							all = all and p.cam.is_position_in_frustum(c.to_global(c.note.transform * c.note.place(Vector2(x, y))))
					_expect(all, "the whole page is in sight")
					_use()
					await process_frame
					await process_frame
			if c.t == before:
				continue
			before = c.t
			var t: float = c.t - c.walk
			var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z, "page": c.to_global(c.note.position) if c.note.visible else null}
			for who in 2:
				now["hand%d" % who] = c.hands[who].global_position if c.hands[who].visible else null
				now["turn%d" % who] = c.hands[who].global_basis.z if c.hands[who].visible else null
			_moves(last, now, t)
			last = now
			_hands(c, p, t)
			if int(seconds * 60.0) % 4 == 0 and t > 0.9: # both arms, all the time: once only one was looked at, and the other went through his leg
				for who in 2:
					if c.hands[who].visible:
						var into := maxf(_own(c, c.hands[who].points(), c.hands[who].transform), _own(c, c.sleeves[who].mesh.surface_get_arrays(0)[0], Transform3D.IDENTITY))
						_note("own", into, t)
						_note("wrist%d" % who, _wrist(c, who), t)
			if int(seconds * 60.0) % 4 == 0 and t > 9.0 and t < 15.0:
				var sheet := PackedVector3Array()
				for x in 5:
					for y in 6:
						sheet.append(c.note.place(Vector2((x / 4.0 - 0.5) * 0.128, 0.104 - y * 0.036)))
				_note("own", _own(c, sheet, c.note.transform), t)
				if t > 12.2 and t < 12.8:
					_note("out", -(c.on_leg.affine_inverse() * c.note.position).y, t)
				for q: Vector3 in c.hands[0].points():
					_note("glove", _deep(c.hands[0].transform * q), t)
				for q: Vector3 in c.sleeves[0].mesh.surface_get_arrays(0)[0]:
					_note("sleeve", _deep(q), t)
				if t > 11.4:
					for x in 9:
						for y in 12:
							_note("paper", _deep(c.note.transform * c.note.place(Vector2((x / 8.0 - 0.5) * 0.128, 0.104 - y * 0.017))), t)
		_expect(waited and seconds < 48.0, "over after %.1f s, %.1f of them on the way there" % [seconds, c.walk])
		_expect(most.eye < 2.3 and most.way < 2.4, "his eyes go at most %.1f m/s (at %.1f s) and turn %.1f (at %.1f s)" % [most.eye, when.eye, most.way, when.way])
		for who in 2:
			_expect(most["hand%d" % who] < 2.2 and most["turn%d" % who] < 6.5, "his %s hand goes at most %.1f m/s (at %.1f s) and turns %.1f (at %.1f s)" % [["right", "left"][who], most["hand%d" % who], when["hand%d" % who], most["turn%d" % who], when["turn%d" % who]])
		_expect(most.page < 1.4, "the note goes at most %.1f m/s (at %.1f s)" % [most.page, when.page])
		_expect(most.arm < 0.70, "he reaches %.2f m at most (at %.1f s)" % [most.arm, when.arm])
		_expect(most.get("cut", 0.0) == 0.0, "the open end of a sleeve never shows (%.1f s)" % when.get("cut", 0.0))
		_expect(most.get("glove", 0.0) < 0.0045, "his glove presses %.1f mm into his trousers (at %.1f s)" % [most.get("glove", 0.0) * 1000.0, when.get("glove", 0.0)])
		_expect(most.get("sleeve", 0.0) < 0.0045, "his sleeve %.1f mm into his coat (at %.1f s)" % [most.get("sleeve", 0.0) * 1000.0, when.get("sleeve", 0.0)])
		_expect(most.own < 0.004, "his arms and the note stay out of his own legs (%.0f mm, at %.1f s)" % [most.own * 1000.0, when.own])
		for who in 2:
			_expect(most["wrist%d" % who] < 66.0, "his %s wrist bends %.0f degrees at most (at %.1f s)" % [["right", "left"][who], most["wrist%d" % who], when["wrist%d" % who]])
		_expect(most.out > 0.05, "and slides out from under his hand to Wren's side")
		_expect(most.paper < 0.0035, "the note goes %.1f mm into him (at %.1f s)" % [most.paper * 1000.0, when.paper])
		for k in 30:
			await physics_frame
		var here: Vector3 = p.global_position
		_expect(not p.held and absf(p.cam.position.y - 1.66) < 0.06 and absf(here.y - w.height(here.x, here.z)) < 0.15, "then he stands on the snow and can go")
		_expect(w.built.had.has("note") and w.built.near(p) != c and not c.note.visible, "he has the note, and it no longer lies there")
		_expect(w.sound.hush == 0.0 and w.sound.heard.get("paper", 0) > 2, "it was heard")
		c._lies()
		c.note.show()

func _ways(w: Node3D) -> void:
	var c: Node3D = w.built.crewman.bench
	var p: CharacterBody3D = w.player
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	p.set_physics_process(false)
	var asked := 0
	var hits := 0
	var where := ""
	for k in 32:
		for far: float in [0.9, 1.3, 1.8, 2.2]:
			var at := Vector2(0.3, 0.4) + Vector2.from_angle(TAU * k / 32.0) * far
			var ball := PhysicsShapeQueryParameters3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.29
			cap.height = 1.5
			ball.shape = cap
			ball.transform.origin = c.to_global(Vector3(at.x, c._ground(at) + 1.05, at.y))
			ball.exclude = [p.get_rid()]
			if space.intersect_shape(ball, 1):
				continue
			p.global_position = c.to_global(Vector3(at.x, c._ground(at), at.y))
			var to: Vector3 = c.to_global(Vector3(0.1, 0.8, 0.1)) - (p.global_position + Vector3.UP * 1.66)
			p.rotation.y = atan2(-to.x, -to.z)
			p.cam.position.y = 1.66
			p.cam.rotation.x = -0.45
			if not c.ready_for(p):
				continue
			asked += 1
			c.use(p)
			var flat := func(q: Vector2) -> bool: # in the bench, or in his knees
				return q.x > -0.5 and q.x < 1.10 and q.y < 0.30 and q.y > -0.6 or q.x > -0.30 and q.x < 0.28 and q.y < 0.72 and q.y > -0.2
			for s in 60:
				if s > 10 and flat.call(c._on_way(c.long * s / 60.0)):
					hits += 1
					where = "from %.0f degrees at %.1f m" % [360.0 * k / 32.0, far]
			c.state = ""
			c.let_go()
			p.set_physics_process(false)
	_expect(asked > 40, "E works from %d places round the bench" % asked)
	_expect(hits == 0, "he never walks through the bench or his knees (%s)" % where)
	# the way up
	var from := {}
	var trunk := PhysicsShapeQueryParameters3D.new()
	var man := CapsuleShape3D.new()
	man.radius = 0.4
	man.height = 1.4
	trunk.shape = man
	trunk.exclude = [p.get_rid()]
	var free := func(n: Vector2i) -> bool: # not steep in any direction, and nothing stands there
		var x := n.x * 2.0
		var z := n.y * 2.0
		var here: float = w.height(x, z)
		var most_x := maxf(absf(w.height(x + 1.0, z) - here), absf(here - w.height(x - 1.0, z)))
		var most_z := maxf(absf(w.height(x, z + 1.0) - here), absf(here - w.height(x, z - 1.0)))
		if Vector2(most_x, most_z).length() > 0.70:
			return false
		trunk.transform.origin = Vector3(x, w.height(x, z) + 1.3, z)
		return Vector2(x, z).distance_to(Vector2(w.built.crewman.AT)) < 4.0 or space.intersect_shape(trunk, 1).is_empty()
	var foot: Vector3 = w.built.crewman.PATH[0][0]
	var goal := Vector2i((Vector2(foot.x, foot.z) / 2.0).round())
	var todo := [goal]
	from[goal] = goal
	var out := goal
	var i := 0
	while i < todo.size() and i < 30000:
		var q: Vector2i = todo[i]
		i += 1
		if q.distance_to(goal) > out.distance_to(goal):
			out = q
		if out.distance_to(goal) > 100.0:
			break
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := q + d
			if not from.has(n) and free.call(n):
				from[n] = q
				todo.append(n)
	_expect(out.distance_to(goal) > 100.0, "the foot of the path is reached from the valley, nowhere steeper than 35 degrees (from %s, %.0f m away)" % [out * 2, out.distance_to(goal) * 2.0])
	# and then on foot, all the way
	var stops := PackedVector2Array()
	for leg: Array in w.built.crewman.PATH:
		for q: Vector3 in leg:
			stops.append(Vector2(q.x, q.z))
	stops.append(Vector2(-16.8, -1280.6))
	p.set_physics_process(true)
	p.global_position = Vector3(foot.x, w.height(foot.x, foot.z) + 0.1, foot.z)
	p.velocity = Vector3.ZERO
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	var steps := 0
	var on := 1
	var slip := 0
	while on < stops.size() and steps < 60 * 150:
		var to := stops[on] - Vector2(p.global_position.x, p.global_position.z)
		p.rotation.y = atan2(-to.x, -to.y)
		if to.length() < 0.8:
			on += 1
		steps += 1
		slip += 0 if p.is_on_floor() else 1
		if steps % 60 == 0 and OS.get_cmdline_user_args().has("trace"):
			print("   ", steps / 60, " ", p.global_position, " to ", stops[mini(on, stops.size() - 1)])
		await physics_frame
	key = InputEventKey.new()
	key.physical_keycode = KEY_W
	Input.parse_input_event(key)
	_expect(on == stops.size(), "he walks all the way up to him, in %.0f s (at %s)" % [steps / 60.0, p.global_position.round()])
	_expect(slip < 60, "and never loses the ground (%d of %d steps)" % [slip, steps])
	p.rotation.y = atan2(-(w.built.crewman.AT.x - p.global_position.x), -(w.built.crewman.AT.y - p.global_position.z))
	p.cam.rotation.x = -0.45
	for k in 30:
		await physics_frame

	w.go(w.SPOTS.map(func(q: Array) -> String: return q[0]).find("crewman")) # P on the open day puts him on the path
	var put: Vector3 = p.global_position
	for k in 60:
		await physics_frame
	_expect(p.is_on_floor() and p.global_position.distance_to(put) < 0.4 and w.built.crewman.path(put.x, put.z).x < 1.5, "P sets him down on the path (%s, then %s, %.1f m from it)" % [put, p.global_position, w.built.crewman.path(put.x, put.z).x])

func _fire(w: Node3D) -> void:
	var c: Node3D = w.fireside.talk
	var p: CharacterBody3D = w.player
	var i: Node3D = c.ines
	w.built.had = {"note": true, "proof": true}
	await _put(w, c.to_global(Vector3(0.6, 0, 1.7)), c.global_position)
	p.cam.rotation.x = -0.12
	_expect(w.built.near(p) == c and c.words(p) == "Give Ines the note", "E gives Ines the note")
	_use()
	await process_frame
	await process_frame
	_expect(c.state == "reads", "the scene begins")
	var last := {}
	var seconds := 0.0
	var before := -1.0
	while c.state and seconds < 80.0:
		await process_frame
		seconds += 1.0 / 60.0
		if not c.state or c.t == before:
			continue
		before = c.t
		var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z, "page": c.page.global_position if c.page.visible else null, "tilt": c.page.global_basis.z if c.page.visible else null, "hand": c.hands[0].global_position if c.hands[0].visible else null, "right": i.wrists[1], "left": i.wrists[0]}
		_moves(last, now, c.t)
		last = now
		_hands(c, p, c.t)
		if c.t > 8.2 and c.t < 47.0: # the wrist gets to where the note wants it
			var a: Array = i.for_leaf(1, c.page.transform * c.page.held(c.STRIP, Vector2(-1, 0)))
			_note("off", (a[0] as Vector3).distance_to(i.wrists[1]), c.t)
		if c.t > 12.75 and c.t < 13.9 or c.t > 41.7 and c.t < 43.0:
			_note("flap", (i.leaf_in(0).origin as Vector3).distance_to((c.page.transform * c.page.held(c.CORNER, Vector2(1, 0), true)).origin), c.t)
	_expect(seconds < 62.0, "over after %.1f s" % seconds)
	_expect(most.eye < 2.3 and most.way < 2.2, "his eyes go at most %.1f m/s and turn %.1f" % [most.eye, most.way])
	_expect(most.page < 1.4 and most.tilt < 3.5, "the note goes at most %.1f m/s (at %.1f s) and turns %.1f (at %.1f s)" % [most.page, when.page, most.tilt, when.tilt])
	_expect(most.hand < 2.2 and most.arm < 0.74, "his hand goes at most %.1f m/s (at %.1f s) and reaches %.2f m" % [most.hand, when.hand, most.arm])
	_expect(most.right < 1.6 and most.left < 1.6, "her hands go at most %.1f (at %.1f s) and %.1f m/s (at %.1f s)" % [most.right, when.right, most.left, when.left])
	_expect(most.off < 0.004 and most.flap < 0.012, "she can reach all of it (%.1f mm off at %.1f s, the flap %.1f mm at %.1f s)" % [most.off * 1000.0, when.off, most.flap * 1000.0, when.flap])
	_expect(most.get("cut", 0.0) == 0.0, "the open end of his sleeve never shows (%.1f s)" % when.get("cut", 0.0))
	_expect(c.page.visible and c.page.transform.origin.distance_to(c.kept.origin) < 0.001, "the note stands in the case")
	_expect(w.built.had.has("letter") and not w.built.had.has("note"), "and she has it")
	for k in 60:
		await physics_frame
	_expect(not p.held and w.built.near(p) != c, "then he can go")
	_expect(w.sound.hush == 0.0 and w.sound.heard.get("paper", 0) > 2, "it was heard")
