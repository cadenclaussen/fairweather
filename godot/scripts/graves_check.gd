extends SceneTree
## Plays the scenes of the graves with the real key, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/graves_check.gd -- names     or: ways, fire, furs (names with the bear's fur on)
## names: all three, one after the other. ways: E from every side of every grave, and he never walks through stones. fire: he tells Ines.
## Nothing may jump, the glove sinks into nothing, no sleeve ends in the air, and every letter can be read in the end.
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
		_ways(w)
	elif args.has("fire"):
		await _fire(w)
	else:
		await _names(w)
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

func _hands(c: Node3D, p: CharacterBody3D) -> void:
	for who in 2:
		if not c.hands[who].visible:
			continue
		_note("arm", c.hands[who].position.distance_to(c.shoulder(who)), c.t)
		var cloth: PackedVector3Array = c.sleeves[who].mesh.surface_get_arrays(0)[0]
		for q in cloth.slice(cloth.size() - 19): # the open end of the sleeve
			if p.cam.is_position_in_frustum(c.to_global(q)):
				_note("cut", 1.0, c.t)

func _moves(last: Dictionary, now: Dictionary, t: float) -> void:
	for k: Variant in last:
		if last[k] != null and now.get(k) != null:
			_note("%s" % k, (now[k] as Vector3).distance_to(last[k]) * 60.0, t)

