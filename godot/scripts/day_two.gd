extends Node
## The morning of Day 2 (docs/story.md): Tomas teaches Wren to set a snare, he follows hare tracks in the frost, sets it in
## a narrow gap, waits, finishes the hare with his knife, and they cook and share it.
## The steps, the words on screen and what E does are scripts/day_one.gd's. This is what happens in them.

const WAITING := 6.0 # seconds by Tomas before the hour passes
const LATER := 0.34 # how high the sun is an hour later (evening.gd: in the morning a smaller number is higher)
const MEAL := 1.0 # the hare gives back all of his health: it is the day's one real meal (docs/survival.md)
const NEED := 3 # branches in the fire to cook on it
const STRONG := 0.75 # and how much it must burn: new wood takes a while to catch
const Blood := preload("res://scripts/blood.gd")
const FAR_OFF := Vector3(0, -9999, 0) # before there is a snare
const NOTICE := 2.4 # metres from the tracks: he sees them

var d: Node # day_one.gd
var w: Node3D
var tracks: Node3D
var snare: Node3D
var kill: Node3D # his hands and the knife, in that scene
var waited := 0.0
var hare_at := "hand" # where the dead hare is: "hand", "belt" or "laid" by the fire

func _init(day: Node) -> void:
	d = day
	w = d.world

## Puts out the tracks in the frost, and the snare. Called in the dark, while he sleeps.
func begin() -> void:
	if tracks:
		return
	tracks = preload("res://scripts/hare_tracks.gd").new(w)
	add_child(tracks)
	snare = preload("res://scripts/snare.gd").new(w, tracks)
	add_child(snare)

## Shows everything as it is at this step, for a saved game
func resume() -> void:
	begin()
	snare.loose.visible = d.step <= d.WIRE
	snare.show_trap(d.step >= d.WAIT, d.step == d.CHECK, true)
	snare.stain(1.0 if d.step >= d.COOK else 0.0)
	if d.step == d.COOK:
		_carry()
		snare.lay_by_fire(hare_at == "laid")

func things() -> Array[Dictionary]:
	return [
		{"at": func() -> Vector3: return snare.loose.global_position + Vector3.DOWN * 0.12 if snare else FAR_OFF, "reach": 3.6, "label": func() -> String: return "Pull out the copper wire" if d.step == d.WIRE else "", "act": _take_wire},
		{"at": func() -> Vector3: return snare.gap() if snare else FAR_OFF, "reach": 3.4, "label": _snare_label, "can": func() -> bool: return d.step != d.WAIT, "act": _use_snare}]

func _snare_label() -> String:
	match d.step:
		d.TRACKS, d.FOLLOW:
			return "Set the snare"
		d.WAIT:
			return "Leave it alone for now"
		d.CHECK:
			return "Use your knife"
	return ""

func _use_snare() -> void:
	if d.step == d.CHECK:
		_finish()
	elif d.step != d.WAIT:
		_set_it()

## Where the story leads now, for the strip and the map. Null while the tracks themselves show the way.
func goal() -> Variant:
	begin()
	match d.step:
		d.MORNING, d.LEARN, d.WAIT:
			return d.tomas.global_position
		d.WIRE:
			return snare.loose.global_position
		d.TRACKS:
			return tracks.prints[0]
		d.FOLLOW:
			return tracks.prints[0] if tracks.away(d.player.position) > 9.0 else null
		d.CHECK:
			return snare.gap()
		d.COOK:
			return w.fire.global_position
	return null

func tomas_label() -> String:
	return "Tell him where you're going" if d.step == d.FOG_END else "Show him the wire" if d.step == d.LEARN else "Tell him you're leaving" if d.step == d.FED else "" if d.step == d.FIRESIDE else "Talk to Tomas"

## How many more branches the fire needs. The half is for what burns while he gets ready.
func _missing() -> int:
	return maxi(0, ceili(NEED - 0.5 - w.fire.fuel))

func can_cook() -> bool:
	return _missing() == 0 and w.fire.heat >= STRONG

func not_yet() -> String:
	var n := _missing()
	return "Wait for the flames to grow" if n == 0 else "The fire needs %d more %s before you can cook" % [n, "branch" if n == 1 else "branches"]

