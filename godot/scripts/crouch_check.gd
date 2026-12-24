extends SceneTree
## Holds C to crouch and lets go to stand up, in the open and under a low roof, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/crouch_check.gd -- shots
var p: CharacterBody3D
var failures := 0

func _initialize() -> void:
	_run()

func _process(_dt: float) -> bool:
	if Time.get_ticks_msec() > 60000: # an error above would otherwise leave it running for ever
		print("WRONG  stopped after a minute")
		quit(1)
	return false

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

func _c(on: bool) -> void:
	_key(KEY_C, on)
	await _wait(60)

func _run() -> void:
	var w: Node3D = (load("res://scenes/wreck_night.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await physics_frame
	p = w.player
	await _wait(60)
	await _c(true)
	_expect(p.crouched and absf(p.cam.position.y - 1.01) < 0.03, "holding C crouches, eyes at %.2f m" % p.cam.position.y)
	_key(KEY_W, true)
	_key(KEY_SHIFT, true)
	await _wait(60)
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	_expect(speed > 0.6 and speed < 1.1, "crouched he moves at %.2f m/s, even with Shift" % speed)
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	await _wait(60)
	var roof := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(3, 0.1, 3)
	c.shape = b
	roof.add_child(c)
	w.add_child(roof)
	roof.global_position = p.global_position + Vector3.UP * 1.45
	await _wait(5)
	await _c(false)
	_expect(p.crouched, "he stays down under a low roof")
	roof.queue_free()
	await _wait(60)
	_expect(not p.crouched and absf(p.cam.position.y - 1.66) < 0.03, "and stands up by himself once there is room, eyes at %.2f m" % p.cam.position.y)
	await _c(true)
	await _c(false)
	_expect(not p.crouched, "letting go of C stands him up in the open")
	p.held = true
	await _c(true)
	_expect(not p.crouched, "C does nothing in a cutscene")
	print("failures: ", failures)
	quit(failures)
