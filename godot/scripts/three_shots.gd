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
	p.set_physics_process(false)
	p.cam.position.y = up
	p.cam.fov = fov
	var at: Vector3 = w.at(to.x, to.y, high)
	var q: Vector3 = at - (p.position + Vector3.UP * up)
	p.rotation.y = atan2(-q.x, -q.z)
	p.cam.rotation.x = atan2(q.y, Vector2(q.x, q.z).length())
	await _snap(what, 12)

## What the fog costs: milliseconds a frame with and without it, from the camp and from inside
func _rate() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	mist.front = 60.0
	for q: Array in [["camp", Vector2(10, -14), Vector2(50, -240)], ["meadow", Vector2(-100, -100), Vector2(-60, -150)], ["cliff", Vector2(50, -200), Vector2(70, -240)]]:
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
