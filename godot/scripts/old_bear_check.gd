extends SceneTree
## Checks the old bear, without a window. Two runs, side by side (how hard he is to beat: bear_check.gd with "old"):
##   for k in moves place; do Godot --headless --path godot --fixed-fps 60 -s scripts/old_bear_check.gd -- $k & done; wait
## moves: his own attacks and his blind side, in the practice scene. place: where he lives, on the open day: how he sleeps and wakes, his
## round, losing to him, and what four furs do.
const OldBear := preload("res://scripts/old_bear.gd")
var failures := 0
var w: Node3D
var b: Node3D
var got := {}

func _initialize() -> void:
	seed(5)
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _run() -> void:
	var how: String = OS.get_cmdline_user_args()[0]
	w = (load("res://scenes/%s.tscn" % ("practice" if how == "moves" else "open_day")) as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	await call("_" + how)
	print(how, ", failures: ", failures)
	quit(1 if failures else 0)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _face() -> void:
	var to: Vector3 = b.middle() - w.player.position
	w.player.rotation.y = atan2(-to.x, -to.z)

# ---------- his moves

func _new(far: float) -> void:
	for f in w.find_children("*", "Node3D", false, false):
		if f is OldBear:
			f.free()
	w.older = true
	w.player.position = w.at(343, -850, 0.05)
	w.player.velocity = Vector3.ZERO
	w.player.rolling = 0.0
	w.player.rotation.y = PI
	b = w.come_bear()
	b.position = w.at(343, -850 + far)
	b.den = b.position
	b.beast.land()
	got = {}
	b.hits.connect(func(_h: float, _s: float, how: String) -> void: got[how] = got.get(how, 0) + 1)
	await _frames(3)
	b.angry = true
	b.rest = 99.0
	b._go(b.NEAR)

func _moves() -> void:
	for f in get_nodes_in_group("foes"):
		f.free()
	await _frames(20)
	for how: String in ["watch", "away", "roll", "aside"]:
		await _new(3.6)
		b.attack("throw")
		var most := 0.0
		for i in 105:
			if how == "away":
				w.player.rotation.y = 0.0
			else:
				_face()
			if how == "roll" and i == 62:
				w.player._roll()
			if how == "aside" and i == 52:
				w.player.position += w.player.global_basis.x * 2.4
			await process_frame
			most = maxf(most, b.snow.much)
		if how == "watch":
			_expect(most > 0.9 and got.has("throw"), "he throws snow, and Wren sees nothing for a moment")
			await _frames(150)
			_expect(b.snow.much == 0.0 and not b.snow.veil.visible, "and then he sees again")
		else:
			_expect(most == 0.0, "not if he %s" % {"away": "looks away", "roll": "rolls", "aside": "steps aside"}[how])
	await _new(9.0)
	b.wound = b.tough * 0.4
	b.attack("charge")
	var seen := []
	var turned := 0.0
	var before: float = b.rotation.y
	for i in 60 * 7:
		_face()
		if b.state == b.CHARGE and b._to_him().length() < 4.6 and w.player.rolling <= 0.0:
			w.player._roll()
			w.player.roll_dir = w.player.global_basis.x
		await process_frame
		turned = maxf(turned, absf(angle_difference(before, b.rotation.y)))
		before = b.rotation.y
		if seen.is_empty() or seen[-1] != b.state:
			seen.append(b.state)
		if b.state == b.OPEN:
			break
	_expect(seen == [b.TELL, b.CHARGE, b.WHEEL, b.CHARGE, b.OPEN] and b.open() and got.is_empty(), "hurt, he wheels round and charges again, and only then is he open %s %s" % [seen, got])
	_expect(turned < 0.12, "without a jump (%.2f in a frame at most)" % turned)
	await _new(2.6)
	b.wound = b.tough * 0.4
	b.runs_in = -1.0
	b.throws_in = 9.0
	b.rest = 0.0
	b.last = "swipe"
	var ran := false
	for i in 60 * 12:
		_face()
		await process_frame
		ran = ran or b.state == b.BACK
		if b.state == b.TELL:
			break
	_expect(ran and b.state == b.TELL and b._to_him().length() > 5.0, "he backs off to take a run (%.1f m)" % b._to_him().length())
	var first := {}
	for side: float in [-1.0, 1.0]: # left, where he is blind, and right
		await _new(3.0)
		w.player.position = b.position + b.global_basis.x * side * 1.9
		w.player.position.y += 0.05
		b.rest = 0.0
		var i := 0
		while i < 300 and b.state == b.NEAR:
			await process_frame
			i += 1
		first[side] = i / 60.0
	_expect(first[-1.0] > first[1.0] + 0.3 and first[-1.0] < 2.5, "on his blind side he is slower to strike (%.1f s, not %.1f)" % [first[-1.0], first[1.0]])

# ---------- where he lives

func _place() -> void:
	var p: CharacterBody3D = w.player
	var h: Node3D = w.built.haunt
	b = w.old
	w._put(h.WAY_IN, h.GATE)
	_expect(b.global_position.distance_to(h.bed) < 0.3 and b.naps(), "he sleeps in his bed")
	for q: Vector3 in h.round_ + [h.bed, w.at(h.WAY_IN.x, h.WAY_IN.y)]:
		if not preload("res://scripts/solid.gd").fits(w, h.bed, q, 0.5) and q != h.bed:
			print("      no straight way to ", q)
	# his round, twice as fast as it is, from far off
	p.position = w.at(-800, -1390, 0.1)
	b.next = 0.5
	var been := {}
	var steep := 0.0
	var inside := 0
	var float_ := 0.0
	var jump := 0.0
	var before: Vector3 = b.global_position
	for i in 60 * 75:
		if b.goal == Vector3.INF and b.since > 4.0:
			b.next = minf(b.next, 0.2)
		await process_frame
		p.position = w.at(-800, -1390, 0.1)
		p.velocity = Vector3.ZERO
		for k in h.round_.size():
			if b.global_position.distance_to(h.round_[k]) < 1.6:
				been[k] = true
		if i > 5:
			jump = maxf(jump, before.distance_to(b.global_position))
		before = b.global_position
		steep = maxf(steep, w._slope(before.x, before.z))
		float_ = maxf(float_, absf(before.y - w._soil(before.x, before.z)))
		inside += int(preload("res://scripts/solid.gd").full(w, before, 0.45, 0.3))
	_expect(been.size() == h.round_.size(), "he goes to all his places %s" % [been.keys()])
	_expect(jump < 0.12 and float_ < 0.25 and inside == 0 and steep < 0.75, "on the ground, through nothing (%.2f m a frame, %.2f m off, slope %.2f, %d inside)" % [jump, float_, steep, inside])
	# up to him while he sleeps: crouched to his side, and not at a run
	for way: String in ["crouch", "run"]:
		w.new_old_bear()
		b = w.old
		await _frames(5)
		p.position = w.at(h.BED.x + 7.0, h.BED.y + 6.0, 0.05)
		p.velocity = Vector3.ZERO
		var near := 99.0
		var goes := Vector3(h.bed.x - p.position.x, 0, h.bed.z - p.position.z).normalized()
		for i in 60 * 12:
			var gone: Vector3 = p.position
			p.position += goes * (p.CROUCH if way == "crouch" else 5.0) / 60.0
			p.position.y = w._soil(p.position.x, p.position.z) + 0.05
			p.crouched = way == "crouch"
			p.velocity = (p.position - gone) * 60.0
			await process_frame
			near = minf(near, b.middle().distance_to(p.position))
			if not b.naps() or near < 2.0:
				break
		p.crouched = false
		if way == "crouch":
			_expect(b.naps() and near < 2.1, "crouched, he gets up to him while he sleeps (%.1f m)" % near)
			_expect(b.open(), "and one deep cut can go home")
		else:
			_expect(not b.naps() and near > 3.0, "running wakes him (%.1f m off)" % near)
	# losing
	w.last = Vector2.INF
	w._put(Vector2(-600, -600), Vector2(-600, -612))
	await _frames(3)
	_expect(w.last == Vector2(-600, -612), "he remembers the last place he found")
	w._put(h.WAY_IN, h.GATE)
	await _frames(3)
	b.wound = 9.0
	w.cold.health = 0.2
	b.hits.emit(0.4, 0.0, "slam")
	_expect(w.falls and p.held, "beaten, he goes down")
	for i in 60 * 6:
		await process_frame
	b = w.old
	_expect(not w.falls and not p.held and p.position.distance_to(Vector3(-600, p.position.y, -612)) < 16.0 and w.cold.health > 0.99, "and comes to at the grove, with all his health")
	_expect(b.naps() and b.wound == 0.0 and w.hud.black.modulate.a < 0.02 and absf(p.cam.rotation.z) < 0.001, "the bear is asleep again, and healed")
	# the cold
	var c: Node = w.cold
	_expect([1, 2, 3, 4].map(func(n: int) -> float: return snappedf(c.through(n), 0.01)) == [0.5, 0.33, 0.25, 0.0], "a half, a third, a quarter, and then nothing of the cold")
	c.coat = c.through(4)
	c.wet = 1.0
	c.warmth = 0.4
	c.airs = 0.0
	for i in 60 * 10:
		c._process(1.0)
	_expect(c.wet > 0.5 and c.warmth > 0.99, "with four furs he is warm in wet clothes, away from any fire (%.2f, wet %.2f)" % [c.warmth, c.wet])
	c.coat = c.through(3)
	for i in 60 * 10:
		c._process(1.0)
	_expect(c.warmth < 0.6, "with three he is not (%.2f)" % c.warmth)
	# his fur
	w._put(h.WAY_IN, h.GATE)
	for falls: float in [1.0, -1.0]:
		w.new_old_bear()
		b = w.old
		w.furs = 3
		b.state = b.NEAR
		b._die()
		b.beast.falls = falls
		await _frames(200)
		p.position = b.middle() + b.global_basis.x.normalized() * falls * 1.9
		p.position.y = w._soil(p.position.x, p.position.z) + 0.05
		await _frames(5)
		_expect(w.lies_here() == b, "his fur can be taken")
		if w.lies_here() != b:
			continue
		w.take_fur()
		var jumps := 0.0
		var eye: Vector3 = p.cam.global_position
		var low := INF
		for i in 60 * 80:
			await process_frame
			if i % 20 == 0:
				w.asked = ""
			if w.hud.black.modulate.a < 0.98:
				jumps = maxf(jumps, eye.distance_to(p.cam.global_position))
				low = minf(low, p.cam.global_position.y - w._soil(p.cam.global_position.x, p.cam.global_position.z))
			eye = p.cam.global_position
			if not w.skins:
				break
		_expect(not w.skins and w.furs == 4 and c.coat == 0.0 and jumps < 0.055 and low > 0.85, "taken in the same scene, without a jump (%.3f m, eyes %.2f m high)" % [jumps, low])