func talk() -> void:
	match d.step:
		d.MORNING:
			d.say("Wren", "Is there anything left to eat?")
			d.say("Tomas", "No. But something ran past the camp last night. I heard it.")
			d.say("Tomas", "I said I'd teach you to set a snare. We need wire. Thin, the kind you can bend.")
			d.say("Tomas", "One of the cables by that cut fuel line has split open. There's copper in it.")
			d._go(d.WIRE)
		d.WIRE:
			d.say("Tomas", "The split cable, next to the cut fuel line. Pull the copper out of it.")
		d.LEARN:
			_teach()
		d.TRACKS:
			d.say("Tomas", "Past the tree stump. Look for prints in the frost.")
		d.FOLLOW:
			d.say("Tomas", "Follow it to somewhere narrow. That's where the snare goes.")
		d.WAIT:
			_wait()
		d.CHECK:
			d.say("Tomas", "Go on. See if you've caught anything.")
		d.FED:
			d.crossing.leave()
		d.ICE, d.TENT, d.CAMP, d.GLASSES:
			d.say("Tomas", "Stay off the dark ice. And come back, Wren.")
		d.BRUISED:
			d.race.talk()
		d.DAY_END:
			d.say("Tomas", "...Get some sleep.")
		d.DAWN, d.SIGNS, d.STALK, d.BLOOD, d.MERCY, d.FOG_END:
			d.three.talk()
		_:
			if w.fire.heat <= 0.0:
				d.say("Tomas", "Wren... the fire. I'm freezing.")
			elif d.step == d.COOK:
				d.say("Tomas", "Good. Now we cook it." if can_cook() else "Let it catch first." if _missing() == 0 else "That fire won't cook anything. It needs more wood.")
			else:
				d.say("Tomas", "That's the best meal I've had in a week.")

func _take_wire() -> void:
	snare.loose.visible = false
	w.sound.play("wire")
	d.say("Wren", "Thin enough.")
	d._go(d.LEARN)

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

## Tomas tells him how, and he bends the wire while he listens
func _teach() -> void:
	await d._sit(func() -> void: snare.hand_over(d.ration))
	var wide: float = d.player.cam.fov
	var face: Vector3 = d.tomas.global_position + Vector3.UP * 0.74
	await _pause(0.8)
	d.say("Tomas", "Make a small eye in one end. Then pull the rest through it.")
	await d._said()
	d.ration.hold(snare.loop_held)
	w.sound.play("wire", Vector3.INF, -5.0)
	await d._turn(face + Vector3(0.10, -0.10, 0.0), 1.0, 48.0)
	await _pause(1.0)
	d.say("Wren", "Like this?")
	d.tomas.gaze = d.ration.hand.global_position
	await d._said()
	d.say("Tomas", "A little wider than your fist. That's it.")
	d.say("Tomas", "A hare runs the same way every night. In this frost you'll see its tracks.")
	await d._said()
	d.tomas.gaze = Vector3.ZERO
	await d.ration.lower()
	d.say("Tomas", "Follow them to somewhere narrow, and hang it there. Four fingers off the ground.")
	d.say("Wren", "And then?")
	d.say("Tomas", "Then you leave it alone.")
	await d._said()
	await d._turn(face, 0.8, wide)
	d._rise()
	d._go(d.TRACKS)
	d.say("Tomas", "Try past the tree stump.")

## He kneels, looking at this
func _kneel(by: Vector3, at: Vector3, fov: float) -> void:
	d.busy = true
	d.player.held = true
	d.hud.cutscene(true)
	w.wood.aside = true
	d.player._crouch(true) # he stands up by himself afterwards
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(d.player, "position", by, 1.4)
	var to: Vector3 = at - (by + Vector3.UP * 1.01) # from where his eyes will be
	var turn := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	turn.tween_property(d.player, "rotation:y", d.player.rotation.y + angle_difference(d.player.rotation.y, atan2(-to.x, -to.z)), 1.4)
	turn.tween_property(d.player.cam, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), 1.4)
	turn.tween_property(d.player.cam, "fov", fov, 1.8)
	await turn.finished

## Beside the gap, on the side the hare comes from
func _by_gap() -> Vector3:
	var p: Vector3 = snare.trap.global_position - tracks.way * 1.05
	return w.at(p.x, p.z, 0.03)

