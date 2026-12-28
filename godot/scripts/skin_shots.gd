extends SceneTree
## Films Wren taking the bear's fur as he sees it, into shots/skin_*.png: tools/open_shots.sh skin [walk|cut|pull|throw] [left] [slope] [old] [great]
## It runs at a fixed 30 pictures a second, so saving takes no time in the scene. walk: until he kneels. cut: his hand on it, and the knife.
## pull: the flap. throw: he puts it on and stands up. left: it lies on its other side. old: with his own knife, not the trapper's.
## great: the old bear, where he lives.
## "rate" prints how long a frame takes. "every 3" takes every third moment.
const PARTS := {"walk": [0, "Cut the hide"], "cut": [1, "Pull"], "pull": [2, "Put it on"], "throw": [3, ""]}
var asks := 0
var n := 0
var left := 0

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func part_of(args: Array) -> String:
	for a: String in PARTS:
		if args.has(a):
			return a
	return "walk"

func _run() -> void:
	for i in 200:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	var args := Array(OS.get_cmdline_user_args())
	w.evening.midday(0.4)
	load("res://scripts/pelt.gd").wear(false)
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	load("res://scripts/skinning.gd").warm(w)
	var great := args.has("great")
	var spot := Vector2(-860, -1441) if great else Vector2(125, 150) if args.has("slope") else Vector2(838, 262)
	var b: Node3D = load("res://scripts/old_bear.gd" if great else "res://scripts/bear.gd").new(w, w.at(spot.x, spot.y))
	b.position = b.den
	w.add_child(b)
	b.beast.falls = -1.0 if args.has("left") else 1.0
	b.beast.land()
	b.lie_dead()
	p.position = w.at(spot.x - 0.3, spot.y - 2.0, 0.05)
	p.rotation.y = PI
	if part_of(args) != "walk": # there already
		p.position = w.at(spot.x + 2.0 * b.beast.falls, spot.y + 0.1, 0.05)
		p.rotation.y = PI / 2.0 * b.beast.falls
	for i in 40:
		await process_frame
	var hud: CanvasLayer = load("res://scripts/hud.gd").new()
	w.add_child(hud)
	hud.dot.hide()
	hud.black.modulate.a = 0.0
	var part := part_of(args)
	var every := int(args[args.find("every") + 1]) if args.has("every") else 8
	var wants: int = PARTS[part][0]
	var ends := [false]
	p.held = true
	hud.cutscene(true)
	var s: Node3D = load("res://scripts/skinning.gd").new(w, b, func(what: String) -> void:
		for i in 6:
			await process_frame
		print("asks ", what)
		asks += 1, hud.fade, func() -> void: load("res://scripts/pelt.gd").wear(true))
	s.better = not args.has("old")
	w.add_child(s)
	var began := Time.get_ticks_usec()
	(func() -> void:
		await s.run()
		ends[0] = true).call()
	print("ready after %.0f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	print("fits ", s._fits(), "  tilt ", rad_to_deg(s.global_basis.y.angle_to(Vector3.UP)))
	if args.has("rate"): # how long its frames take, and the longest of all
		var worst := {}
		var sum := {}
		var many := {}
		var was := Time.get_ticks_usec()
		while not ends[0]:
			await process_frame
			var t := (Time.get_ticks_usec() - was) / 1000.0
			was = Time.get_ticks_usec()
			var k := "%d film %d" % [asks, s.film]
			worst[k] = maxf(worst.get(k, 0.0), t)
			sum[k] = sum.get(k, 0.0) + t
			many[k] = many.get(k, 0) + 1
		for k: String in sum:
			print("after press ", k, ": %.0f ms, at worst %.0f" % [sum[k] / many[k], worst[k]])
		quit()
		return
	var frame := 0
	while not ends[0] and asks <= wants and n < 60:
		await process_frame
		if asks == wants:
			if frame % every == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://shots/skin_%s_%02d.png" % [part, n])
				n += 1
			frame += 1
	print(part, " ", n, " pictures, fists off by ", s.worst)
	quit()
