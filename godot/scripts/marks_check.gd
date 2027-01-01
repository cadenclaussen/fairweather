extends SceneTree
## Checks the marks that show where sounds come from, without a window, about 15 seconds:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/marks_check.gd
const Settings := preload("res://scripts/settings.gd")
var failures := 0
var w: Node3D
var m: ColorRect

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _at(degrees: float, far: float) -> Vector3:
	return w.player.cam.global_position - w.player.global_basis.z.rotated(Vector3.UP, -deg_to_rad(degrees)) * far

func _gone() -> void:
	m.marks.clear()
	await _wait(2)

func _run() -> void:
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await _wait(4)
	w.day_one = preload("res://scripts/day_one.gd").new(w)
	w.add_child(w.day_one)
	m = w.day_one.hud.marks
	w.day_one.wild.set_process(false) # only what is played here
	w.player.held = true
	await _wait(10)
	_expect(not Settings.marks, "off at the start")
	w.sound.play("growl", _at(90, 5.0))
	await _wait(3)
	_expect(m.marks.is_empty() and not m.visible, "and then nothing is shown")
	Settings.marks = true
	for q: Array in [[0.0, "ahead"], [90.0, "right"], [-90.0, "left"], [170.0, "behind"]]:
		for down: float in [0.0, -1.4, 1.4]:
			await _gone()
			w.player.cam.rotation.x = down
			w.sound.play("growl", _at(q[0], 5.0))
			await _wait(3)
			_expect(m.marks.size() == 1 and absf(angle_difference(m.marks[0].a, deg_to_rad(q[0]))) < 0.03, "%s, looking %s" % [q[1], "level" if down == 0.0 else "down" if down < 0.0 else "up"])
	w.player.cam.rotation.x = 0.0
	await _gone()
	w.sound.play("growl", _at(0, 5.0))
	await _wait(2)
	w.player.rotation.y -= PI / 2 # to the right
	await _wait(2)
	_expect(absf(angle_difference(m.marks[0].a, -PI / 2)) < 0.03, "it stays with its place when he turns")
	w.sound.play("growl", m.marks[0].at + Vector3(0.3, 0, 0.3))
	_expect(m.marks.size() == 1, "the same animal again is the same mark")
	w.sound.play("ice_crack", m.marks[0].at)
	_expect(m.marks.size() == 2, "the ice at the same place is another")
	await _wait(150)
	_expect(m.marks.is_empty() and not m.visible, "they fade away")
	w.sound.play("ice_crack", w.player.position)
	await _wait(2)
	_expect(m.marks.size() == 1 and m.marks[0].round, "ice under his feet goes all the way round")
	await _gone()
	w.sound._far("wolf", Vector3(-160, 60, -260))
	await _wait(2)
	_expect(m.marks.size() == 1 and m.marks[0].near == 0.0, "a far wolf is faint and wide")
	await _gone()
	for what: String in ["raven", "chickadee", "rustle", "step_grass"]:
		w.sound.play(what, _at(40, 4.0))
	w.sound.play("growl", _at(40, 90.0))
	w.sound.play("growl")
	await _wait(2)
	_expect(m.marks.is_empty(), "no birds, steps, or anything too far away or without a place")
	for i in 14:
		m.heard(["animal", "men"][i % 2], _at(i * 50.0, 6.0), false)
	await _wait(3)
	_expect(m.marks.size() == m.MANY, "never more than the shader can draw")
	w.day_one.hud.cutscene(true)
	await _wait(40)
	_expect(m.modulate.a < 0.01, "hidden in a cutscene")
	w.day_one.hud.cutscene(false)
	await _wait(40)
	_expect(m.modulate.a > 0.99, "and back after it")
	Settings.marks = false
	await _wait(2)
	_expect(not m.visible, "turning it off clears them at once")
	print("failures: ", failures)
	quit(failures)