func _set_it() -> void:
	var wide: float = d.player.cam.fov
	var gap: Vector3 = snare.gap()
	snare.hand_over(d.ration)
	await _kneel(_by_gap(), gap, 50.0)
	d.say("Wren", "It has to come through here.")
	d.ration.hold(snare.loop_held)
	await d._said()
	await _pause(0.6)
	await d.ration.reach()
	snare.show_trap(true)
	w.sound.play("rustle", Vector3.INF, -8.0)
	w.sound.later(0.45, "wire", Vector3.INF, -5.0)
	await d.ration.lower()
	await d._turn(gap, 1.0, 34.0)
	d.say("Wren", "Four fingers.")
	await d._said()
	await _pause(0.8)
	await d._turn(gap, 0.8, wide)
	d._rise()
	waited = 0.0
	d._go(d.WAIT)
	d.say("Wren", "Now leave it alone.")

## They sit by the fire, and an hour passes
func _wait() -> void:
	await d._sit()
	d.say("Wren", "How long does it take?")
	d.say("Tomas", "As long as it takes. Sit.")
	await d._said()
	await d._turn(w.fire.global_position + Vector3.UP * 0.3, 1.8)
	d.say("Wren", "Who taught you?")
	d.say("Tomas", "My father. I hated it.")
	await d._said()
	await _pause(1.0)
	await d.hud.fade(1.0, 1.6)
	d.hud.aim("An hour later")
	w.evening.hold = LATER
	w.evening.show_at(LATER)
	snare.show_trap(true, true, true)
	await _pause(3.4)
	await d._turn(d.tomas.global_position + Vector3.UP * 0.68, 0.05)
	await d.hud.fade(0.0, 1.6)
	d.say("Tomas", "Go and look. Bring your knife.")
	await d._said()
	d._rise()
	d._go(d.CHECK)

## The hare is alive. He kneels beside it, holds it down, and the player does the rest (docs/story.md).
func _finish() -> void:
	var wide: float = d.player.cam.fov
	var eyes: float = d.player.eyes
	snare.hand_over(d.ration)
	var hare: Node3D = snare.hare
	var neck: Vector3 = hare.neck()
	kill = preload("res://scripts/kill.gd").new(snare, hare)
	kill.transform = Transform3D(Basis(tracks.way.cross(Vector3.UP), Vector3.UP, -tracks.way), w.at(neck.x, neck.z))
	add_child(kill)
	w.sound.hush = 1.0 # the wind holds its breath
	w.sound.play("cloth")
	await _lean(kill.to_global(kill.EYE), kill.to_global(kill.AT), kill.FOV)
	d.say("Wren", "It's still alive.")
	await d._said()
	await _to("hold", 1.0, 1.2)
	w.sound.play("rustle", neck, -4.0)
	create_tween().tween_property(hare, "held", 1.0, 1.5)
	await _pause(1.0)
	w.sound.play("knife")
	await _to("near", 1.0, 1.3)
	await _pause(0.6)
	d.say("Wren", "...I'm sorry.")
	await d._said()
	await d.press("Use the knife")
	# down onto it, and drawn back towards him. The cut opens behind the point of the blade, and never before it.
	await _to("press", 1.0, 0.32)
	await _pause(0.12)
	hare.dying = 0.0
	w.sound.play("cut", neck)
	# its legs beat the leaves as in hare.gd's _die()
	for beat: Array in [[0.15, 0.0], [0.45, -1.0], [0.85, -4.0], [1.95, -5.0], [3.62, -11.0]]:
		w.sound.later(beat[0], "rustle", neck, beat[1])
	create_tween().tween_property(kill, "draw", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	while kill.draw < 1.0:
		hare.wound(kill.opened(), 0.0)
		await get_tree().process_frame
	hare.wound(1.0, 0.0)
	kill.bloody()
	# it wells up, runs down through the fur, and only then reaches the ground
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_method(func(t: float) -> void: hare.wound(1.0, t), 0.0, 0.85, 4.2)
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_method(snare.stain, 0.0, 1.0, 9.0).set_delay(1.9)
	await _to("lift", 1.0, 0.5)
	await _pause(0.5)
	_to("near", 0.0, 1.3) # the knife goes, and the other hand stays until it is still
	await _pause(6.6)
	await _to("hold", 0.0, 1.5)
	await _pause(1.8)
	w.sound.hush = 0.0
	await d.hud.fade(1.0, 0.8)
	kill.queue_free()
	kill = null
	hare.alive = false
	snare.stain(1.0)
	snare.show_trap(true)
	d.player.cam.fov = wide
	d.player.lying = 0.0
	d.player.eyes = eyes
	hare_at = "hand"
	_carry()
	w.sound.play("cloth", Vector3.INF, 2.0)
	await _pause(0.8)
	await d.hud.fade(0.0, 1.0)
	d._rise()
	d._go(d.COOK)

## He kneels and bends down close, until his eyes are here
func _lean(eye: Vector3, at: Vector3, fov: float) -> void:
	d.busy = true
	d.player.held = true
	d.hud.cutscene(true)
	w.wood.aside = true
	d.player._crouch(true)
	var by: Vector3 = w.at(eye.x, eye.z, 0.03)
	d.player.lying = eye.y - by.y
	var to: Vector3 = at - eye
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(d.player, "position", by, 1.7)
	t.tween_property(d.player, "rotation:y", d.player.rotation.y + angle_difference(d.player.rotation.y, atan2(-to.x, -to.z)), 1.5)
	t.tween_property(d.player.cam, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), 1.7)
	t.tween_property(d.player.cam, "fov", fov, 1.8)
	await t.finished
	await _pause(0.5)

