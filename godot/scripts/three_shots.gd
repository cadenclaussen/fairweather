extends SceneTree
## Pictures of Day 3, in a window. Run it through tools/three_shots.sh.
var w: Node3D
var d: Node
var mist: Node3D
var n := 0
var part := ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	part = a[1]
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	for i in 4:
		await process_frame
	w.evening.dawn()
	mist = preload("res://scripts/mist.gd").new(w)
	w.add_child(mist)
	await call("_" + part)
	quit()

func _snap(what: String, frames := 3) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/three_%s_%02d_%s.png" % [part, n, what])
	n += 1

func _look(from: Vector2, up: float, to: Vector2, high: float, what: String, fov := 62.0) -> void:
	var p: CharacterBody3D = w.player
	p.held = true
	p.position = w.at(from.x, from.y, 0.03)
	p.position.y = maxf(p.position.y, w.lake.TOP)
	p.set_physics_process(false)
	p.cam.position.y = up
	p.cam.fov = fov
	var at: Vector3 = w.at(to.x, to.y)
	at.y = maxf(at.y, w.lake.TOP) + high
	var q: Vector3 = at - (p.position + Vector3.UP * up)
	p.rotation.y = atan2(-q.x, -q.z)
	p.cam.rotation.x = atan2(q.y, Vector2(q.x, q.z).length())
	await _snap(what, 12)

## What the fog costs: milliseconds a frame with and without it, from the camp and from inside
func _rate() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	mist.front = 60.0
	for q: Array in [["camp", Vector2(10, -14), Vector2(50, -240)], ["meadow", Vector2(-100, -100), Vector2(-60, -150)], ["cliff", Vector2(50, -200), Vector2(70, -240)], ["station", Vector2(-234, -1252), Vector2(-240, -1268)], ["view", Vector2(-230, -1226), Vector2(-80, -640)]]:
		for on: bool in [false, true]:
			mist.visible = on
			await _look(q[1], 1.66, q[2], 2.0, q[0])
			var a := Time.get_ticks_usec()
			var f := Engine.get_frames_drawn()
			await create_timer(2.0).timeout
			print("RATE %s %s: %.1f ms" % [q[0], "fog" if on else "clear", (Time.get_ticks_usec() - a) / 1000.0 / (Engine.get_frames_drawn() - f)])

func _elk() -> Node3D:
	mist.front = 60.0
	var t: Node3D = preload("res://scripts/elk_trail.gd").new(w)
	w.add_child(t)
	var e: Node3D = preload("res://scripts/stag.gd").new(w, t)
	w.add_child(e)
	return e

## The elk where he first sees it, on its way, and at the cliff
func _stag() -> void:
	var e := _elk()
	await _look(e.trail.at(e.s - 20.0), 1.66, e.trail.at(e.s), 1.0, "far")
	await _look(e.trail.at(e.s - 13.0), 1.66, e.trail.at(e.s), 1.0, "first")
	await _look(e.trail.at(e.s) + Vector2(3.5, 2.0), 1.66, e.trail.at(e.s), 1.1, "near")
	await _look(e.trail.at(e.s) + Vector2(-3.5, -1.0), 1.66, e.trail.at(e.s), 1.1, "hurt")
	w.player.position = w.at(-90, -90)
	e.stop = 1
	e.state = e.GOES
	for i in 8:
		w.player.cam.global_position = e.position + Vector3(-e.trail.ahead(e.s).y, 0.0, e.trail.ahead(e.s).x) * 4.2 + Vector3.UP * 1.4
		w.player.cam.look_at(e.position + Vector3.UP * 1.0)
		await _snap("walk", 9)
	w.player.cam.transform = Transform3D(Basis.IDENTITY, Vector3.UP * 1.66)
	e.put(3)
	await _look(e.trail.at(e.s - 12.0), 1.66, e.trail.at(e.s), 1.0, "cliff")
	e.state = e.LIES
	e.t = 9.0
	for i in 90:
		await process_frame
	await _look(e.trail.at(e.s) + Vector2(1.5, 2.6), 1.66, e.trail.at(e.s), 0.8, "lies")
	e.state = e.DEAD
	e.beast.droop = 1.0
	await _look(e.trail.at(e.s) + Vector2(1.5, 2.6), 1.66, e.trail.at(e.s), 0.5, "dead")
	await _look(e.trail.at(e.s) + Vector2(3.0, -1.0), 1.2, e.trail.at(e.s), 0.4, "dead_front")

