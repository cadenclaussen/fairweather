extends SceneTree
## Checks the wild animals in the real valley, without a window. Five runs, side by side:
##   for k in small big days bear dens; do Godot --headless --path godot --fixed-fps 60 -s scripts/wild_check.gd -- $k & done; wait
const Critter := preload("res://scripts/critter.gd")
const Fowl := preload("res://scripts/fowl.gd")
var failures := 0
var w: Node3D
var d: Node
var wild: Node3D

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await process_frame

func _clear() -> void:
	for l: Array in [wild.ground, wild.birds]:
		for c: Node3D in l:
			c.free()
		l.clear()
	wild.coming.clear()
	wild.groups.clear()
	wild.waited.clear()

func _alone(on := true) -> void: # nobody else comes
	_clear()
	wild.look = 1e9 if on else 0.1

func _to(x: float, z: float) -> void:
	w.player.position = w.at(x, z, 0.05)
	w.player.velocity = Vector3.ZERO

func _go(on: bool, run := true) -> void:
	for key: Key in [KEY_W, KEY_SHIFT] if run else [KEY_W]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.pressed = on
		Input.parse_input_event(e)

func _face(p: Vector3) -> void:
	var to: Vector3 = p - w.player.position
	w.player.rotation.y = atan2(-to.x, -to.z)