func _to(what: String, to: float, seconds: float) -> void:
	await create_tween().tween_property(kill, what, to, seconds).finished

## The hare hangs from his hand while he walks
func _carry() -> void:
	snare.hand_over(d.ration)
	d.ration.hold(snare.hare_held, d.ration.CARRY)
	Blood.glove(d.ration.arms, d.ration.fist.origin, 0.065, 0.85)

## Before he picks up wood he hangs it on his belt, and there it stays
func belt(why := "On my belt. I need both hands.") -> void:
	if hare_at != "hand":
		return
	d.busy = true
	w.sound.play("cloth")
	await d.ration.put_away()
	hare_at = "belt"
	d.say("Wren", why)
	d.busy = false

## By the fire he lays it down on the stones, and looks at it
func lay_down() -> void:
	if hare_at == "laid":
		return
	d.player.held = true
	await d.hud.fade(1.0, 0.45)
	hare_at = "laid"
	d.ration.hand.visible = false
	snare.lay_by_fire(true)
	w.sound.play("thud", snare.rest.global_position, -8.0)
	d._turn(snare.rest.global_position + Vector3.UP * 0.1, 0.05)
	await _pause(0.35)
	await d.hud.fade(0.0, 0.5)
	d.player.held = false

func cook() -> void:
	await d._sit(func() -> void:
		snare.lay_by_fire(false)
		if d.ration.arms:
			Blood.glove(d.ration.arms, Vector3.ZERO, 0.1, 0.0) # he has rubbed it off in the frost
		d.ration.hand.visible = false
		snare.cook(false))
	var meat: Vector3 = snare.meat[0].global_transform * Vector3(0, 0.18, 0)
	var wide: float = d.player.cam.fov
	var face: Vector3 = d.tomas.global_position + Vector3.UP * 0.70
	await d._turn(meat, 1.6, 42.0)
	d.say("Tomas", "Over the fire, not in it. And keep turning it.")
	await d._said()
	await _pause(1.6)
	await d.hud.fade(1.0, 1.2)
	snare.cook(true)
	await _pause(1.8)
	await d.hud.fade(0.0, 1.2)
	d.say("Tomas", "That's done.")
	await d._said()
	await d._turn(w.fire.global_position + Vector3.UP * 0.9, 1.0, wide)
	snare.uncook()
	d.ration.give(d.tomas, snare.skewer(true, 2, 0.065))
	d.ration.hold(snare.meat_held)
	await _pause(1.8)
	for i in 3:
		await d.ration.nibble(snare.pieces[3 - i])
		await _pause(0.5)
	d.ration.lower()
	await d._turn(face, 1.4)
	d.say("Wren", "It tastes of smoke.")
	d.say("Tomas", "It tastes of breakfast.")
	await d._said()
	d._rise()
	d.cold.food += MEAL # the health bar is back on screen, so he sees it rise
	d._go(d.FED)

func _process(dt: float) -> void:
	if d.busy or not snare:
		return
	if d.step == d.TRACKS and tracks.away(d.player.position) < NOTICE:
		d.say("Wren", "There. Tracks.")
		d._go(d.FOLLOW)
	elif d.step == d.COOK and snare.carried:
		d.ration.hand.visible = hare_at == "hand" and d.player.rolling <= 0.0
	elif d.step == d.WAIT and not d.lines and not d.speaking and d.player.position.distance_to(d.tomas.position) < 6.0:
		waited += dt
		if waited > WAITING:
			_wait()
