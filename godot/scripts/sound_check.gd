extends SceneTree
## Checks what is heard when: steps, crouching, the fire, the hour, the pause and the volume. Without a window, about 30 seconds:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/sound_check.gd
## The sounds of the story itself are checked in day_one_check.gd and day_two_check.gd.
const Settings := preload("res://scripts/settings.gd")
var failures := 0
var w: Node3D
var s: Node

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _key(k: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = on
	Input.parse_input_event(e)

func _wait(n: int) -> void:
	for i in n:
		await physics_frame

func _heard(n: String) -> int:
	return s.heard.get(n, 0)

func _run() -> void:
	w = (load("res://scenes/wreck_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await _wait(10)
	s = w.sound
	var p: CharacterBody3D = w.player
	_expect(s.TAKES.keys().all(func(n: String) -> bool: return s.takes[n].size() == s.TAKES[n][0] and s.takes[n].all(func(t: AudioStream) -> bool: return t != null and t.get_length() > 0.05)), "every sound is there")
	_expect(s.LOOPS.all(func(n: String) -> bool: return s.loops[n].playing and s.loops[n].stream.loop), "every loop goes round")
	await _wait(60)
	_expect(_heard("step_grass") == 0, "no steps while he stands")
	p.rotation.y = 0.6
	_key(KEY_W, true)
	await _wait(300)
	var walked := _heard("step_grass")
	_expect(walked >= 5 and walked <= 8, "steps in the leaves as he walks (%d in 5 s)" % walked)
	p.rotation.y += PI # back the way he came, which is open
	_key(KEY_SHIFT, true)
	await _wait(180)
	_expect(_heard("step_grass") - walked > walked * 1.0, "faster steps as he runs (%d in 3 s)" % (_heard("step_grass") - walked))
	_key(KEY_SHIFT, false)
	_key(KEY_W, false)
	await _wait(60)
	_key(KEY_C, true)
	await _wait(30)
	_expect(_heard("cloth") == 1, "his coat as he crouches")
	_key(KEY_C, false)
	await _wait(60)
	p._roll()
	await _wait(80)
	_expect(_heard("thud") == 1, "a thud as he rolls")
	# the fire
	w.fire.set_heat(0.0)
	await _wait(120)
	_expect(s.loops.crackle.volume_linear < 0.02 and s.loops.fire.volume_linear < 0.02, "no fire is heard before it is lit")
	w.fire.set_heat(1.0)
	await _wait(120)
	_expect(s.loops.crackle.volume_linear > 0.5 and s.loops.fire.volume_linear > 0.35, "a full fire is heard")
	_expect(s.loops.fire.global_position.distance_to(w.fire.global_position) < 0.5, "and from where it burns")
	# the hour
	_expect(s.loops.static.volume_linear < 0.01, "no static before the radio")
	var before := _heard("raven") + _heard("creak")
	s._far_off(1000.0, 0.0, false)
	_expect(_heard("raven") + _heard("creak") == before + 1 and _heard("wolf") == 0, "ravens or trees by day, and no wolves")
	for i in 40:
		s._far_off(1000.0, 1.0, false)
	_expect(_heard("wolf") > 5 and _heard("owl") > 3, "wolves and owls by night")
	var windy: float = s.loops.wind.volume_linear + s.loops.leaves.volume_linear
	s.hush = 1.0
	await _wait(300)
	_expect(s.loops.wind.volume_linear + s.loops.leaves.volume_linear < windy * 0.6, "the wind falls still in a grave scene")
	s.hush = 0.0
	w.evening.dawn()
	_expect(s.step() == "step_snow", "thin snow under his feet in the morning")
	# the pause and the volume
	paused = true
	await process_frame
	_expect(not s.loops.wind.can_process() and not s.loops.fire.can_process(), "the sound stops with the pause")
	paused = false
	var bus := AudioServer.get_bus_index("Sound")
	_expect(s.loops.wind.bus == &"Sound" and s.loops.crackle.bus == &"Sound", "all of it goes through the volume setting")
	Settings.sound = 0.0
	Settings.buses()
	_expect(AudioServer.get_bus_volume_db(bus) < -70.0, "and the setting can silence it")
	Settings.sound = 1.0
	Settings.buses()
	print("failures: ", failures)
	quit(failures)
