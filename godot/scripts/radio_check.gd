extends SceneTree
## Tomas's radio on the open day, played with the real key and without a window (listen.gd, lend.gd, radio_spots.gd):
##   Godot --headless --path godot --fixed-fps 60 -s scripts/radio_check.gd -- lend      Tomas lends it; and what the talks say
##   or: hill, tower, mast: he listens there (add furs, or smoke: a signal fire burns)     ways: he can walk there, and the hiss leads him
## Nothing may jump, no wrist may bend too far, and no hand or sleeve may go into the radio.
const Radio := preload("res://scripts/field_radio.gd")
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

func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func _use() -> void:
	_key(KEY_E, true)
	_key(KEY_E, false)
	await process_frame
	await process_frame

func _initialize() -> void:
	_run()

func _put(w: Node3D, at: Vector3, to: Vector3, y := NAN) -> void:
	var p: CharacterBody3D = w.player
	p.global_position = Vector3(at.x, (w.height(at.x, at.z) if is_nan(y) else y) + 0.05, at.z)
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(at.x - to.x, at.z - to.z)
	p.cam.rotation.x = -0.12
	for i in 30:
		await physics_frame

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for i in 6:
		await process_frame
	var args := OS.get_cmdline_user_args()
	preload("res://scripts/pelt.gd").wear(args.has("furs"))
	if args.has("smoke"):
		w.built.signals.resume(0, 200.0)
	if args.has("lend"):
		await _lend(w)
	elif args.has("ways"):
		await _ways(w)
	else:
		for n: String in ["hill", "tower", "mast"]:
			if args.has(n):
				await _listen(w, n, args.has("smoke"))
	print("failures ", bad)
	quit(1 if bad else 0)

## How deep a point is inside the radio, its knob or its aerial
func _in(r: Node3D, q: Vector3) -> float:
	var deep := minf(minf(Radio.WIDE * 0.5 - absf(q.x), Radio.DEEP * 0.5 - absf(q.z)), minf(q.y, Radio.TALL - q.y))
	deep = maxf(deep, minf(Radio.KNOB_R - Vector2(q.x - Radio.KNOB.x, q.z - Radio.KNOB.z).length(), Radio.KNOB.y + Radio.KNOB_H - q.y) if q.y > Radio.TALL else -1.0)
	var top: Vector3 = r.tip()
	return maxf(deep, Radio.TIP - Vector2(q.x - top.x, q.z - top.z).length() if q.y > Radio.TALL and q.y < top.y + 0.004 else -1.0)

func _play(w: Node3D, c: Node3D) -> float:
	most = {}
	when = {}
	var p: CharacterBody3D = w.player
	var last := {}
	var seconds := 0.0
	var before := -1.0
	while c.state and seconds < 90.0:
		await process_frame
		seconds += 1.0 / 60.0
		if not c.state or c.t == before:
			continue
		before = c.t
		var r: Transform3D = c.radio.global_transform
		var now := {"eye": p.cam.global_position, "way": p.cam.global_basis.z, "radio": r.origin if c.radio.visible else null, "up": r.basis.y, "face": r.basis.z}
		for who in 2:
			now["hand%d" % who] = c.hands[who].global_position if c.hands[who].visible else null
			now["turn%d" % who] = c.hands[who].global_basis.y if c.hands[who].visible else null
		for k: String in last:
			if last[k] != null and now.get(k) != null:
				_note(k, (now[k] as Vector3).distance_to(last[k]) * 60.0, c.t)
			if k.begins_with("hand") and (last[k] == null) != (now[k] == null): # it comes or goes where nobody sees it
				var at: Variant = last[k] if now[k] == null else now[k]
				if p.cam.is_position_in_frustum(at):
					_note("pops", 1.0, c.t)
		last = now
		for who in 2:
			if not c.hands[who].visible:
				continue
			var h: Node3D = c.hands[who]
			_note("arm", h.position.distance_to(c.shoulder(who)), c.t)
			if p.cam.is_position_in_frustum(h.global_position):
				_note("wrist%d" % who, rad_to_deg((-h.basis.z).angle_to(h.position - c.sleeves[who].elbow)), c.t)
			var cloth: PackedVector3Array = c.sleeves[who].mesh.surface_get_arrays(0)[0]
			for q in cloth.slice(cloth.size() - 19):
				if p.cam.is_position_in_frustum(c.to_global(q)):
					_note("cut", 1.0, c.t)
			if int(seconds * 60.0) % 4 == 0:
				var to: Transform3D = c.radio.transform.affine_inverse()
				for q: Vector3 in h.points():
					_note("into%d" % who, _in(c.radio, to * h.transform * q), c.t)
				for q in cloth:
					_note("sleeve", _in(c.radio, to * q), c.t)
	return seconds

