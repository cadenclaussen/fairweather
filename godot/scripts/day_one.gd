extends Node
## Day 1 as far as it is built (docs/story.md): find Tomas, fetch the medical kit from the tail, treat him,
## gather wood, light a fire, keep it going through the cold (scripts/cold.gd), find the cut fuel line, call for help,
## and share the last ration bar.
## `step` is where the story is. `things` holds everything the player can use with E.

enum {FIND_TOMAS, FIND_KIT, BRING_KIT, GATHER, LIGHT, WARM, FUEL, TELL, RADIO, HUNGRY, FETCH, SHARE, NIGHT}
const GOALS := ["Find Tomas", "Find the medical kit in the tail, uphill", "Take the kit back to Tomas", "Gather fallen branches under the trees", "Light a fire in the ring of stones", "Keep the fire going", "Look for fuel where the tail tore off", "Tell Tomas about the fuel line", "Sit with Tomas and try the radio", "Keep the fire going", "Find the ration bar in the cabin", "Share the ration bar with Tomas by the fire", "Keep the fire going"]
const KIT := Vector2(-6.6, 31.6) # on the slope just below the torn tail
const LAKE := Vector3(36, 14, -640) # what the view turns to when the kit is taken
const REACH := 3.0
const REST := 12.0 # seconds by the lit fire before Tomas thinks of fuel, and after the call before he thinks of food
const MEAL := 0.4 # how much health half a ration bar gives back
const SEAT := Vector2(3.1, 1.25) # where Wren sits in the scenes, between Tomas and the fire

var world: Node3D
var hud: CanvasLayer
var player: CharacterBody3D
var tomas: Node3D
var kit: Node3D
var ration: Node3D
var radio: Node3D
var rested := 0.0 # seconds they have sat by the fire
var step := FIND_TOMAS
var things: Array[Dictionary] = []
var focus := {}
var lines: Array = []
var line_left := 0.0
var speaking := false
var cold: Node
var warned := 0 # 1 once Tomas has said that the fire is low, 2 once it is out
var saying: Array = [] # the line being said now
var shouts := 0
var shout_wait := 0.0 # seconds before Tomas shouts about the fire again
var over := false # Wren has died
var busy := false # while something is being done, nothing can be used

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	player = world.player
	tomas = world.tomas
	kit = world.kit
	tomas.set_treated(false)
	ration = preload("res://scripts/ration.gd").new(world)
	add_child(ration)
	world.fire.clear()
	world.evening.hold = world.evening.GOLD # the sun waits until he is treated
	# where it is, what E does (nothing if empty), and what happens
	things = [
		{"at": func() -> Vector3: return tomas.global_position + Vector3.UP * 0.9, "label": _tomas_label, "act": _use_tomas},
		{"at": func() -> Vector3: return kit.global_position + Vector3.UP * 0.1, "label": func() -> String: return "Take the medical kit" if kit.visible and step <= FIND_KIT else "", "act": _take_kit},
		{"at": func() -> Vector3: return world.fire.global_position + Vector3.UP * 0.3, "reach": 3.8, "label": func() -> String: return _fire_label(), "act": _use_fire},
		{"at": func() -> Vector3: return ration.bar.global_position, "label": func() -> String: return "Take the ration bar" if ration.bar.visible else "", "act": _take_ration},
		{"at": world.wreck.line.cut, "label": func() -> String: return "Look for fuel" if step == FUEL else "", "act": _find_cut}]
	for b: MeshInstance3D in world.wood.lying:
		things.append({"at": world.wood.where.bind(b), "label": func() -> String: return "Pick up the branch" if b.visible and (step == GATHER or step >= WARM and world.wood.carried < world.wood.FULL) else "", "act": _take_branch.bind(b)})
	hud.ice_mat.set_shader_parameter("noise_t", world.noise_tex)
	cold = preload("res://scripts/cold.gd").new(world, hud)
	cold.say = say
	add_child(cold)
	hud.black.modulate.a = 1.0
	hud.fade(0.0, 4.0)
	say("Wren", "...Tomas?")
	hud.aim(GOALS[step])

func say(who: String, what: String) -> void:
	lines.append([who, what])

## Says this at once. A line it cuts off is said again afterwards.
func _shout(who: String, what: String) -> void:
	if speaking:
		lines.push_front(saying)
	speaking = false
	line_left = 0.0
	lines.push_front([who, what])

