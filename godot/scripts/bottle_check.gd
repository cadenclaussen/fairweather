extends SceneTree
## Plays the scenes with Ines's bottle with the real key, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/bottle_check.gd -- fire     or: pool, furs (with the bear's fur on, at the pool)
## Nothing may jump, no hand may let go too early or sink into the bottle, and the bottle must be under water when it fills.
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

func _put(w: Node3D, at: Vector3, to: Vector3) -> void:
	var p: CharacterBody3D = w.player
	p.global_position = Vector3(at.x, w.height(at.x, at.z) + 0.05, at.z)
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(at.x - to.x, at.z - to.z)
	p.cam.rotation.x = -0.12
	for i in 30:
		await physics_frame

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for i in 5:
		await process_frame
	var args := OS.get_cmdline_user_args()
	if args.has("furs"):
		preload("res://scripts/pelt.gd").wear(true)
	if args.has("fire"):
		await _fire(w)
	else:
		await _pool(w)
	print("failures ", bad)
	quit(1 if bad else 0)

## Plays one scene to its end and measures it. `cuts` are moments when something is hidden or shown.
func _play(w: Node3D, c: Node3D) -> float:
	most = {}
	when = {}
	var p: CharacterBody3D = w.player
	var last := {}
	var seconds := 0.0
	var before := -1.0
	while c.state and seconds < 45.0:
		await process_frame
		seconds += 1.0 / 60.0
		if not c.state or c.t == before:
			continue
		before = c.t
		var b: Transform3D = c.bottle.global_transform
		var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z, "b": b.origin if c.bottle.visible else null, "up": b.basis.y}
		for who in 2:
			now[who] = c.hands[who].global_position if c.hands[who].visible else null
		if c.get("ines"):
			var i: Node3D = c.ines
			now["hers"] = i.global_transform * i.skel.get_bone_global_pose(i.skel.find_bone("wrist.R")).origin
			now["finger"] = i.global_transform * i.skel.get_bone_global_pose(i.skel.find_bone("finger3-3.R")).origin
			now["head"] = i.eyes_at()
		for k: Variant in last:
			if last[k] != null and now.get(k) != null:
				_note("%s" % k, (now[k] as Vector3).distance_to(last[k]) * 60.0, c.t)
		last = now
		for who in 2:
			if not c.hands[who].visible:
				continue
			_note("arm", c.hands[who].position.distance_to(c.shoulder(who)), c.t)
			var cloth: PackedVector3Array = c.sleeves[who].mesh.surface_get_arrays(0)[0]
			for q in cloth.slice(cloth.size() - 19): # the open end of the sleeve
				if p.cam.is_position_in_frustum(c.to_global(q)):
					_note("cut", 1.0, c.t)
		if int(seconds * 60.0) % 5 == 0:
			for who in 2:
				if c.hands[who].visible: # how deep his skin goes into the bottle
					var to: Transform3D = b.affine_inverse() * c.hands[who].global_transform
					for q: Vector3 in c.hands[who].points():
						var r := to * q
						var wide: float = c.Bottle.wide(r.y) if r.y < 0.166 else (c.Bottle.LID if r.y < 0.196 and c.bottle.lid.position.distance_to(Vector3(0, c.Bottle.CAP, 0)) < 0.012 else 0.0)
						_note("into", minf(wide - Vector2(r.x, r.z).length(), minf(r.y, 0.196 - r.y)), c.t)
	return seconds

func _calm(name_: String, seconds: float) -> void:
	_expect(seconds < 40.0, "%s: over after %.1f s" % [name_, seconds])
	_expect(most.eye < 2.6 and most.way < 2.6, "his eyes go at most %.1f m/s (at %.1f s) and turn %.1f (at %.1f s)" % [most.eye, when.eye, most.way, when.way])
	_expect(most.b < 2.8, "the bottle goes at most %.1f m/s (at %.1f s)" % [most.b, when.b])
	_expect(most.up < 6.0, "and tips at most %.1f a second (at %.1f s)" % [most.up, when.up])
	for who in 2:
		if most.has("%d" % who):
			_expect(most["%d" % who] < 2.9, "his %s hand goes at most %.1f m/s (at %.1f s)" % [["right", "left"][who], most["%d" % who], when["%d" % who]])
	_expect(most.arm < 0.74, "he reaches %.2f m at most (at %.1f s)" % [most.arm, when.arm])
	_expect(most.get("cut", 0.0) == 0.0, "the open end of a sleeve never shows (%.1f s)" % when.get("cut", 0.0))
	_expect(most.into < 0.0045, "his gloves press %.1f mm into the bottle at most (at %.1f s)" % [most.into * 1000.0, when.into])

