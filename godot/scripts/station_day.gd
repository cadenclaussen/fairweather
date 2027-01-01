extends Node
## The weather station and the way home (docs/story.md, Day 3, 6 to 11), steps STATION to THREE_END of day_one.gd. Wren climbs up from the ledge over
## the lake, finds the station raided (station.gd), reads Ines's pad (read_pad.gd), hears the kind voice on the company's radio (hear_voice.gd) and
## reads her last page, which is torn. Outside he looks at the lake again. It has not changed, but now he knows why it is blue. Then he is at the fire, and tells Tomas half of it.
## The sun moves on while he reads: the screen goes black for a moment (`_hour()`).

const Station := preload("res://scripts/station.gd")
const Read := preload("res://scripts/read_pad.gd")
const Hear := preload("res://scripts/hear_voice.gd")
const SEES := [["coats", Vector3(1.24, 1.75, -1.3), 2.6, "Five hooks. Three coats are still here."], ["board", Vector3(1.24, 1.95, 1.93), 2.4, "Five of them lived here. So where is everyone?"]] # what he says of a thing when he stands before it and looks at it
const VIEW := Vector2(-230, -1226) # from here he sees the whole lake, and hardly a tree stands in the way
const RIVER := Vector3(-330, 4, -560) # where the blue comes from
const HOURS := [0.0, 0.36, 0.46, 0.40, 0.43] # evening.now: -, while he reads, at the radio, as he goes out, and at the view
var d: Node
var w: Node3D
var read: Node3D
var hear: Node3D
var told := {}

func _init(day: Node) -> void:
	d = day
	w = d.world

## His hands in there, made before he comes: while the screen is black, or a saved game loads
func begin() -> void:
	if read:
		return
	read = Read.new(w, d, w.station.pad)
	read.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(Station.PAD.x, Station.F, Station.PAD.z - 0.53))
	w.station.add_child(read)
	hear = Hear.new(w, d, w.station.radio)
	hear.transform = Transform3D(Basis.IDENTITY, Vector3(Station.RADIO.x - 0.06, Station.F, Station.RADIO.z + 0.69))
	w.station.add_child(hear)

func keep() -> Dictionary:
	return {"told": told}

func resume(s: Dictionary) -> void:
	told = s.get("told", {})
	if d.step < d.STATION:
		return
	if d.step < d.THREE_END:
		begin()
	if d.step > d.SEARCH:
		_no_fog()
		w.station.pad.turned.assign(([1.0, 1.0, 1.0, 0.0] if d.step > d.TORN else [1.0, 0.0, 0.0, 0.0]) as Array[float])
		w.station.pad.show_so()
	w.station.radio.tune = 1.0 if d.step > d.VOICE else 0.0

func things() -> Array[Dictionary]:
	var s: Node3D = w.station
	var inside := func() -> bool: return s.has(d.player.position)
	return [
		{"at": func() -> Vector3: return s.to_global(Station.PAD + Vector3(0, 0, 0.07)), "reach": 2.0, "label": func() -> String: return "" if not inside.call() else "Read her notes" if d.step == d.SEARCH else "Read on" if d.step == d.TORN else "", "act": _read},
		{"at": func() -> Vector3: return s.to_global(Station.RADIO + Vector3(0, 0.10, 0.1)), "reach": 2.0, "label": func() -> String: return "Turn up the radio" if d.step == d.VOICE and inside.call() else "", "act": _hear}]

func goal() -> Variant:
	var s: Node3D = w.station
	match d.step:
		d.STATION:
			return s.to_global(Vector3(0.55, 0, 3.2))
		d.SEARCH, d.TORN:
			return s.to_global(Station.PAD)
		d.VOICE:
			return s.to_global(Station.RADIO)
		d.OUTSIDE:
			return w.at(VIEW.x, VIEW.y)
	return d.tomas.global_position

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _once(what: String) -> bool:
	if told.has(what):
		return false
	told[what] = true
	return true

## How loud the company's radio is, for sound.gd
func hiss() -> float:
	if not hear or d.step < d.SEARCH or d.step > d.OUTSIDE:
		return 0.0
	return hear.hiss() if d.step >= d.VOICE else 0.03

func _process(_dt: float) -> void:
	if d.step < d.STATION or d.step > d.OUTSIDE or d.busy or d.over:
		return
	var p: Vector3 = d.player.position
	var far := Vector2(p.x, p.z).distance_to(Station.AT)
	if d.step == d.STATION:
		if not read:
			begin()
		if far < 26.0 and _once("seen"):
			d.say("Wren", "The door's been kicked in.")
		if w.station.has(p):
			d._go(d.SEARCH)
			d.say("Wren", "Ines?")
			d.say("Wren", "...Hello? Anybody?")
	elif w.station.has(p) and not d.speaking:
		for q: Array in SEES:
			var to: Vector3 = w.station.to_global(q[1]) - d.player.cam.global_position
			if to.length() < q[2] and (-d.player.cam.global_basis.z).angle_to(to) < 0.42 and _once(q[0]):
				d.say("Wren", q[3])
				break
	elif d.step == d.OUTSIDE and not w.station.has(p) and Vector2(p.x, p.z).distance_to(VIEW) < 13.0:
		_view()
	elif d.step == d.OUTSIDE and far > 52.0:
		_view()

# ---------- in the station