## Tomas shouts when Wren steps into the fire, and again if he stays in it or comes back
func _burns(dt: float) -> void:
	shout_wait -= dt
	if cold.burning <= 0.0 or shout_wait > 0.0:
		return
	shout_wait = 3.5
	_shout("Tomas", ["Wren! Get out of the fire!", "Wren! What are you doing?!", "Get away from there!"][shouts % 3])
	shouts += 1

func _go(to: int) -> void:
	step = to
	if GOALS[step]:
		hud.aim(GOALS[step])

func _tomas_label() -> String:
	if lines or speaking:
		return "" # let them finish
	if step == SHARE and world.fire.heat > 0.12:
		return "Share the ration bar"
	return {FIND_TOMAS: "Check on Tomas", BRING_KIT: "Bandage his leg", TELL: "Tell him about the fuel line", RADIO: "Try the radio"}.get(step, "Talk to Tomas")

func _use_tomas() -> void:
	match step:
		FIND_TOMAS:
			say("Tomas", "Wren. You're alive.")
			say("Wren", "Don't move. Let me look at you.")
			say("Tomas", "It's my leg. It's broken.")
			if not kit.visible:
				say("Wren", "I found the medical kit.")
				_go(BRING_KIT)
				return
			say("Tomas", "There's a medical kit in the tail. It tore off uphill, behind us.")
			say("Wren", "Stay with me. I'll find it.")
			_go(FIND_KIT)
		FIND_KIT:
			say("Tomas", "The tail's uphill, behind us. It's yellow. You can't miss it.")
		BRING_KIT:
			_treat()
		GATHER:
			say("Tomas", "Dry branches. Look under the trees. %s should do it." % ["Five", "Four more", "Three more", "Two more", "One more"][world.wood.carried])
		LIGHT:
			say("Tomas", "That's plenty. Put it in the stones.")
		_:
			if step == TELL:
				_tell()
			elif world.fire.heat <= 0.0:
				say("Tomas", "Wren... the fire. I'm freezing.")
			elif world.fire.fuel < 1.5 and step != SHARE and step != RADIO:
				say("Tomas", "It's burning down. We need more wood.")
			elif step == SHARE:
				_share()
			elif step == RADIO:
				_call()
			elif step == FUEL:
				say("Tomas", "The fuel line. Behind the engine, where the tail tore off.")
			elif step == FETCH:
				say("Tomas", "The ration bar. It'll be on the cabin floor somewhere.")
			else:
				say("Tomas", "I'm all right. Sit. Get warm.")

func _take_kit() -> void:
	var met := step == FIND_KIT
	kit.visible = false
	await _see_lake()
	if met:
		_go(BRING_KIT)
	else:
		say("Wren", "Tomas must be hurt. Where is he?") # found before Tomas was

## A short cutscene: the view turns to the lake, Wren speaks, and the player goes on from there
func _see_lake() -> void:
	busy = true
	player.held = true
	hud.cutscene(true)
	var cam: Camera3D = player.cam
	var to: Vector3 = LAKE - cam.global_position
	var yaw := player.rotation.y + angle_difference(player.rotation.y, atan2(-to.x, -to.z))
	var wide := cam.fov
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(player, "rotation:y", yaw, 1.8)
	t.tween_property(cam, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), 1.8)
	t.tween_property(cam, "fov", 40.0, 3.2)
	await get_tree().create_timer(2.0).timeout
	say("Wren", "There's the lake. She's out there somewhere.")
	while lines or speaking:
		await get_tree().process_frame
	hud.cutscene(false)
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(cam, "fov", wide, 0.8).finished
	player.held = false
	busy = false

func _treat() -> void:
	busy = true
	player.held = true
	say("Wren", "I'll cut this for bandages. Hold still.")
	await hud.fade(1.0, 1.4)
	tomas.set_treated(true)
	kit.global_transform = Transform3D(Basis(Vector3.UP, 0.6), world.at(2.9, 1.9))
	kit.visible = true
	await get_tree().create_timer(2.2).timeout
	await hud.fade(0.0, 1.8)
	player.held = false
	busy = false
	_go(GATHER)
	say("Tomas", "Ow. Where did you learn that?")
	say("Wren", "I didn't.")
	say("Tomas", "...Sun's going down. It's going to get cold.")
	say("Tomas", "We need a fire, Wren. There'll be dry branches under the trees.")
	world.evening.hold = world.evening.SUNSET # and waits there until the fire is lit