func _names(w: Node3D) -> void:
	var g: Node3D = w.built.graves
	var c: Node3D = g.names
	var p: CharacterBody3D = w.player
	var letters := [[-0.19, 0.17], [-0.16, 0.16], [-0.19, 0.105]]
	for i in 3:
		most = {}
		when = {}
		var o: Vector2 = g._place(i, Vector2(0.2, 1.6))
		await _put(w, c.to_global(Vector3(o.x, 0, o.y)), c.to_global(g.boards[i].origin))
		_expect(w.built.near(p) == c and c._pick(p) == i, "E wipes the snow off name %d" % (i + 1))
		var snow: Node3D = c.snows[i]
		var covered := 0
		var all := 0
		for x in range(int(letters[i][0] * 250), int(letters[i][1] * 250)):
			for y in range(-9, 10):
				all += 1
				covered += 1 if snow.at(Vector2(x, y) / 250.0) > 0.004 else 0
		_expect(covered > all * 0.97, "at first %.0f%% of the letters lie under snow" % (100.0 * covered / all))
		_use()
		await process_frame
		await process_frame
		_expect(c.state == "wipes" and c.on == i, "the scene begins")
		var last := {}
		var seconds := 0.0
		var before := -1.0
		while c.state and seconds < 40.0:
			await process_frame
			seconds += 1.0 / 60.0
			if not c.state or c.t == before:
				continue
			before = c.t
			var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z, "hand": c.hands[0].global_position if c.hands[0].visible else null, "turn": c.hands[0].global_basis.z if c.hands[0].visible else null}
			_moves(last, now, c.t - c.walk)
			last = now
			_hands(c, p)
			_note("both", 1.0 if c.hands[1].visible else 0.0, c.t)
			if int(seconds * 60.0) % 4 == 0 and c.hands[0].visible:
				var hand: PackedVector3Array = c.hands[0].points()
				var to_board: Transform3D = (g.boards[i] as Transform3D).affine_inverse() * c.hands[0].transform
				for q in hand: # his glove in the board, its snow, the snow on top and the spectacles
					var r := to_board * q
					if absf(r.x) < 0.31 and absf(r.y) < 0.085 and r.z > -0.05:
						_note("wood", -r.z, c.t - c.walk)
						_note("snow", snow.at(Vector2(r.x, r.y)) - r.z, c.t - c.walk)
					if absf(r.x) < 0.29 and r.y > 0.083 and r.y < 0.115:
						_note("cap", 0.007 - r.z, c.t - c.walk)
					if i == 2 and r.y < 0.0 and r.y > -0.085 and r.z < 0.024:
						_note("glasses", r.x - 0.170, c.t - c.walk)
				var cloth: PackedVector3Array = c.sleeves[0].mesh.surface_get_arrays(0)[0]
				for q in cloth: # his sleeve in the board, the stones, the lantern and the thermos
					var r := (g.boards[i] as Transform3D).affine_inverse() * q
					if absf(r.x) < 0.31 and absf(r.y) < 0.12:
						_note("sleeve", -r.z, c.t - c.walk)
					if i < 2:
						var at: Vector2 = g._place(i, g.LEFT[i])
						if q.y < g._land(at.x, at.y) + g.snow(at.x, at.y) + (0.36 if i == 0 else 0.30):
							_note("things", 0.085 - Vector2(q.x, q.z).distance_to(at), c.t - c.walk)
		_expect(seconds < 32.0, "name %d: over after %.1f s, %.1f of them on the way there" % [i + 1, seconds, c.walk])
		_expect(most.eye < 2.3 and most.way < 2.2, "his eyes go at most %.1f m/s (at %.1f s) and turn %.1f (at %.1f s)" % [most.eye, when.eye, most.way, when.way])
		_expect(most.hand < 2.2 and most.turn < 5.5, "his hand goes at most %.1f m/s (at %.1f s) and turns %.1f (at %.1f s)" % [most.hand, when.hand, most.turn, when.turn])
		_expect(most.both == 0.0 and most.arm < 0.74, "he reaches %.2f m at most (at %.1f s)" % [most.arm, when.arm])
		_expect(most.get("cut", 0.0) == 0.0, "the open end of his sleeve never shows (%.1f s)" % when.get("cut", 0.0))
		_expect(most.get("wood", 1.0) < 0.0030 and most.get("snow", 1.0) < 0.0045, "his glove presses %.1f mm on the wood (at %.1f s) and sinks %.1f mm into the snow (at %.1f s)" % [most.get("wood", 1.0) * 1000.0, when.get("wood", 0.0), most.get("snow", 1.0) * 1000.0, when.get("snow", 0.0)])
		_expect(most.get("cap", -1.0) < 0.004, "and %.1f mm into the snow on top (at %.1f s)" % [most.get("cap", -1.0) * 1000.0, when.get("cap", 0.0)])
		_expect(most.get("sleeve", -1.0) < 0.0 and most.get("things", -1.0) < 0.0 and most.get("glasses", -1.0) < 0.0, "his sleeve touches nothing: board %.0f mm, what lies there %.0f mm, spectacles %.0f mm" % [most.get("sleeve", -1.0) * 1000.0, most.get("things", -1.0) * 1000.0, most.get("glasses", -1.0) * 1000.0])
		covered = 0
		for x in range(int(letters[i][0] * 250), int(letters[i][1] * 250)):
			for y in range(-9, 10):
				covered += 1 if snow.at(Vector2(x, y) / 250.0) > 0.0012 else 0
		_expect(covered < all * 0.09, "in the end %.0f%% of the letters are still covered" % (100.0 * covered / all))
		_expect(snow.removed > 0.4 and snow.next > 40, "%.1f litres fell off, in %d crumbs" % [snow.removed, snow.next])
		for k in 30:
			await physics_frame
		var here: Vector3 = p.global_position
		_expect(not p.held and absf(p.cam.position.y - 1.66) < 0.06 and absf(here.y - w.height(here.x, here.z)) < 0.12, "then he stands on the snow and can go")
		p.velocity = Vector3.ZERO
		_expect(c._pick(p) != i, "and this one is done")
	_expect(w.built.had.names.size() == 3 and w.built.near(p) != c, "he has read all three")
	_expect(w.sound.hush == 0.0 and w.sound.heard.get("snow_wipe", 0) == 9 and w.sound.heard.get("snow_drop", 0) == 9, "each stroke was heard")

