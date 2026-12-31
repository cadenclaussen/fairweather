extends SceneTree
## Plays the signal fires with the real key, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/signal_check.gd -- light 1     (1 to 3; also "furs", with the bear's fur on)
##   ... -- burn: how it burns down, warms him, the flare, and how many burn     ... -- ways: he can walk up to each, and round it
##   ... -- fire: he talks about it with Ines and Tomas
## Nothing may jump, no hand may go into the wood, and what he holds must be between his fingers.
var bad := 0
var most := {}
var when := {}
var args_ := OS.get_cmdline_user_args()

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
	p.cam.rotation.x = -0.35
	w.bases.update_around(p.position)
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
	if args.has("burn"):
		await _burn(w)
	elif args.has("ways"):
		await _ways(w)
	elif args.has("fire"):
		await _fire(w)
	else:
		await _light(w, int(args[-1]) - 1 if args.size() and args[-1].is_valid_int() else 0)
	print("failures ", bad)
	quit(1 if bad else 0)

func _wrist(c: Node3D, who: int) -> float:
	var h: Node3D = c.hands[who]
	return rad_to_deg((-h.basis.z).angle_to(h.position - c.sleeves[who].elbow))

## How deep the skin of this hand is in the nearest log beside the opening, or the block
func _in_wood(pyre: Node3D, skin: PackedVector3Array, to: Transform3D) -> float:
	var out := -INF
	for l: Array in pyre.logs:
		var n: Node3D = l[0]
		if l[1] > 5 or n.position.z < -0.3:
			continue
		var mi: MeshInstance3D = n.get_child(0)
		var half := mi.get_aabb().size.z * 0.5
		var g := n.transform.affine_inverse() * to
		for q in skin:
			var r := g * q
			if absf(r.z) < half:
				out = maxf(out, minf(pyre.R * 0.93 - Vector2(r.x, r.y).length(), half - absf(r.z)))
	return out

