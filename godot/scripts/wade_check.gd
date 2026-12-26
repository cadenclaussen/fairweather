extends SceneTree
## Checks Wren in the hot spring (scripts/wade.gd), without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/wade_check.gd -- shots
## "walk" (how he moves) and "warm" (warmth, wet clothes, sounds, the fur) are its two parts, which can run side by side.
var failures := 0
var w: Node3D
var p: CharacterBody3D
var heard := {}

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

func _put(x: float, z: float, facing: float) -> void:
	p.velocity = Vector3.ZERO
	p.position = w.at(x, z, 0.05)
	p.rotation.y = facing
	p.cam.rotation.x = 0.0
	for i in 30:
		await physics_frame
	p.cam.rotation.x = -0.8
	for i in 10:
		await physics_frame
	for k: String in w.wade.worst:
		w.wade.worst[k] = 0.0

func _run() -> void:
	await process_frame
	w = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await physics_frame
	p = w.player
	var args := OS.get_cmdline_user_args()
	var all := not args.has("walk") and not args.has("warm")
	if all or args.has("walk"):
		await _walk()
	if all or args.has("warm"):
		await _warm()
	print("failures: ", failures)
	quit(failures)

func _walk() -> void:
	var wade: Node3D = w.wade
	await _put(-672.6, -372.0, 0.0)
	_expect(not wade.body.visible and wade.depth == 0.0, "away from the water his body is not there")
	await _put(-666.6, -387.4, PI / 2.0)
	_key(KEY_W, true)
	var fast := 0.0
	var slow := INF
	var slip := 0.0
	var jump := 0.0
	var jerk := 0.0
	var moved := [Vector3.ZERO, Vector3.ZERO]
	var sank := 0.0
	var high := -INF
	var low := INF
	var stands := [Vector3.ZERO, Vector3.ZERO]
	var was := [1.0, 1.0]
	var before := [Vector3.ZERO, Vector3.ZERO]
	var eye := 0.0
	var bob := 0.0
	for i in 60 * 9:
		await process_frame
		var v := Vector2(p.velocity.x, p.velocity.z).length()
		if i > 15 and wade.depth < 0.1:
			fast = maxf(fast, v)
		if wade.depth > 1.0 and v > 0.1:
			slow = minf(slow, v)
		if i > 0:
			bob = maxf(bob, absf(p.cam.global_position.y - eye))
		eye = p.cam.global_position.y
		low = minf(low, eye - wade.level) if wade.depth > 0.0 else low
		if wade.body.visible:
			for k in 2:
				var f: Dictionary = wade.feet[k]
				if f.go >= 1.0 and was[k] >= 1.0 and i > 1:
					slip = maxf(slip, (f.at as Vector3).distance_to(stands[k]))
				if i > 1:
					var far: Vector3 = f.at - before[k]
					jump = maxf(jump, far.length())
					jerk = maxf(jerk, far.distance_to(moved[k]))
					moved[k] = far
				before[k] = f.at
				stands[k] = f.at
				was[k] = f.go
				sank = maxf(sank, w.height(f.at.x, f.at.z) - f.at.y)
				if wade.depth > 1.05:
					high = maxf(high, wade.hands[k].global_position.y - wade.level)
	_key(KEY_W, false)
	_expect(wade.body.visible and wade.depth > 0.8, "he is in the pool (%.2f m deep)" % wade.depth)
	_expect(fast > 1.6 and slow < 0.8, "slower with depth: %.2f m/s, then %.2f" % [fast, slow])
	_expect(slip < 0.001 and sank < 0.001, "a boot that stands does not slip (%.4f m) or sink in (%.4f m)" % [slip, sank])
	_expect(jump < 0.125 and jerk < 0.05, "no foot jumps (%.3f m in a frame at most, %.3f more than in the one before)" % [jump, jerk])
	_expect(bob < 0.05, "nor do his eyes (%.3f m)" % bob)
	_expect(high < -0.02, "his hands are in the water, not on it (%.3f m)" % high)
	_expect(wade.worst.arm < 0.50, "no arm is pulled long (%.3f m)" % wade.worst.arm)
	_expect(wade.worst.hand < 3.0, "no hand darts (%.2f m/s)" % wade.worst.hand)
	# crouched, up to his neck
	_key(KEY_C, true)
	for i in 150:
		await process_frame
		low = minf(low, p.cam.global_position.y - wade.level)
	_expect(low > 0.12 and p.cam.global_position.y - wade.level < 0.35, "sunk in, his eyes stay over the water (%.2f m)" % low)
	_key(KEY_C, false)
	for i in 90:
		await process_frame
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = true
	Input.parse_input_event(e)
	for i in 10:
		await process_frame
	_expect(p.rolling <= 0.0, "he does not roll in the water")
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	# sideways, both ways, straight and slanting, in deep water and in shallow
	for part: Array in [[KEY_A, 0, "left"], [KEY_D, 0, "right"], [KEY_A, KEY_W, "forwards and left"], [KEY_D, KEY_S, "backwards and right"]]:
		for at: Vector2 in [Vector2(-672.0, -386.8), Vector2(-667.6, -387.4)]:
			await _put(at.x, at.y, PI / 2.0)
			var near := INF
			var wide := 0.0
			var most := 0.0
			var steps := 0
			var last := [wade.feet[0].at, wade.feet[1].at]
			var went := [1.0, 1.0]
			_key(part[0], true)
			if part[1]:
				_key(part[1], true)
			var from := p.position
			for i in 150:
				if i == 110:
					_key(part[0], false)
					if part[1]:
						_key(part[1], false)
				await process_frame
				var b := Basis(Vector3.UP, wade.yaw)
				var apart: float = (b.inverse() * ((wade.feet[1].at as Vector3) - (wade.feet[0].at as Vector3))).x
				near = minf(near, apart)
				wide = maxf(wide, apart)
				for k in 2:
					most = maxf(most, (wade.feet[k].at as Vector3).distance_to(last[k]))
					last[k] = wade.feet[k].at
					if wade.feet[k].go < went[k]:
						steps += 1
					went[k] = wade.feet[k].go
			_expect(near > 0.10 and wide < 0.85 and most < 0.15, "%s, %.1f m: his feet never cross (%.2f to %.2f m apart, %d steps, %.3f m in a frame)" % [part[2], from.distance_to(p.position), near, wide, steps, most])
	# round on the spot
	for i in 240:
		p.rotation.y += 0.03
		await process_frame
	_expect(wade.worst.arm < 0.50 and wade.worst.hand < 3.5, "turning round, his arms stay whole (%.3f m, %.2f m/s)" % [wade.worst.arm, wade.worst.hand])
	await _put(-672.6, -372.0, 0.0)
	for i in 60:
		await process_frame
	_expect(not wade.body.visible, "and away from the water it is gone again")

