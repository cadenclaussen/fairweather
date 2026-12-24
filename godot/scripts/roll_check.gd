extends SceneTree
## Right-clicks to roll, standing, crouched, sideways and under a low roof, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/roll_check.gd -- shots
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

func _click() -> void:
	for on: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = on
		Input.parse_input_event(e)

func _wait(n: int) -> void:
	for i in n:
		await physics_frame

## Rolls once and gives how far he went to the right (x) and forwards (y)
func _roll(what: String) -> Vector2:
	var from := p.global_position
	var before: Basis = p.cam.global_basis
	var tip := 0.0
	var hands := false
	var boots := false
	var dark := false
	var tall := false
	_click()
	for i in 70:
		await physics_frame
		tip = maxf(tip, rad_to_deg(before.get_rotation_quaternion().angle_to(p.cam.global_basis.get_rotation_quaternion())))
		hands = hands or p.body.arms[0].is_visible_in_tree()
		boots = boots or p.body.legs[0].is_visible_in_tree()
		dark = dark or p.body.dark.is_visible_in_tree()
		tall = tall or (p.rolling > 0.0 and p.rolling < p.ROLL and p.cap.height > 1.2) # at exactly ROLL it has yet to begin
	var way: Vector3 = p.global_basis.inverse() * (p.global_position - from)
	_expect(tip > 25.0 and tip < 85.0 and not tall, what + ": the view tips %.0f degrees at most, never over, and he is low throughout" % tip)
	_expect(hands and boots and dark and not p.body.visible and not p.body.dark.is_visible_in_tree(), what + ": hands, boots and the dark are seen, and gone after it")
	_expect(p.rolling == 0.0 and p.cam.global_basis.is_equal_approx(before), what + ": the view ends as it began")
	return Vector2(way.x, -way.z)

func _run() -> void:
	var w: Node3D = (load("res://scenes/wreck_night.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await physics_frame
	p = w.player
	await _wait(60)
	var start := p.global_position
	var far := await _roll("standing")
	_expect(far.y > 3.5 and far.y < 4.8 and absf(far.x) < 0.4, "standing: he rolls %.1f m forwards" % far.y)
	await _wait(60)
	_expect(not p.crouched and absf(p.cam.position.y - 1.66) < 0.03, "standing: he is on his feet again after it")

	p.global_position = start
	_key(KEY_C, true)
	await _wait(60)
	far = await _roll("crouched")
	_expect(far.y > 3.5 and far.y < 4.8, "crouched: he rolls %.1f m forwards" % far.y)
	await _wait(60)
	_expect(p.crouched and absf(p.cam.position.y - 1.01) < 0.03, "crouched: he is still crouched after it")
	_key(KEY_C, false)
	await _wait(60)

	p.global_position = start
	await _wait(30)
	_key(KEY_D, true)
	far = await _roll("with D")
	_key(KEY_D, false)
	_expect(far.x > 3.5 and absf(far.y) < 0.6, "with D: he rolls %.1f m to the right" % far.x)
	await _wait(60)

	p.global_position = start
	await _wait(30)
	var roof := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(12, 0.1, 12)
	c.shape = b
	roof.add_child(c)
	_key(KEY_C, true)
	await _wait(30)
	w.add_child(roof)
	roof.global_position = p.global_position + Vector3.UP * 1.6
	_click()
	await _wait(5)
	_key(KEY_C, false)
	await _wait(70)
	_expect(p.crouched, "he stays down when a roll ends under a low roof")
	roof.queue_free()
	await _wait(60)
	_expect(not p.crouched, "and stands up once there is room")
	p.held = true
	_click()
	await _wait(5)
	_expect(p.rolling == 0.0, "right click does nothing in a cutscene")
	print("failures: ", failures)
	quit(failures)