func _light(w: Node3D, i: int) -> void:
	var all: Node3D = w.built.signals
	var pyre: Node3D = all.pyres[i]
	var c: Node3D = all.scenes[i]
	var p: CharacterBody3D = w.player
	await _put(w, pyre.to_global(Vector3(0.7, 0, 2.5)), pyre.global_position)
	_expect(w.built.near(p) == c and c.words(p) == "Light the signal fire", "E lights signal fire %d" % (i + 1))
	_use()
	await process_frame
	await process_frame
	_expect(c.state == "lights", "the scene begins")
	var last := {}
	var seconds := 0.0
	var before := -1.0
	var ground := INF
	while c.state and seconds < 40.0:
		await process_frame
		seconds += 1.0 / 60.0
		if not c.state or c.t == before:
			continue
		before = c.t
		var t: float = c.t
		var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z, "lid": pyre.lid.global_position, "tip": pyre.lid.global_basis.y}
		if pyre.box.visible:
			now["box"] = pyre.box.global_position
		if c.match_.visible:
			now["match"] = c.match_.global_position
			now["head"] = c.match_.to_global(Vector3(0, c.Matches.HEAD, 0))
		for who in 2:
			if c.hands[who].visible:
				now["hand%d" % who] = c.hands[who].global_position
				now["turn%d" % who] = c.hands[who].global_basis.z
		for k: String in last:
			if now.has(k):
				_note(k, (now[k] as Vector3).distance_to(last[k]) * 60.0, t)
		last = now
		ground = minf(ground, p.cam.global_position.y - w.height(p.cam.global_position.x, p.cam.global_position.z))
		for who in 2:
			if not c.hands[who].visible:
				continue
			_note("arm", c.hands[who].position.distance_to(c.shoulder(who)), t)
			if p.cam.is_position_in_frustum(c.to_global(c.hands[who].position)):
				_note("wrist%d" % who, _wrist(c, who), t)
				if args_.has("trace") and _wrist(c, who) > 60.0:
					print("wrist %d at %.2f: %.0f" % [who, t, _wrist(c, who)])
			var cloth: PackedVector3Array = c.sleeves[who].mesh.surface_get_arrays(0)[0]
			for q in cloth.slice(cloth.size() - 19):
				if p.cam.is_position_in_frustum(c.to_global(q)):
					_note("cut", 1.0, t)
			if int(seconds * 60.0) % 4 == 0:
				_note("wood", _in_wood(pyre, c.hands[who].points(), c.hands[who].transform), t)
				if t < 5.0:
					for q: Vector3 in c.hands[who].points():
						var r: Vector3 = pyre.lid.transform.affine_inverse() * (c.hands[who].transform * q)
						if absf(r.x) < 0.3 and absf(r.y) < 0.3:
							_note("lid_in", minf(-0.043 - r.z, 0.03), t)
				for q in cloth.slice(0, cloth.size() * 2 / 3):
					for l: Array in pyre.logs:
						var r: Vector3 = (l[0] as Node3D).transform.affine_inverse() * q
						if absf(r.z) < 0.9 and l[0].position.z > -0.3:
							_note("sleeve", pyre.R * 0.93 - Vector2(r.x, r.y).length(), t)
		if t > c.STRIKE and t < c.STRIKE + 0.15 or t > c.FIRST and t < c.FIRST + 0.17:
			var r: Vector3 = pyre.box.transform.affine_inverse() * (c.match_.transform * Vector3(0, c.Matches.HEAD, 0))
			_note("off", absf(r.x - c.Matches.LID.x * 0.5 - 0.0022), t)
	_expect(seconds < 30.0, "over after %.1f s" % seconds)
	_expect(most.eye < 2.6 and most.way < 2.4, "his eyes go at most %.1f m/s (at %.1f s) and turn %.1f (at %.1f s)" % [most.eye, when.eye, most.way, when.way])
	_expect(most.lid < 2.2 and most.tip < 3.6, "the lid goes at most %.1f m/s (at %.1f s) and turns %.1f" % [most.lid, when.lid, most.tip])
	_expect(most.box < 2.0, "the box goes at most %.1f m/s (at %.1f s)" % [most.box, when.box])
	_expect(most["match"] < 2.2, "the match goes at most %.1f m/s (at %.1f s), its head %.1f" % [most["match"], when["match"], most.head])
	for who in 2:
		var name_: String = ["right", "left"][who]
		_expect(most["hand%d" % who] < 2.9 and most["turn%d" % who] < 8.0, "his %s hand goes at most %.1f m/s (at %.1f s) and turns %.1f (at %.1f s)" % [name_, most["hand%d" % who], when["hand%d" % who], most["turn%d" % who], when["turn%d" % who]])
		_expect(most["wrist%d" % who] < 66.0, "his %s wrist bends %.0f degrees at most (at %.1f s)" % [name_, most["wrist%d" % who], when["wrist%d" % who]])
	_expect(most.arm < 0.74, "he reaches %.2f m at most (at %.1f s)" % [most.arm, when.arm])
	_expect(most.get("cut", 0.0) == 0.0, "the open end of a sleeve never shows (%.1f s)" % when.get("cut", 0.0))
	_expect(most.wood < 0.003, "his hands stay %.0f mm out of the logs (at %.1f s)" % [-most.wood * 1000.0, when.wood])
	_expect(most.sleeve < 0.003, "and his sleeves %.0f mm (at %.1f s)" % [-most.sleeve * 1000.0, when.sleeve])
	_expect(most.lid_in < 0.003, "his fingers go %.1f mm into the lid (at %.1f s)" % [maxf(0.0, most.lid_in) * 1000.0, when.lid_in])
	_expect(most.off < 0.002, "the match's head is at most %.1f mm off the box as he strikes (at %.1f s)" % [most.off * 1000.0, when.off])
	_expect(ground > 0.45, "his eyes stay %.2f m above the ground" % ground)
	for k in 30:
		await physics_frame
	_expect(not p.held and absf(p.cam.position.y - 1.66) < 0.06, "then he stands and can go (his eyes are %.2f high)" % p.cam.position.y)
	_expect(pyre.age > 10.0 and w.built.had.fires.has(i) and all.burning() == 1, "it burns, and that is kept (%.0f s)" % pyre.age)
	_expect(w.built.near(p) != c, "and it cannot be lit twice")
	var l: Vector3 = pyre.lid.global_position
	_expect(absf(l.y - w._soil(l.x, l.z) - 0.058) < 0.05, "the lid lies %.0f mm above the snow" % ((l.y - w._soil(l.x, l.z) - 0.052 - 0.009) * 1000.0))