func _calm(name_: String, seconds: float) -> void:
	_expect(seconds < 80.0, "%s: over after %.1f s" % [name_, seconds])
	_expect(most.eye < 2.2 and most.way < 2.4, "his eyes go at most %.1f m/s (at %.1f s) and turn %.1f (at %.1f s)" % [most.eye, when.eye, most.way, when.way])
	if most.has("hand0") or most.has("hand1"):
		_expect(most.radio < 2.2 and maxf(most.up, most.face) < 4.0, "the radio goes at most %.1f m/s (at %.1f s), and turns %.1f (at %.1f s)" % [most.radio, when.radio, maxf(most.up, most.face), when.face])
	for who in 2:
		if most.has("hand%d" % who):
			_expect(most["hand%d" % who] < 2.6 and most["turn%d" % who] < 7.0, "his %s hand goes at most %.1f m/s (at %.1f s), and turns %.1f (at %.1f s)" % [["right", "left"][who], most["hand%d" % who], when["hand%d" % who], most["turn%d" % who], when["turn%d" % who]])
			_expect(most["wrist%d" % who] < 68.0, "its wrist bends %.0f degrees at most (at %.1f s)" % [most["wrist%d" % who], when["wrist%d" % who]])
			_expect(most["into%d" % who] < 0.0045, "its glove presses %.1f mm in at most (at %.1f s)" % [most["into%d" % who] * 1000.0, when["into%d" % who]])
	if most.has("arm"):
		_expect(most.arm < 0.74, "he reaches %.2f m at most (at %.1f s)" % [most.arm, when.arm])
		_expect(most.get("cut", 0.0) == 0.0, "the open end of a sleeve never shows (%.1f s)" % when.get("cut", 0.0))
		_expect(most.get("pops", 0.0) == 0.0, "no hand comes or goes in sight (%.1f s)" % when.get("pops", 0.0))
		_expect(most.sleeve < 0.003, "no sleeve goes into the radio (%.1f mm at %.1f s)" % [most.sleeve * 1000.0, when.sleeve])

func _free(w: Node3D, name_: String) -> void:
	var p: CharacterBody3D = w.player
	for i in 40:
		await physics_frame
	_expect(not p.held and absf(p.cam.position.y - 1.66) < 0.06, "then he stands and can go (%s)" % name_)

func _listen(w: Node3D, n: String, smoke: bool) -> void:
	var c: Node3D = w.built.listen
	var p: CharacterBody3D = w.player
	var s: Transform3D = c.places[n]
	var at := s * (Vector3(0.3, 0, 0.6) if n != "tower" else Vector3(0.2, 0, 0.1))
	w.built.had = {}
	await _put(w, at, s * Vector3(0, 0, -5), s.origin.y if n == "tower" else NAN)
	_expect(w.built.near(p) != c, "%s: without the radio there is nothing to do" % n)
	w.built.had = {"radio": true}
	if smoke:
		w.built.had["fires"] = {0: true}
	_expect(w.built.near(p) == c and c.words(p) == "Listen to the radio", "with it E listens")
	var loud := 0.0
	for i in 180:
		await physics_frame
		loud = maxf(loud, c.hiss()[0])
	_expect(loud > 0.05, "and it hisses in his coat")
	await _use()
	_expect(c.state == n, "the scene begins")
	_expect(c.lines.any(func(q: Array) -> bool: return "smoke" in q[2]) == (smoke and n == "tower"), "they speak of smoke only if there is some")
	_calm(n, await _play(w, c))
	await _free(w, n)
	_expect(w.built.had.heard.has(n) and w.built.near(p) != c, "he has heard it, and does not hear it twice")
	_expect(p.global_position.distance_to(s.origin) < 0.6, "he stands where he stood (%.2f m)" % p.global_position.distance_to(s.origin))

