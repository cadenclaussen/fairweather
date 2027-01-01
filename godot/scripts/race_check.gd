extends "res://scripts/crossing_check.gd"
## Plays the end of Day 2 (race.gd) without a window, in parts that can run at the same time:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/race_check.gd -- over    from the binoculars over the thin ice to the shore
##   ... -- men    being seen          ... -- fight    the wolves, up to the fire          ... -- back    the same, going backwards to the fire
##   ... -- run    running from them, and dying
##   ... -- end    Tomas               ... -- again    saving, and where he starts again
const Foe := preload("res://scripts/foe.gd")

func _at(step: int) -> void:
	await _start(1)
	d.crossing.begin()
	d.crossing.seen = {"ice": true, "fish": true, "map": true, "scarf": true}
	d.crossing.camp.scarf.visible = false
	d.race.begin()
	if step != d.RACE:
		d.race._drop_men()
		d.step = step
		w.evening.hold = w.evening.NIGHT
		w.evening.show_at(0.95)

## Ways over the ice, thin where they must be, and away from the men
func _thin_way(from: Vector2, to: Vector2) -> Array:
	var g := AStarGrid2D.new()
	var area := Rect2i(-150, -440, 330, 340)
	g.region = area
	g.cell_size = Vector2(2, 2)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for j in range(area.position.y, area.end.y):
		for i in range(area.position.x, area.end.x):
			var p := Vector2(i, j) * 2.0
			var c := Vector2i(i, j)
			if w.height(p.x, p.y) < 0.0:
				g.set_point_weight_scale(c, 1.0 + 14.0 * maxf(0.0, w.lake.thin(p.x, p.y) - w.lake.WHITE + 0.05))
				if w.lake._from_way(p, [w.lake.EAST]) < 135.0 and p.y < -262.0:
					g.set_point_weight_scale(c, 30.0)
			elif w._slope(p.x, p.y) > 0.8:
				g.set_point_solid(c)
	for cell: Array in w.bases.cells.values():
		for tree: Array in cell:
			var c := Vector2i((Vector2(tree[0].origin.x, tree[0].origin.z) / 2.0).round())
			if area.has_point(c):
				g.set_point_solid(c)
	var out := []
	for p: Vector2i in g.get_id_path(_open(g, from), _open(g, to)):
		out.append(Vector2(p) * 2.0)
	return out

## Every dark place on the evening's ice: how far is the nearest white ice? Twice that is the longest dark way he has to take.
func _dark() -> void:
	var l: Node3D = w.lake
	var many := 0
	var dark := 0
	var worst := 0.0
	var where := Vector2.ZERO
	for j in range(-880, -225, 4):
		for i in range(-248, 330, 4):
			var p := Vector2(i, j)
			if w.height(p.x, p.y) > -1.0:
				continue
			many += 1
			if l.thin(p.x, p.y) <= l.WHITE:
				continue
			dark += 1
			var near := 0.0
			var found := false
			while not found and near < 40.0:
				near += 0.5
				for k in 24:
					var q := p + Vector2.from_angle(k * TAU / 24.0) * near
					found = found or l.thin(q.x, q.y) <= l.WHITE
			if near > worst:
				worst = near
				where = p
	var began := Time.get_ticks_msec()
	l.softer = false
	l.soften()
	print("      the evening's ice is made in %d ms" % (Time.get_ticks_msec() - began))
	print("      %d%% of the ice is dark, and from the worst place %s it is %.1f m to white ice" % [100 * dark / many, where, worst])
	_expect(worst * 2.0 < 12.0 and dark > many / 14, "no dark stretch is too wide to walk over, and there are some")

