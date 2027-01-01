extends Node
## Day 2 from leaving to the binoculars (docs/story.md): Tomas begs Wren not to go, he crosses the ice, sees a tent, looks
## through the lookouts' camp in any order, and sees two men standing over Tomas. The race back is scripts/race.gd.
## The things are scripts/camp.gd, the ice is scripts/lake.gd, and the steps are scripts/day_one.gd's.

const Men := preload("res://scripts/men.gd")
const MIDDAY := 0.10 # how high the sun is when he leaves (evening.gd: a smaller number is higher)
const GOLDEN := 0.36 # and when he looks through the binoculars
const HALFWAY := -430.0 # past here he notices that nothing lives in the lake
const SEES := 470.0 # metres from the camp: near enough to make out the tent
const ARRIVED := 17.0
const SOAKED := 0.35 # how warm he is at most when he has climbed out
# places he does not go to yet: where, how near he comes, and what he says before he turns back
const NOT_YET := [[Vector2(610, -970), 150.0, "The light came from up there. It's sheer rock. Not without a rope."],
	[Vector2(-240, -1270), 260.0, "Too far. I'd never be back before dark."],
	[Vector2(-750, -760), 260.0, "Too far. I'd never be back before dark."]]
const NEEDED := ["map", "scarf"]

const TakeScarf := preload("res://scripts/take_scarf.gd")
var d: Node # day_one.gd
var w: Node3D
var camp: Node3D
var men: Array[Node3D] = []
var seen := {} # what he has looked at in the camp, and what he has said on the way
var falls := 0 # how often he has gone through the ice today
var hole := Vector3.ZERO
var drowned := false
var walked := 0.0 # seconds on the ice since he noticed that nothing lives in it
const SHORE := Vector2(-58, -212) # where he comes out of the woods, on the way there
const BEACH := Vector2(233, -815) # and below the camp, on the way back
var safe := Vector3.ZERO # where he last stood before a place he does not go to yet

func _init(day: Node) -> void:
	d = day
	w = d.world

func _ready() -> void:
	w.lake.broke.connect(_fall)

## Puts up the camp. Only once he has left: from the wreck it would be seen too early.
func begin() -> void:
	if camp:
		return
	camp = preload("res://scripts/camp.gd").new(w)
	add_child(camp)
	w.lake.on = true
	d.player.white = w.lake.white_ahead
	d.player.get_ready_to_slide()
	d.cold.ashes = camp.spot(camp.ASHES)
	if d.bed:
		d.bed.visible = false # Tomas has hidden everything of Wren's: he heard them coming

func keep() -> Dictionary:
	return {"seen": seen, "falls": falls, "hole": hole, "walked": walked, "race": d.race.keep()}

func resume(s: Dictionary) -> void:
	seen = s.get("seen", {})
	falls = s.get("falls", 0)
	hole = s.get("hole", Vector3.ZERO)
	walked = s.get("walked", 0.0)
	if d.step < d.ICE:
		return
	begin()
	w.lake.hole(hole, falls > 0)
	camp.scarf.visible = not seen.has("scarf")
	if seen.has("scarf"):
		camp.tip_over()
	d.race.resume(s.get("race", {}))

func goal() -> Variant:
	match d.step:
		d.FED:
			return d.tomas.global_position
		d.ICE:
			return Vector3(w.CAVE.x, 0, w.CAVE.y) # the light he saw
		d.TENT:
			return camp.tent.position
		d.GLASSES:
			return camp.glasses.position
	return d.race.goal()