## From all round every grave, near and further off
func _ways(w: Node3D) -> void:
	var g: Node3D = w.built.graves
	var c: Node3D = g.names
	var p: CharacterBody3D = w.player
	p.set_physics_process(false)
	var asked := 0
	var stones := 0.0
	var worst := ""
	var longest := 0.0
	var sharp := 0.0
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	for i in 3:
		w.built.had = {"names": {}}
		for k in 32:
			for far: float in [1.1, 1.6, 2.2, 2.8]:
				var b: Vector3 = g.boards[i].origin
				var at := Vector2(b.x, b.z) + Vector2.from_angle(TAU * k / 32.0) * far
				var ball := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.29
				cap.height = 1.5
				ball.shape = cap
				ball.transform.origin = c.to_global(Vector3(at.x, g._land(at.x, at.y) + 1.05, at.y))
				ball.exclude = [p.get_rid()]
				if space.intersect_shape(ball, 1): # he cannot stand there
					continue
				p.global_position = c.to_global(Vector3(at.x, g._land(at.x, at.y) + 0.05, at.y))
				var to: Vector3 = c.to_global(b) - p.global_position
				p.rotation.y = atan2(-to.x, -to.z)
				p.cam.position.y = 1.66
				p.cam.rotation.x = -0.35
				if c._pick(p) >= 0 and c._pick(p) != i: # another one is nearer
					continue
				if c._pick(p) != i:
					_expect(false, "grave %d, from %.0f degrees at %.1f m: E does nothing" % [i + 1, 360.0 * k / 32.0, far])
					continue
				asked += 1
				c.use(p)
				longest = maxf(longest, c.walk)
				var before := Vector2.ZERO
				for s in 61:
					var q: Vector2 = c._on_way(c.long * s / 60.0)
					var move := q - (c._on_way(c.long * maxf(0.0, s - 1) / 60.0) as Vector2)
					if move.length() > 0.01:
						if before and s > 1:
							sharp = maxf(sharp, absf(before.angle_to(move)))
						before = move
					if s < 12: # where he began he may be nearer
						continue
					for n in 3:
						var l: Vector2 = (q - g.ALL[n][0]).rotated(g.ALL[n][1]).abs()
						var deep := minf(0.66 - l.x, g.ALL[n][2] * 0.5 + 0.30 - l.y)
						if deep > stones:
							stones = deep
							worst = "grave %d from %.0f degrees at %.1f m" % [i + 1, 360.0 * k / 32.0, far]
				var end: Vector2 = c._on_way(c.long)
				if end.distance_to(c._by(i, c.HEAD)) > 0.02:
					_expect(false, "he does not get there: grave %d from %.0f degrees" % [i + 1, 360.0 * k / 32.0])
				c.state = ""
				c.let_go()
				p.set_physics_process(false)
	_expect(asked > 200, "E works from %d places round the graves" % asked)
	_expect(stones < 0.08, "he never walks through the stones (%.2f m, %s)" % [stones, worst])
	_expect(longest < 6.5, "the longest way takes %.1f s" % longest)
	_expect(sharp < 0.9, "and has no corner sharper than %.0f degrees" % rad_to_deg(sharp))

