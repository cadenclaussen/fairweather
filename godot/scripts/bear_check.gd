extends SceneTree
## Checks the bear in the practice scene, without a window. Four runs, side by side:
##   for k in warn idle hack fight; do Godot --headless --path godot --fixed-fps 60 -s scripts/bear_check.gd -- $k & done; wait
## warn: it warns, bluffs, and lets him go. idle: he does nothing. hack: he only clicks. fight: he watches it and answers what it does.
## With "old" after it, it is the old bear, and "better" gives him the trapper's knife (old_bear_check.gd has the rest of the old bear).
const Bear := preload("res://scripts/bear.gd")
var failures := 0
var w: Node3D
var k: Node3D
var b: Node3D
var harm := 0.0
var got := {}
var keys := {}

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _key(code: Key, on: bool) -> void:
	if keys.get(code, false) == on:
		return
	keys[code] = on
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = on
	Input.parse_input_event(e)

func _still() -> void:
	for code: Key in keys:
		_key(code, false)

func _new(far := 13.0) -> void:
	for f in w.find_children("*", "Node3D", false, false):
		if f is Bear:
			f.free()
	_still()
	w.player.position = w.at(343, -850, 0.05)
	w.player.velocity = Vector3.ZERO
	w.player.rolling = 0.0
	w.player.breath = 1.0
	w.player.rotation.y = PI
	k.tired = 0.0
	b = w.come_bear()
	b.position = w.at(343, -850 + far)
	b.den = b.position
	b.beast.land()
	harm = 0.0
	got = {}
	b.hits.connect(func(h: float, _s: float, how: String) -> void:
		harm += h
		got[how] = got.get(how, 0) + 1)

func _face() -> void:
	var to: Vector3 = b.middle() - w.player.position
	w.player.rotation.y = lerp_angle(w.player.rotation.y, atan2(-to.x, -to.z), 0.2)

func _run() -> void:
	seed(11)
	w = (load("res://scenes/practice.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	k = w.knife
	for f in get_nodes_in_group("foes"):
		f.free()
	var args := OS.get_cmdline_user_args()
	var how: String = args[0]
	w.older = args.has("old")
	if args.has("better"):
		k.take_better()
	await call("_" + how)
	print(how, ", failures: ", failures)
	quit(failures)

func _warn() -> void:
	_new(20.0)
	var seen := {}
	for i in 60 * 12:
		_face()
		await process_frame
		seen[b.state] = true
	_expect(seen.has(b.LOOK) and not b.angry and harm == 0.0, "20 m away it only stands up and looks")
	_new(12.0)
	seen = {}
	for i in 60 * 14: # he sees it warn, and walks backwards
		_face()
		await process_frame
		seen[b.state] = true
		if b.state == b.WARN and b.t > 1.0:
			_key(KEY_S, true)
	_expect(seen.has(b.WARN) and not seen.has(b.NEAR) and harm == 0.0, "it warns, and lets him back away (%.0f m)" % b._to_him().length())
	_new(12.0)
	seen = {}
	var nearest := 99.0
	for i in 60 * 30:
		_face()
		await process_frame
		seen[b.state] = true
		if b.state == b.BLUFF:
			nearest = minf(nearest, b._gap())
		if b.angry:
			break
	_expect(seen.has(b.BLUFF) and nearest > 2.0 and harm == 0.0, "he stays, and the first charge stops short (%.1f m)" % nearest)
	_expect(b.angry, "then it means it")
	for i in 60 * 14: # and he runs away from its den
		w.player.rotation.y = 0.0
		_key(KEY_W, true)
		_key(KEY_SHIFT, true)
		w.player.breath = 1.0
		await process_frame
	print("      it caught him %s, and is %.0f m away" % [got, b._to_him().length()])
	for i in 60 * 14:
		await process_frame
	_expect(not b.angry and b.state in [b.HOME, b.CALM, b.LOOK], "far from its den it leaves him alone")

func _angry(far := 6.0) -> void:
	_new(far)
	await process_frame
	b._enrage()

func _idle() -> void:
	var times := []
	for n in 6:
		await _angry()
		var i := 0
		while harm < 1.0 and i < 60 * 60:
			_face()
			await process_frame
			i += 1
		times.append(snappedf(i / 60.0, 0.1))
	print("      doing nothing he is dead after ", times, " s, the last by ", got)
	_expect(times.max() < 30.0 and times.min() > 3.0, "it can kill him, but not at once")

func _hack() -> void:
	var won := 0
	var hurt := []
	for n in 8:
		await _angry()
		var i := 0
		while harm < 1.0 and b.state != b.DEAD and i < 60 * 60:
			_face()
			if i % 20 == 0:
				k.cut()
			await process_frame
			i += 1
		won += 1 if b.state == b.DEAD else 0
		hurt.append([snappedf(harm, 0.01), snappedf(b.wound, 0.1), roundi(i / 60.0)])
	print("      only clicking [harm, its wound, seconds]: ", hurt)
	_expect(won <= 2, "only clicking he loses (won %d of 8)" % won)

## Steps back from its paws, rolls out of a charge and a slam, and cuts when it is open or has just struck
func _fight() -> void:
	var won := 0
	var hurt := []
	for n in 8:
		await _angry()
		var i := 0
		var late := 0.0 # nobody answers at once
		var before := -1
		while harm < 1.0 and b.state != b.DEAD and i < 60 * 150:
			_face()
			if b.state != before:
				before = b.state
				late = randf_range(0.18, 0.34)
				if b.state == b.CHARGE and w.older: # he saw it coming
					late = 0.08
			var gap: float = b._gap()
			var back := false
			var on := false
			if b.t > late:
				match b.state:
					b.SWIPE, b.BITE:
						back = gap < 2.3
					b.REAR:
						back = gap < 3.4
						if b.t > b.tells.slam - 0.15 and gap < 2.2 * b.big + 0.1:
							_key(KEY_S, true)
							w.player._roll()
					b.TELL:
						back = false
					b.BACK:
						on = gap > 1.9
						if gap < 2.35:
							k.cut()
					b.THROW: # out of the way of the snow
						if b.t > b.tells.throw and gap < 4.6 and w.player.rolling <= 0.0:
							w.player._roll()
							w.player.roll_dir = w.player.global_basis.x
					b.CHARGE:
						if b._to_him().length() < 5.0:
							w.player._roll()
							w.player.roll_dir = w.player.global_basis.x
					b.OPEN, b.REEL:
						on = gap > 1.9
						if gap < 2.35:
							k.cut()
					b.NEAR:
						back = gap < 1.9
						if gap < 2.3 and b.rest > 0.25:
							k.cut()
			_key(KEY_S, back)
			_key(KEY_W, on)
			_key(KEY_SHIFT, on and gap > 2.6)
			await process_frame
			i += 1
		won += 1 if b.state == b.DEAD else 0
		hurt.append([snappedf(harm, 0.01), snappedf(b.wound, 0.1), roundi(i / 60.0), got] + ([b.threw, b.wheels] if w.older else []))
		_still()
	print("      watching it [harm, its wound, seconds, what hit him]: ", hurt)
	_expect(won >= 5, "a player who watches it wins (%d of 8)" % won)
	_expect(hurt.any(func(h: Array) -> bool: return h[0] > 0.0), "and still gets hurt")
	if b.state == b.DEAD:
		for i in 120:
			await process_frame
		_expect(b.beast.fallen >= 1.0 and b.pooled and not b.is_in_group("foes"), "it lies dead in its blood")