func _warm() -> void:
	var wade: Node3D = w.wade
	if not w.get("cold"): # only there when the game is really played

		w.feel_cold()
	var cold: Node = w.cold
	await process_frame
	var pelt := load("res://scripts/pelt.gd")
	pelt.wear(true)
	cold.warmth = 0.3
	await _put(-672.6, -386.8, 0.0)
	_expect(wade.cloths[0].next_pass != null and wade.cloths[1].next_pass != null, "the bear's fur is on his coat and sleeves")
	_key(KEY_C, true)
	var start: float = cold.warmth
	var n := 0
	while cold.warmth < 0.999 and n < 60 * 60:
		await process_frame
		n += 1
	_expect(cold.warmth >= 0.999, "from %.2f he is fully warm after %.0f s" % [start, n / 60.0])
	_expect(cold.wet > 0.95, "and wet through (%.2f)" % cold.wet)
	_key(KEY_C, false)
	await _put(-660.0, -387.4, 0.0)
	pelt.wear(false)
	await process_frame
	var warm: float = cold.warmth
	_expect(cold.bath == 0.0, "out of it, it does not warm him")
	for i in 60:
		cold._process(1.0)
	var lost_wet: float = warm - cold.warmth
	var t := 60
	while cold.wet > 0.0 and t < 1200:
		cold._process(1.0)
		t += 1
	_expect(t > 240 and t < 600, "his clothes are dry after %.1f minutes" % (t / 60.0))
	warm = 0.8
	cold.warmth = warm
	for i in 60:
		cold._process(1.0)
	_expect(lost_wet > 2.0 * (warm - cold.warmth) and lost_wet < 0.6, "wet he loses %.3f a minute, dry %.3f" % [lost_wet, warm - cold.warmth])
	for s: String in ["wade", "splash", "soak", "drip"]:
		_expect(w.sound.TAKES.has(s), "there is a sound for " + s)