func _take_branch(b: MeshInstance3D) -> void:
	world.wood.take(b)
	if step >= WARM:
		if world.wood.carried == world.wood.FULL:
			hud.aim("Take the wood back to the fire")
		return
	var left: int = world.wood.FULL - world.wood.carried
	if left > 0:
		hud.aim("%d more" % left)
		return
	say("Wren", "That's enough.")
	_go(LIGHT)

func _fire_label() -> String:
	if step == LIGHT:
		return "Light the fire"
	if step < WARM or world.wood.carried == 0:
		return ""
	if world.fire.heat <= 0.0:
		return "Light the fire"
	return "Put wood on the fire" if world.fire.fuel <= world.fire.MOST - 1.0 else ""

func _use_fire() -> void:
	if world.fire.heat <= 0.0:
		_light_fire()
		return
	busy = true
	while world.wood.carried > 0 and world.fire.fuel <= world.fire.MOST - 1.0:
		world.wood.carry(world.wood.carried - 1)
		world.wood.dip = 0.12
		world.fire.feed()
		await get_tree().create_timer(0.28).timeout
	busy = false

## Tomas watches the fire while Wren is near enough to hear him
func _watch_fire() -> void:
	var fire: Node3D = world.fire
	if step < WARM or fire.catching or busy:
		return
	var state := 2 if fire.heat <= 0.0 else (1 if fire.fuel < 1.0 else 0)
	if state > warned and not lines and not speaking and player.position.distance_to(fire.position) < 30.0:
		say("Tomas", ["", "Wren! The fire's getting low!", "Wren! The fire's gone out!"][state])
		warned = state
	elif state < warned:
		warned = state

## Once they have sat by the fire for a while, Tomas thinks of the fuel, and later of food
func _rest(dt: float) -> void:
	if not step in [WARM, HUNGRY] or busy or lines or speaking or world.fire.heat < 0.5 or player.position.distance_to(tomas.position) > 9.0:
		return
	rested += dt
	if rested < REST:
		return
	rested = 0.0
	if step == WARM:
		say("Tomas", "There might be fuel left in the line. A little of that and wet wood would burn.")
		say("Tomas", "Look behind the engine, where the tail tore off.")
		_go(FUEL)
		return
	say("Tomas", "When did you last eat?")
	say("Wren", "Before we took off.")
	if ration.bar.visible:
		say("Tomas", "There was a ration bar in the cabin. See if it's still there.")
		_go(FETCH)
	else:
		say("Wren", "I found a ration bar in the cabin.") # he took it before
		_go(SHARE)

## He kneels where the tail tore off, and finds that the hose was cut
func _find_cut() -> void:
	busy = true
	player.held = true
	hud.cutscene(true)
	world.wood.aside = true
	player._crouch(true) # he stands up by himself afterwards
	var line: Node3D = world.wreck.line
	var end: Vector3 = line.cut()
	var by: Vector3 = end + (line.way() * Vector3(1, 0, 1)).normalized() * 0.80
	by = world.at(by.x, by.z, 0.03)
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(player, "position", by, 1.3)
	var wide: float = player.cam.fov
	var to: Vector3 = end - (by + Vector3.UP * 1.01) # from where his eyes will be
	var turn := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	turn.tween_property(player, "rotation:y", player.rotation.y + angle_difference(player.rotation.y, atan2(-to.x, -to.z)), 1.3)
	turn.tween_property(player.cam, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), 1.3)
	await turn.finished
	say("Wren", "Nothing left in it.")
	await _said()
	await _turn(end, 1.8, 24.0)
	say("Wren", "Wait. Everything else is torn.")
	say("Wren", "This is cut. Clean through.")
	await _said()
	await _turn(end, 0.9, wide)
	_rise()
	_go(TELL)

func _tell() -> void:
	say("Wren", "The fuel line's been cut.")
	say("Tomas", "Torn, you mean.")
	say("Wren", "Cut. With a blade.")
	busy = true
	player.held = true
	hud.cutscene(true)
	await _said()
	var face: Vector3 = tomas.global_position + Vector3.UP * 0.74
	var wide: float = player.cam.fov
	_turn(face, 1.4, 30.0)
	tomas.feel(tomas.SHOCKED)
	await get_tree().create_timer(1.4).timeout
	say("Tomas", "...No. No, I checked her myself.")
	say("Wren", "Who would do that?")
	await _said()
	tomas.gaze = tomas.fire # he cannot look at him
	await get_tree().create_timer(1.2).timeout
	say("Tomas", "I don't know.")
	await _said()
	tomas.feel(tomas.WORN)
	tomas.gaze = Vector3.ZERO
	await _turn(face, 1.0, wide)
	_rise()
	say("Tomas", "I've got a radio in my coat. It's been static all day. Sit down, we'll try again.")
	_go(RADIO)