func _story(step: int) -> Node:
	w.day_one = preload("res://scripts/day_one.gd").new(w)
	w.add_child(w.day_one)
	d = w.day_one
	d.lines.clear()
	d.opening.kill()
	w.tomas.set_treated(true)
	w.tomas.beat()
	d.two.begin()
	d.lay_bed()
	w.fire.lay(5)
	w.fire.burn_to(4.0)
	d.step = step
	return d

## Waking up and the fog, and the meal: three_shots.sh wake [seconds between]
func _wake() -> void:
	mist.queue_free()
	_story(31)
	d.three.wake()
	await _film(11.0, 1.5, func() -> bool: return d.busy)
	d.three.talk()
	await _film(1.0, 2.6, func() -> bool: return d.busy)

func _eat() -> void:
	mist.queue_free()
	_story(36)
	d.three.begin(3)
	d.three.stag.lie()
	w.player.position = w.at(76, -232)
	d.three._kneel()
	d.three.mercy.held_at = 0.0
	d.three._meal()
	await _film(5.0, 2.0, func() -> bool: return d.step == 36)

func _film(from: float, each: float, goes_on: Callable) -> void:
	var t := 0.0
	var next := from
	while goes_on.call():
		await process_frame
		t += 1.0 / 30.0
		if t >= next:
			next += each
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/three_%s_%02d_%.0f.png" % [part, n, t])
			n += 1

## Its breath at the cliff, from its side
func _breath() -> void:
	var e := _elk()
	w.player.position = w.at(74, -226)
	e.put(3)
	e.state = e.LIES
	e.t = 9.0
	e.away = true
	w.player.position = w.at(e.position.x + 1.6, e.position.z + 2.2)
	for i in 60:
		await process_frame
	await _look(Vector2(e.position.x + 1.3, e.position.z + 2.0), 1.3, Vector2(e.position.x + 1.3, e.position.z), 0.7, "a")
	var last := false
	for i in 200:
		await process_frame
		if e.breath.emitting != last or i % 12 == 0 and last:
			last = e.breath.emitting
			print("note: ", i, " ", last, " ", e.breath.global_position - e.nose(), " amount ", e.breath.mat.get_shader_parameter("amount"), " ", e.breath.global_basis.z, " ", e.breath.draw_pass_1.material == e.breath.mat)
		if i % 25 == 0:
			await _snap("b%d" % i, 1)

## He cuts it from behind and it runs: three_shots.sh cut
func _cut() -> void:
	mist.queue_free()
	_story(32)
	d.three.begin()
	d.three.mist.front = d.three.mist.FULL
	d.hud.black.modulate.a = 0.0
	var e: Node3D = d.three.stag
	var p: Vector3 = e.position + e.global_basis * Vector3(1.25, 0, -0.5)
	w.player.position = w.at(p.x, p.z)
	w.player.look_at(Vector3(e.position.x, w.player.position.y, e.position.z))
	w.player.cam.rotation.x = -0.28
	w.player.cam.current = true
	e.t = -3.0 # it has not noticed him
	for i in 20:
		await process_frame
	d.knife.cut()
	for i in 24:
		await process_frame
	d.knife.cut()
	var was := 0
	for i in 150:
		await process_frame
		w.player.look_at(Vector3(e.position.x, w.player.position.y, e.position.z))
		if e.hits.size() > was:
			was = e.hits.size()
			print("note: cut at ", i)
		if i in [1, 3, 5, 7, 9, 12, 16, 24, 32, 44, 60, 80]:
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/three_cut_%03d.png" % i)

