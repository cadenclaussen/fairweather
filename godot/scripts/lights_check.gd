extends SceneTree
## Plays the night of Day 5 (night.gd, bed.gd, aurora.gd) without a window:
##   Godot --headless --path godot --fixed-fps 30 -s scripts/lights_check.gd -- night | furs
## "furs": with the bear's fur over him, Ines has spoken of Viktor, and the player looks all round.
var bad := 0

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok     " if ok else "WRONG  ", what)
	bad += 0 if ok else 1

func _run() -> void:
	var furs := OS.get_cmdline_user_args().has("furs")
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for i in 20:
		await process_frame
	var p: CharacterBody3D = w.player
	var bed: Node3D = w.fireside.bed
	var c: Node3D = bed.night
	var e: Node = w.evening
	# the blanket
	var n: int = bed.size.x * bed.size.y
	var at := func(f: int, i: int) -> Vector3: return Vector3(bed.points[(f * n + i) * 3], bed.points[(f * n + i) * 3 + 1], bed.points[(f * n + i) * 3 + 2])
	var low := 9.0
	var near := 9.0
	var most := 0.0
	for f in bed.size.z:
		for i in n:
			var q: Vector3 = at.call(f, i)
			low = minf(low, q.y)
			if f:
				near = minf(near, q.distance_to(c.EYES))
			if f > 3:
				most = maxf(most, q.distance_to(at.call(f - 1, i)))
	_expect(low > -0.03, "the blanket is never in the ground (lowest %.3f m)" % low)
	_expect(near > 0.16, "nor in his face (nearest %.3f m)" % near)
	_expect(most < 0.07, "it moves evenly when he stretches his leg (at most %.3f m in a picture)" % most)
	var off := 0.0
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [0.3, -0.8, -1.9]:
			var g: Vector3 = bed.to_global(Vector3(x, 0, z))
			off = maxf(off, absf(g.y - w.height(g.x, g.z)))
	_expect(off < 0.06, "the bed lies on the ground (at most %.3f m off)" % off)
	# the lights: never a jump, also where the acts meet and after the last
	var jump := 0.0
	for k in 4000:
		var a: Array[Vector4] = c.Aurora.arcs_at(k * 0.1)
		var b: Array[Vector4] = c.Aurora.arcs_at(k * 0.1 + 0.1)
		for i in 4:
			var d := b[i] - a[i]
			jump = maxf(jump, maxf(absf(d.x) / 200.0, maxf(absf(d.y), maxf(absf(d.z), absf(d.w)))))
	_expect(jump < 0.03, "the curtains never jump (%.4f)" % jump)
	_expect(not w.find_children("*", "", true, false).any(func(x: Node) -> bool: return x.get_script() and x.get_script().resource_path.ends_with("beacon.gd")), "nobody signals from the cave while Ines is here")
	# going to bed
	p.position = w.at(9.6, 6.0, 0.05)
	_expect(not c.ready_for(p), "from far away he cannot go to bed")
	var side: Vector3 = bed.to_global(Vector3(1.15, 0, -0.6))
	p.position = w.at(side.x, side.z, 0.05)
	p.rotation.y = PI / 2.0
	p.cam.rotation.x = -0.75
	for i in 20:
		await process_frame
	_expect(c.ready_for(p) and w.built.near(p) == c, "beside it he can: \"%s\"" % c.words(p))
	p.cam.rotation.x = 0.3
	_expect(not c.ready_for(p), "but not when he looks elsewhere")
	p.cam.rotation.x = -0.75
	if furs:
		w.furs = 4
		w.built.had["told"] = true
	var env: Environment = w.env
	var was := [env.ambient_light_color, env.fog_light_color]
	var fire: float = w.fire.heat
	w.built.near(p).use(p)
	var lines := []
	var wait := 0
	while c.state != "looks" and wait < 400:
		wait += 1
		await process_frame
	_expect(c.state == "looks" and e.now == 1.0 and not e.morning and is_equal_approx(w.fire.heat, 0.55), "he lies down, and it is night")
	var last := ""
	var eye: Vector3 = p.cam.global_position
	var gaze: Vector3 = -p.cam.global_basis.z
	var fastest := 0.0
	var step_ := 0.0
	var bright := 0.0
	var started := -1.0
	var up_ines := false
	var up_tomas := false
	while c.t < 68.0:
		await process_frame
		if w.hud.speech.text != last:
			last = w.hud.speech.text
			if last:
				lines.append(last)
		step_ = maxf(step_, eye.distance_to(p.cam.global_position))
		var turned: float = gaze.angle_to(-p.cam.global_basis.z) / root.get_process_delta_time()
		if c.t > 0.2:
			fastest = maxf(fastest, turned)
		eye = p.cam.global_position
		gaze = -p.cam.global_basis.z
		bright = maxf(bright, c.lights.much)
		if started < 0.0 and c.lights.much > 0.01:
			started = c.t
		if c.t > 21.0 and c.t < 21.1:
			up_ines = w.fireside.ines.nod.x > 0.25
			up_tomas = w.tomas.look.y > 0.3
		if furs and c.t > 40.0 and c.t < 64.0: # the player looks all round, as far as it goes
			c.turn(Vector2(0.05 * signf(sin(c.t * 0.9)), 0.03 * signf(cos(c.t * 1.3))))
			near = minf(near, c.to_local(eye).distance_to(Vector3(0, 0.30, -0.30)))
	_expect(started > c.LIGHTS and started < 13.0, "the first light comes after %.1f s" % started)
	_expect(bright > 0.8, "they grow bright (%.2f)" % bright)
	_expect(up_ines and up_tomas, "Ines and Tomas look up")
	_expect(lines.size() == (10 if furs else 9), "%d lines are said" % lines.size())
	_expect(step_ < 0.02, "his eyes never jump (%.4f m in a picture)" % step_)
	_expect(fastest < (4.0 if furs else 0.9), "his look turns calmly (at most %.2f radians a second)" % fastest)
	_expect(absf(c.look.x) <= c.TURNS + 0.01 and c.look.y < 1.43 and c.look.y > -0.17, "and never further than he can turn his head")
	_expect(bed.fur.visible == furs, "the fur lies over him" if furs else "no fur, as he has none")
	_expect(w.prompt.text.contains("Close your eyes"), "the prompt: " + w.prompt.text)
	_expect(w.cold.health > 0.99 and w.cold.warmth > 0.9, "he is warm")
	# E
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	for i in 3:
		await process_frame
	_expect(c.state == "closes", "E closes his eyes")
	wait = 0
	while c.state and wait < 900:
		wait += 1
		await process_frame
	await create_timer(2.6).timeout
	_expect(c.state == "" and not p.held and e.morning, "and in the morning he stands up (after %.1f s)" % (wait / 30.0))
	_expect(env.ambient_light_color.is_equal_approx(was[0]) and env.fog_light_color.is_equal_approx(was[1]) and is_equal_approx(w.fire.heat, fire) and e.sky.get_shader_parameter("aurora") == 0.0, "the light is the morning's again")
	_expect(w.hud.black.modulate.a < 0.35 and not c.lids.visible and is_equal_approx(p.cam.fov, 62.0), "and he can see")
	_expect(not bed.fur.visible and not is_instance_valid(c.lights), "the bed is empty and the lights are gone")
	_expect(not p.test_move(p.global_transform, Vector3.ZERO) and absf(p.position.y - w.height(p.position.x, p.position.z)) < 0.12, "he stands on the snow, in nothing")
	_expect(w.tomas.gaze == Vector3.ZERO or w.tomas.gaze.distance_to(w.fireside.ines.eyes_at()) < 0.5, "Tomas looks where he wants again")
	print("all well" if bad == 0 else "%d WRONG" % bad)
	quit(1 if bad else 0)
