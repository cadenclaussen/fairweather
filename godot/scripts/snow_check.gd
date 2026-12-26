extends SceneTree
## Checks the snow of the open day and the footprints, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/snow_check.gd
var bad := 0

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1

func _initialize() -> void:
	_run()

func _run() -> void:
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	w.day = false # only the valley: the story of this day is not there yet
	root.add_child(w)
	await physics_frame
	var t: Node = w.tracks
	var p: CharacterBody3D = w.player
	p.position = w.at(24, 13, 0.05)
	for i in 30:
		await physics_frame
	t.prints.clear()
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	ev.pressed = true
	Input.parse_input_event(ev)
	p.rotation.y = atan2(-1.0, 0.0) # east, away from the wreck
	var from := p.position
	var slowest := 0
	for i in 600:
		var a := Time.get_ticks_usec()
		await physics_frame
		slowest = maxi(slowest, Time.get_ticks_usec() - a)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	var far := Vector2(p.position.x - from.x, p.position.z - from.z).length()
	var seen := {}
	for q: Vector2i in t.prints:
		for m: Array in t.prints[q]:
			seen[Vector2(m[0], m[1])] = m
	print("walked %.1f m, %d prints, slowest step %.1f ms" % [far, seen.size(), slowest / 1000.0])
	_expect(far > 8.0, "he walks through the snow")
	_expect(absf(seen.size() - far / t.STRIDE) < 5.0, "one print for every step")
	var one: Array = seen.values()[seen.size() / 2]
	var q := Vector2i((Vector2(one[0], one[1]) / t.SQUARE).floor())
	var img: Image = t._drawn(q)
	var low := 1.0
	var high := 0.0
	for y in t.PIXELS:
		for x in t.PIXELS:
			var v := img.get_pixel(x, y).r
			low = minf(low, v)
			high = maxf(high, v)
	_expect(low < 0.2 and high > 0.55, "a print is pressed in, with a rim (%.2f, %.2f)" % [low, high])
	var a := Time.get_ticks_usec()
	for i in 20:
		t._drawn(q)
	var each := (Time.get_ticks_usec() - a) / 20000.0
	_expect(each < 6.0, "drawing one square takes %.1f ms" % each)
	var many: int = seen.size()
	p.position = w.at(0.0, -400.0, 1.0) # on the ice
	var on := Vector2(0, -400)
	t.step(on, 0.0, 1.0)
	_expect(not t.prints.has(Vector2i((on / t.SQUARE).floor())), "none on the ice")
	t.restore(t.keep())
	seen.clear()
	for k: Vector2i in t.prints:
		for m: Array in t.prints[k]:
			seen[Vector2(m[0], m[1])] = m
	_expect(seen.size() == many, "they are all still there when he is far away")
	w.stand_on(false)
	var least := INF
	for flat: Vector2 in [Vector2(20, 13), Vector2(12, 12), Vector2(-130, -126), Vector2(856, 268), Vector2(-672, -388)]:
		least = minf(least, w.depth(flat.x, flat.y))
	_expect(least > 0.25, "the snow is at least %.2f m deep where it is flat" % least)
	_expect(w.depth(1.75, 0.55) < 0.05 and w.depth(w.FIRE.x, w.FIRE.y) < 0.05, "but not over Tomas and the fire")
	var foot: float = w.height(20, 13)
	w.stand_on(true)
	_expect(w.height(20, 13) - foot > 0.25, "he walks on top of it")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_M
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	_expect(w.paper.visible and p.held, "M opens the map")
	Input.parse_input_event(key.duplicate())
	await process_frame
	await process_frame
	_expect(not w.paper.visible and not p.held, "and closes it")
	var stuck := []
	for i in w.SPOTS.size():
		w.go(i)
		for k in 20:
			await physics_frame
		if not p.is_on_floor() or absf(p.position.y - w.height(p.position.x, p.position.z)) > 0.25:
			stuck.append(w.SPOTS[i][0])
	_expect(stuck.is_empty(), "he stands on the ground at every place %s" % [stuck])
	print("all well" if bad == 0 else "%d wrong" % bad)
	quit(bad)