func _over() -> void:
	await _at(27)
	_dark()
	_expect(d.step == d.RACE and d.race.men.size() == 2, "the men are on their way back")
	_expect(d.places.goal() != null, "the strip leads to the fire")
	w.player.position = w.at(d.crossing.BEACH.x, d.crossing.BEACH.y, 0.05)
	await physics_frame
	var path := _thin_way(_flat(), Vector2(-150, -215))
	var thin := path.filter(func(p: Vector2) -> bool: return w.lake.is_ice(_ground(p)) and w.lake.thin(p.x, p.y) > w.lake.WHITE).size()
	print("      %d m, %d of them over thin ice" % [path.size() * 2, thin * 2])
	_expect(path.size() > 200, "there is a way that is not the men's")
	var worst := [0.0]
	var nearest := [INF]
	var hour: float = w.evening.now
	var watch := func() -> void:
		if d.step == d.RACE and not d.over:
			worst[0] = maxf(worst[0], w.lake.strain)
			if d.race.men:
				nearest[0] = minf(nearest[0], d.race._to_men())
	physics_frame.connect(watch)
	var seconds := await _slide_along(path)
	physics_frame.disconnect(watch)
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	print("      %.0f s (322 before), the ice was at worst %.2f, the men never nearer than %.0f m, the sun %.2f to %.2f, warmth %.2f, health %.2f" % [seconds, worst[0], nearest[0], hour, w.evening.now, d.cold.warmth, d.cold.health])
	_expect(d.crossing.falls == 0 and worst[0] < 0.8, "who walks the thin parts and runs the white ones gets over")
	await _listen()
	for i in 30:
		await process_frame
	_expect(d.step == d.HOWL and d.race.men.is_empty(), "on the shore the men are behind him (step %d)" % d.step)
	_expect(w.evening.now > 0.62, "and it is nearly dark (%.2f)" % w.evening.now)

func _men() -> void:
	await _at(27)
	d.race.walked = 330.0
	var on: Array = d.race.on_way(330.0)
	var side: Vector2 = on[1].orthogonal()
	var there: Vector2 = on[0] + side * 130.0
	w.player.position = Vector3(there.x, w.lake.TOP + 0.05, there.y)
	for i in 60:
		await process_frame
	_expect(d.race.seen == 0.0 and d.race.said.has("near"), "from 130 m they do not see him, but he sees them")
	there = on[0] + side * 95.0
	w.player.position = Vector3(there.x, w.lake.TOP + 0.05, there.y)
	_key(KEY_C, true)
	for i in 60:
		w.lake.strain = 0.0
		await process_frame
	_expect(not d.over and d.race.seen == 0.0, "crouching at 95 m they still do not")
	_key(KEY_C, false)
	for i in 30 * 7:
		w.lake.strain = 0.0
		await process_frame
	_expect(d.over and w.sound.heard.has("shot"), "standing there, they shoot")
	_expect(d.hud.goal.text == "They saw you", "and the screen says so (%s)" % d.hud.goal.text)

## Turns to the nearest wolf and slashes as it jumps. `home`: walks back towards the fire meanwhile.
func _fight(home: bool, cuts: bool, most: int) -> Dictionary:
	var out := {"tree": 0, "n": 0, "near": INF}
	var aside := 0
	var tries := 0
	while d.step == d.HOWL and not d.over and out.n < most * 2:
		out.n += 1
		var foes := get_nodes_in_group("foes")
		var to_fire: Vector3 = w.fire.position - w.player.position
		if foes and cuts and d.race.stage == 3:
			foes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return (a.state in [Foe.TELL, Foe.LUNGE]) and not (b.state in [Foe.TELL, Foe.LUNGE]))
			_look(foes[0].position + Vector3.UP * 0.8)
			if foes[0].state == Foe.LUNGE and foes[0].t < 0.04:
				d._slash()
			var back: Vector3 = w.player.global_basis.inverse() * to_fire.normalized()
			_key(KEY_S, home and back.z > 0.4)
			_key(KEY_W, home and back.z < -0.4)
			_key(KEY_A, home and back.x < -0.5)
			_key(KEY_D, home and back.x > 0.5)
		else:
			_look(w.fire.position + Vector3.UP)
			aside -= 1
			if home and w.player.velocity.length() < 0.4 and aside < 35: # round what stands in his way, another way each time
				aside = 50
				tries += 1
			w.player.rotation.y += [1.2, -1.2, 2.2, -2.2][tries % 4] if aside > 0 else 0.0
			for k: Key in [KEY_S, KEY_A, KEY_D]:
				_key(k, false)
			_key(KEY_W, home)
			_key(KEY_SHIFT, home and not cuts)
		for f: Variant in d.race.wolves:
			if is_instance_valid(f):
				out.near = minf(out.near, f.position.distance_to(w.fire.position))
				for cell: Array in [w.bases.cells.get(w.bases._cell(f.position), [])]:
					for tree: Array in cell:
						if Vector2(tree[0].origin.x - f.position.x, tree[0].origin.z - f.position.z).length() < 0.25:
							out.tree += 1
		await physics_frame
	for k: Key in [KEY_W, KEY_S, KEY_A, KEY_D, KEY_SHIFT]:
		_key(k, false)
	return out

