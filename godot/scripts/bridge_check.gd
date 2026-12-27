extends SceneTree
## Mends the rope bridge with the real key and walks over it and back:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/bridge_check.gd -- mend     or: walk, run
var bad := 0

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1

func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func _use() -> void:
	_key(KEY_E, true)
	_key(KEY_E, false)

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	var p: CharacterBody3D = w.player
	var b: Node3D = w.built.bridge
	var c: Node3D = b.work
	var put := func(at: Vector3, yaw: float) -> void:
		p.global_position = b.position + at
		p.velocity = Vector3.ZERO
		p.rotation.y = yaw
		p.cam.rotation.x = -0.15
		for i in 40:
			await physics_frame
	await put.call(Vector3(0.2, 0.1, 1.6), 0.0)
	if OS.get_cmdline_user_args().has("mend"):
		await _mend(w, p, b, c, put)
	else:
		await _walk(w, p, b, OS.get_cmdline_user_args().has("run"))
	print("failures ", bad)
	quit(1 if bad else 0)

func _mend(w: Node3D, p: CharacterBody3D, b: Node3D, c: Node3D, put: Callable) -> void:
	_expect(c.bare(p) and not c.ready_for(p) and w.built.near(p) == null, "without the rope he cannot mend it, and is told so")
	_key(KEY_W, true)
	for i in 240:
		await physics_frame
	_key(KEY_W, false)
	var at: Vector3 = p.global_position - b.position
	_expect(at.z > -1.2 and at.y > -0.3, "he stops at the end of the landing while it is broken (%.2f out, %.2f high)" % [-at.z, at.y])
	w.built.had["rope"] = true
	await put.call(Vector3(-0.3, 0.1, 1.9), 0.15)
	_expect(w.built.near(p) == c, "with the rope E mends it")
	_use()
	for i in 3:
		await process_frame
	var last := {}
	var most := {"eyes": 0.0, "hand": 0.0, "turn": 0.0, "rope": 0.0, "arm": 0.0, "wood": 0.0, "each other": 0.0, "coil": 0.0, "off": 0.0, "cut": 0.0, "snow": 0.0}
	var when := {}
	var note := func(what: String, much: float) -> void:
		if much > most[what]:
			most[what] = much
			when[what] = c.t
	var post := [Vector3(-b.POST, -1.1, 0.20), Vector3(-b.POST - 0.03, 1.52, 0.42)]
	var inside := func(q: Vector3) -> float: # how deep this is in the post
		if q.y > 1.515 or q.y < 0.0:
			return 0.0
		var f: float = (q.y - post[0].y) / (post[1].y - post[0].y)
		var m: Vector3 = (post[0] as Vector3).lerp(post[1], f)
		return lerpf(0.125, 0.100, f) - Vector2(q.x - m.x, q.z - m.z).length()
	var waited := 0
	var seconds := 0.0
	var frame := 0
	while seconds < 40.0:
		await process_frame
		seconds += 1.0 / 60.0
		frame += 1
		if c.state == "waits":
			waited += 1
			if waited == 60:
				_use()
		if c.state == "":
			break
		var cut: bool = absf(c.t - c.dark) < 0.03 # in the dark
		var now := {"eye": p.cam.global_position, "yaw": p.rotation.y, "r": c.hands[0].position, "l": c.hands[1].position, "rv": c.hands[0].visible, "lv": c.hands[1].visible}
		if last and not cut:
			note.call("eyes", now.eye.distance_to(last.eye) * 60.0)
			note.call("turn", absf(angle_difference(now.yaw, last.yaw)) * 60.0)
			for h: String in ["r", "l"]:
				if now[h + "v"] and last[h + "v"]:
					note.call("hand", now[h].distance_to(last[h]) * 60.0)
		last = now
		for who in 2:
			if c.hands[who].visible:
				note.call("arm", c.hands[who].position.distance_to(c._shoulder(who)))
				var all: PackedVector3Array = c.sleeves[who].mesh.surface_get_arrays(0)[0]
				for q in all.slice(all.size() - 19): # the open end of the sleeve
					if p.cam.is_position_in_frustum(c.to_global(q)):
						note.call("cut", 1.0)
		if c.line.visible and c.t < c.dark:
			# each closed hand is on the rope
			var line: PackedVector3Array = c.line.mesh.surface_get_arrays(0)[0]
			for who in 2:
				var g: Vector3 = (c.hands[who].transform * c.grips[who]).origin
				var bent: float = 0.0
				for i in c.opened[who].size():
					bent = maxf(bent, (c.hands[who].skel.get_bone_pose_rotation(i) as Quaternion).angle_to(c.shut[who][i]))
				if bent < 0.02:
					var near := INF
					for i in range(0, line.size() - 9, 9):
						near = minf(near, Geometry3D.get_closest_point_to_segment(g, (line[i] + line[i + 4]) * 0.5, (line[i + 9] + line[i + 13]) * 0.5).distance_to(g))
					note.call("off", near)
		if frame % 4 == 0:
			var skins := []
			for who in 2:
				var all := PackedVector3Array()
				for q: Vector3 in c.hands[who].points():
					all.append(c.hands[who].transform * q)
				skins.append(all)
				if c.hands[who].visible:
					for q: Vector3 in all:
						note.call("wood", inside.call(q))
					var cloth: PackedVector3Array = c.sleeves[who].mesh.surface_get_arrays(0)[0]
					for q: Vector3 in cloth:
						note.call("wood", inside.call(q))
			if c.hands[0].visible and c.hands[1].visible and c.hands[0].position.distance_to(c.hands[1].position) < 0.25:
				# how many of one hand's points lie inside the other's fingers or palm
				for k in 2:
					var h: Node3D = c.hands[k]
					var other: Transform3D = h.transform
					var to: Transform3D = h.global_transform.affine_inverse() * h.skel.global_transform
					for f in range(1, 6):
						for j in range(1, 4):
							var a: Vector3 = other * (to * h._at_joint(f, j))
							var z: Vector3 = other * (to * h._end(f, j))
							for q: Vector3 in skins[1 - k]:
								note.call("each other", 0.0080 - Geometry3D.get_closest_point_to_segment(q, a, z).distance_to(q))
			if b.coil.visible:
				for s in b.coil.mesh.get_surface_count():
					var v: PackedVector3Array = b.coil.mesh.surface_get_arrays(s)[0]
					for i in range(0, v.size(), 5):
						note.call("coil", inside.call(b.coil.transform * v[i]))
	_expect(waited >= 60, "he waits for E before he pulls")
	_expect(b.whole and c.state == "" and not p.held and not w.built.had.has("rope"), "it is mended after %.1f s, and the rope is used up" % (seconds - 1.0))
	_expect(most.eyes < 2.6, "his eyes go at most %.1f m/s (at %.1f s)" % [most.eyes, when.get("eyes", 0)])
	_expect(most.turn < 2.8, "he turns at most %.1f radians a second (at %.1f s)" % [most.turn, when.get("turn", 0)])
	_expect(most.hand < 3.4, "his hands go at most %.1f m/s (at %.1f s)" % [most.hand, when.get("hand", 0)])
	_expect(most.arm < 0.80, "he reaches %.2f m at most (at %.1f s)" % [most.arm, when.get("arm", 0)])
	_expect(most.cut == 0.0, "the open end of a sleeve never shows (%.1f s)" % when.get("cut", 0))
	_expect(most.off < 0.014, "a closed hand is never more than %.1f mm from the rope (at %.1f s)" % [most.off * 1000, when.get("off", 0)])
	_expect(most.wood < 0.011, "his sleeves lean on the post, and go %.1f mm into the post (at %.1f s)" % [most.wood * 1000, when.get("wood", 0)])
	_expect(most["each other"] < 0.004, "one hand goes %.1f mm into the other (at %.1f s)" % [most["each other"] * 1000, when.get("each other", 0)])
	_expect(most.coil < 0.004, "the coil goes %.1f mm into the post (at %.1f s)" % [most.coil * 1000, when.get("coil", 0)])
	for i in 30:
		await physics_frame
	_expect(absf(p.cam.position.y - 1.66) < 0.05, "and then he stands and can go")
	_expect(w.built.near(p) == null and not c.bare(p), "nothing more to do there")

