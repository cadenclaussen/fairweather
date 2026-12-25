extends "res://scripts/crossing_shots.gd"
## Pictures of the end of Day 2 (race.gd). Run it through tools/race_shots.sh.

func _snap(what: String, frames := 2) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/race_%s_%02d_%s.png" % [part, n, what])
	n += 1

func _begin(step: int, hour: float) -> void:
	d.crossing.set_process(true)
	d.crossing.seen = {"ice": true, "fish": true, "map": true, "scarf": true}
	d.crossing.camp.scarf.visible = false
	d.race.begin()
	d.race.set_process(false)
	d.step = step
	w.evening.hold = hour
	w.evening.show_at(hour)

func _ice() -> void:
	_begin(d.RACE, 0.52)
	d.race._walk_men(200.0)
	await _look(d.crossing.camp.spot(Vector2(1, 24), 0.05), _on(0, -500), "from_camp")
	w.evening.show_at(0.60)
	await _look(_on(20, -640), _on(-90, -420), "sunset")
	await _look(_on(-60, -530), _on(-70, -524), "thin")
	w.evening.show_at(0.70)
	await _look(_on(-150, -330), _on(-150, -225) + Vector3.UP * 5.0, "shore")
	await _look(_on(-60, -330), d.race.men[0].position + Vector3.UP, "men_far", 30.0)
	var m: Vector3 = d.race.men[0].position
	await _look(m + Vector3(5.0, 0.05, 1.0), m + Vector3.UP * 0.9, "men_near", 45.0)
	d.race._walk_men(0.4)
	await _snap("men_near", 2)

func _coming() -> void:
	d.step = d.GLASSES
	d.crossing.set_process(true)
	d.crossing.seen = {"map": true, "scarf": true}
	var c: Node3D = d.crossing.camp
	await _look(c.spot(c.GLASSES + Vector2(0.4, -1.2), 0.05), c.glasses.position, "before")
	await _film(d.crossing._glasses, 62)

func _wolves() -> void:
	_begin(d.HOWL, 0.95)
	var at := Vector2(-150, -215).normalized() * 112.0
	w.player.position = w.at(at.x, at.y, 0.05)
	d.race.stage = 2
	d.race.wait = 99.0
	d.race._come()
	var f: Node3D = d.race.wolves[0]
	for far: float in [24.0, 14.0, 8.0, 4.5]:
		var to: Vector3 = w.player.position + d.race._off(-0.5, far)
		for g: Node3D in d.race.wolves:
			g.set_physics_process(false)
			g.set_process(false)
		f.global_position = Vector3(to.x, w.height(to.x, to.z), to.z)
		f.look_at(Vector3(w.player.position.x, f.position.y, w.player.position.z), Vector3.UP, false)
		await _look(w.player.position, f.global_position + Vector3.UP * 0.7, "%dm" % far)
	for g: Node3D in d.race.wolves:
		g.set_physics_process(true)
		g.set_process(true)
	d.race.set_process(true)
	d.race.wait = 0.0
	for i in 26:
		for g: Variant in d.race.wolves:
			if is_instance_valid(g) and g.state != 6:
				d._turn(g.global_position + Vector3.UP * 0.6, 0.01)
				if g.state == 3:
					d._slash()
				break
		await _snap("fight", 18)

func _tomas() -> void:
	_begin(d.FIRESIDE, 1.0)
	w.player.position = w.at(3.2, 2.6, 0.05)
	await _look(w.at(9.0, 6.0, 0.05), w.fire.position, "low_fire")
	await _look(w.at(PILE_AT.x + 1.3, PILE_AT.y + 1.6, 0.05), w.at(PILE_AT.x, PILE_AT.y), "pile")
	w.player.position = w.at(3.2, 2.6, 0.05)
	d.race.feed()
	while d.busy:
		await process_frame
	await _film(d.race.talk, 75)
const PILE_AT := Vector2(1.15, 3.0)

## How many pictures a second in the dark wood, without the wolves and with both close by
func _rate() -> void:
	_begin(d.HOWL, 0.95)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var at := Vector2(-150, -215).normalized() * 112.0
	w.player.position = w.at(at.x, at.y, 0.05)
	await create_timer(1.0).timeout
	for with: bool in [false, true]:
		if with:
			d.race._come()
			for i in 2:
				d.race.wolves[i].follow = d.race._off(-0.4 + 0.5 * i, 3.5)
			await create_timer(6.0).timeout
		d._turn(d.race.wolves[0].global_position + Vector3.UP * 0.5 if with else w.player.position + d.race._off(-0.2, 4.0), 0.01)
		if with:
			print("RATE the wolves are at %.1f and %.1f m" % [d.race.wolves[0].global_position.distance_to(w.player.position), d.race.wolves[1].global_position.distance_to(w.player.position)])
		await create_timer(0.7).timeout
		var a := Time.get_ticks_usec()
		var frames := Engine.get_frames_drawn()
		await create_timer(2.5).timeout
		print("RATE %-12s %.0f a second" % ["two wolves" if with else "no wolves", (Engine.get_frames_drawn() - frames) * 1e6 / (Time.get_ticks_usec() - a)])
	await _snap("rate")