func _night_at(far: float) -> void:
	await _at(28)
	var p := Vector2(-150, -215).normalized() * far
	for r in 40: # open ground
		var q := p + Vector2.from_angle(r * 2.4) * sqrt(r) * 1.5
		if not w.bases.cells.get(w.bases._cell(w.at(q.x, q.y)), []).any(func(t: Array) -> bool: return Vector2(t[0].origin.x, t[0].origin.z).distance_to(q) < 2.5):
			p = q
			break
	w.player.position = w.at(p.x, p.y, 0.05)

func _wolves(far := 120.0) -> void:
	await _night_at(far)
	var n := 0
	while d.race.stage < 2 and n < 30 * 60:
		await process_frame
		n += 1
	_expect(d.race.stage == 2 and d.race.wolves.size() == 2, "a howl, and then two wolves (after %.0f s)" % (n / 30.0))
	_expect(w.sound.heard.get("wolf", 0) >= 2, "he heard them")
	while d.race.stage < 3 and n < 30 * 120:
		await process_frame
		n += 1
	_expect(d.race.stage == 3, "they attack")

func _part_fight() -> void:
	await _wolves()
	var out := await _fight(false, true, 30 * 60)
	print("      standing, good timing: %.0f s, health %.2f, %d killed, %d frames in a trunk" % [out.n / 60.0, d.cold.health, d.race.beaten, out.tree])
	_expect(not d.over and d.race.beaten >= 1, "who strikes at the right moment kills one")
	_expect(w.sound.heard.has("yelp"), "and hears it")
	_expect(get_nodes_in_group("foes").is_empty(), "and the other runs away")
	out = await _fight(true, false, 30 * 120)
	_expect(d.step == d.FIRESIDE, "he reaches the fire (%.0f s, health %.2f)" % [out.n / 60.0, d.cold.health])

## Someone who plays badly: turns slowly, looks at the nearest one a moment late, and clicks at random when it is near
func _part_clumsy() -> void:
	await _wolves()
	var r := RandomNumberGenerator.new()
	r.randomize()
	var n := 0
	var next := 0.5
	var yaw: float = w.player.rotation.y
	while d.step == d.HOWL and not d.over and get_nodes_in_group("foes") and n < 60 * 90:
		n += 1
		var foes := get_nodes_in_group("foes")
		foes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.position.distance_to(w.player.position) < b.position.distance_to(w.player.position))
		var to: Vector3 = foes[0].position - w.player.position
		yaw = rotate_toward(yaw, atan2(-to.x, -to.z), 2.2 / 60.0)
		w.player.rotation.y = yaw
		next -= 1.0 / 60.0
		if next < 0.0 and to.length() < 4.5:
			next = r.randf_range(0.5, 1.5)
			d._slash()
		await physics_frame
	print("      clumsy: %.0f s, health %.2f, %d killed, %d slashes" % [n / 60.0, d.cold.health, d.race.beaten, d.knife.swings])
	_expect(not d.over and d.race.beaten >= 1 and d.cold.health > 0.35, "someone who plays badly wins too")

func _part_back() -> void:
	await _wolves()
	var out := await _fight(true, true, 30 * 120)
	print("      backing away: %.0f s, health %.2f, %d killed, wolves never nearer to the fire than %.1f m" % [out.n / 60.0, d.cold.health, d.race.beaten, out.near])
	_expect(d.step == d.FIRESIDE and not d.over, "fighting on his way back he gets to the fire")
	for i in 90:
		await process_frame
	_expect(get_nodes_in_group("foes").is_empty(), "and no wolf is left there")