func _no_fog() -> void:
	if d.three.mist:
		d.three.mist.clears = 1.0
		d.three.mist.front = d.three.mist.FAR
		d.three.mist.visible = false # by the afternoon there is none left, not even on the lake

## The sun has gone on
func _hour(now: float) -> void:
	_no_fog()
	w.evening.afternoon(now)

func _starts() -> void:
	d.busy = true
	d.player.held = true
	d.player._crouch(false)
	d.hint = ""
	d.hud.cutscene(true)

func _stops() -> void:
	d.hud.cutscene(false)
	d.busy = false

func _read() -> void:
	var torn: bool = d.step == d.TORN
	_starts()
	d.lines.clear()
	d.line_left = 0.0
	await d.hud.fade(1.0, 0.6)
	_hour(HOURS[3] if torn else HOURS[1])
	w.sound.hush = 0.5
	read.read(torn)
	await _pause(0.5)
	d.hud.fade(0.0, 0.9)
	await read.done
	w.sound.hush = 0.0
	_stops()
	d._go(d.OUTSIDE if torn else d.VOICE)

func _hear() -> void:
	_starts()
	w.sound.hush = 0.8
	hear.begin()
	await hear.done
	w.sound.hush = 0.0
	_stops()
	d._go(d.TORN)

# ---------- the way home

## The same view as in the morning, but now he knows what it is
func _view() -> void:
	_starts()
	d.lines.clear()
	d.line_left = 0.0
	var p: CharacterBody3D = d.player
	var wide: float = p.cam.fov
	var spot: Vector3 = w.at(VIEW.x, VIEW.y, 0.03)
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	# he goes on to the edge, over the ground as it is
	var a := Vector2(p.position.x, p.position.z)
	var far := a.distance_to(VIEW)
	var walk := create_tween()
	if far < 15.0:
		walk.tween_method(func(k: float) -> void:
			var q := a.lerp(VIEW, k)
			p.position = w.at(q.x, q.y, 0.03)
			p.cam.position.y = 1.66 + 0.018 * sin(k * far * 4.2) * sin(PI * k), 0.0, 1.0, maxf(1.6, far / 1.5)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		await d.hud.fade(1.0, 0.8)
		p.position = spot
		d.hud.fade(0.0, 1.2)
	d._turn(Vector3(-80, 0, -640), maxf(2.6, far / 1.5), 60.0)
	w.sound.hush = 1.0
	var sun := create_tween().set_parallel()
	w.evening.hold = HOURS[4]
	sun.tween_method(w.evening.show_at, w.evening.now, HOURS[4], 15.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _pause(maxf(3.0, far / 1.5 + 0.6))
	await d._turn(RIVER, 4.2, 42.0)
	await _pause(0.8)
	d.say("Wren", "All this time I thought it was beautiful.")
	await d._said()
	d._turn(Vector3(20, 0, -620), 7.0, 56.0) # as far as it has spread
	await _pause(2.6)
	d.say("Wren", "It's poison. The whole lake.")
	await d._said()
	await _pause(2.4)
	await d.hud.fade(1.0, 3.0)
	sun.kill()
	p.cam.fov = wide
	p.cam.position.y = 1.66
	p.set_physics_process(true)
	w.sound.hush = 0.0
	await _fireside(wide)

func _night() -> void:
	w.evening.morning = false # an evening like that of Day 1
	w.evening.hold = w.evening.NIGHT
	w.evening.show_at(0.84)
	w.fire.fuel = maxf(w.fire.fuel, 4.0)
	d.cold.warmth = 1.0
	d.player.cam.rotation.x = 0.0

## Half the truth
func _fireside(wide: float) -> void:
	d.step = d.THREE_END
	await d._sit(_night)
	var t: Node3D = d.tomas
	var face: Vector3 = t.global_position + Vector3.UP * 0.74
	t.gaze = t.fire
	await _pause(1.4)
	d.say("Wren", "I heard them on the radio, Tomas. The people who are coming for us.")
	await d._said()
	d._turn(face, 1.8, 34.0)
	t.gaze = d.player.cam.global_position
	await _pause(1.2)
	d.say("Wren", "They're not coming to save us.")
	d.say("Wren", "'Collect the case. Nobody walks out.' It was the same voice.")
	await d._said()
	t.feel(t.SHOCKED) # he looks away
	await _pause(0.9)
	t.feel(t.WORN)
	t.gaze = t.fire
	w.sound.hush = 0.8
	await _pause(2.6)
	d.say("Tomas", "...I know.")
	await d._said()
	await _pause(0.9)
	d.say("Tomas", "That's why I said no.")
	await d._said()
	await _pause(1.5)
	d.say("Wren", "When he asked if there was anyone else.")
	d.say("Wren", "You were hiding me.")
	await d._said()
	await _pause(2.4) # he says nothing, and it is not all of it
	t.gaze = Vector3(0, 0, 0)
	d._turn(w.fire.global_position + Vector3.UP * 0.4, 3.0, wide)
	await _pause(1.0)
	d.say("Wren", "Ines is up there, above their camp. I'm going to get her.")
	await d._said()
	await _pause(1.2)
	await d.hud.fade(1.0, 3.0)
	d.hud.aim("The end of Day 3")
	await _pause(5.5)
	t.gaze = Vector3.ZERO
	w.sound.hush = 0.0
	d.player.cam.fov = wide
	w.evening.show_at(w.evening.NIGHT)
	d.hud.fade(0.0, 2.0)
	d._rise()
	d._go(d.THREE_END)