## Following it, as he sees it: three_shots.sh follow
func _follow() -> void:
	mist.queue_free()
	_story(32)
	d.three.begin()
	d.three.mist.front = d.three.mist.FULL
	d.hud.black.modulate.a = 0.0
	var t: Node3D = d.three.trail
	t.grow(t.long)
	var e: Node3D = d.three.stag
	for q: Array in [[112.0, 0], [126.0, 0], [194.0, 1], [t.long - t.LOST - 6.0, 3], [t.long - t.LOST + 3.0, 3], [t.long - t.LOST + 14.0, 3], [t.long - 26.0, 3]]:
		if e.stop != q[1]:
			e.put(q[1])
		var p: Vector2 = t.at(q[0])
		var to: Vector2 = t.at(minf(q[0] + 7.0, t.long))
		if q[0] > t.long - 10.0:
			to = Vector2(e.position.x, e.position.z)
		w.player.position = w.at(p.x, p.y)
		for i in 50:
			await process_frame
		await _look(p, 1.66, to, 0.5, "s%03d" % q[0])

## The last scene: three_shots.sh mercy [from] [to] [step] [side], in seconds after he begins to kneel. E is pressed at 12.
func _mercy() -> void:
	var a := OS.get_cmdline_user_args()
	var from := float(a[2]) if a.size() > 2 else 0.0
	var to := float(a[3]) if a.size() > 3 else 26.0
	var step := float(a[4]) if a.size() > 4 else 1.7
	var e := _elk()
	w.player.position = w.at(62, -222)
	e.put(3)
	e.state = e.LIES
	e.t = 9.0
	for i in 110:
		await process_frame
	var m: Node3D = preload("res://scripts/mercy.gd").new(w, e)
	m.fixed = true
	w.add_child(m)
	w.player.position = m.to_global(Vector3(-1.2, 0, 2.6))
	w.player.position = w.at(w.player.position.x, w.player.position.z)
	m.begin(w.player)
	w.player.cam.fov = 62.0
	var cam: Camera3D = Camera3D.new()
	w.add_child(cam)
	if "side" in a or "near" in a:
		cam.global_position = m.to_global(Vector3(1.5, 0.9, 1.7) if "side" in a else Vector3(1.1, 0.75, 0.75))
		cam.look_at(m.to_global(Vector3(0.25, 0.65, 0.5) if "side" in a else Vector3(0.38, 0.55, 0.3)))
		cam.fov = 50.0
		cam.make_current()
	e.set_process(false)
	var t := 0.0
	var next := from
	m.t = m.walk
	m.pose(0.0)
	while t <= to:
		t += 1.0 / 30.0
		m.t = m.walk + t
		if t >= 12.0 and m.held_at == INF:
			m.held_at = m.t
		e._process(1.0 / 30.0)
		m.pose(1.0 / 30.0)
		if t >= next:
			next += step
			await _snap("%04.1f" % t, 2)

## From where at the camp the fog can be seen best as it comes
func _views() -> void:
	for f: float in [-190.0, -60.0]:
		mist.front = f
		for q: Array in [["seat", Vector2(3.1, 1.25), 1.05], ["by", Vector2(7.0, -3.0), 1.66], ["out", Vector2(10.0, -14.0), 1.66], ["west", Vector2(-8.0, -14.0), 1.66]]:
			for to: Vector2 in [Vector2(20, -240), Vector2(-60, -160)]:
				await _look(q[1], q[2], to, 4.0, "%s%d_%d" % [q[0], f, to.x], 46.0)