func things() -> Array[Dictionary]:
	var at := func(where: Callable) -> Callable: return func() -> Vector3: return where.call() if camp else Vector3(0, -9999, 0)
	var look := func(what: String, words: String) -> Callable: return func() -> String: return words if d.step >= d.TENT and not seen.has(what) else ""
	return [
		{"at": at.call(func() -> Vector3: return camp.spot(camp.ASHES, 0.15)), "label": look.call("ashes", "Feel the ashes"), "act": _ashes},
		{"at": at.call(func() -> Vector3: return camp.beds[0]), "reach": 3.4, "label": look.call("beds", "Look at the beds"), "act": _beds},
		{"at": at.call(func() -> Vector3: return camp.beds[1]), "reach": 3.4, "label": look.call("beds", "Look at the beds"), "act": _beds},
		{"at": at.call(func() -> Vector3: return camp.cards_at), "label": look.call("cards", "Look at the cards"), "act": _cards},
		{"at": at.call(func() -> Vector3: return camp.spot(camp.BOXES + Vector2(0.12, 0.15), 0.15)), "label": look.call("ammo", "Look in the boxes"), "act": _ammo},
		{"at": at.call(func() -> Vector3: return camp.paper.position), "label": look.call("map", "Look at the map"), "act": _map},
		{"at": at.call(func() -> Vector3: return camp.spot(camp.HIDDEN + Vector2(-0.12, 0.3), 0.15)), "label": look.call("scarf", "Move the crate"), "act": _scarf},
		{"at": at.call(func() -> Vector3: return camp.glasses.position), "label": func() -> String: return "Look through the binoculars" if d.step >= d.TENT and d.step <= d.GLASSES else "", "act": _glasses}]

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

## Wren says that he is going. Tomas begs him not to, and gives in.
func leave() -> void:
	await d._sit(func() -> void:
		w.evening.midday(MIDDAY)
		w.fire.fuel = maxf(w.fire.fuel, 6.0)
		if w.fire.heat <= 0.0:
			w.fire.kindle())
	var face: Vector3 = d.tomas.global_position + Vector3.UP * 0.74
	var wide: float = d.player.cam.fov
	await _pause(0.8)
	d.say("Wren", "That light last night. I'm going to find it.")
	await d._said()
	d.tomas.feel(d.tomas.SHOCKED)
	d._turn(face, 1.6, 36.0)
	d.say("Tomas", "No. Wren, no. They told us to stay with the wreck.")
	d.say("Wren", "Somebody's over there. It could be her.")
	d.say("Tomas", "You don't know who it is. Please. Don't go over there.")
	await d._said()
	await _pause(1.4)
	d.say("Wren", "I have to know.")
	await d._said()
	d.tomas.feel(d.tomas.WORN)
	d.tomas.gaze = d.tomas.fire
	await _pause(2.2)
	d.tomas.gaze = Vector3.ZERO
	d.say("Tomas", "...Cliffs one way, gorge the other. It's the ice or nothing.")
	d.say("Tomas", "Stay off the dark ice.")
	await d._said()
	d.say("Wren", "I'll be back before dark.")
	await d._said()
	await to_ice(SHORE, Vector3(-40, 2, -420), begin, wide)
	d._go(d.ICE)

## The walk through the woods to the ice is skipped (the user, 2026-12-24: the trek took far too long)
func to_ice(at: Vector2, look: Vector3, change := Callable(), fov := 0.0) -> void:
	await d.hud.fade(1.0, 0.9)
	if change:
		change.call()
	var p: CharacterBody3D = d.player
	p.position = w.at(at.x, at.y, 0.05)
	p.velocity = Vector3.ZERO
	safe = p.position
	w.wood.aside = false
	d._turn(look, 0.05, fov)
	await _pause(0.9) # the trees round him are put up
	await d.hud.fade(0.0, 1.2)
	d._rise()

## He learns to slide as soon as he stands on the ice: the key stays on screen until he has done it (the user, 2026-12-25)
func _teach_slide(out: bool) -> void:
	if d.player.slid > 6.0:
		seen["slid"] = true
	d.hint = "Hold %s   Slide on white ice" % d.Settings.key_name("slide") if out and not seen.has("slid") else ""

## The view zooms in on this for a moment, and back
func _glance(at: Vector3, fov: float, words: Array) -> void:
	d.busy = true
	d.player.held = true
	d.hud.cutscene(true)
	var wide: float = d.player.cam.fov
	await d._turn(at, 2.0, fov)
	for line: String in words:
		d.say("Wren", line)
	await d._said()
	await _pause(0.8)
	await d._turn(at, 1.0, wide)
	d._rise()

func _here() -> Vector2:
	return Vector2(d.player.position.x, d.player.position.z)