func _lend(w: Node3D) -> void:
	var c: Node3D = w.fireside.lend
	var p: CharacterBody3D = w.player
	var face: Vector3 = c.to_global(Vector3(0, 0, 0.1))
	w.built.had = {}
	await _put(w, c.to_global(Vector3(0.2, 0, 1.9)), face)
	p.cam.rotation.x = -0.45
	_expect(w.built.near(p) == c and c.words(p) == "Talk to Tomas", "E talks to Tomas")
	_expect(c.radio.visible, "the radio stands beside him")
	# it must stand on its block, and the block in the ground
	var foot: Vector3 = c.radio.global_position
	_expect(absf(foot.y - w.height(foot.x, foot.z) - c.BLOCK.y) < 0.03, "on its block, %.3f m over the snow" % (foot.y - w.height(foot.x, foot.z)))
	await _use()
	_expect(c.state == "lends", "the scene begins")
	_calm("Tomas lends it", await _play(w, c))
	await _free(w, "with the radio")
	_expect(w.built.had.has("radio") and not c.radio.visible and w.built.near(p) != c, "he has it, and it is gone from the block")
	for q: Array in [[{"hill": true}, 1], [{"hill": true, "mast": true}, 1], [{"hill": true, "mast": true, "tower": true}, 1]]: # each is told once
		w.built.had["heard"] = q[0]
		await _put(w, c.to_global(Vector3(0.2, 0, 1.9)), face)
		p.cam.rotation.x = -0.45
		_expect(w.built.near(p) == c and c.words(p) == "Tell them what you heard", "%d heard: he can tell them" % q[0].size())
		await _use()
		var all: bool = c.lines.any(func(l: Array) -> bool: return "more than they know" in l[2])
		_expect(all == (q[0].size() == 3), "and only after the third Tomas counts them up")
		_calm("he tells them", await _play(w, c))
		await _free(w, "told")
		_expect(w.built.near(p) != c and w.built.had.told_radio.size() == q[0].size(), "then there is nothing more to tell")

const FROM := {"hill": [Vector2(116, 152), Vector2(116, 164), Vector2(120, 176), Vector2(124, 188), Vector2(124, 200), Vector2(128, 212), Vector2(131, 224), Vector2(131, 236), Vector2(131, 242)],
	"mast": [Vector2(608, -400), Vector2(616, -388), Vector2(628, -376), Vector2(628, -352), Vector2(628, -340), Vector2(627, -326), Vector2(627, -314)]}

func _ways(w: Node3D) -> void:
	var c: Node3D = w.built.listen
	var p: CharacterBody3D = w.player
	w.built.had = {"radio": true}
	for n: String in FROM:
		var way: Array = FROM[n].duplicate()
		var s: Transform3D = c.places[n]
		way.append(Vector2(s.origin.x, s.origin.z))
		await _put(w, Vector3(way[0].x, 0, way[0].y), Vector3(way[1].x, 0, way[1].y))
		_key(KEY_W, true)
		var stuck := ""
		var deepest := 0.0
		var loud := {} # how loud the hiss is, far off and near
		for q: Vector2 in way.slice(1):
			var i := 0
			while Vector2(p.position.x, p.position.z).distance_to(q) > 0.6 and i < 60 * 20:
				p.rotation.y = atan2(p.position.x - q.x, p.position.z - q.y)
				await physics_frame
				i += 1
				deepest = maxf(deepest, w._soil(p.position.x, p.position.z) - p.position.y)
				var far := "far" if p.position.distance_to(s.origin) > 70.0 else ("near" if p.position.distance_to(s.origin) < 12.0 else "between")
				loud[far] = maxf(loud.get(far, 0.0), c.hiss()[0])
			if i >= 60 * 20:
				stuck = "stuck before %s at %.1v " % [q, p.position]
				break
		_key(KEY_W, false)
		_expect(stuck == "" and deepest < 0.3, "%s: he walks up to it %s(%.2f m under the snow)" % [n, stuck, deepest])
		_expect(loud.get("near", 0.0) > 2.0 * loud.get("far", 0.0) and loud.get("near", 0.0) > 0.08, "and the hiss grows from %.3f to %.3f" % [loud.get("far", 0.0), loud.get("near", 0.0)])
		for i in 20:
			await physics_frame
		_expect(w.built.near(p) == c, "there E listens")