## Tomas calls for help. He knows the kind voice that answers: it is the man who paid him (docs/story.md).
func _call() -> void:
	await _sit(func() -> void:
		radio = preload("res://scripts/hand_radio.gd").new()
		add_child(radio)
		radio.position = world.at(2.42, 0.98, 0.0)
		radio.rotation = Vector3(-0.12, atan2(SEAT.x - 2.42, SEAT.y - 0.98), 0.04))
	var face: Vector3 = tomas.global_position + Vector3.UP * 0.74
	var set_at: Vector3 = radio.global_position + Vector3.UP * 0.13
	var wide: float = player.cam.fov
	tomas.gaze = set_at
	await get_tree().create_timer(0.8).timeout
	say("Tomas", "Mayday, mayday. Helicopter down in the valley. Can anyone hear me?")
	await _said()
	_turn(set_at, 1.6, 20.0)
	await get_tree().create_timer(2.4).timeout
	say("Radio", "...hear you. We hear you. Thank God.")
	say("Radio", "Are you hurt?")
	await get_tree().create_timer(3.4).timeout
	tomas.feel(tomas.SHOCKED) # he knows that voice
	await _turn(face, 1.6, 34.0)
	await _said()
	await get_tree().create_timer(1.0).timeout
	say("Tomas", "...My leg's broken.")
	await _said()
	tomas.feel(tomas.WORN)
	say("Radio", "There's a storm over the pass. Nobody can fly through it.")
	say("Radio", "It'll be five days. Stay warm. Stay with the wreck.")
	say("Radio", "We'll come for you. I promise.")
	say("Radio", "Are there any other survivors?")
	await _said()
	tomas.gaze = player.cam.global_position # he looks at Wren
	_turn(face, 3.0, 26.0)
	await get_tree().create_timer(3.4).timeout
	say("Tomas", "No.")
	await _said()
	say("Radio", "Understood. Five days.")
	await _said()
	world.evening.hold = world.evening.NIGHT
	await _turn(face, 1.6, wide)
	say("Wren", "Why did you say no?")
	say("Tomas", "You're not on my list, remember? I'd lose my license.")
	await _said()
	tomas.gaze = tomas.fire
	say("Wren", "We just crashed, Tomas.")
	await _said()
	await get_tree().create_timer(1.6).timeout
	tomas.gaze = Vector3.ZERO
	_rise()
	_go(HUNGRY)

func _take_ration() -> void:
	ration.bar.visible = false
	say("Wren", "One ration bar. That's all there is.")
	if step == FETCH:
		_go(SHARE)

func _said() -> void:
	while lines or speaking:
		await get_tree().process_frame

## The screen goes dark for a moment, and he is sitting by the fire with Tomas. `change` is done in the dark.
func _sit(change := Callable()) -> void:
	busy = true
	player.held = true
	hud.cutscene(true)
	await hud.fade(1.0, 0.7)
	world.wood.aside = true
	player.position = world.at(SEAT.x, SEAT.y, 0.03)
	player.velocity = Vector3.ZERO
	player._crouch(true) # he stands up by himself afterwards
	if change:
		change.call()
	await get_tree().create_timer(0.6).timeout
	await _turn(tomas.global_position + Vector3.UP * 0.68, 0.05)
	hud.fade(0.0, 0.9)

## The scene is over, and the player goes on
func _rise() -> void:
	hud.cutscene(false)
	world.wood.aside = false
	player.held = false
	busy = false

## Turns the view to look at this, and zooms in or out if `fov` is given
func _turn(at: Vector3, seconds: float, fov := 0.0) -> void:
	var to: Vector3 = at - player.cam.global_position
	var yaw := player.rotation.y + angle_difference(player.rotation.y, atan2(-to.x, -to.z))
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(player, "rotation:y", yaw, seconds)
	t.tween_property(player.cam, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), seconds)
	if fov:
		t.tween_property(player.cam, "fov", fov, seconds)
	await t.finished