func _burn(w: Node3D) -> void:
	var all: Node3D = w.built.signals
	var p: CharacterBody3D = w.player
	var pyre: Node3D = all.pyres[0]
	await _put(w, pyre.to_global(Vector3(0, 0, 4.4)), pyre.global_position)
	_expect(w.cold.by_fire() == 0.0, "a stack of wood warms nobody")
	w.cold.warmth = 0.4
	all.lit(0)
	pyre.age = 0.0
	# every pole and log may only sink, and nothing may hang in the air
	var was := {}
	var up := 0.0
	var fastest := 0.0
	for i in 60 * 45:
		await process_frame
	_expect(all.flare_t > 0.0 and all.answered.has(0), "after %.0f s the lookouts answer with a flare" % pyre.age)
	_expect(w.cold.warmth > 0.8, "the fire warms him (%.2f)" % w.cold.warmth)
	var high: float = 0.0
	for i in 60 * 14:
		await process_frame
		high = maxf(high, all.star.position.y)
	_expect(high > 100.0, "the flare climbs %.0f m" % high)
	pyre.led = true
	for s in range(60, 2400, 1):
		pyre.age = s
		if s < 120:
			for k in 10:
				pyre.age = s + k * 0.1
				pyre.show_age()
				for q: Array in pyre.poles:
					var y: float = q[0].position.y
					if was.has(q[0]):
						fastest = maxf(fastest, absf(y - was[q[0]]) * 10.0)
						up = maxf(up, y - was[q[0]])
					was[q[0]] = y
		else:
			pyre.show_age()
			for q: Array in pyre.poles + pyre.logs:
				var y: float = q[0].position.y
				if was.has(q[0]):
					up = maxf(up, y - was[q[0]])
				was[q[0]] = y
	_expect(up < 0.06 and fastest < 4.0, "the wood only sinks as it burns (%.0f mm up at most, %.1f m/s)" % [up * 1000.0, fastest])
	var ok := true
	for s: float in [0.0, 30.0, 400.0, 1000.0, 3000.0]:
		pyre.age = s
		pyre.show_age()
		for l: Array in pyre.logs: # each rests on the course below
			ok = ok and absf(l[0].position.y - (pyre.BED + (l[1] + 0.5) * pyre.STEP * pyre.thin(s))) < 0.001
	_expect(ok, "each course lies on the one below it at every hour")
	_expect(pyre.strength(3000.0) > 0.15 and pyre.smoke.emitting, "an hour later it still smokes")
	pyre.led = false
	for i in [1, 2]:
		all.lit(i)
		all.pyres[i].age = 0.0
	_expect(all.burning() == 3, "all three burn")
	for i in 3:
		await process_frame
	_expect(w.built.had.fires[1] > 0.0, "and each keeps its own time")
	var n := 0
	for i in 60 * 200:
		await process_frame
		if all.answered.size() == 3:
			n = i
			break
	_expect(all.answered.size() == 3, "each gets its answer, one flare at a time (the last after %d s)" % (n / 60))

