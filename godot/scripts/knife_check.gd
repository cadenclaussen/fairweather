extends SceneTree
## Checks the knife and what it fights, in the practice scene, without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/knife_check.gd
const Foe := preload("res://scripts/foe.gd")
var failures := 0
var w: Node3D
var k: Node3D
var bites := 0

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _click(button := MOUSE_BUTTON_LEFT) -> void:
	for on: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = on
		Input.parse_input_event(e)

func _run_on(on: bool) -> void:
	for key: Key in [KEY_W, KEY_SHIFT]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.pressed = on
		Input.parse_input_event(e)

func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await process_frame

func _clear() -> void:
	for f in get_nodes_in_group("foes"):
		f.free()
	k.tired = 0.0
	k.cold = 0.0

## One alone, in front of him, about to come
func _foe(state: int, far := 4.3) -> Node3D:
	_clear()
	var p: Vector3 = w.player.position - w.player.global_basis.z * far
	var f: Node3D = w.come()
	f.bit.connect(func(_s: float) -> void: bites += 1)
	f.position = w.at(p.x, p.z, 0.0)
	f._go(state)
	bites = 0
	return f

func _run() -> void:
	w = (load("res://scenes/practice.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	k = w.knife
	_clear()
	await _wait(0.2)
	_expect(not k.out and not k.hand.visible, "the knife is away")
	w.wood.carry(3)
	_click()
	await _wait(0.1)
	_expect(k.out and w.wood.carried == 0, "a click draws it, and he drops the branches")
	await _wait(1.6)
	_expect(k.swings == 1, "and slashes at once (%d)" % k.swings)
	for i in 3:
		_click()
		await _wait(1.1)
	_expect(k.swings == 4, "each click is one slash (%d)" % k.swings)
	k.tired = 0.0
	var before: int = k.swings
	for i in 40:
		_click()
		await _wait(0.05)
	print("      hammering for 2 seconds: %d slashes, tired %.2f" % [k.swings - before, k.tired])
	_expect(k.swings - before <= 4, "hammering is no faster")
	await _wait(1.5)
	# when a click turns away a lunge: seconds after it begins to growl
	var good := []
	for i in 34:
		var at := 0.4 + i * 0.04
		var f := _foe(Foe.TELL)
		await _wait(at)
		_click()
		await _wait(2.4 - at)
		if bites == 0 and f.wound >= 0.9:
			good.append(at)
	var span: float = (good[-1] - good[0] + 0.04) if good else 0.0
	print("      it lunges at %.2f. Clicks that turn it away: %s" % [Foe.TELLS, good])
	_expect(good and span > 0.24 and span < 0.50 and good[0] > Foe.TELLS - 0.25, "the right moment is %.2f seconds long" % span)
	var early := _foe(Foe.TELL)
	await _wait(0.2)
	_click()
	await _wait(2.0)
	_expect(bites == 1 and early.wound < 0.5, "too early, and it bites")
	_foe(Foe.TELL)
	await _wait(2.0)
	_expect(bites == 1, "doing nothing, it bites")
	# rolling past, then the deep cut
	var tries := []
	for at: float in [0.70, 0.78, 0.86, 0.94]:
		var f := _foe(Foe.TELL)
		var side := (w.player.global_basis.x * 0.7 - w.player.global_basis.z * 0.7) as Vector3
		await _wait(at)
		w.player._roll()
		w.player.roll_dir = side
		await _wait(0.97)
		var ran := 0.0 # then straight at it
		_run_on(true)
		while (f.position - w.player.position).length() > 2.1 and ran < 1.5:
			w.player.rotation.y = atan2(-(f.position.x - w.player.position.x), -(f.position.z - w.player.position.z))
			await process_frame
			ran += 1.0 / 60.0
		_run_on(false)
		_click()
		await _wait(0.7)
		tries.append([at, bites, snappedf(ran, 0.01), snappedf(f.wound, 0.1)])
	print("      rolls [when, bites, seconds of running, wound]: ", tries)
	_expect(tries.any(func(t: Array) -> bool: return t[1] == 0 and t[3] > 1.5), "after a roll past it, a deep cut")
	# tired and cold hands
	k.tired = 1.0
	k.cold = 1.0
	_foe(Foe.CIRCLE, 7.0)
	k.tired = 1.0
	k.cold = 1.0
	await _wait(0.6)
	k.cut()
	_expect(k.slow > 1.8, "tired and cold, he is slower (%.2f times)" % k.slow)
	# they walk the way they point, and do not dither from side to side
	_clear()
	w.many = 2
	w._again()
	var was := {}
	var slid := 0
	var steps := 0
	var flips := 0
	var spins := {}
	for i in 60 * 20:
		await process_frame
		for f: Node3D in get_nodes_in_group("foes"):
			var id := f.get_instance_id()
			if was.has(id) and f.state in [Foe.CIRCLE, Foe.CREEP]:
				var moved: Vector3 = (f.position - was[id]) * Vector3(1, 0, 1) * 60.0
				if moved.length() > 0.5:
					steps += 1
					slid += 1 if moved.angle_to(-f.global_basis.z * Vector3(1, 0, 1)) > 0.35 else 0
			if spins.get(id, f.turn) != f.turn:
				flips += 1
			spins[id] = f.turn
			was[id] = f.position
	print("      %d steps, %d of them sideways, turned round %d times in 20 s" % [steps, slid, flips])
	_expect(steps > 300 and slid < steps * 0.02 and flips <= 10, "they walk forwards round him")
	# a whole fight: it can be beaten, and two at once take turns
	_clear()
	w.many = 2
	w._again()
	var most := 0
	var behind := 0
	for i in 60 * 14:
		await process_frame
		var all := get_nodes_in_group("foes")
		most = maxi(most, all.filter(func(f: Node3D) -> bool: return f.state in [Foe.TELL, Foe.LUNGE]).size())
		if all:
			var a: Vector3 = all[0].position - w.player.position
			w.player.rotation.y = atan2(-a.x, -a.z) # he only looks at the first
		if all.size() == 2:
			var b: Vector3 = all[1].position - w.player.position
			behind += 1 if b.dot(-w.player.global_basis.z) < 0.0 else 0
	_expect(most == 1, "of two only one comes at a time (%d)" % most)
	_expect(behind > 60 * 4, "and the one he does not look at goes behind him (%.0f of 14 s)" % (behind / 60.0))
	w.many = 1
	w._again()
	var beaten := [0]
	var f: Node3D = get_nodes_in_group("foes")[0]
	f.beaten.connect(func() -> void: beaten[0] += 1)
	for i in 60 * 40:
		await process_frame
		if beaten[0]:
			print("      beaten after %.0f s, %d bites left him %.2f" % [i / 60.0, 0, w.health])
			break
		var a: Vector3 = f.position - w.player.position
		w.player.rotation.y = atan2(-a.x, -a.z)
		if f.state == Foe.LUNGE and f.t < 0.02 and k.clock >= k.free_at:
			_click()
	_expect(beaten[0] == 1, "one that is cut at the right moment has enough in the end")
	print("failures: ", failures)
	quit(failures)
