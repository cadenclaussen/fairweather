extends SceneTree
## Takes pictures of the old bear where he lives, as Wren sees him, into shots/old_*.png: tools/open_shots.sh old [sleep|face|throw|wheel|back|wake] ...
## It runs at a fixed 30 pictures a second, so saving takes no time in the fight.
var w: Node3D
var b: Node3D
var n := 0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/old_%s_%02d.png" % [what, n])
	n += 1

func _stand(at: Vector2, look: Vector3) -> void:
	w.player.position = w.at(at.x, at.y, 0.05)
	w.player.velocity = Vector3.ZERO
	_face(look)

func _face(to: Vector3) -> void:
	var d: Vector3 = to - w.player.cam.global_position
	w.player.rotation.y = atan2(-d.x, -d.z)
	w.player.cam.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())

func _run() -> void:
	for i in 200:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	w = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	w.evening.midday(0.4)
	w.player.cam.make_current()
	w._put(w.built.haunt.WAY_IN, w.built.haunt.GATE)
	for i in 30:
		await process_frame
	var args := Array(OS.get_cmdline_user_args())
	for part: String in ["sleep", "face", "throw", "wheel", "back", "wake"]:
		if not args.has(part):
			continue
		n = 0
		if not w.old:
			w.new_old_bear()
		w.new_old_bear()
		b = w.old
		b.set_process(true)
		await process_frame
		await call("_heads" if part == "face" else "_" + part)
	quit()

func _sleep() -> void:
	var c: Vector3 = b.global_position
	for q: Array in [[Vector2(4.5, 3.6), 0.4], [Vector2(2.6, 0.2), 0.4], [Vector2(-0.4, 3.2), 0.4], [Vector2(1.5, 2.4), 0.5]]:
		_stand(Vector2(c.x, c.z) + q[0], c + Vector3.UP * q[1])
		for i in 40:
			b.state = b.CALM
			b.angry = false
			b.sleep_there()
			await process_frame
		await _shot("sleep")

func _up(far: float) -> void:
	b.global_position = w.at(-861, -1440)
	b.rotation.y = 0.0
	b.busy_with = ""
	b.beast.asleep = 0.0
	b.beast.want.lie = 0.0
	b.beast.has.lie = 0.0
	b.beast.land()
	_stand(Vector2(-861, -1440 + far), b.middle())
	b.angry = true
	b.rest = 99.0
	b._go(b.NEAR)
	for i in 20:
		_face(b.beast.where("head"))
		await process_frame

func _heads() -> void:
	await _up(3.0)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 40
	cam.make_current()
	w.player.position.z += 1.5
	b.set_process(false)
	for q: Vector3 in [Vector3(0.5, 0.25, 2.1), Vector3(-0.9, 0.2, 1.7), Vector3(1.2, 0.2, 1.4), Vector3(-2.6, 0.7, 3.0), Vector3(3.0, 0.7, 2.6)]:
		var h: Vector3 = b.beast.where("head") if absf(q.x) < 3.0 else b.middle()
		cam.look_at_from_position(h + b._ahead() * q.z + b.global_basis.x.normalized() * q.x + Vector3.UP * q.y, h)
		await _shot("face")
	w.player.cam.make_current()
	cam.queue_free()

func _throw() -> void:
	await _up(3.6)
	b.attack("throw")
	for i in 84:
		_face(b.beast.where("head").lerp(b.middle(), 0.4))
		await process_frame
		if i % 5 == 4:
			await _shot("throw")

func _wheel() -> void:
	await _up(8.0)
	b.wound = b.tough * 0.4
	b.attack("charge")
	var k := 0
	while k < 60 and b.state != b.OPEN:
		_face(b.middle())
		if b.state == b.CHARGE and b._to_him().length() < 4.6 and w.player.rolling <= 0.0:
			w.player._roll()
			w.player.roll_dir = w.player.global_basis.x
		await process_frame
		if b.state == b.WHEEL:
			k += 1
			if k % 3 == 0:
				await _shot("wheel")

func _back() -> void:
	await _up(2.8)
	b.wound = b.tough * 0.4
	b.attack("back")
	for i in 80:
		_face(b.beast.where("head"))
		await process_frame
		if i % 10 == 5:
			await _shot("back")

func _wake() -> void:
	var c: Vector3 = b.global_position
	_stand(Vector2(c.x + 4.0, c.z + 3.2), c + Vector3.UP * 0.5)
	for i in 130:
		if i == 10:
			b._notice()
		_face(b.beast.where("head").lerp(b.middle(), 0.5))
		await process_frame
		if i % 11 == 10:
			await _shot("wake")