func _run() -> void:
	seed(5)
	w = (load("res://scenes/wreck_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	d = w.day_one
	wild = d.wild
	wild.rng.seed = 8
	d.step = d.MORNING # far enough not to be called back
	d.border.set_process(false)
	var how: String = OS.get_cmdline_user_args()[0]
	await call("_" + how)
	print(how, ", failures: ", failures)
	quit(failures)

## One of a kind, some way ahead of him on good ground
func _one(kind: String, far: float) -> Node3D:
	_alone()
	for i in 200:
		var a := i * 0.7
		if i % 20 == 0:
			_to(38.0 + i * 0.3, 44.0 - i * 0.2)
		var p: Vector3 = w.player.position + Vector3(cos(a), 0, sin(a)) * far
		if wild.fits(p, 0.6) and wild._trunks(p, 1.0).is_empty() and not wild.trunk(p, w.player.position, 9.0, true).is_empty():
			_face(p)
			var c: Node3D = wild._add(kind, p)
			c.near = far
			await process_frame
			await process_frame
			return c
	return null

func _small() -> void:
	var c: Node3D = await _one("squirrel", 9.0)
	var at := c.global_position
	await _wait(1.0)
	_expect(c.state in [Critter.WATCH, Critter.DO, Critter.ROAM], "9 m away the squirrel goes on or watches")
	_go(true)
	var climbed := false
	for i in 60 * 8:
		if is_instance_valid(c):
			_face(c.global_position)
			if c.state == Critter.CLIMB or c.state == Critter.UP:
				climbed = true
				_go(false)
			elif not climbed:
				await process_frame
				continue
		await process_frame
	_go(false)
	var off: float = 9.0
	if climbed:
		var foot: Vector3 = c.tree[0].origin
		var out: Vector3 = (c.global_position - foot) * Vector3(1, 0, 1)
		var him: Vector3 = (w.player.position - foot) * Vector3(1, 0, 1)
		off = rad_to_deg(out.angle_to(him))
		_expect(c.high > 2.0, "it runs up a trunk (%.1f m high, %.0f degrees round it)" % [c.high, off])
		_expect(off > 80.0, "and stays on the far side")
		_to(w.player.position.x + 40.0, w.player.position.z)
		await _wait(26.0)
		_expect(not c.beast.cling and absf(c.global_position.y - w.height(c.global_position.x, c.global_position.z)) < 0.05, "when he is gone it comes down again")
	else:
		_expect(false, "it runs up a trunk")
	c = await _one("hare", 13.0)
	await _wait(0.6)
	_expect(c.state == Critter.FREEZE, "the hare freezes")
	at = c.global_position
	for i in 60 * 7:
		_face(c.global_position)
		_go(true, false) # walking
		await process_frame
		if c.state == Critter.RUN:
			break
	var ran: float = c.near
	_go(false)
	await _wait(2.5)
	_expect(ran < 6.0 and c.global_position.distance_to(at) > 12.0, "and bolts when he is %.1f m away (%.0f m in 2.5 s)" % [ran, c.global_position.distance_to(at)])
	c = await _one("chipmunk", 7.0)
	c.startle()
	await _wait(5.0)
	_expect(c.gone, "the chipmunk goes into its hole")
	c = await _one("fox", 24.0)
	await _wait(12.0)
	_expect(c.near > 15.0, "the fox keeps its distance (%.0f m)" % c.near)
	# the grouse
	_alone()
	_to(38, 44)
	var b: Node3D = wild._bird("grouse", w.at(44, 50))
	b._go(Fowl.HIDE)
	await _wait(1.0)
	_expect(b.state == Fowl.HIDE, "the grouse sits still 8 m away")
	_face(b.global_position)
	_go(true)
	for i in 180:
		await process_frame
		if b.state == Fowl.FLY:
			break
	_go(false)
	_expect(b.state == Fowl.FLY, "and bursts up at %.1f m" % b.near)
	await _wait(6.0)
	_expect(b.gone or b.state == Fowl.HIDE and b.near > 25.0, "it lands far away")
	# chickadees
	_alone()
	for i in 20:
		wild._flock()
		if wild.birds:
			break
	var many: int = wild.birds.size()
	var bad := 0
	for f: Node3D in wild.birds:
		bad += 1 if f.out == Vector3.ZERO and absf(f.position.y - w.height(f.position.x, f.position.z)) > 0.1 else 0
	b = wild.birds[0]
	_to(b.position.x + 2.0, b.position.z)
	await _wait(0.3)
	var flew: int = wild.birds.filter(func(f: Node3D) -> bool: return f.state == Fowl.FLY).size()
	await _wait(9.0)
	var sits: int = wild.birds.filter(func(f: Node3D) -> bool: return f.state == Fowl.PERCH).size()
	_expect(many >= 4 and bad == 0 and flew >= many - 1 and sits == many, "%d chickadees fly up together and land again (%d, %d)" % [many, flew, sits])

func _big() -> void:
	_alone(false)
	wild.look = 1e9
	_to(0, 10)
	wild._herd("deer", wild.DEER, 260.0, true, wild._deer)
	var deer: Array = wild.groups.deer
	await _wait(5.0)
	var c: Vector3 = Vector3.ZERO
	for x: Node3D in deer:
		c += x.global_position / deer.size()
	_expect(deer.all(func(x: Node3D) -> bool: return not x.state in [Critter.RUN]), "the deer graze while he is far away")
	_to(c.x - 8.0, c.z - 42.0)
	_face(c)
	var up := 0
	for i in 200:
		await process_frame
		up = maxi(up, deer.filter(func(x: Node3D) -> bool: return x.state == Critter.WATCH).size())
	_expect(up == deer.size(), "they lift their heads together (%d of %d)" % [up, deer.size()])
	_go(true)
	for i in 60 * 6:
		await process_frame
		if deer.any(func(x: Node3D) -> bool: return x.state == Critter.RUN):
			break
	_go(false)
	await _wait(0.3)
	_expect(deer.all(func(x: Node3D) -> bool: return x.state == Critter.RUN), "and run together")
	await _wait(5.0)
	var wet := 0
	var least := 999.0
	for x: Node3D in deer:
		least = minf(least, x.near)
		wet += 1 if x.global_position.z < wild.LAKE - 4.0 or w.height(x.global_position.x, x.global_position.z) < 2.0 else 0
	_expect(least > 40.0 and wet == 0, "away from him and not onto the lake (%.0f m, %d)" % [least, wet])
	_alone()
	_to(-34, 60)
	wild._herd("m", wild.MARMOTS[0], 95.0, true, wild._marmots.bind(wild.MARMOTS[0]))
	var m: Array = wild.groups.m
	await _wait(3.5)
	_expect(m.all(func(x: Node3D) -> bool: return x.visible), "the marmots sit by their rock")
	_to(-34, 78)
	await _wait(5.0)
	_expect(m.all(func(x: Node3D) -> bool: return not x.visible), "and are gone when he comes near")
	_to(-34, 40)
	await _wait(18.0)
	_expect(m.all(func(x: Node3D) -> bool: return x.visible), "they come out again")
	for q: Array in [["goats", wild.GOATS, wild._goats, Vector2(8, 13)], ["elk", wild.ELK, wild._elk, Vector2(326, -870)]]:
		_alone()
		_to(q[3].x, q[3].y)
		wild._herd(q[0], q[1], 520.0, true, q[2])
		var all: Array = wild.groups[q[0]]
		await _wait(20.0)
		var seen := 0
		for x: Node3D in all:
			var p: Vector3 = w.player.cam.global_position
			var to: Vector3 = x.global_position + Vector3.UP * 1.2
			var clear := true
			for i in range(1, 60):
				var r := p.lerp(to, i / 60.0)
				clear = clear and w.height(r.x, r.z) < r.y
			seen += 1 if clear else 0
		_expect(seen >= 3, "%d of %d %s stand where he can see them, %.0f m away" % [seen, all.size(), q[0], all[0].near])

## Walks about for a while as the game does it, and looks at who comes
func _days() -> void:
	var kinds := {}
	var popped := []
	var near_lake := 0
	var most := 0
	var used := 0.0
	var worst := 0
	var known := {}
	var frames := 0
	var slow := 0
	var route := [Vector2(9, 13), Vector2(30, 40), Vector2(-20, 70), Vector2(-90, 10), Vector2(-120, -60), Vector2(-60, -120), Vector2(40, -60), Vector2(12, 14)]
	wild.wait.goose = 20.0
	for leg in route.size() - 1:
		for i in 60 * 11:
			var p: Vector2 = route[leg].lerp(route[leg + 1], i / 660.0)
			w.player.position = w.at(p.x, p.y, 0.05)
			_face(w.at(route[leg + 1].x, route[leg + 1].y))
			var t := Time.get_ticks_usec()
			wild._process(1.0 / 60.0)
			var took := Time.get_ticks_usec() - t
			used += took
			worst = maxi(worst, took)
			frames += 1
			slow += 1 if took > 8000 else 0
			for l: Array in [wild.ground, wild.birds]:
				for c: Node3D in l:
					if not is_instance_valid(c) or not c.is_inside_tree():
						continue
					if not known.has(c):
						known[c] = true
						kinds[c.kind] = kinds.get(c.kind, 0) + 1
						var far: float = c.global_position.distance_to(w.player.position)
						if far < 60.0 and wild._seen(c.global_position, 0.5) and not c.kind in ["raven", "eagle", "goose"]:
							popped.append([c.kind, roundi(far)])
					if c.kind != "goose" and c.global_position.z < wild.LAKE - 8.0 and c.global_position.x < 260.0:
						near_lake += 1
			most = maxi(most, wild._small())
			if i % 6 == 0:
				await process_frame
	print("      who came: ", kinds)
	print("      %.2f ms a frame on average, %.1f at worst, %d over 8 ms, at most %d small ones near" % [used / frames / 1000.0, worst / 1000.0, slow, most])
	_expect(kinds.size() >= 12, "%d kinds in 77 seconds" % kinds.size())
	_expect(popped.is_empty(), "none appears before his eyes %s" % [popped])
	_expect(near_lake == 0, "none goes near the lake")
	_expect(used / frames < 1500.0, "they cost little")
	# in the dark
	w.evening.morning = false
	w.evening.show_at(1.0)
	w.evening.set_process(false)
	_clear()
	wild.look = 0.0
	wild.wait.owl = 0.0
	var dark := {}
	for i in 60 * 25:
		await process_frame
		for b: Node3D in wild.birds + wild.ground:
			dark[b.kind] = true
	_expect(dark.has("owl") and not dark.has("raven") and not dark.has("squirrel") and not dark.has("deer"), "at night there is the owl: %s" % [dark.keys()])

func _bear() -> void:
	_to(wild.den.front.x - 60.0, wild.den.front.z - 60.0)
	await _wait(1.5)
	_expect(wild.bear != null, "the bear is at its den, %.0f m from the wreck" % wild.den.front.length())
	var b: Node3D = wild.bear
	await _wait(6.0)
	_expect(b.state == b.CALM and not wild.bear_near(), "and minds its own business")
	var p: Vector3 = b.global_position + (Vector3.ZERO - b.global_position).normalized() * Vector3(1, 0, 1) * 9.0
	_to(p.x, p.z)
	_face(b.global_position)
	await _wait(1.0)
	_expect(b.state in [b.LOOK, b.WARN], "it notices him")
	d._slash()
	await _wait(0.8)
	_expect(d.knife.out, "he can draw his knife although the hare is not caught yet")
	b._enrage()
	_expect(not d.can_save(), "it is not saved in the fight")
	var i := 0
	while d.cold.health > 0.0 and i < 60 * 40:
		await process_frame
		_face(b.global_position)
		i += 1
	await _wait(0.5)
	_expect(d.killed == "The bear killed you" and d.over, "it can kill him (%.0f s): %s" % [i / 60.0, d.killed])
	# another game: he kills it, and it stays dead
	var kept: Dictionary = {}
	for k in 20:
		if b.state != b.DEAD:
			b.cut_by(2.0, true)
	await _wait(2.5)
	kept = wild.keep()
	_expect(kept.dead.has(0), "it is dead, and that is saved")
	d.over = false
	wild.resume(kept)
	wild.look = 0.0
	await _wait(1.0)
	await _fur()
	_expect(wild.bear != b and wild.bear.state == wild.bear.DEAD and wild.bear.beast.fallen == 1.0, "and it lies there when the game goes on")

## How much warmth he loses in ten seconds, in the wind and with wet clothes
func _loses() -> float:
	d.cold.warmth = 0.9
	d.cold.wet = 1.0
	d.cold.gale = 0.002
	d.cold.paused = false
	var ashes: Vector3 = d.cold.ashes
	for i in 20:
		d.cold.wet = 1.0
		d.cold._process(0.5)
	d.cold.ashes = ashes
	return 0.9 - d.cold.warmth

func _fur() -> void:
	var b: Node3D = wild.bear
	d.cold.health = 1.0
	d.cold.set_process(false)
	d.border.set_process(false)
	var p: Vector3 = b.middle() + (Vector3(0, 0, 0) - b.global_position).normalized() * Vector3(1, 0, 1) * 2.0
	_to(p.x, p.z)
	var bare := _loses()
	_face(b.middle())
	var to: Vector3 = b.middle() - w.player.cam.global_position
	w.player.cam.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	w.player.held = false
	d.busy = false
	d.asked = ""
	await _wait(0.3)
	_expect(d.hud.prompt.text.contains("fur"), "he can take its fur: %s" % d.hud.prompt.text)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await _wait(0.2)
	_expect(d.busy, "and does")
	for k in 60 * 80: # he presses E whenever he is asked
		if not d.busy:
			break
		d.asked = ""
		await process_frame
	var warm := _loses()
	var worn: float = d.cold.coat
	d.cold.coat = 1.0 # both at the same hour
	bare = _loses()
	d.cold.coat = worn
	_expect(wild.furs == 1 and not d.busy and absf(warm / bare - 0.5) < 0.01, "with it he loses heat half as fast (%.4f, before %.4f)" % [warm, bare])
	_expect(d.knife.sleeve.material_override.next_pass != null and not wild._can_skin(), "it shows on his sleeves, and can be taken only once")
	var kept: Dictionary = wild.keep()
	wild.resume({})
	_expect(wild.furs == 0 and d.cold.coat == 1.0 and d.knife.sleeve.material_override.next_pass == null, "an older save has none")
	wild.resume(kept)
	wild.look = 0.0
	await _wait(1.0)
	_expect(wild.furs == 1 and d.cold.coat == 0.5, "the saved game keeps it")
	wild.resume({"bear": kept.dead[0], "fur": true, "wound": 0.0})
	_expect(wild.furs == 1 and wild.dead[0].skinned, "and so does one from when there was only one den")
	wild.resume(kept)
	wild.look = 0.0
	await _wait(1.0)

## A bear at each den, each with a fur of its own that makes the cold slower
func _dens() -> void:
	d.cold.set_process(false)
	for i in wild.dens.size():
		var at: Vector3 = wild.dens[i].front
		_to(at.x + 40.0, at.z)
		await _wait(1.5)
		var b: Node3D = wild.bear
		_expect(b != null and wild.here == i and b.state != b.DEAD and b.global_position.distance_to(at) < 12.0, "den %d has a living bear, %.0f m from the wreck" % [i + 1, at.length()])
		if b == null:
			continue
		for k in 20:
			if b.state != b.DEAD:
				b.cut_by(2.0, true)
		await _wait(2.5)
		var p: Vector3 = b.middle() + Vector3(2.0, 0, 0)
		_to(p.x, p.z)
		_expect(wild._can_skin(), "its fur can be taken")
		w.player.held = false
		var done := [false]
		(func() -> void:
			await wild._take_fur()
			done[0] = true).call()
		for k in 60 * 80: # he presses E whenever he is asked
			if done[0]:
				break
			d.asked = ""
			await process_frame
		_expect(done[0], "the scene comes to its end")
		var worn: float = d.cold.coat
		d.cold.coat = 1.0 # both at the same hour
		var bare := _loses()
		d.cold.coat = worn
		var share := _loses() / bare
		_expect(wild.furs == i + 1 and absf(share - 1.0 / (i + 2)) < 0.01, "with %d he loses heat %.2f times as fast" % [i + 1, share])
		_expect(not wild._can_skin(), "and only once")
	var kept: Dictionary = wild.keep()
	wild.resume({})
	_expect(wild.furs == 0 and d.cold.coat == 1.0, "a new day without them has none")
	wild.resume(kept)
	_expect(wild.furs == 3 and d.cold.coat == 0.25, "the saved game keeps all three")
	_to(wild.dens[1].front.x + 40.0, wild.dens[1].front.z)
	await _wait(1.5)
	_expect(wild.bear != null and wild.here == 1 and wild.bear.state == wild.bear.DEAD, "and the dead ones lie at their own dens")
