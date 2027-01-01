extends Node
## The morning of Day 3 (docs/story.md, "Day 3 in detail"): the fog comes in off the lake (mist.gd), and in it Wren follows a hurt elk by
## its footprints and its blood (elk_trail.gd, the elk is stag.gd), and where the ground is too hard for prints by blood and scrapes alone.
## Sound comes back from the open air near the cliff, which he can walk over. At the edge the elk can go no further, and he
## kills it (mercy.gd). It is the day's meal. The steps, from DAWN to FOG_END, and what E does are scripts/day_one.gd's.

const Mist := preload("res://scripts/mist.gd")
const Trail := preload("res://scripts/elk_trail.gd")
const Stag := preload("res://scripts/stag.gd")
const Mercy := preload("res://scripts/mercy.gd")
const Spill := preload("res://scripts/spill.gd")
const Over := preload("res://scripts/over_ice.gd")
const VIEW := Vector2(36, -240) # where the fog comes from, seen from the fire
const NOTICE := 5.0 # metres from the trail: he sees it
const LOSES := 16.0 # so far from it the strip shows where it is
const MEAL := 1.0 # all of his health, as on Day 2
var d: Node # day_one.gd
var w: Node3D
var mist: Node3D
var trail: Node3D
var stag: Node3D
var mercy: Node3D
var told := {} # what has been said
var falling := false
var over: Node # the crossing, later that day
var visit: Node # and the weather station, and the way home
var waits := false
var look := 0.0
var drop := INF # metres to where the ground falls away
var saw := 0.0

func _init(day: Node) -> void:
	d = day
	w = d.world
	over = Over.new(d)
	add_child(over)
	visit = preload("res://scripts/station_day.gd").new(d)
	add_child(visit)

func in_fog() -> bool:
	return mist != null and mist.inside > 0.3

func hunting() -> bool:
	return d.step >= d.DAWN

## Everything as it is on this morning. Called in the dark, or for a saved game.
func begin(stop := 0, hits := []) -> void:
	if mist:
		return
	mist = Mist.new(w)
	add_child(mist)
	mist.front = mist.FAR if d.step <= d.DAWN else mist.FULL
	trail = Trail.new(w)
	trail.bled = hits.map(func(h: Array) -> float: return h[2])
	add_child(trail)
	stag = Stag.new(w, trail)
	add_child(stag)
	stag.scars(hits)
	if stop > 0:
		stag.put(stop)
	stag.seen.connect(_seen)
	if d.step >= d.MERCY:
		stag.lie()
	if d.step >= d.FOG_END:
		_cut_up()
	if d.two.tracks:
		d.two.tracks.visible = false # the hare's tracks were in the frost of another day
	for f: Variant in d.race.wolves:
		if is_instance_valid(f):
			f.queue_free()
	d.race.wolves.clear()

func keep() -> Dictionary:
	return {"stop": stag.stop if stag else 0, "told": told, "hits": stag.hits if stag else [], "over": over.keep(), "visit": visit.keep()}

func resume(s: Dictionary) -> void:
	if d.step < d.DAWN:
		return
	told = s.get("told", {})
	begin(s.get("stop", 0), s.get("hits", []))
	over.resume(s.get("over", {}))
	visit.resume(s.get("visit", {}))

func things() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"at": func() -> Vector3: return stag.global_position + Vector3.UP * 0.7 if stag else Vector3(0, -9999, 0), "reach": 3.6, "label": func() -> String: return "Kneel down beside it" if d.step == d.MERCY and stag.still() else "", "act": _kneel}]
	out.append_array(visit.things())
	return out

func goal() -> Variant:
	match d.step:
		d.DAWN:
			return d.tomas.global_position
		d.SIGNS:
			return w.at(trail.PATH[0].x, trail.PATH[0].y)
		d.STALK, d.BLOOD:
			var n: Array = trail.near(d.player.position)
			if n[0] < LOSES:
				return null # the trail itself shows the way
			var p: Vector2 = trail.at(minf(n[1], trail.reach))
			return w.at(p.x, p.y)
		d.MERCY:
			return stag.global_position
		d.FOG_END:
			return d.tomas.global_position
	return visit.goal() if d.step >= d.STATION else over.goal()

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _once(what: String) -> bool:
	if told.has(what):
		return false
	told[what] = true
	return true

# ---------- the morning

## From a game that was saved at the end of Day 2, before there was a Day 3
func sleep() -> void:
	d.busy = true
	d.player.held = true
	d.hud.cutscene(true)
	w.sound.play("cloth", Vector3.INF, 5.0)
	await d.hud.fade(1.0, 2.0)
	await wake()