func _process(dt: float) -> void:
	if d.busy or not camp or d.over or d.step >= d.DAWN: # on Day 3 over_ice.gd does it
		return
	var p: CharacterBody3D = d.player
	var out: bool = w.lake.is_ice(p.position)
	var far := _here().distance_to(camp.CAMP)
	if out and not seen.has("ice"):
		seen["ice"] = true
		d.say("Wren", "Smooth as glass. Ines and I used to slide on ice like this.")
		d.say("Wren", "White ice holds. Dark ice doesn't. Easy.")
	_teach_slide(out)
	if w.lake.strain > 0.3 and not seen.has("thin"):
		seen["thin"] = true
		d._shout("Wren", "Too thin. Slowly. Back to the white.")
	if out and p.position.z < HALFWAY and not seen.has("fish"):
		seen["fish"] = true
		d.say("Wren", "No fish down there. Not one.")
		d.say("Wren", "No birds, either.")
	if seen.has("fish"):
		walked += dt
	if d.step == d.ICE and not d.lines and not d.speaking and w.lake.strain < 0.1 and (far < SEES and walked > 7.0 and out or far < 150.0):
		d.step = d.TENT # at once, so that it is only seen once
		await _glance(camp.tent.position + Vector3.UP, 3.4, ["Is that... a tent?"])
		d._go(d.TENT)
	elif d.step == d.TENT and far < ARRIVED:
		d.say("Wren", "Hello?")
		d._go(d.CAMP)
	elif d.step == d.CAMP and NEEDED.all(func(n: String) -> bool: return seen.has(n)) and not d.lines and not d.speaking:
		d.say("Wren", "What were they watching from up here?")
		d._go(d.GLASSES)
	_not_yet(p)

func _not_yet(p: CharacterBody3D) -> void:
	for n: Array in NOT_YET:
		if _here().distance_to(n[0]) < n[1]:
			d.turn_back(n[2], safe, Vector3(camp.tent.position))
			return
	if p.is_on_floor() and NOT_YET.all(func(n: Array) -> bool: return _here().distance_to(n[0]) > n[1] + 6.0):
		safe = p.position

# ---------- the camp

func _ashes() -> void:
	seen["ashes"] = true
	d.say("Wren", "Still warm. They were here this morning.")

func _beds() -> void:
	seen["beds"] = true
	d.say("Wren", "Two beds.")

func _cards() -> void:
	seen["cards"] = true
	d.say("Wren", "They stopped in the middle of a game.")

func _ammo() -> void:
	seen["ammo"] = true
	w.sound.play("box", camp.ammo[0].position)
	d.say("Wren", "Ammunition. All empty.")
	d.say("Wren", "Rescuers don't carry this.")

## He bends over their map. The circle is the meadow, where they were to meet Tomas. He takes it for the crash.
func _map() -> void:
	seen["map"] = true
	d.busy = true
	d.player.held = true
	d.hud.cutscene(true)
	var wide: float = d.player.cam.fov
	var sheet: Node3D = camp.paper
	w.sound.play("paper", sheet.position)
	await _over(sheet.position, 0.62, sheet.global_basis.z)
	d.say("Wren", "That's the lake. This whole valley.")
	await d._said()
	var ring: Vector3 = sheet.global_transform * camp.on_paper(w.MEADOW)
	await d._turn(ring, 2.0, 22.0)
	d.say("Wren", "And that's us. That's where we came down.")
	await d._said()
	await d._turn(sheet.global_transform * (camp.on_paper(w.MEADOW) + Vector3(-0.045, 0, 0.036)), 1.2, 16.0)
	d.say("Wren", "Thursday, four o'clock.")
	await d._said()
	await _pause(1.0)
	d.say("Wren", "...They drew this before we crashed.")
	await d._said()
	await d._turn(sheet.global_transform * camp.on_paper(Vector2(150, -540)), 1.8, 24.0)
	d.say("Wren", "Flags. That's how they cross the ice.")
	await d._said()
	d.places.found["flags"] = true
	await d._turn(sheet.position, 0.9, wide)
	d._rise()
	d.hud.aim("The flags are on your map")

