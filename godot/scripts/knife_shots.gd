extends SceneTree
## Films the knife in the practice scene, one picture for every few hundredths of a second. Run it through tools/knife_shots.sh.
const Foe := preload("res://scripts/foe.gd")
var w: Node3D
var k: Node3D
var n := 0
var part := ""
var shine := 0.0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _film(count: int, every := 2) -> void:
	for i in count:
		for j in every:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/knife_%s_%02d.png" % [part, n])
		n += 1

func _wait(frames: int) -> void:
	for i in frames:
		await process_frame

func _foe(state: int, far: float) -> Node3D:
	var p: Vector3 = w.player.position - w.player.global_basis.z * far
	var f: Node3D = w.come()
	f.position = w.at(p.x, p.z, 0.0)
	f.rotation.y = w.player.rotation.y + PI
	f._go(state)
	return f

func _run() -> void:
	for i in 100:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1280, 720):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1280, 720)
		await process_frame
	part = OS.get_cmdline_user_args()[1]
	w = (load("res://scenes/practice.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	w.player.cam.make_current()
	k = w.knife
	await _wait(20)
	await call("_" + part)
	quit()

## drawn, then ready, tired, and put away
func _draw() -> void:
	k.draw()
	await _film(12, 2)
	await _wait(20)
	await _film(1)
	k.tired = 1.0
	k.rest = 9.0
	await _wait(30)
	await _film(2, 40)
	k.put_away()
	await _film(9, 4)

## one that misses, until he is ready again, and the next
func _slash() -> void:
	k.draw()
	await _wait(40)
	k._swing()
	await _film(30, 2)
	k._swing()
	await _film(12, 2)

## a lunge turned away by a cut
func _meet() -> void:
	k.draw()
	await _wait(40)
	_foe(Foe.TELL, 4.3)
	await _film(5, 9)
	await _wait(5)
	k.cut()
	await _film(15, 2)
	await _film(4, 8)

## the deep cut
func _deep() -> void:
	k.draw()
	await _wait(40)
	var f := _foe(Foe.OPEN, 1.9)
	f.done = true
	f.opens = 3.0
	f.rotation.y = w.player.rotation.y + PI / 2.0
	await _wait(4)
	k.cut()
	await _film(20, 2)

## bitten
func _bite() -> void:
	k.draw()
	await _wait(40)
	_foe(Foe.LUNGE, 4.3).way = w.player.global_basis.z
	await _film(20, 3)

## Cut three times until it is dead, seen from his eyes, and then the marks up close. dark: the same at night
func _kill() -> void:
	k.draw()
	await _wait(40)
	var f := _foe(Foe.OPEN, 1.9)
	f.get_child(0).shine = shine
	f.rotation.y = w.player.rotation.y + PI / 2.0
	for i in 3:
		w.player.cam.rotation.x = -0.32
		f.done = false
		f.opens = 9.0
		f._go(Foe.OPEN)
		var p: Vector3 = w.player.position - w.player.global_basis.z * 1.9
		f.position = w.at(p.x, p.z, 0.0)
		w.player.rotation.y = atan2(-(f.position.x - w.player.position.x), -(f.position.z - w.player.position.z))
		while k.clock < k.free_at:
			await process_frame
		k.cut()
		await _wait(8)
		await _film(8, 2)
		await _wait(70)
		await _near(f)
	await _wait(60 * 8)
	await _near(f)
	w.player.rotation.y = atan2(-(f.position.x - w.player.position.x), -(f.position.z - w.player.position.z))
	w.player.cam.rotation.x = -0.45
	await _wait(3)
	await _film(1)

func _dark() -> void:
	w.evening.show_at(0.95)
	shine = 1.0
	await _kill()

## The side that was cut, from close by
func _near(f: Node3D) -> void:
	var look: Node3D = f.get_child(0)
	var c: Vector4 = look.cuts[(look.hurts - 1) % 3]
	var m: Transform3D = look._carried(look.held_by[(look.hurts - 1) % 3])
	var at := m * Vector3(c.x, c.y, c.z)
	var out: Vector3 = (m.basis * look.outs[(look.hurts - 1) % 3]).normalized()
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 50.0
	cam.global_position = at + out * 1.1 + Vector3.UP * 0.35
	cam.look_at(at)
	cam.make_current()
	await _film(1)
	w.player.cam.make_current()
	cam.free()

func _rate() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for out: bool in [false, true]:
		if out:
			k.draw()
		await create_timer(1.0).timeout
		var a := Time.get_ticks_usec()
		var f := Engine.get_frames_drawn()
		var code := 0.0
		while Time.get_ticks_usec() - a < 4000000:
			await process_frame
			k.idle = 0.0
			code += Performance.get_monitor(Performance.TIME_PROCESS)
		print("RATE knife %s: %.0f a second, %.2f ms of code each" % ["out" if out else "away", (Engine.get_frames_drawn() - f) * 1e6 / (Time.get_ticks_usec() - a), code * 1000.0 / (Engine.get_frames_drawn() - f)])