## It is dark, and he wakes up by the fire on Day 3
func wake() -> void:
	var p: CharacterBody3D = d.player
	d.busy = true
	p.held = true
	d.hud.cutscene(true)
	w.wood.aside = true
	d.step = d.DAWN
	w.evening.dawn()
	begin()
	p.position = w.at(d.BED.x + 0.55, d.BED.y + 0.2, 0.03)
	p.velocity = Vector3.ZERO
	p._crouch(true)
	p.lying = 0.34
	d.cold.his_life = 1.0
	d.cold.wet = 0.0
	d.cold.warmth = maxf(d.cold.warmth, 0.7)
	d.cold.health = maxf(d.cold.health, 0.6)
	w.fire.burn_to(3.0)
	d.hud.aim("Day 3")
	await _pause(4.0)
	p.cam.rotation.x = -0.05
	await d._turn(w.fire.global_position + Vector3.UP * 0.5, 0.05)
	d._turn(w.at(20.0, -60.0, 7.0), 6.0)
	await d.hud.fade(0.0, 4.0)
	await _pause(1.2)
	p.lying = 0.0
	w.sound.play("cloth", Vector3.INF, 5.0)
	await _pause(1.0)
	d._rise()
	d._go(d.DAWN)

func talk() -> void:
	match d.step:
		d.DAWN:
			_morning()
		d.SIGNS:
			d.say("Tomas", "Down the slope, towards the meadow. It came past on that side.")
		d.FOG_END:
			over.leave()
		d.THREE_END:
			d.say("Tomas", "Get some sleep.")
		_:
			d.say("Tomas", "Stay on its trail. And mind the cliff.")

## They sit by the fire, and the fog comes in
func _morning() -> void:
	await d._sit()
	var t: Node3D = d.tomas
	var p: CharacterBody3D = d.player
	var wide: float = p.cam.fov
	var face: Vector3 = t.global_position + Vector3.UP * 0.72
	await _pause(1.0)
	d.say("Tomas", "Something went past in the night. Heavy. It was dragging a leg.")
	d.say("Wren", "The wolves?")
	d.say("Tomas", "Something the wolves had been at. An elk, by the sound of it.")
	await d._said()
	# far below the sun reaches the lake
	var from: Vector3 = w.at(VIEW.x, VIEW.y, 4.0)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(mist, "front", mist.FULL, 17.0)
	await _pause(0.8)
	t.gaze = from
	await d._turn(from, 2.6, 34.0)
	await _pause(1.6)
	d.say("Wren", "What is that?")
	d.say("Tomas", "Fog. The sun hits the lake, and it comes up. Every clear morning, same time.")
	d.say("Tomas", "Pilots hate it.")
	await d._said()
	await _pause(3.4)
	t.gaze = Vector3.ZERO
	await d._turn(face, 1.8, wide)
	d.say("Wren", "We have to eat, Tomas.")
	d.say("Tomas", "Then find its trail before the frost goes. Stay on it. In that fog it's all you've got.")
	d.say("Tomas", "And if your steps start to echo, stop. That's the cliff.")
	await d._said()
	mist.front = mist.FULL
	d._rise()
	d._go(d.SIGNS)

# ---------- the hunt

func _process(dt: float) -> void:
	if not mist:
		return
	# the fire is not his to look after today
	if w.fire.burning:
		w.fire.fuel = maxf(w.fire.fuel, 2.5)
	w.sound.fog = mist.inside
	look -= dt
	if look < 0.0:
		look = 0.15
		_find_edge()
	w.sound.edge = move_toward(w.sound.edge, smoothstep(28.0, 9.0, drop) * (1.0 if d.step < d.FOG_END else 0.0), dt * 0.8)
	if d.step < d.SIGNS or d.step >= d.FOG_END or d.over:
		return
	_fall()
	if d.busy:
		return
	_step_on()
	if drop < 19.0 and d.step >= d.STALK and d.player.is_on_floor() and _once("edge"):
		_stone()

func _step_on() -> void:
	var p: CharacterBody3D = d.player
	var n: Array = trail.near(p.position)
	match d.step:
		d.SIGNS:
			if n[0] < NOTICE:
				d.say("Wren", "There. It's bleeding.")
				d._go(d.STALK)
		d.STALK:
			if n[0] < 9.0 and n[1] > trail.long - trail.LOST - 2.5:
				d.say("Wren", "No more prints. But it's still bleeding.")
				d._go(d.BLOOD)
			elif mist.inside > 0.9 and _once("fog"):
				d.say("Wren", "I can't see my own feet.")
		d.BLOOD:
			if stag.state == stag.LIES:
				d.say("Wren", "It can't go any further.")
				d._go(d.MERCY)

## They have looked at each other, and it goes on
func _seen(stop: int) -> void:
	if stag.runs > 0.0: # he has just cut it
		return
	if stop == 1 and _once("first"):
		d.say("Wren", "...It's so big.")
	elif stop == 2 and _once("second"):
		d.say("Wren", "It can't put its weight on that leg.")
	elif stop == 3 and _once("third"):
		d.say("Wren", "It won't stop.")