func _fire(w: Node3D) -> void:
	var c: Node3D = w.fireside.talk
	var p: CharacterBody3D = w.player
	var i: Node3D = c.ines
	w.built.had = {"names": {0: true, 1: true}}
	await _put(w, c.to_global(Vector3(0.6, 0, 1.7)), c.global_position)
	p.cam.rotation.x = -0.12
	_expect(c.words(p) == "Talk to Ines", "with two names he has nothing to tell yet")
	w.built.had = {"names": {0: true, 1: true, 2: true}, "sample": true}
	_expect(w.built.near(p) == c and c.words(p) == "Tell Ines about the graves", "with three he tells her")
	_use()
	await process_frame
	await process_frame
	_expect(c.state == "tells", "the scene begins")
	var last := {}
	var seconds := 0.0
	var before := -1.0
	var least := INF
	var spoke := 0
	while c.state and seconds < 60.0:
		await process_frame
		seconds += 1.0 / 60.0
		if not c.state or c.t == before:
			continue
		before = c.t
		var bone := func(n: String) -> Vector3: return i.global_transform * i.skel.get_bone_global_pose(i.skel.find_bone(n)).origin
		var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z, "hand": c.hands[0].global_position if c.hands[0].visible else null, "hers": bone.call("wrist.R"), "finger": bone.call("finger3-3.R"), "head": i.eyes_at()}
		_moves(last, now, c.t)
		last = now
		_hands(c, p)
		spoke += 1 if i.mouth > 0.05 else 0
		_note("both", 1.0 if c.hands[1].visible else 0.0, c.t)
		_note("bottle", 1.0 if c.bottle.visible and c.bottle.position.distance_to(c.slot.origin) > 0.01 else 0.0, c.t)
		if int(seconds * 60.0) % 4 == 0 and c.hands[0].visible:
			var arm: Transform3D = c._arm_at()
			var close := INF
			for q: Vector3 in c.hands[0].points():
				var at: Vector3 = c.hands[0].transform * q
				var r := arm.affine_inverse() * at
				if absf(r.y) < 0.09:
					_note("into", c.ARM - Vector2(r.x, r.z).length(), c.t)
				close = minf(close, Vector2(r.x, r.z).length() - c.ARM)
				# her coat and legs: _outside() says where a point must go to be out of them
				for k in 2:
					for limb: Array in [[i.hips_at[k], i.knees[k], 0.080, 0.062]]:
						var d: Vector3 = limb[1] - limb[0]
						var u := clampf((at - limb[0]).dot(d) / d.length_squared(), 0.0, 1.0)
						_note("leg", lerpf(limb[2], limb[3], u) - at.distance_to(limb[0] + d * u), c.t)
				for chain: Dictionary in i.chains:
					for n in range(1, chain.at.size()):
						var on := Geometry3D.get_closest_point_to_segment(c.to_global(at), chain.at[n - 1], chain.at[n])
						if chain == i.chains[1]:
							_note("braid", 0.014 - on.distance_to(c.to_global(at)), c.t)
						else: # the scarf is flat and wide
							var l: Vector3 = i.global_basis.inverse() * (c.to_global(at) - on)
							_note("scarf", minf(0.052 - absf(l.x), 0.010 - absf(l.z)), c.t)
			if c.t > 38.0 and c.t < 43.5:
				_note("off", close, c.t)
	_expect(absf(seconds - c.TOLD) < 1.0, "over after %.1f s" % seconds)
	_expect(most.eye < 2.0 and most.way < 2.0, "his eyes go at most %.1f m/s (at %.1f s) and turn %.1f (at %.1f s)" % [most.eye, when.eye, most.way, when.way])
	_expect(most.hand < 1.8 and most.arm < 0.74 and most.both == 0.0, "his hand goes at most %.1f m/s (at %.1f s) and reaches %.2f m" % [most.hand, when.hand, most.arm])
	_expect(most.get("cut", 0.0) == 0.0, "the open end of his sleeve never shows (%.1f s)" % when.get("cut", 0.0))
	_expect(most.into < 0.005 and most.off < 0.003, "his hand lies on her arm: %.1f mm into her sleeve at most (at %.1f s), never more than %.1f mm off it" % [most.into * 1000.0, when.into, most.off * 1000.0])
	_expect(most.leg < 0.004, "it stays out of her legs (%.1f mm, at %.1f s)" % [most.leg * 1000.0, when.leg])
	_expect(most.braid < 0.003 and most.scarf < 0.003, "and out of her braid (%.1f mm, at %.1f s) and her scarf (%.1f mm, at %.1f s)" % [most.braid * 1000.0, when.braid, most.scarf * 1000.0, when.scarf])
	_expect(most.hers < 1.2 and most.finger < 2.0 and most.head < 0.6, "her hand goes at most %.1f m/s (at %.1f s), her fingers %.1f, her head %.2f (at %.1f s)" % [most.hers, when.hers, most.finger, most.head, when.head])
	_expect(most.bottle == 0.0, "the bottles stay in the case")
	_expect(spoke > 600, "her mouth moves while she speaks (%.0f s)" % (spoke / 60.0))
	for k in 30:
		await physics_frame
	_expect(not p.held and absf(p.cam.position.y - 1.66) < 0.06, "then he stands and can go")
	_expect(w.built.had.has("told") and w.sound.hush == 0.0 and w.built.near(p) == c and c.words(p) == "Give Ines the water", "and after that he can give her the water")