func _part_run() -> void:
	await _wolves()
	var out := await _fight(true, false, 30 * 90)
	print("      running: %.0f s, health %.2f, over %s, wolves never nearer to the fire than %.1f m, %d frames in a trunk" % [out.n / 60.0, d.cold.health, d.over, out.near, out.tree])
	_expect(d.step == d.FIRESIDE and d.cold.health > 0.4, "running to the fire works too")
	_expect(out.near > 6.0, "none came into the firelight")
	d.step = d.HOWL
	d.race.stage = 3
	d.cold.health = 0.05
	d.race._bitten(1.0)
	await process_frame
	await process_frame
	await create_timer(3.0).timeout
	_expect(d.over and d.hud.goal.text == "The wolves took you", "losing says so (%s)" % d.hud.goal.text)

func _end() -> void:
	await _at(29)
	w.player.position = w.at(3.2, 2.6, 0.05)
	for i in 5:
		await process_frame
	_expect(w.fire.heat < 0.5 and w.fire.heat > 0.0 and w.fire.fuel < 0.5, "the fire is nearly out (%.2f)" % w.fire.heat)
	_expect(w.tomas.beaten, "Tomas is bruised")
	var said: String = await _use(w.fire.global_position + Vector3.UP * 0.1)
	var took := await _listen()
	_expect(d.step == d.BRUISED and w.fire.fuel > 2.5 and _free(), "%s: it burns again (%.0f s)" % [said.strip_edges(), took])
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	took = await _listen()
	_expect(d.step == d.DAWN and _free() and w.sound.hush == 0.0 and w.evening.morning, "%s: Day 2 ends, and he wakes on Day 3 (%.0f s)" % [said.strip_edges(), took])
	_expect(w.player.cam.find_children("*", "MeshInstance3D", true, false).all(func(m: Node) -> bool: return m.get_parent().get_script() != load("res://scripts/show_scarf.gd")), "the scarf is put away")
	said = await _use(w.tomas.global_position + Vector3.UP * 0.9)
	await _listen()
	_expect(_free(), "and he can go on")

func _again() -> void:
	Save.file = "user://race_check.dat"
	Save.on = true
	Save.clear()
	await _at(27)
	for step: String in ["GLASSES", "RACE", "HOWL", "FIRESIDE", "BRUISED", "DAY_END"]:
		var n: int = d.get_script().get_script_constant_map()[step]
		d.step = n
		w.player.position = d.crossing.camp.spot(Vector2(1, 20), 0.05) if n <= d.RACE else w.at(-140, -210, 0.05) if step == "HOWL" else w.at(3.2, 2.6, 0.05)
		d.cold.health = 0.5
		d.race.walked = 70.0
		Save.keep(d)
		w.free()
		await _start(0)
		_expect(Save.restore(d), "%s: it loads (%s)" % [step, Save.where()])
		for i in 3:
			await process_frame
		_expect(d.step == n and d.race.men.size() == (2 if step == "RACE" else 0) and w.lake.softer == (n >= d.RACE) and w.tomas.beaten == (n >= d.RACE), "%s: the men, the ice and Tomas are as they were" % step)
		if step == "RACE" or step == "HOWL":
			Save.restart_day()
			w.free()
			await _start(0)
			Save.restore(d)
			_expect(d.step == n and d.cold.health > 0.85, "%s: dying leads back here (step %d, health %.2f)" % [step, d.step, d.cold.health])
	Save.clear()
	Save.on = false

func _run() -> void:
	var part: String = OS.get_cmdline_user_args()[0]
	print("part: ", part)
	await call({"over": "_over", "men": "_men", "fight": "_part_fight", "clumsy": "_part_clumsy", "back": "_part_back", "run": "_part_run", "end": "_end", "again": "_again"}[part])
	print("failures: ", failures)
	quit(failures)