## The wolf that he cuts in the dark wood: from his eyes after each cut, its bloody mouth, and dead. Then what the wounds cost.
func _cuts() -> void:
	_begin(d.HOWL, 0.95)
	var at := Vector2(-150, -215).normalized() * 112.0
	w.player.position = w.at(at.x, at.y, 0.05)
	d.race._come()
	d.race.wolves[1].free()
	d.race.wolves.remove_at(1)
	var f: Node3D = d.race.wolves[0]
	d.knife.draw()
	await create_timer(1.0).timeout
	for i in 2:
		await _before(f, 2.0, 1.3 - 2.0 * i)
		while d.knife.clock < d.knife.free_at:
			await process_frame
		d.knife.cut()
		while f.wound < i + 0.9:
			await process_frame
		await _snap("hit", 2)
		await _snap("hit", 3)
		await create_timer(0.9).timeout
		await _snap("after")
	f.get_child(0).mouth = 1.0
	await _before(f, 2.3, 0.0)
	await _snap("mouth", 20)
	await _before(f, 2.0, 1.3)
	d.knife.cut()
	await create_timer(7.0).timeout
	d._turn(f.global_position, 0.01)
	await _snap("dead", 20)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for wounded: bool in [false, true, false, true]:
		var look: Node3D = f.get_child(0)
		var none: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
		look.hurts = 0 # nothing changes them now
		for m: ShaderMaterial in look.fur:
			m.set_shader_parameter("cuts", look.cuts if wounded else none)
		for m: Decal in w.get_node("spill").marks:
			m.visible = wounded
		await create_timer(0.6).timeout
		var a := Time.get_ticks_usec()
		var frames := Engine.get_frames_drawn()
		await create_timer(3.0).timeout
		print("RATE close to it, %-10s %.0f a second" % ["bleeding" if wounded else "unhurt", (Engine.get_frames_drawn() - frames) * 1e6 / (Time.get_ticks_usec() - a)])

## Stands it in front of him, turned this far from facing him
func _before(f: Node3D, far: float, turned: float) -> void:
	var to: Vector3 = w.player.position + d.race._off(-0.5, far)
	f._go(Foe.OPEN)
	f.opens = 60.0
	f.done = false
	f.slip = Vector3.ZERO
	f.global_position = Vector3(to.x, w.height(to.x, to.z), to.z)
	f.look_at(Vector3(w.player.position.x, f.position.y, w.player.position.z), Vector3.UP, false)
	f.rotation.y += turned
	d._turn(f.global_position + Vector3.UP * 0.6, 0.01)
	await create_timer(0.4).timeout
const Foe := preload("res://scripts/foe.gd")

## One wolf circling, seen from outside: three pictures a second
func _circle() -> void:
	_begin(d.HOWL, 0.60)
	w.player.position = w.at(8.0, 20.0, 0.05)
	d.race._come()
	d.race.wolves[1].free()
	d.race.wolves.remove_at(1)
	var f: Node3D = d.race.wolves[0]
	var at: Vector3 = w.player.position + Vector3(0, 0, -6)
	f.position = w.at(at.x, at.z)
	f.state = 0
	f.wait = 99.0
	f.get_child(0).shine = 0.0
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 30.0
	cam.make_current()
	for i in 24:
		await create_timer(0.33).timeout
		cam.global_position = f.global_position + Vector3(3.5, 2.6, 5.5)
		cam.look_at(f.global_position + Vector3.UP * 0.4)
		await _snap("", 1)

## The men as they walk over the ice, from close by: from ahead, from half ahead, from the side and from behind, through one step
func _walkers() -> void:
	_begin(d.RACE, d.race.START)
	d.hud.visible = false
	w.fire.visible = false
	var first := true
	for side: Array in [["ahead", 0.0], ["half", 0.75], ["side", 1.57], ["behind", 2.7]]:
		for k in 4:
			d.race.walked = 330.0 + k * 1.42 / 4.0
			d.race._walk_men(0.0)
			var m: Node3D = d.race.men[0]
			var at: Vector3 = (m.position + d.race.men[1].position) / 2.0
			var way := Vector3(sin(m.rotation.y), 0, cos(m.rotation.y)).rotated(Vector3.UP, side[1])
			w.lake.on = false
			w.player.position = at + way * 6.2 + Vector3.UP * 0.05
			w.player.cam.fov = 36.0
			for i in 40 if first else 3:
				await process_frame
			first = false
			d._turn(at + Vector3.UP * 0.92, 0.01)
			await _snap("%s%d" % [side[0], k], 4)
