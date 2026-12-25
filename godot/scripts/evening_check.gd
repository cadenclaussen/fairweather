extends SceneTree
## Checks the moving sun without a window: no sudden jumps in light, and that it waits for the story:
##   Godot --headless --path godot -s scripts/evening_check.gd -- shots
## Add "moving" and leave out --headless to time frames with the sun still and then moving.
var failures := 0

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _run() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var w: Node3D = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await process_frame
	w.player.set_physics_process(false)
	var e: Node = w.evening
	if OS.get_cmdline_user_args().has("moving"):
		for still: bool in [true, false, true, false]:
			e.show_at(0.45)
			for i in 40:
				await process_frame
			var slowest := 0
			var a := Time.get_ticks_usec()
			for i in 150:
				var b := Time.get_ticks_usec()
				if not still:
					e._process(1.0 / 30.0)
				await process_frame
				slowest = maxi(slowest, Time.get_ticks_usec() - b)
			print("sun %s  %.1f ms a frame, slowest %.1f" % ["still " if still else "moving", (Time.get_ticks_usec() - a) / 150000.0, slowest / 1000.0])
		quit()
		return
	var worst := 0.0
	var flip := 0.0
	var last_energy := -1.0
	var last_exposure := 0.0
	var last_dir := Vector3.ZERO
	for i in 2001:
		e.show_at(i / 2000.0)
		if last_energy >= 0.0:
			worst = maxf(worst, maxf(absf(w.moon.light_energy - last_energy), absf(w.env.tonemap_exposure - last_exposure)))
			if last_dir.angle_to(w.moon.basis.z) > 0.01:
				flip = maxf(flip, maxf(last_energy, w.moon.light_energy))
		last_energy = w.moon.light_energy
		last_exposure = w.env.tonemap_exposure
		last_dir = w.moon.basis.z
	_expect(worst < 0.02, "light changes smoothly: largest step %.4f in 0.36 s" % worst)
	_expect(flip < 0.0001, "the lamp turns from sun to moon while it is out (%.5f)" % flip)
	_expect(w.evening.after_dark.visible, "the light across the lake shows at night")
	e.show_at(e.AFTERNOON)
	_expect(not w.evening.after_dark.visible, "and not in the afternoon")
	e.hold = 0.56
	for i in 30 * 60 * 12:
		e._process(1.0 / 30.0)
	_expect(e.now > 0.54 and e.now <= 0.56, "after 12 minutes it waits at sunset for the story (%.3f)" % e.now)
	e.hold = 1.0
	for i in 30 * 60 * 6:
		e._process(1.0 / 30.0)
	_expect(e.now == 1.0, "and goes on to night when the story does (%.3f)" % e.now)
	e.show_at(e.AFTERNOON)
	var seen := []
	for n in 4:
		e.skip()
		for i in 400:
			e._process(1.0 / 30.0)
			if e.skip_to < 0.0:
				break
		seen.append(snappedf(e.now, 0.01))
	_expect(seen[0] < 0.42 and seen[3] == 1.0, "N skips from mark to mark: %s" % [seen])
	e.hold = 1.0
	e.skip()
	for i in 300:
		e._process(1.0 / 30.0)
	_expect(e.morning and is_equal_approx(e.now, e.GOLD), "from night to the morning, and the sun stays there")
	e.skip()
	_expect(not e.morning and is_equal_approx(e.now, e.AFTERNOON) and e.hold == 1.0, "and then back to the afternoon, with the story's hour as it was")
	for i in 60:
		e._process(1.0 / 30.0)
	_expect(e.now > e.AFTERNOON, "from where the sun goes on")
	print("failures: ", failures)
	quit(failures)
