extends SceneTree
## Pictures of the marks that show where sounds come from, in the fog, at night and on the ice. Run it through tools/marks_shots.sh.
var w: Node3D
var d: Node
var m: ColorRect
var sheet := Image.create(1500, 1500, false, Image.FORMAT_RGB8) # all of them from close by
var n := 0

func _initialize() -> void:
	_run()

func _save(what: String) -> void:
	RenderingServer.force_draw(false)
	var a := root.get_texture().get_image()
	a.save_png("res://shots/marks_%s.png" % what)
	a.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(a, Rect2i(a.get_size() / 2 - Vector2i(250, 250), Vector2i(500, 500)), Vector2i(n % 3, n / 3) * 500)
	n += 1

func _stand(from: Vector2, to: Vector2, high: float) -> void:
	var p: CharacterBody3D = w.player
	p.held = true
	p.set_physics_process(false)
	p.position = w.at(from.x, from.y, 0.03)
	p.position.y = maxf(p.position.y, w.lake.TOP)
	var q: Vector3 = w.at(to.x, to.y) - p.position
	q.y = maxf(w.at(to.x, to.y).y, w.lake.TOP) + high - p.position.y - 1.66
	p.rotation.y = atan2(-q.x, -q.z)
	p.cam.rotation.x = atan2(q.y, Vector2(q.x, q.z).length())
	for i in 30:
		await process_frame

## A place this many degrees to the right of ahead, and so far away
func _at(degrees: float, far: float) -> Vector3:
	return w.player.cam.global_position - w.player.global_basis.z.rotated(Vector3.UP, -deg_to_rad(degrees)) * far

func _hear(all: Array) -> void:
	m.marks.clear()
	for s: Array in all:
		m.heard(s[0], _at(s[1], s[2]), s.size() > 3)

func _run() -> void:
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	for i in 4:
		await process_frame
	w.day_one = preload("res://scripts/day_one.gd").new(w)
	w.add_child(w.day_one)
	d = w.day_one
	d.lines.clear()
	d.opening.kill()
	d.set_process(false)
	d.hud.black.modulate.a = 0.0
	d.hud.says("", "")
	d.hud.ask("")
	m = d.hud.marks
	m.always = true
	w.evening.show_at(1.0)
	w.evening.set_process(false)
	await _stand(Vector2(10, -14), Vector2(-60, -90), 3.0)
	_hear([["animal", 8, 4.0], ["animal", 158, 9.0], ["animal", -110, 300.0, true]])
	for i in 7:
		await process_frame
	_save("night")
	w.evening.dawn()
	w.lake.soften()
	await _stand(Vector2(20, -420), Vector2(60, -640), 6.0)
	_hear([["ice", 48, 3.0], ["ice", -165, 20.0], ["men", -52, 50.0]])
	for i in 7:
		await process_frame
	_save("ice")
	_hear([["ice", 0, 0.1]])
	for i in 7:
		await process_frame
	_save("under")
	var mist: Node3D = preload("res://scripts/mist.gd").new(w)
	w.add_child(mist)
	mist.front = 60.0
	await _stand(Vector2(-100, -100), Vector2(-60, -150), 1.5)
	_hear([["men", -62, 7.0], ["stone", 96, 22.0], ["animal", 20, 12.0]])
	for i in 50: # one life of it
		await process_frame
		if i in [1, 3, 6, 12, 24, 36]:
			_save("fog_%02d" % i)
	sheet.save_png("res://shots/marks_sheet.png")
	quit()