## Where the skin of the lying elk is, seen from its right side: X is along it towards its head, Y up, Z towards him
func _shape() -> void:
	var e := _elk()
	w.player.position = w.at(60, -222)
	e.put(3)
	e.state = e.LIES
	e.t = 9.0
	for i in 120:
		await process_frame
	e.set_process(false)
	var b := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0))
	var into: Transform3D = (e.global_transform * Transform3D(b, Vector3.ZERO)).affine_inverse()
	var out := []
	for q: Array in e.spots:
		var k: Array = e.skin_at(q)
		var p: Vector3 = into * k[0]
		var o: Vector3 = into.basis * k[1]
		out.append([p.x, p.y, p.z, o.x, o.y, o.z])
	var f := FileAccess.open("res://shots/elk_shape.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	print("note: head ", into * e.beast.where("head"), " nose ", into * e.nose(), " ground ", into * w.at(e.position.x, e.position.z + 1.0), " ", e.spots.size())

func _trail() -> void:
	mist.front = 60.0
	var t: Node3D = preload("res://scripts/elk_trail.gd").new(w)
	w.add_child(t)
	var a := Time.get_ticks_usec()
	t.grow(t.long)
	t.rested(150.0)
	print("note: the trail is drawn in %.0f ms, %.0f m" % [(Time.get_ticks_usec() - a) / 1000.0, t.long])
	for s: float in [25.0, 90.0, 143.0, 250.0]:
		await _look(t.at(s), 1.66, t.at(s + 7.0), 0.0, "at%d" % s)
	await _look(t.at(60.0), 1.0, t.at(61.2), 0.0, "close")
	await _look(t.at(200.0), 1.0, t.at(201.2), 0.0, "close2")

func _fog() -> void:
	for f: float in [-190.0, 60.0]:
		mist.front = f
		await _look(Vector2(10, -14), 1.66, Vector2(50, -240), 6.0, "camp%d" % f)
		await _look(Vector2(-90, -52), 1.66, Vector2(-120, -240), 4.0, "rim%d" % f)
	await _look(Vector2(-100, -100), 1.66, Vector2(-60, -150), 1.5, "meadow_sun")
	await _look(Vector2(-100, -100), 1.66, Vector2(-160, -60), 1.5, "meadow_away")
	await _look(Vector2(-40, -150), 1.66, Vector2(0, -190), 1.5, "woods")
	await _look(Vector2(60, -220), 1.66, Vector2(70, -250), 20.0, "cliff")

## The flags and a lookout at different distances in the fog
func _far_off() -> void:
	mist.front = 60.0
	w.lake.soften()
	var f: Node3D = preload("res://scripts/flags.gd").new(w)
	w.add_child(f)
	var s := 180.0
	for q: Array in [["flag", 2.2, 0], ["ahead", 1.5, 0]]:
		var k: float = f.stands[int(s / f.APART)]
		await _look(f.at(k - q[1]) + Vector2(0.9, 0), 1.66, f.at(k if q[0] == "flag" else k + 12.0), 0.9 if q[0] == "flag" else 1.5, q[0])
	var m: Node3D = preload("res://scripts/lookout.gd").new(0)
	w.add_child(m)
	var a: Vector2 = f.at(s)
	for far: float in [8.0, 12.0, 16.0, 20.0, 25.0, 30.0]:
		var b: Vector2 = f.at(s + far)
		m.stand(Vector3(b.x, w.lake.TOP, b.y), atan2(a.x - b.x, a.y - b.y))
		await _look(a + Vector2(1.5, 1.0), 1.66, b, 1.1, "man%d" % far)

## A lookout without fog, from close by: three_shots.sh lookout walk 0 | turn 0 | aim 0 | stand 1 [near]
func _lookout() -> void:
	mist.queue_free()
	var a := OS.get_cmdline_user_args()
	var m: Node3D = preload("res://scripts/lookout.gd").new(int(a[3]))
	w.add_child(m)
	w.evening.noon = 0.1
	var at := Vector3(150, w.lake.TOP, -420)
	w.player.held = true
	w.player.position = at + Vector3(8, 0.05, 8)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 36.0
	cam.make_current()
	for how: String in a[2].split(","):
		await _acts(m, how, at, cam, "near" in a)

func _acts(m: Node3D, how: String, at: Vector3, cam: Camera3D, near: bool) -> void:
	m.stand(at, PI * 0.5)
	m.aims_to = 0.0
	m.aim = 0.0
	for i in 20:
		await process_frame
	if how == "walk":
		m.head_for = Vector2(at.x + 60.0, at.z)
		m.want = 1.35
	elif how == "turn":
		m.face = -PI * 0.25
	elif how == "aim":
		m.aims_to = 1.0
	var each := 9 if how == "walk" else 8 if how == "turn" else 4
	for i in each * (16 if how == "walk" else 12 if how == "turn" else 8):
		await process_frame
		if how == "walk" and i == each * 9:
			m.want = 0.0
		if i % each == 0:
			cam.global_position = m.position + (Vector3(1.3, 1.55, -1.0 if "right" in OS.get_cmdline_user_args() else 1.2) if near else Vector3(0.9, 1.25, 3.6))
			cam.look_at(m.position + Vector3(0.1, 1.4, 0) if near else m.position + Vector3.UP * 0.95)
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/three_lookout_%s_%02d.png" % [how, i / each])

## The crossing as he sees it: three_shots.sh over tell | meet | post | shot | shore [seconds between]
func _over() -> void:
	var a := OS.get_cmdline_user_args()
	var each := float(a[3]) if a.size() > 3 else 2.5
	mist.queue_free()
	_story(36)
	d.step = d.FOG_END
	d.three.begin(3)
	d.cold.set_process(false)
	var o: Node = d.three.over
	d.hud.black.modulate.a = 0.0
	d.places.found["knife"] = true
	d.places.found["map"] = true
	var p: CharacterBody3D = w.player
	if a[2] == "tell":
		p.position = w.at(3.4, 2.6, 0.05)
		o.leave()
		await _film(1.5, each, func() -> bool: return d.step == d.FOG_END)
		return
	o.begin()
	var s: float = {"meet": o.MEETS, "shot": o.MEETS, "post": o.POST - 26.0, "shore": 600.0}[a[2]]
	var side: Vector2 = o.flags.ahead(s)
	side = Vector2(-side.y, side.x)
	d.step = d.OVER_ICE if a[2] in ["meet", "shot"] else d.ONWARD
	if a[2] == "shore":
		p.position = o._on(o.flags.at(s))
		o._ashore()
		await _film(3.5, each, func() -> bool: return d.busy)
		return
	p.position = o._on(o.flags.at(s + 1.0)) + Vector3.UP * 0.03
	if a[2] == "post":
		o._post()
	for i in 6:
		await physics_frame
	if a[2] == "meet":
		p.position = o._on(o.flags.at(s + 1.0) + side * 7.0) + Vector3.UP * 0.03
		var e := InputEventKey.new()
		e.physical_keycode = KEY_C
		e.keycode = KEY_C
		e.pressed = true
		Input.parse_input_event(e)
	var t := [0.0]
	var turn := func() -> void:
		t[0] += 1.0 / 30.0
		if o.men and not o.shot:
			var q: Vector3 = o.men[0].position + Vector3.UP * 1.2 - p.cam.global_position
			p.rotation.y = lerp_angle(p.rotation.y, atan2(-q.x, -q.z), 0.2)
			p.cam.rotation.x = lerpf(p.cam.rotation.x, atan2(q.y, Vector2(q.x, q.z).length()), 0.2)
		if a[2] == "post" and not o.shot: # he walks up to him
			p.position = o._on(o.flags.at(minf(s + t[0] * 1.2, o.POST - 5.0))) + Vector3.UP * 0.03
	process_frame.connect(turn)
	await _film(12.0 if a[2] == "meet" else 1.0, each, func() -> bool: return d.step != d.ONWARD if a[2] == "meet" else not d.over and t[0] < 60.0)

## The weather station: three_shots.sh station out in way
func _station() -> void:
	w.evening.afternoon(0.42)
	var a := OS.get_cmdline_user_args().slice(2)
	var s: Node3D = w.station
	var c := Vector2(s.position.x, s.position.z)
	var sets := {
		"out": [[Vector2(3.5, 11), 1.66, Vector2(0, 0), 1.6, 62], [Vector2(-9, 8), 1.66, Vector2(0, 0), 1.6, 62], [Vector2(9, -7), 1.66, Vector2(0, 0), 2.0, 62], [Vector2(-9, -6), 1.66, Vector2(0, 0), 2.0, 62], [Vector2(1.9, 5.2), 1.66, Vector2(1.5, 0), 1.3, 70], [Vector2(-0.8, 4.6), 1.66, Vector2(-0.8, 0), 1.2, 62], [Vector2(8, 22), 1.66, Vector2(0, 0), 3.0, 62]],
		"in": [[Vector2(0.55, 1.9), 2.16, Vector2(-2.6, -1.2), 1.1, 75], [Vector2(0.2, 0.6), 2.16, Vector2(-3.6, -2.2), 1.3, 75], [Vector2(-4.0, 0.6), 2.16, Vector2(0.6, -0.8), 1.2, 75], [Vector2(-0.7, 0.4), 2.16, Vector2(-2.9, 2.3), 1.3, 75], [Vector2(-0.6, 0.5), 2.16, Vector2(1.3, -1.0), 1.6, 75], [Vector2(0.0, 1.5), 2.16, Vector2(1.3, 1.9), 1.9, 60], [Vector2(-1.9, -1.2), 2.16, Vector2(-2.1, -2.7), 2.1, 60], [Vector2(-3.3, -1.5), 2.16, Vector2(-3.5, -2.7), 1.9, 60], [Vector2(-0.3, -1.3), 2.16, Vector2(-0.3, -2.7), 1.6, 65], [Vector2(2.0, 0.9), 2.16, Vector2(4.4, -1.2), 0.9, 75], [Vector2(2.6, -0.5), 2.16, Vector2(4.5, 2.2), 1.2, 75], [Vector2(2.7, 0.8), 2.16, Vector2(1.7, -1.6), 1.0, 75]],
		"way": [[Vector2(68, 124), 1.66, Vector2(62, 106), 3.0, 62], [Vector2(62, 94), 1.66, Vector2(66, 80), 3.0, 62], [Vector2(64, 60), 1.66, Vector2(50, 46), 6.0, 62], [Vector2(40, 44), 1.66, Vector2(20, 36), 5.0, 62], [Vector2(20, 36), 1.66, Vector2(8, 18), 6.0, 62], [Vector2(6, 15), 1.66, Vector2(0, 0), 2.0, 62]]}
	for n: String in a:
		for q: Array in sets[n]:
			await _look(c + q[0], q[1], c + q[2], q[3], n, q[4])

## What he does at the station, filmed: FPS=30 three_shots.sh visit read 0.4 (or torn, hear, view, fire, climb). `side` watches it from beside him.
func _visit() -> void:
	var a := OS.get_cmdline_user_args()
	mist.queue_free()
	_story(36)
	d.step = {"read": d.SEARCH, "torn": d.TORN, "hear": d.VOICE, "view": d.OUTSIDE, "fire": d.OUTSIDE}[a[2]]
	d.three.begin(3)
	d.cold.set_process(false)
	d.hud.black.modulate.a = 0.0
	d.places.found["knife"] = true
	d.places.found["map"] = true
	d.places.found["Weather station"] = true
	d.places.found["hint"] = true
	var v: Node = d.three.visit
	v.resume({})
	var s: Node3D = w.station
	var p: CharacterBody3D = w.player
	p.position = s.to_global({"read": Vector3(-1.2, 0.52, 1.3), "torn": Vector3(-1.2, 0.52, 1.3), "hear": Vector3(-0.5, 0.52, -1.1), "view": Vector3(10.0, 0, 31.0), "fire": Vector3(3.0, 0, 9.0)}[a[2]])
	for i in 8:
		await physics_frame
	p.rotation.y = 0.4 if a[2] == "hear" else PI
	if a.has("side"):
		var c := Camera3D.new()
		s.add_child(c)
		c.fov = 46.0
		c.position = {"hear": Vector3(-0.95, 1.75, -1.35)}.get(a[2], Vector3(-1.40, 1.95, 1.15))
		c.look_at(s.to_global({"hear": Vector3(-0.08, 1.42, -2.10)}.get(a[2], Vector3(-2.37, 1.35, 1.90))))
		c.make_current.call_deferred()
	match a[2]:
		"read", "torn":
			v._read()
		"hear":
			v._hear()
		"view":
			w.evening.afternoon(0.50)
			v._view()
		"fire":
			v._fireside(75.0)
	var t := [0.0, 0.0]
	process_frame.connect(func() -> void: # the one who plays presses E a while after he is asked to
		t[0] += 1.0 / 30.0
		t[1] = t[1] + 1.0 / 30.0 if d.asked else 0.0
		if t[1] > 1.2:
			d.asked = "")
	var from := float(a[4]) if a.size() > 4 else 0.3
	var to := float(a[5]) if a.size() > 5 else 999.0
	await _film(from, float(a[3]) if a.size() > 3 else 0.5, func() -> bool: return d.busy and t[0] < to)