func _walk(w: Node3D, p: CharacterBody3D, b: Node3D, runs: bool) -> void:
	b.whole = true
	if runs:
		_key(KEY_SHIFT, true)
	for back in 2:
		var yaw := PI if back else 0.0
		var end := 1.0 if back else -1.0
		_key(KEY_W, true)
		var most := 0.0
		var jump := 0.0
		var where := 0.0
		var floor_ := true
		var aside := 0.0
		var seconds := 0.0
		var off := 0.0
		var was: Vector3 = p.cam.global_position
		var speed := Vector3.ZERO
		while seconds < 70.0:
			p.rotation.y = yaw + 0.10 * sin(seconds * 0.9) # not quite straight
			await physics_frame
			seconds += 1.0 / 60.0
			var q := p.global_position - b.position
			if q.z < -2.5 and q.z > -b.LEN + 2.5:
				var v: Vector3 = (p.cam.global_position - was) * 60.0
				if speed and absf(v.y - speed.y) > jump:
					jump = absf(v.y - speed.y)
					where = q.z
					floor_ = p.is_on_floor()
				speed = v
				most = maxf(most, absf(b.him.y))
				aside = maxf(aside, absf(b.him.z))
				off = maxf(off, absf(q.y - b._line1(-q.z) - 0.052))
			else:
				speed = Vector3.ZERO
			was = p.cam.global_position
			if (q.z < -b.LEN - 1.6 if not back else q.z > 1.6):
				break
		_key(KEY_W, false)
		var q := p.global_position - b.position
		_expect((q.z < -b.LEN - 1.5) if not back else q.z > 1.5, "%s in %.0f s (%.1f, %.1f, %.1f)" % ["back" if back else "over", seconds, q.x, q.y, q.z])
		_expect(most > 0.12 and most < 0.55, "it gives %.2f m under him" % most)
		_expect(aside > 0.01 and aside < 0.17, "and swings %.2f m aside" % aside)
		_expect(jump < 0.45, "nothing jolts him (%.2f m/s from one moment to the next, %.1f out, on the floor: %s)" % [jump, -where, floor_])
		_expect(off < 0.10, "his feet stay within %.2f m of the planks" % off)
		for i in 20:
			await physics_frame
	_key(KEY_SHIFT, false)