## Steps up to something and looks down on it, from the side that `from` points to
func _over(at: Vector3, back: float, from: Vector3, seconds := 1.4) -> void:
	var by := at + (from * Vector3(1, 0, 1)).normalized() * back
	by = w.at(by.x, by.z, 0.03)
	var to: Vector3 = at - (by + Vector3.UP * d.player.cam.position.y)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(d.player, "position", by, seconds)
	t.tween_property(d.player, "rotation:y", d.player.rotation.y + angle_difference(d.player.rotation.y, atan2(-to.x, -to.z)), seconds)
	t.tween_property(d.player.cam, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), seconds)
	await t.finished

## The one bright red thing in the valley. The player knows it from the photo. All in one movement, and never dark: he tips
## the crate over, takes hold of it and lifts it (take_scarf.gd).
func _scarf() -> void:
	seen["scarf"] = true
	var wide: float = d.player.cam.fov
	var hands: Node3D = TakeScarf.new(camp.lid, camp.scarf)
	hands.transform = camp.scarf.transform
	camp.add_child(hands)
	var move := func(what: String, to: float, seconds: float) -> Tween:
		var t := hands.create_tween().set_trans(Tween.TRANS_LINEAR) # the hands ease by themselves
		t.tween_property(hands, what, to, seconds)
		return t
	w.sound.play("cloth")
	await d.two._lean(hands.to_global(hands.EYE), hands.to_global(hands.AT), hands.FOV)
	await move.call("push", 1.0, 0.8).finished
	w.sound.play("wood", camp.lid.global_position)
	var over: Tween = hands.create_tween()
	over.tween_property(hands, "tip", hands.LETS_GO, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	over.tween_callback(func() -> void: move.call("push", 0.0, 0.8))
	over.tween_property(hands, "tip", 1.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await over.finished
	w.sound.play("thud", camp.lid.global_position, 2.0)
	w.sound.play("wood", camp.lid.global_position, 2.0)
	camp.tip_over()
	w.sound.hush = 1.0
	await _pause(1.3)
	camp.scarf.awake = true
	await move.call("reach", 1.0, 1.0).finished
	w.sound.play("cloth", Vector3.INF, -3.0)
	await move.call("close", 1.0, 0.45).finished
	await _pause(0.25)
	w.sound.later(0.3, "cloth")
	move.call("lift", 1.0, 2.0)
	await _pause(0.6)
	await d._turn(hands.to_global(hands.SEEN), 1.6)
	await _pause(0.9)
	d.say("Wren", "Ines.")
	await d._said()
	await _pause(1.8)
	d.say("Wren", "She was here.")
	await d._said()
	await _pause(0.8)
	w.sound.play("cloth", Vector3.INF, -2.0)
	await move.call("away", 1.0, 1.1).finished # into his jacket
	camp.scarf.visible = false
	camp.scarf.awake = false
	hands.queue_free()
	w.sound.hush = 0.0
	d.player.lying = 0.0
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(d.player.cam, "fov", wide, 0.9)
	await _pause(0.9)
	d._rise()

## Before he has found the map and the scarf he only sees the lake. Afterwards he sees the men.
func _glasses() -> void:
	if d.step != d.GLASSES:
		seen["glasses"] = true
		d.busy = true
		d.player.held = true
		d.hud.cutscene(true)
		await d.hud.fade(1.0, 0.4)
		var cam := _eyepiece(5.5)
		cam.look_at(Vector3(-40, 2, -300))
		await d.hud.fade(0.0, 0.5)
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(cam, "rotation:y", cam.rotation.y - 0.05, 3.6)
		d.say("Wren", "You can see the whole shore from here.")
		await d._said()
		await _pause(0.6)
		await d.hud.fade(1.0, 0.4)
		_put_down(cam)
		await d.hud.fade(0.0, 0.5)
		d._rise()
		return
	d.busy = true
	d.player.held = true
	d.hud.cutscene(true)
	await d.hud.fade(1.0, 0.5)
	w.evening.afternoon(GOLDEN)
	_send_men()
	var cam := _eyepiece(6.5)
	# first our shore, from where he really stands. Then he turns the focus, and the view is from much nearer the wreck.
	var near := cam.global_position
	cam.global_position = camp.glasses.position
	cam.fov = 5.0
	cam.look_at(near.lerp(cam.global_position, 0.19) * Vector3(1, 0, 1) + Vector3.UP * 4.0)
	await _pause(0.5)
	await d.hud.fade(0.0, 0.7)
	d.say("Wren", "There's our shore...")
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(cam, "rotation:x", cam.rotation.x + 0.045, 3.6)
	await _pause(3.6)
	await d.hud.fade(1.0, 0.25)
	cam.global_position = near
	cam.fov = 6.5
	cam.look_at(d.tomas.global_position + Vector3(0.6, 0.95, 0))
	await d.hud.fade(0.0, 0.5)
	d.say("Wren", "There's the wreck. There's Tomas, he's...")
	await d._said()
	w.sound.hush = 1.0
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(cam, "fov", 2.3, 2.6)
	await _pause(2.4)
	d.say("Wren", "Who are they?")
	await d._said()
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(men[1], "lean", 1.0, 2.2)
	create_tween().tween_callback(func() -> void: d.tomas.gaze = men[1].global_position + Vector3.UP * 1.2).set_delay(0.7)
	await _pause(2.6)
	d.say("Wren", "They've got rifles.")
	await d._said()
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(men[0], "turn", 0.9, 1.8)
	await _pause(2.6)
	d.say("Wren", "Tomas...")
	await _pause(2.2)
	await d.hud.fade(1.0, 0.25)
	await _coming(cam)

## An hour later they leave him, and walk back over the ice, along the flags. Then he has to go.
func _coming(cam: Camera3D) -> void:
	for m in men:
		m.queue_free()
	men.clear()
	d.tomas.gaze = Vector3.ZERO
	d.race.begin()
	var r: Node = d.race
	r.walked = 16.0
	r._walk_men(0.0)
	cam.fov = 2.6
	cam.look_at(d.tomas.global_position + Vector3(0, 0.62, 0))
	await _pause(1.0)
	await d.hud.fade(0.0, 0.5)
	d.say("Wren", "He's moving. He's alive.")
	await d._said()
	await _pause(0.8)
	await d.hud.fade(1.0, 0.25)
	var on: Vector3 = r.men[0].position
	var from: Vector3 = camp.glasses.position
	# half from the side, as he saw them at the wreck, not straight from ahead: there everybody is wide
	cam.global_position = on + (from.lerp(on, 0.78) - on).rotated(Vector3.UP, 0.75)
	cam.global_position.y = 7.0
	cam.fov = 3.0
	cam.look_at(on + Vector3.UP * 0.9)
	await d.hud.fade(0.0, 0.5)
	var end := create_tween()
	end.tween_method(func(_t: float) -> void:
		r._walk_men(get_process_delta_time())
		cam.look_at((r.men[0].position + r.men[1].position) / 2.0 + Vector3.UP * 0.9), 0.0, 1.0, 12.0)
	await _pause(1.2)
	d.say("Wren", "They're leaving. They're coming back here.")
	await d._said()
	d.say("Wren", "Along the flags. I can't go that way.")
	await d._said()
	await _pause(0.8)
	await d.hud.fade(1.0, 0.4)
	end.kill()
	_put_down(cam)
	w.sound.hush = 0.0
	await to_ice(BEACH, Vector3(60, 2, -560))
	d._go(d.RACE)

## The camera at the end of the binoculars: far down the line of sight, so that the near trees are out of the way
func _eyepiece(fov: float) -> Camera3D:
	var cam := Camera3D.new()
	var from: Vector3 = camp.glasses.position
	var to: Vector3 = d.tomas.global_position + Vector3.UP * 1.0
	add_child(cam)
	cam.fov = fov
	cam.near = 1.0
	cam.far = 6000.0
	cam.global_position = from
	if d.step == d.GLASSES: # a little to the side: straight on, rocks and pieces of the wreck are in line with the men
		cam.global_position = to + (from.lerp(to, 0.86) - to).rotated(Vector3.UP, 0.12)
	cam.global_position.y = maxf(cam.global_position.y, w.height(cam.global_position.x, cam.global_position.z) + 1.5)
	if d.step == d.GLASSES:
		cam.global_position.y += 9.0 # and from above, to see the ground they stand on
	cam.make_current()
	d.hud.lenses(true)
	return cam

func _put_down(cam: Camera3D) -> void:
	d.player.cam.make_current()
	d.hud.lenses(false)
	cam.queue_free()

## One keeps watch with his rifle ready, the other is close beside Tomas and bends down to him
func _send_men() -> void:
	var t: Skeleton3D = d.tomas.skel
	var shoulder: Vector3 = t.global_transform * t.get_bone_global_pose(t.find_bone("upperarm01.L")).origin
	for i in 2:
		var m: Node3D = Men.new(i)
		m.world = w
		var p: Vector2 = [Vector2(3.0, 2.15), Vector2(1.06, 0.62)][i]
		m.position = w.at(p.x, p.y, 0.0)
		var to: Vector3 = d.tomas.global_position - m.position
		m.rotation.y = atan2(to.x, to.z)
		if i == 1:
			m.touch = shoulder + Vector3(0.015, 0.082, 0.0)
		w.add_child(m)
		men.append(m)

# ---------- the ice breaks

func _fall() -> void:
	if d.busy or d.over:
		return
	falls += 1
	d.busy = true
	d.player.held = true
	d.hud.cutscene(true)
	w.wood.aside = true
	d.lines.clear()
	d.line_left = 0.0
	var p: CharacterBody3D = d.player
	hole = p.position
	w.lake.crack(hole, 1.0)
	w.lake.hole(hole)
	w.sound.play("ice_break")
	w.sound.hush = 1.0
	p.set_physics_process(false) # he goes down through the ice, and nothing else moves him
	p.velocity = Vector3.ZERO
	p.rolling = 0.0
	var eyes: float = p.cam.position.y
	var down := create_tween().set_parallel()
	down.tween_property(p.cam, "position:y", -0.9, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.12)
	down.tween_property(p.cam, "rotation:x", 0.75, 0.9).set_delay(0.12)
	await _pause(0.60)
	d.hud.water(1.0, 0.12)
	w.sound.play("under")
	await down.finished
	if falls > 1:
		await _pause(2.6)
		drowned = true
		d.cold.health = 0.0
		d.hud.black.modulate.a = 1.0
		_up(p, eyes)
		d.busy = false
		d._die()
		return
	await _pause(2.0)
	await d.hud.fade(1.0, 0.5)
	# he comes up, breaks the edge with his arms until it holds, and crawls to the white ice
	w.sound.play("climb")
	d.hud.water(0.0, 0.1)
	var on: Vector3 = w.lake.white_near(hole)
	d.cold.soak(SOAKED)
	await _pause(3.0)
	p.position = on
	_up(p, 0.32)
	p._crouch(true)
	p.lying = 0.32
	w.lake.crack(hole, 0.0)
	d._turn(hole + Vector3.UP * 0.1, 0.05)
	await d.hud.fade(0.0, 1.2)
	d.say("Wren", "...Out. I'm out.")
	await d._said()
	var back: bool = d.step >= d.RACE
	var to: Vector3 = w.fire.position if back else camp.tent.position
	d._turn(on + ((to - on) * Vector3(1, 0, 1)).normalized() * 10.0 + Vector3.UP * 0.8, 2.2)
	p.lying = 0.0
	w.sound.play("cloth", Vector3.INF, 5.0)
	d.say("Wren", "Soaked. I have to keep moving." if d.step >= d.DAWN else "Soaked. I'll freeze if I stop. The fire." if back else "Soaked. I'll freeze if I stop. Tomas's fire, or the tent.")
	await d._said()
	w.sound.hush = 0.0
	d._rise()

func _up(p: CharacterBody3D, eyes: float) -> void:
	p.eyes = eyes
	p.cam.position.y = eyes
	p.cam.rotation.x = 0.0
	p.set_physics_process(true)
