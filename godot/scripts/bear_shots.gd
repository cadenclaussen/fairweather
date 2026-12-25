extends SceneTree
## Pictures of the bear fighting, as Wren sees it: tools/bear_shots.sh [what ...] (usage there)
const Bear := preload("res://scripts/bear.gd")
var w: Node3D
var b: Node3D

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _snap(n: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var i := root.get_texture().get_image()
	i.save_jpg("res://shots/bear_%s.jpg" % n, 0.9)

func _new(far: float) -> void:
	for f in w.find_children("*", "Node3D", false, false):
		if f is Bear:
			f.free()
	w.player.position = w.at(343, -850, 0.05)
	w.player.rotation.y = PI
	w.player.cam.rotation.x = -0.06
	b = w.come_bear()
	b.position = w.at(343, -850 + far)
	b.den = b.position
	b.beast.land()
	b.hits.connect(func(_h: float, _s: float, _how: String) -> void: w.red.color.a = 0.0)

func _run() -> void:
	w = (load("res://scenes/practice.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for i in 5:
		await process_frame
	for f in get_nodes_in_group("foes"):
		f.free()
	w.knife.draw()
	var a := OS.get_cmdline_user_args().slice(1)
	# how far off it starts, and when the pictures are taken
	var all := {"look": [12.0, [2.0]], "warn": [9.0, [0.2, 1.35]], "swipe": [2.9, [0.32, 0.46, 0.56]], "bite": [2.7, [0.25, 0.36]], "charge": [10.0, [0.6, 1.4, 1.8]], "slam": [3.3, [0.85, 1.1, 1.4]], "cuts": [2.7, [1.5]], "dead": [2.9, [0.4, 0.8, 2.4]]}
	for n: String in a if a else all.keys():
		_new(all[n][0])
		for i in 20:
			await process_frame
		b.angry = true
		b.rest = 99.0
		match n:
			"look":
				b._go(b.LOOK)
			"warn":
				b.angry = false
				b._go(b.WARN)
			"cuts", "dead":
				b._go(b.OPEN)
				b.opens = 99.0
				for i in 5 if n == "cuts" else 6:
					w.player.cam.rotation.y = randf_range(-0.3, 0.3)
					b.cut_by(1.0, i % 2 == 0)
				w.player.cam.rotation.y = 0.0
				if n == "dead":
					b._die()
				else:
					b._go(b.OPEN)
			_:
				b._go(b.NEAR)
				b.attack(n)
		var t := 0.0
		var i := 0
		for at: float in all[n][1]:
			while t < at:
				await process_frame
				t += 1.0 / 60.0
			i += 1
			await _snap("%s%d" % [n, i])
			t += 1.0 / 60.0
	quit()
