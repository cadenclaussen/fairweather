extends SceneTree
## Checks what running, hunger and a dead fire do to Wren and Tomas, and how a new game begins, without a window:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/body_check.gd
var failures := 0
var w: Node3D
var d: Node
var p: CharacterBody3D

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _start() -> void:
	if w:
		w.free()
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await process_frame
	d = w.day_one
	p = w.player

## Runs or walks for this long, by the numbers only
func _go(seconds: float, speed: float) -> void:
	for i in int(seconds * 30.0):
		p._breathe(1.0 / 30.0, speed)

## Passes this many seconds for the cold and the fire only
func _pass(seconds: float) -> void:
	for i in int(seconds * 2.0):
		w.fire._process(0.5)
		d.cold._process(0.5)

func _run() -> void:
	await _start()
	# how a new game begins
	d.wake()
	for i in 5:
		await process_frame
	_expect(d.busy and p.held and p.eyes < 0.4 and p.cam.rotation.x > 0.9 and d.hud.black.modulate.a > 0.9, "he wakes on the ground, looking up, in the dark")
	var n := 0
	while d.busy and n < 30 * 40:
		await process_frame
		n += 1
	_expect(n < 30 * 20 and not p.held and d.hud.black.modulate.a < 0.01, "and has control after %.0f s" % (n / 30.0))
	for i in 45:
		await physics_frame
	_expect(absf(p.cam.rotation.x) < 0.25, "looking level (%.2f)" % p.cam.rotation.x)
	_expect(p.eyes > 1.6 and not p.crouched and d.step == d.FIND_TOMAS, "standing")
	var to: Vector3 = w.wreck.global_position - p.position
	_expect(rad_to_deg((-p.global_basis.z).angle_to(Vector3(to.x, 0, to.z))) < 10.0, "and facing the wreck")
	# running
	p.set_physics_process(false)
	_go(10, p.RUN)
	_expect(not p.winded and p.tired() == 0.0, "ten seconds of running cost nothing he can feel (%.2f)" % p.breath)
	_go(14, p.RUN)
	_expect(not p.winded and p.tired() > 0.5, "after 24 he breathes hard (%.2f)" % p.breath)
	_go(6, p.RUN)
	_expect(p.winded, "after 30 he cannot run")
	n = 0
	while p.winded:
		_go(0.1, 0.0)
		n += 1
	_expect(n > 30 and n < 60, "standing still he can again after %.1f s" % (n / 10.0))
	_go(20, p.WALK)
	_expect(p.breath == 1.0, "walking brings it all back")
	p.tires = 0.45
	_go(50, p.RUN)
	_expect(not p.winded, "running for his life he lasts much longer")
	p.set_physics_process(true)
	# the edge of the valley
	var b: Node = d.border
	_expect([Vector2.ZERO, w.MEADOW, w.CAMP, w.CAVE, Vector2(-240, -1270), Vector2(-750, -760)].all(func(q: Vector2) -> bool: return b.edge(q.x, q.y) == 0.0), "no wind from the ridge where the story goes")
	d.step = d.FED
	var out := 0
	for i in 16:
		var way := Vector2.from_angle(i * TAU / 16.0)
		for far in range(400, 1300, 10):
			var q: Vector2 = b.MIDDLE + way * far
			if b.edge(q.x, q.y) >= 0.5:
				var steep := false # from where he is warned to the edge of the map: is there ground he cannot climb?
				for more in range(far, 1700, 4):
					var r: Vector2 = b.MIDDLE + way * more
					if absf(r.x) < 1190.0 and r.y > -1630.0 and r.y < 430.0 and w._slope(r.x, r.y) > tan(deg_to_rad(50.0)):
						steep = true
				out += 0 if steep or w.height(q.x, q.y) < 0.0 else 1
				break
	_expect(out == 0, "behind every warning stands the ridge (%d of 16 without)" % out)
	p.position = w.at(1010.0, -600.0, 0.05)
	d.lines.clear()
	d.speaking = false
	for i in 20:
		await process_frame
	_expect(b.near > 0.2 and b.snow != null and w.sound.gale > 0.2 and d.cold.gale > 0.0, "the wind, the snow and the cold are there (%.2f)" % b.near)
	p.position = w.at(1060.0, -600.0, 0.05)
	for i in 5:
		await process_frame
	_expect(d.speaking and "no way over" in d.saying[1], "and Wren says so")
	# a river: found by looking along the west side for its bed
	var bed := Vector3.INF
	for z in range(-800, -400, 2):
		if bed == Vector3.INF or w.height(-600.0, z) < bed.y:
			bed = w.at(-600.0, z)
	bed.y += 0.1
	b.bank = w.at(-600.0, bed.z + 40.0, 0.05)
	p.position = bed
	for i in 4:
		await physics_frame
	await process_frame
	_expect(d.busy, "he does not walk down a river (%.0f, %.0f)" % [bed.y, bed.z])
	while d.busy:
		await process_frame
	_expect(p.position.y > 0.0 and not p.held, "but turns back to the bank")
	p.position = w.at(8.4, 12.8, 0.05)
	d.step = d.FIND_TOMAS
	# hunger
	d.cold.hungry = true
	d.cold.show_it(0.0)
	_expect(p.tires > 1.2, "hungry he tires sooner")
	d.cold.hungry = false
	# Tomas. Time is passed by hand, so the scene's own clocks stand still
	w.evening.set_process(false)
	w.evening.show_at(1.0)
	d.set_process(false)
	var c: Node = d.cold
	c.paused = false
	c.in_care = false
	c.his_life = 1.0
	_pass(60)
	_expect(c.his_life == 1.0, "nothing happens to him before the story is there")
	c.in_care = true
	w.fire.lay(5)
	w.fire.burn_to(1.0)
	_pass(60)
	_expect(c.his_life == 1.0, "beside a fire he is well")
	w.fire.clear()
	_pass(100)
	c.warmth = 1.0
	_expect(c.his_life > 0.65 and c.his_life < 0.85 and c.his_said == 0, "without one he weakens (%.2f after 100 s)" % c.his_life)
	_pass(60)
	c.warmth = 1.0
	_expect(c.his_said == 1 and d.lines.any(func(l: Array) -> bool: return "shaking" in l[1]), "and says so (%.2f)" % c.his_life)
	_pass(100)
	c.warmth = 1.0
	_expect(c.his_said == 2 and w.tomas.weak > 0.5, "twice (%.2f)" % c.his_life)
	w.fire.lay(5)
	w.fire.burn_to(1.0)
	w.fire.burning = true
	_pass(80)
	_expect(c.his_life > 0.95 and c.his_said == 0 and w.tomas.weak == 0.0, "a fire brings him back (%.2f)" % c.his_life)
	w.fire.clear()
	d.lines.clear()
	d.step = d.WARM
	c.his_life = 0.0005
	c.warmth = 1.0
	d.busy = false
	d.set_process(true)
	n = 0
	while not d.over and n < 200:
		await process_frame
		n += 1
	for i in 90:
		await process_frame
	_expect(d.over and d.hud.goal.text == "Tomas froze", "if he dies the day is lost (%s)" % d.hud.goal.text)
	print("failures: ", failures)
	quit(failures)