## They share the last ration bar: he sits down, breaks it, gives Tomas half and eats the other half looking into the fire
func _share() -> void:
	await _sit(func() -> void: ration.hold(ration.WHOLE))
	var face: Vector3 = tomas.global_position + Vector3.UP * 0.68
	var flames: Vector3 = world.fire.global_position + Vector3.UP * 0.25
	await get_tree().create_timer(1.2).timeout
	say("Wren", "Here. Half each.")
	await get_tree().create_timer(0.6).timeout
	await ration.lower()
	ration.hold(ration.HALF)
	await ration.offer()
	await _said()
	say("Tomas", "You did all the work. Take the bigger half.")
	await _said()
	say("Wren", "They're the same.")
	ration.lower()
	await _turn(flames, 1.8) # he takes it while the view is on the fire
	ration.give(tomas)
	await _said()
	ration.hold(ration.HALF)
	await get_tree().create_timer(1.6).timeout
	await ration.bite()
	await get_tree().create_timer(0.9).timeout
	await ration.bite()
	await _turn(face, 1.6)
	say("Tomas", "That's the last of the food.")
	say("Wren", "What about tomorrow?")
	say("Tomas", "Tomorrow I'll teach you to set a snare.")
	await _said()
	_rise()
	cold.food += MEAL # the health bar is back on screen, so he sees it rise
	_go(NIGHT)

## He dies of cold, or in the fire, and Day 1 starts again (docs/story.md)
func _die() -> void:
	busy = true
	over = true
	player.held = true
	lines.clear()
	line_left = 0.0
	if not cold.burnt:
		say("Wren", "Ines...")
	await hud.fade(1.0, 1.5 if cold.burnt else 5.0)
	hud.aim("You burned to death" if cold.burnt else "The cold took you")
	await get_tree().create_timer(5.0).timeout
	if get_tree().current_scene == world:
		get_tree().reload_current_scene()

## He kneels by the stones, puts the wood in and lights it, and gets up once it has caught
func _light_fire() -> void:
	busy = true
	player.held = true
	hud.cutscene(true)
	player._crouch(true) # he stands up by himself afterwards
	var fire: Node3D = world.fire
	var cam: Camera3D = player.cam
	var away := Vector2(player.position.x - fire.position.x, player.position.z - fire.position.z)
	var beside := fire.position + Vector3(away.x, 0.0, away.y).normalized() * 1.45
	beside.y = world.height(beside.x, beside.z) + 0.03
	var eye := beside + Vector3.UP * 1.0
	var to := fire.position + Vector3.UP * 0.38 - eye
	var yaw := player.rotation.y + angle_difference(player.rotation.y, atan2(-to.x, -to.z))
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(player, "position", beside, 1.3)
	t.tween_property(player, "rotation:y", yaw, 1.3)
	t.tween_property(cam, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), 1.3)
	await t.finished
	var n: int = world.wood.carried
	for i in n:
		world.wood.carry(n - 1 - i)
		fire.lay(i + 1)
		await get_tree().create_timer(0.32).timeout
	say("Wren", "Come on. Catch.")
	await get_tree().create_timer(0.8).timeout
	fire.kindle()
	await get_tree().create_timer(6.0).timeout
	hud.cutscene(false)
	player.held = false
	busy = false
	if step >= WARM:
		return # it had gone out
	_go(WARM)
	say("Tomas", "There it is. Come in close.")
	say("Tomas", "It won't last the night on that. Bring more when you're warm.")
	world.evening.hold = world.evening.DUSK # and waits there until they have called for help

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E and focus and not busy:
		focus.act.call()

func _process(dt: float) -> void:
	_burns(dt)
	_speak(dt)
	_watch_fire()
	_rest(dt)
	cold.paused = busy
	if cold.health <= 0.0 and not busy:
		_die()
	focus = {}
	var cam: Camera3D = player.cam
	var best := 0.86 # how near the middle of the view a thing must be
	for t in things if player.rolling <= 0.0 else []: # nothing can be used in the middle of a roll
		var to: Vector3 = t.at.call() - cam.global_position
		var facing := to.normalized().dot(-cam.global_basis.z)
		if to.length() < t.get("reach", REACH) and facing > best and t.label.call():
			best = facing
			focus = t
	hud.ask(focus.label.call() if focus and not busy else "")

func _speak(dt: float) -> void:
	line_left -= dt
	if line_left > 0.0:
		return
	if speaking:
		speaking = false
		hud.says("", "")
		tomas.talking = false
		if radio:
			radio.voice = false
		line_left = 0.35 # a short pause between lines
	elif lines:
		speaking = true
		var l: Array = lines.pop_front()
		saying = l
		hud.says(l[0], l[1])
		tomas.talking = l[0] == "Tomas"
		if radio:
			radio.voice = l[0] == "Radio"
		line_left = 1.5 + l[1].length() * 0.055
