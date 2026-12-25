extends SceneTree
## Checks the bear's day at its dens (scripts/bear.gd, "its day" and "in its den") without a window, in three runs side by side:
##   for k in round night chase; do Godot --headless --path godot --fixed-fps 60 -s scripts/bear_day_check.gd -- $k & done; wait
## round: six minutes by day at each den. night: to bed, creeping past, being woken, the morning. chase: he runs all round the den,
## over steep ground too, and stands where it cannot go.
var w: Node3D
var wild: Node
var b: Node3D
var failures := 0
var worst := 0.0 # the steepest it has gone
var sunk := 0.0
var into := 0.0 # how far into a trunk it has been
var was := Vector3.INF
var jump := 0.0 # the most it moved in one frame
var last := Vector3.INF

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _run() -> void:
	seed(3)
	w = (load("res://scenes/wreck_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	wild = w.day_one.wild
	w.day_one.step = w.day_one.MORNING
	w.day_one.border.set_process(false)
	w.day_one.set_process(false)
	wild.set_process(false)
	w.player.set_physics_process(false)
	w.evening.set_process(false)
	var how: String = OS.get_cmdline_user_args()[0]
	await call("_" + how)
	print(how, ", failures: ", failures)
	quit(failures)

func _him(p: Vector2) -> void:
	w.player.position = w.at(p.x, p.y, 0.05)
	w.player.velocity = Vector3.ZERO

## The bear of this den, with him so far from the mouth
func _come(i: int, s: float, c := 0.0) -> void:
	if wild.bear:
		wild.bear.free()
		wild.bear = null
	wild.dead.clear()
	wild.here = i
	_him(w.dens[i].flat(c, s))
	wild._bear()
	b = wild.bear
	b.set_process(false)
	was = Vector3.INF
	last = Vector3.INF
	worst = 0.0
	into = 0.0
	jump = 0.0

func _tick(n := 1) -> void:
	for i in n:
		if not is_instance_valid(b):
			return
		b._process(1.0 / 60.0)
		_watch()

func _watch() -> void:
	var p := b.global_position
	if was == Vector3.INF:
		was = p
	var on := Vector2(p.x - was.x, p.z - was.z).length()
	var hop := Vector2(p.x - last.x, p.z - last.z).length() if last != Vector3.INF else 0.0
	jump = maxf(jump, hop)
	last = p
	if on > 0.4 or b.inside():
		if not b.inside():
			worst = maxf(worst, absf(p.y - was.y) / on)
			for j in range(-1, 2):
				for k in range(-1, 2):
					for t: Array in w.bases.cells.get(Vector2i(floori(p.x / 24.0) + j, floori(p.z / 24.0) + k), []):
						var o: Vector3 = t[0].origin
						into = maxf(into, t[2] * t[0].basis.x.length() + 0.15 - Vector2(o.x - p.x, o.z - p.z).length())
		was = p

func _round() -> void:
	w.evening.show_at(0.30)
	for i in 3:
		_expect(w.dens[i].trails.size() >= 2, "den %d has %d trails, to %s m from it" % [i + 1, w.dens[i].trails.size(), w.dens[i].trails.map(func(l: Array) -> int: return roundi(l[-1].distance_to(l[0])))])
		_come(i, -100.0)
		var farthest := 0.0
		var did := {}
		var still := 0
		for k in 60 * 360:
			_him(Vector2(b.global_position.x, b.global_position.z) + Vector2(70, 0))
			_tick()
			farthest = maxf(farthest, b.global_position.distance_to(b.den))
			if b.busy_with:
				did[b.busy_with] = true
			still = still + 1 if b.speed < 0.05 and b.goal != Vector3.INF else 0
			if still > 60 * 16:
				break
			if k % 40 == 0:
				await process_frame
		_expect(farthest > 38.0 and farthest < 66.0, "in six minutes it goes %.0f m from its den" % farthest)
		_expect(worst < 0.96, "never steeper than %.0f degrees" % rad_to_deg(atan(worst)))
		_expect(into < 0.02, "not through a trunk (%.2f)" % into)
		_expect(still <= 60 * 16 and did.size() >= 5, "it is never stuck, and does many things %s" % [did.keys()])

func _night() -> void:
	for i in 3:
		w.evening.show_at(0.40)
		_come(i, -70.0)
		b.trail.assign(w.dens[i].trails[0])
		b.global_position = b.trail[-1]
		b.beast.land()
		w.evening.show_at(0.80)
		var took := 0
		while b.state != b.SLEEP and took < 60 * 180:
			_tick()
			took += 1
			if took % 40 == 0:
				await process_frame
		_expect(b.state == b.SLEEP, "den %d: when it gets dark it walks home and in (%.0f s, at most %.0f degrees)" % [i + 1, took / 60.0, rad_to_deg(atan(worst))])
		if b.state != b.SLEEP:
			continue
		_tick(120)
		var nose: Vector3 = b.beast.where("head") - b.global_basis.z * 0.42
		var q: Vector2 = w.dens[i].own(nose.x, nose.z)
		_expect(q.y > -0.35 and q.y < 0.25 and nose.y - w.dens[i].floor_y < 0.5, "it sleeps with its nose at the mouth (%.2f m in, %.2f up)" % [q.y, nose.y - w.dens[i].floor_y])
		# creeping past, 3.5 m in front of it
		w.player.crouched = true
		for k in 60 * 12:
			_him(w.dens[i].flat(lerpf(-7.0, 7.0, k / 720.0), -3.5))
			w.player.velocity = Vector3(1.2, 0, 0)
			_tick()
		_expect(b.state == b.SLEEP and b.stir < 0.45, "he can creep past (it stirs %.2f)" % b.stir)
		# walking up to it
		w.player.crouched = false
		var heard := 0
		var lifted := 0
		while b.state == b.SLEEP and heard < 60 * 20:
			_him(w.dens[i].flat(0.4, -3.5))
			w.player.velocity = Vector3(2.0, 0, 0)
			_tick()
			heard += 1
			if b.stir > 0.45 and lifted == 0:
				lifted = heard
		_expect(b.state == b.OUT and lifted > 0 and heard - lifted > 25, "walking there wakes it after %.1f s, and it lifts its head %.1f s before" % [heard / 60.0, (heard - lifted) / 60.0])
		var out := 0
		while b.state == b.OUT and out < 600:
			_him(w.dens[i].flat(0.4, -9.0))
			_tick()
			out += 1
		_expect(b.state in [b.LOOK, b.WARN], "and it comes out to see who that is (%.1f s)" % (out / 60.0))
		# a new day
		wild.up.clear()
		w.evening.dawn()
		_come(i, -105.0)
		_expect(b.state == b.SLEEP, "in the morning it is still in bed")
		var till := 0
		while b.state != b.CALM and till < 60 * 60:
			_him(w.dens[i].flat(0.0, -45.0))
			_tick()
			till += 1
		_expect(b.state == b.CALM and wild.up.has(i), "and gets up by itself (%.0f s)" % (till / 60.0))
		_come(i, -105.0)
		_expect(b.state == b.CALM, "only once a day")
		w.evening.morning = false
		await process_frame

	# the knife while it sleeps
	for kills in [false, true]:
		w.evening.show_at(1.0)
		wild.up.clear()
		_come(0, -60.0)
		_him(w.dens[0].flat(0.0, -1.0))
		w.player.crouched = true
		_tick(30)
		_expect(b.state == b.SLEEP and b.open() and b._gap() < 2.4, "asleep it is open to a deep cut (%.1f m)" % b._gap())
		if kills:
			b.wound = b.TOUGH - 1.0
		b.cut_by(2.0, true)
		if not kills:
			var out := 0
			while b.state == b.OUT and out < 600:
				_him(w.dens[0].flat(0.0, -7.0))
				_tick()
				out += 1
			_expect(b.angry and b.state == b.NEAR and b.beast.roof == INF, "cut, it comes out angry (%.1f s)" % (out / 60.0))
			continue
		_tick(180)
		var lies: Vector3 = b.global_position
		_expect(b.state == b.DEAD and wild.dead.has(0) and wild._can_skin(), "killed in its den it lies there, and he can take the fur")
		wild.bear.free()
		wild.bear = null
		wild._bear()
		_expect(wild.bear.state == wild.bear.DEAD and wild.bear.global_position.distance_to(lies) < 0.01 and wild.bear.beast.roof < INF, "also when he comes back later")

func _chase() -> void:
	w.evening.show_at(0.30)
	var states := {}
	for i in 3:
		var den: Node3D = w.dens[i]
		for n in 14: # he keeps running round and across the slope above and beside the den
			_come(i, -18.0)
			b.global_position = den.front
			b.beast.land()
			b._enrage()
			was = Vector3.INF
			last = Vector3.INF
			var a := n * TAU / 14.0
			var from := den.flat(sin(a) * 16.0, -8.0 + cos(a) * 16.0) as Vector2
			var high := 0.0
			for k in 60 * 9:
				var r := a + k / 60.0 * (0.30 if n % 2 else -0.30)
				from = den.flat(sin(r) * (6.0 + 1.6 * k / 60.0), -8.0 + cos(r) * (6.0 + 1.6 * k / 60.0))
				_him(from)
				_tick()
				states[b.state] = true
				if not b.inside():
					high = maxf(high, absf(b.global_position.y - w._soil(b.global_position.x, b.global_position.z)))
			sunk = maxf(sunk, high)
			await process_frame
			if n == 13:
				_expect(worst < 1.0, "den %d: chasing him it goes at most %.0f degrees steep" % [i + 1, rad_to_deg(atan(worst))])
			if worst >= 1.0 or into > 0.05:
				_expect(false, "den %d, run %d: %.0f degrees, %.2f m into a trunk" % [i + 1, n, rad_to_deg(atan(worst)), into])
	_expect(sunk < 0.05 and jump < 0.25, "always on the ground, and never in jumps (%.2f, %.2f)" % [sunk, jump])
	_expect(states.has(b.CHARGE), "it charged on the way")
	# he stands on a cliff
	var steep := Vector2.INF
	for i in 3:
		for x in range(-30, 31, 2):
			for z in range(-30, 31, 2):
				var p := Vector2(w.dens[i].front.x + x, w.dens[i].front.z + z)
				if steep == Vector2.INF and p.distance_to(w.dens[i].spot) > 9.0 and w._slope(p.x, p.y) > 1.35 and w._slope(p.x + 3, p.y) > 1.2 and w._slope(p.x, p.y + 3) > 1.2 and w._slope(p.x - 3, p.y) > 1.2 and w._slope(p.x, p.y - 3) > 1.2:
					steep = p
					_come(i, -12.0)
	if steep == Vector2.INF: # none so near a den: it stands before a wall that is not there
		print("      no cliff within 30 m of a den")
		_come(0, -12.0)
	b.global_position = b.den
	b.beast.land()
	b._enrage()
	var gave_up := 0
	while b.angry and gave_up < 60 * 40:
		if steep != Vector2.INF:
			_him(steep)
		else: # out of reach: always as far away
			var p := b.global_position + Vector3(0, 0, 9)
			_him(Vector2(p.x, p.z))
			b.global_position = b.den
		b.rest = 9.0
		_tick()
		gave_up += 1
	_expect(not b.angry, "when it cannot get to him it gives up (%.0f s)" % (gave_up / 60.0))