## He walks up from where the way comes from, and round each one, with the real keys
func _ways(w: Node3D) -> void:
	var p: CharacterBody3D = w.player
	var key := func(down: bool) -> void:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_W
		e.pressed = down
		Input.parse_input_event(e)
	var from := [[Vector2(-520, 192), Vector2(-540, 184), Vector2(-560, 184), Vector2(-580, 176)], [Vector2(-556, -944), Vector2(-560, -964), Vector2(-564, -984), Vector2(-568, -1004)], [Vector2(380, -1036), Vector2(400, -1020), Vector2(409, -1016), Vector2(420, -1002)]]
	for i in 3:
		var pyre: Node3D = w.built.signals.pyres[i]
		var way: Array = from[i].duplicate()
		var side: Vector2 = Vector2(pyre.position.x, pyre.position.z)
		for a in 9: # round it, and to the opening
			var b: Vector2 = (way[-1] - side).normalized() * 3.4 if a == 0 else (way[-1] - side)
			way.append(side + b.rotated(0.0 if a == 0 else TAU / 8.0))
		var front: Vector3 = pyre.to_global(Vector3(0.2, 0, 2.4))
		var last: Vector2 = way[-1] - side
		var to := Vector2(front.x, front.z) - side
		for k in [1, 2, 3, 4]: # and on to the opening
			way.append(side + last.rotated(last.angle_to(to) * k / 4.0))
		way.append(side + to)
		await _put(w, Vector3(way[0].x, 0, way[0].y), Vector3(way[1].x, 0, way[1].y))
		key.call(true)
		var stuck := ""
		var deepest := 0.0
		var deep_at := Vector3.ZERO
		for q: Vector2 in way.slice(1):
			var s := 0
			while Vector2(p.position.x, p.position.z).distance_to(q) > 0.45 and s < 60 * 30:
				p.rotation.y = atan2(p.position.x - q.x, p.position.z - q.y)
				await physics_frame
				s += 1
				if w._soil(p.position.x, p.position.z) - p.position.y > deepest:
					deepest = w._soil(p.position.x, p.position.z) - p.position.y
					deep_at = p.position
			if s >= 60 * 30:
				var by := []
				for k in p.get_slide_collision_count():
					var c := p.get_slide_collision(k)
					by.append("%s %.1v" % [(c.get_collider() as Node).get_path(), c.get_normal()])
				stuck = "%s, he is at %s, against %s" % [q, p.position, by]
				break
		key.call(false)
		_expect(stuck == "" and deepest < 0.3, "signal fire %d: he walks up to it and all the way round %s(%.2f m under the snow at %.1v)" % [i + 1, stuck, deepest, deep_at])
		p.rotation.y = atan2(p.position.x - pyre.position.x, p.position.z - pyre.position.z)
		p.cam.rotation.x = -0.35
		for k in 10:
			await physics_frame
		_expect(w.built.near(p) == w.built.signals.scenes[i], "and there he can light it")
		var trees := 0
		for k: Variant in w.bases.cells:
			for t: Array in w.bases.cells[k]:
				if Vector2(t[0].origin.x, t[0].origin.z).distance_to(side) < 11.0:
					trees += 1
		_expect(trees == 0, "no tree stands near it")

func _fire(w: Node3D) -> void:
	var c: Node3D = w.fireside.talk
	var p: CharacterBody3D = w.player
	var all: Node3D = w.built.signals
	all.resume(0, 60.0)
	for q: Array in [["smoke", c.SMOKE, "Talk about the smoke"], ["three", c.THREE, "Tell them all three burn"]]:
		most = {}
		if q[0] == "three":
			all.resume(1, 60.0)
			all.resume(2, 60.0)
			_expect(all.burning() == 3, "all three burn")
		await _put(w, c.to_global(Vector3(0.35, 0, 1.6)), c.global_position)
		p.cam.rotation.x = -0.1
		_expect(w.built.near(p) == c and c.words(p) == q[2], "E says: " + q[2])
		_use()
		await process_frame
		await process_frame
		_expect(c.state == q[0], "they talk")
		var last := {}
		var seconds := 0.0
		while c.state and seconds < 60.0:
			await process_frame
			seconds += 1.0 / 60.0
			if not c.state:
				break
			var i: Node3D = c.ines
			var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z, "head": i.eyes_at(), "hers": i.global_transform * i.skel.get_bone_global_pose(i.skel.find_bone("wrist.R")).origin}
			for k: String in last:
				_note(k, (now[k] as Vector3).distance_to(last[k]) * 60.0, c.t)
			last = now
			_note("low", w.height(p.cam.global_position.x, p.cam.global_position.z) + 0.8 - p.cam.global_position.y, c.t)
		_expect(absf(seconds - q[1]) < 1.0, "over after %.1f s" % seconds)
		_expect(most.eye < 2.6 and most.way < 2.6, "his eyes go at most %.1f m/s and turn %.1f (at %.1f s)" % [most.eye, most.way, when.way])
		_expect(most.head < 0.6 and most.hers < 1.2, "her head goes at most %.2f m/s, and her hand %.2f" % [most.head, most.hers])
		_expect(most.low < 0.0 and not p.held, "he crouches before her, and gets up again")
		_expect(w.built.had.has(q[0]), "and it is kept")
	await _put(w, c.to_global(Vector3(0.35, 0, 1.6)), c.global_position)
	p.cam.rotation.x = -0.1
	_expect(c._about() == "gives", "afterwards she has the bottle for him")