## How far it is from him to where the ground falls away, and where that is
func _find_edge() -> void:
	var p: Vector3 = d.player.position
	drop = INF
	if p.y < 20.0 or p.z > -150.0: # only the cliff over the lake
		return
	for far: float in [1.5, 3.0, 5.0, 7.0, 9.5, 12.0, 15.0, 18.0, 21.0, 24.0]:
		for i in 16:
			var q := Vector2(p.x, p.z) + Vector2.from_angle(i * TAU / 16.0) * far
			if w.height(q.x, q.y) < p.y - 5.0 - far * 0.2:
				drop = far
				w.sound.edge_at = Vector3(q.x, p.y - 4.0, q.y)
				return

## A stone slips from under his boot. For a long moment there is nothing, and then the ice, far below.
func _stone() -> void:
	var at: Vector3 = w.sound.edge_at
	w.sound.play("stone", at + Vector3.UP * 3.0, 4.0)
	await _pause(3.1)
	w.sound.play("far_ice", at + Vector3.DOWN * 22.0, 15.0)
	await _pause(1.5)
	if not d.over and not falling and not d.busy:
		d.say("Wren", "That's the lake. A long way down.")

## He has walked over the edge
func _fall() -> void:
	var p: CharacterBody3D = d.player
	if falling or d.over or d.busy or p.is_on_floor() or p.velocity.y > -6.5:
		return
	falling = true
	w.sound.play("cloth", Vector3.INF, 6.0)
	d.killed = "You walked over the edge"
	d.hud.fade(1.0, 0.9)
	await _pause(1.3)
	w.sound.play("far_ice", Vector3.INF, 4.0)
	d.cold.health = 0.0
	d._die()

# ---------- its death, and the meal

## It lies there, and he stands right beside it
func near_it() -> bool:
	return stag != null and mercy == null and stag.state == stag.LIES and d.player.position.distance_to(stag.position) < 3.2

## A click with the knife is the same as E, also while it is still lying down
func strike() -> void:
	if waits:
		return
	waits = true
	while not (d.step == d.MERCY and stag.still()) and near_it() and not d.over:
		await get_tree().process_frame
	waits = false
	if near_it() and not d.busy and not d.over:
		_kneel()

func _kneel() -> void:
	d.busy = true
	w.wood.aside = true
	d.knife.stow()
	mercy = Mercy.new(w, stag)
	mercy.done = func() -> void: await d.hud.fade(1.0, 3.0); _meal()
	w.add_child(mercy)
	mercy.begin(d.player)

## What is left of it, for a saved game: he took what he could carry
func _cut_up() -> void:
	stag.visible = false
	stag.process_mode = Node.PROCESS_MODE_DISABLED

func _meal() -> void:
	var snare: Node3D = d.two.snare
	w.sound.hush = 0.0
	mercy.let_go()
	mercy.queue_free()
	mercy = null
	_cut_up()
	Spill.of(w).clear()
	await _pause(2.2) # the way back with it
	d.hud.aim("Back at the fire")
	await _pause(3.2)
	var mine: Node3D = snare.skewer(true, 7)
	var pieces := range(4).map(func(i: int) -> Node3D: return mine.get_node("piece%d" % i))
	for m: Node3D in pieces:
		m.scale *= Vector3(1.35, 1.15, 1.35) # there is enough of it
	await d._sit(func() -> void:
		snare.cook(true)
		for s: Node3D in snare.meat:
			for m: Node3D in s.get_children():
				if m.name.begins_with("piece"):
					m.scale *= Vector3(1.3, 1.15, 1.3))
	var wide: float = d.player.cam.fov
	var face: Vector3 = d.tomas.global_position + Vector3.UP * 0.70
	await _pause(1.0)
	d.say("Tomas", "How did you find it, in that?")
	await d._said()
	await d._turn(snare.meat[0].global_transform * Vector3(0, 0.18, 0), 1.6, 44.0)
	d.say("Wren", "It bled the whole way.")
	await d._said()
	await _pause(1.2)
	await d._turn(w.fire.global_position + Vector3.UP * 0.9, 1.0, wide)
	snare.uncook()
	d.ration.give(d.tomas, snare.skewer(true, 2, 0.065))
	d.ration.hold(d.ration.add(mine, -0.02))
	await _pause(1.8)
	for i in 2:
		await d.ration.nibble(pieces[3 - i])
		await _pause(0.6)
	d.say("Wren", "It just lay there. It let me.")
	await d._said()
	d.ration.lower()
	await d._turn(face, 1.5)
	d.say("Tomas", "It was hurting, Wren. You ended that.")
	await d._said()
	await _pause(1.4)
	d.say("Tomas", "That fog will sit there till noon. Nobody sees anything in it.")
	await d._said()
	d._rise()
	d.cold.food += MEAL
	d._go(d.FOG_END)