func _fire(w: Node3D) -> void:
	var c: Node3D = w.fireside.talk
	var p: CharacterBody3D = w.player
	await _put(w, c.to_global(Vector3(0.6, 0, 1.7)), c.global_position)
	_expect(w.built.near(p) == c and c.words(p) == "Talk to Ines", "E talks to Ines")
	for trip in 2:
		_use()
		await process_frame
		await process_frame
		var gap := 0.0
		_expect(c.state == ["gives", "takes"][trip], "the scene begins")
		var seconds := await _play(w, c)
		_calm(["she gives it", "he brings it"][trip], seconds)
		_expect(most.hers < 2.2 and most.finger < 3.4, "her hand goes at most %.1f m/s (at %.1f s), her fingers %.1f (at %.1f s)" % [most.hers, when.hers, most.finger, when.finger])
		_expect(most.head < 0.6, "her head goes at most %.2f m/s (at %.1f s)" % [most.head, when.head])
		for i in 30:
			await physics_frame
		_expect(not p.held and absf(p.cam.position.y - 1.66) < 0.06, "then he stands and can go")
		if trip == 0:
			_expect(w.built.had.has("bottle") and w.built.near(p) != c, "he has the bottle, and she has nothing more to give")
			w.built.had = {"sample": true}
			await _put(w, c.to_global(Vector3(-0.2, 0, 1.6)), c.global_position)
			_expect(w.built.near(p) == c and c.words(p) == "Give Ines the water", "with the sample he can give it to her")
	_expect(w.built.had.has("proof") and not w.built.had.has("sample") and w.built.near(p) != c, "she has the proof, and that is the end of it")
	# the moments when she takes hold, or puts it back: her hand must be where the bottle is
	for q: Array in [["gives", 5.95, c.slot], ["takes", 4.2, null], ["takes", 23.5, c.slot]]:
		c.use(p)
		c.state = q[0]
		c.set_process(false)
		c.bottle.full = 0.0
		while c.t < q[1]:
			c.t += 1.0 / 60.0
			c.pose(1.0 / 60.0)
		var hers: Transform3D = c.ines.bottle_in_hand()
		var is_at: Transform3D = q[2] if q[2] != null else c._stands(Vector3(0.045, 0.765, 0.565), Vector3(-0.10, 0.3, -0.05))
		var off := (hers * Vector3(0, 0.17, 0)).distance_to(is_at * Vector3(0, 0.17, 0))
		_expect(off < 0.012 and hers.basis.y.angle_to(is_at.basis.y) < 0.12, "%s, %.1f s: her hand is %.1f mm from the bottle's neck and %.2f askew" % [q[0], q[1], off * 1000.0, hers.basis.y.angle_to(is_at.basis.y)])
	c.state = ""

func _pool(w: Node3D) -> void:
	var c: Node3D = w.grove.sample
	var p: CharacterBody3D = w.player
	_expect(c.spots.size() > 20, "he can do it at %d places on the shore" % c.spots.size())
	var s: Transform3D = c.spots[0]
	for q: Transform3D in c.spots:
		if q.origin.z > s.origin.z:
			s = q
	w.built.had = {}
	await _put(w, s * Vector3(0.3, 0, 1.1), s * Vector3(0, 0, -2))
	_expect(w.built.near(p) == null and c.told, "without the bottle he only says that Ines should see it")
	w.built.had = {"bottle": true}
	_expect(w.built.near(p) == c, "with it E fills it")
	_use()
	await process_frame
	await process_frame
	_expect(c.state == "fills", "the scene begins")
	var seconds := await _play(w, c)
	_calm("he fills it", seconds)
	_expect(w.built.had.has("sample") and not w.built.had.has("bottle"), "he has the sample")
	for i in 40:
		await physics_frame
	_expect(not p.held and absf(p.cam.position.y - 1.66) < 0.06, "then he stands and can go")
	# at every place: the mouth is under water while it fills, nothing touches the bottom, and his feet stay dry
	var shallow := INF
	var above := -INF
	var glove := INF
	for q: Transform3D in c.spots:
		c.transform = q
		p.held = false
		p.global_position = q * Vector3(0, 0.1, 0.5)
		c.take_over(p)
		for t: float in [5.8, 6.6, 7.4, 7.7]:
			c.t = t
			c._eyes_only()
			c._bottle(1.0 / 60.0)
			var mouth: Vector3 = c.bottle.global_transform * Vector3(0, 0.190, 0)
			above = maxf(above, mouth.y - w.grove.LEVEL)
			shallow = minf(shallow, mouth.y - 0.019 - w.grove.height(mouth.x, mouth.z))
			for v: Vector3 in c.hands[0].points():
				glove = minf(glove, (c.hands[0].global_transform * v).y - w.grove.LEVEL)
	_expect(above < -0.008, "its mouth is at least %.1f cm under the water" % (-above * 100.0))
	_expect(shallow > 0.0, "and %.1f cm over the bottom" % (shallow * 100.0))
	_expect(glove > -0.025, "his glove goes %.1f cm in at most" % (-glove * 100.0))
