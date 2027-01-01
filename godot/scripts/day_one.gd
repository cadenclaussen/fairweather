extends Node
## Day 1 as far as it is built (docs/story.md): find Tomas, fetch the medical kit from the tail, treat him,
## gather wood, light a fire, keep it going through the cold (scripts/cold.gd), find the cut fuel line, call for help,
## share the last ration bar, see the light across the lake, and sleep until the morning of Day 2, which is scripts/day_two.gd.
## `step` is where the story is. `things` holds everything the player can use with E.

enum {FIND_TOMAS, FIND_KIT, BRING_KIT, GATHER, LIGHT, WARM, FUEL, TELL, RADIO, HUNGRY, FETCH, SHARE, NIGHT, SLEEP, MORNING, WIRE, LEARN, TRACKS, FOLLOW, WAIT, CHECK, COOK, FED, ICE, TENT, CAMP, GLASSES, RACE, HOWL, FIRESIDE, BRUISED, DAY_END, DAWN, SIGNS, STALK, BLOOD, MERCY, FOG_END, OVER_ICE, DOWN, ONWARD, AROUND, STATION, SEARCH, VOICE, TORN, OUTSIDE, THREE_END}
const GOALS := ["Find Tomas", "Find the medical kit in the tail, uphill", "Take the kit back to Tomas", "Gather fallen branches under the trees", "Light a fire in the ring of stones", "Stay by the fire with Tomas", "Look for fuel where the tail tore off", "Tell Tomas about the fuel line", "Sit with Tomas and try the radio", "Stay by the fire with Tomas", "Find the ration bar in the cabin", "Share the ration bar with Tomas by the fire", "Stay by the fire until dark", "Build up the fire, then sleep", "Talk to Tomas", "Pull copper wire from the split cable by the fuel line", "Take the wire back to Tomas", "Look for hare tracks past the tree stump", "Follow the tracks to somewhere narrow", "Go back and wait with Tomas", "Check the snare", "Cook the hare on the fire", "Tell Tomas you're leaving", "Cross the lake, towards the light", "Go to the tent", "Look around the camp", "Look through the binoculars", "Get back to Tomas. Stay away from the flags", "Get back to the fire", "Put wood on the fire", "Talk to Tomas", "Sleep", "Talk to Tomas", "Look for the elk's trail in the frost, below the camp", "Follow the trail", "Follow the blood", "Go to it", "Tell Tomas where you're going", "Follow the flags across the lake", "Get away from the flags and stay low", "Follow the flags", "Get round him without a sound", "Climb to the weather station", "Find out what happened here", "Listen to the radio", "Read her last page", "Go home to Tomas", "The story ends here for now. Day 4 comes next."]
const KIT := Vector2(-6.6, 31.6) # on the slope just below the torn tail
const LAKE := Vector3(36, 14, -640) # what the view turns to when the kit is taken
const REACH := 3.0
const REST := 12.0 # seconds by the lit fire before Tomas thinks of fuel, and after the call before he thinks of food
const MEAL := 0.4 # how much health half a ration bar gives back
const AWAY := 12.0 # seconds he can wander off before Tomas calls him to sit down, when the story waits for him at the fire
const COME := ["Wren? Come and sit by the fire.", "Leave the wood. We've got enough. Come and sit down.", "Wren. Come back to the fire. Get warm."]
const TO_SLEEP := 5.0 # branches on the fire before he can sleep
const BED := Vector2(5.5, 1.35) # where the blanket lies, beside the fire
# how far he can go from the fire on Day 1, in metres: the medical kit is 34 away, and the furthest branches 27
const HOME := 38.0 # he is brought back to where he last was inside this
const CALL := 42.0 # Tomas calls after him
const TURN := 54.0 # he turns round by himself: never an invisible wall (docs/world.md)
const CALLS := ["Wren! Don't go too far!", "Wren! Come back! You'll get lost out there!", "Wren! I can't see you! Come back!"]
const SEAT := Vector2(3.1, 1.25) # where Wren sits in the scenes, between Tomas and the fire

const Settings := preload("res://scripts/settings.gd")
const Save := preload("res://scripts/save.gd")
var world: Node3D
var hud: CanvasLayer
var player: CharacterBody3D
var tomas: Node3D
var kit: Node3D
var ration: Node3D
var radio: Node3D
var bed: Node3D
var snow: GPUParticles3D
var rested := 0.0 # seconds they have sat by the fire
var strayed := 0.0 # and seconds he has been away from it, when he should be there
var asks := 0
var next_goal := "" # the heading for this step. It waits until what explains it has been said (the user, 2026-12-25).
var hint := "" # a key to learn, shown where E's words are until he has used it
var step := FIND_TOMAS
var things: Array[Dictionary] = []
var focus := {}
var lines: Array = []
var line_left := 0.0
var speaking := false
var cold: Node
var two: Node # the morning of Day 2
var crossing: Node # the rest of Day 2: the lake and the camp
var race: Node # and its end: the way back, the wolves and Tomas
var three: Node # the morning of Day 3: the fog and the elk
var border: Node # the edge of the valley
var wild: Node3D # the animals
var killed := "" # what the screen says when he dies of something else than the cold
var places: Node # what the strip and the paper map show
const WARNINGS := ["", "Wren! The fire's getting low!", "Wren! The fire's gone out!"]
const DYING := 0.5 # branches left when he says the first
const QUIET := 45.0 # seconds after wood is put on before he says it again
var quiet := 0.0
var asked := "" # in a scene: what E does now, until it is pressed
var warned := 0 # 1 once Tomas has said that the fire is low, 2 once it is out
var saying: Array = [] # the line being said now
var shouts := 0
var shout_wait := 0.0 # seconds before Tomas shouts about the fire again
var over := false # Wren has died
var safe := Vector3.ZERO # where he last stood inside HOME
var calls := 0
var saved_step := -1
var talked := false # they have said something since the last save
var save_wait := 0.0
var call_wait := 0.0
var knife: Node3D
var opening: Tween # the picture coming up at the start
var busy := false # while something is being done, nothing can be used

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.marks.listen(world)
	player = world.player
	tomas = world.tomas
	kit = world.kit
	tomas.set_treated(false)
	safe = player.position
	two = preload("res://scripts/day_two.gd").new(self)
	add_child(two)
	crossing = preload("res://scripts/crossing.gd").new(self)
	add_child(crossing)
	race = preload("res://scripts/race.gd").new(self)
	add_child(race)
	three = preload("res://scripts/day_three.gd").new(self)
	add_child(three)
	border = preload("res://scripts/border.gd").new(self)
	add_child(border)
	wild = preload("res://scripts/wildlife.gd").new(self)
	world.add_child(wild)
	places = preload("res://scripts/places.gd").new(self)
	add_child(places)
	hud.strip.places = places
	ration = preload("res://scripts/ration.gd").new(world)
	add_child(ration)
	world.fire.clear()
	world.evening.hold = world.evening.GOLD # the sun waits until he is treated
	# where it is, what E does (nothing if empty), and what happens
	things = [
		{"at": func() -> Vector3: return tomas.global_position + Vector3.UP * 0.9, "label": _tomas_label, "act": _use_tomas},
		{"at": func() -> Vector3: return kit.global_position + Vector3.UP * 0.1, "label": func() -> String: return "Take the medical kit" if kit.visible and step <= FIND_KIT else "", "act": _take_kit},
		{"at": func() -> Vector3: return world.fire.global_position + Vector3.UP * 0.3, "reach": 3.8, "label": func() -> String: return _fire_label(), "can": func() -> bool: return not _too_low(), "act": _use_fire},
		{"at": func() -> Vector3: return ration.bar.global_position, "label": func() -> String: return "Take the ration bar" if ration.bar.visible else "", "act": _take_ration},
		{"at": world.wreck.line.cut, "label": func() -> String: return "Look for fuel" if step == FUEL else "", "act": _find_cut},
		{"at": func() -> Vector3: return world.at(BED.x, BED.y, 0.1), "label": _bed_label, "can": func() -> bool: return step == DAY_END or _wood_missing() == 0, "act": _use_bed}]
	things.append_array(two.things())
	things.append_array(crossing.things())
	things.append_array(wild.things())
	things.append_array(three.things())
	for b: MeshInstance3D in world.wood.lying:
		things.append({"at": world.wood.where.bind(b), "label": func() -> String: return "Pick up the branch" if b.visible and (step == GATHER or step >= WARM and world.wood.carried < world.wood.FULL) else "", "act": _take_branch.bind(b)})
	hud.ice_mat.set_shader_parameter("noise_t", world.noise_tex)
	cold = preload("res://scripts/cold.gd").new(world, hud)
	cold.say = say
	add_child(cold)
	knife = preload("res://scripts/knife.gd").new(world)
	knife.click = _slash
	player.cam.add_child(knife)
	cold.shout = _shout
	hud.black.modulate.a = 1.0
	opening = create_tween()
	opening.tween_property(hud.black, "modulate:a", 0.0, 4.0)
	say("Wren", "...Tomas?")
	next_goal = GOALS[step]

## How a new game begins (docs/story.md): he comes round on the ground, hours after the crash, looks up into the golden
## trees, turns his head to the wreck, and gets up. Only menu.gd asks for it, so the checks start on their feet.
func wake() -> void:
	if world.has_method("wakes"): # day_three_start.gd
		world.wakes()
		return
	busy = true
	player.held = true
	opening.kill()
	lines.clear()
	hud.goal_left = 0.0
	hud.cutscene(true)
	player._crouch(true)
	player.lying = 0.24
	player.eyes = 0.24
	var up := func(yaw: float, pitch: float) -> Vector3: return player.position + Vector3(-sin(yaw), tan(pitch), -cos(yaw)) * 20.0
	await _turn(up.call(2.75, 0.98), 0.05)
	await get_tree().create_timer(1.0).timeout # only the wind
	await hud.fade(0.35, 1.7) # his eyes open, fall shut, and open
	await hud.fade(0.95, 0.8)
	await get_tree().create_timer(0.5).timeout
	hud.fade(0.0, 2.0)
	await _turn(up.call(2.4, 0.80), 3.6) # the birch on the slope
	world.sound.play("cloth", Vector3.INF, 2.0)
	await _turn(world.at(0, 0, 1.2), 2.6)
	await get_tree().create_timer(0.8).timeout
	say("Wren", "...Tomas?")
	await _said()
	world.sound.play("cloth", Vector3.INF, 5.0)
	player.lying = 0.0 # up onto his knees, and then his feet
	await get_tree().create_timer(1.5).timeout
	_rise()
	next_goal = GOALS[step]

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

## Saves at each new step and every few seconds, but never in a scene, a roll or a fall
func _keep(dt: float) -> void:
	save_wait -= dt
	if (step != saved_step or talked or save_wait <= 0.0) and can_save():
		if step != saved_step or talked:
			hud.kept_left = 2.5 # not every few seconds, only when something has happened
		saved_step = step
		talked = false
		save_wait = Save.EVERY
		Save.keep(self)

## Saves now if it can: when the game is paused or closed
func keep_now() -> void:
	if can_save():
		Save.keep(self)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		keep_now()

func can_save() -> bool:
	return not three.falling and not three.over.near_men() and not busy and not over and not player.held and player.rolling <= 0.0 and player.is_on_floor() and cold.health > 0.0 and not race.fighting() and not wild.fighting()

func from_fire() -> float:
	return Vector2(player.position.x - world.fire.position.x, player.position.z - world.fire.position.z).length()

## On Day 1 he stays near the camp: Tomas calls after him, and further out he turns back
func _stay_near(dt: float) -> void:
	call_wait -= dt
	if busy or step >= MORNING or player.rolling > 0.0:
		return
	var far := from_fire()
	if far < HOME and player.is_on_floor():
		safe = player.position
	elif far > TURN:
		_turn_back()
	elif far > CALL and call_wait <= 0.0:
		call_wait = 7.0
		if step == FIND_TOMAS:
			_shout("Tomas", "Hello? Is someone there? I'm by the helicopter!")
		else:
			_shout("Tomas", CALLS[calls % CALLS.size()])
			calls += 1

## He stops, looks back towards the fire, and walks back while the screen is dark
func _turn_back() -> void:
	if speaking and saying[0] == "Tomas" and call_wait > 0.0:
		speaking = false # what Tomas called need not be said again
	await turn_back("The helicopter's back there. I should look." if step == FIND_TOMAS else "No. I can't leave him out here.", safe, world.fire.global_position + Vector3.UP)

## The same anywhere: he says this, and walks back `to` a place while the screen is dark, facing `look`
func turn_back(why: String, to: Vector3, look: Vector3) -> void:
	busy = true
	player.held = true
	hud.cutscene(true)
	_shout("Wren", why)
	await _turn(look, 1.8)
	await get_tree().create_timer(1.2).timeout
	await hud.fade(1.0, 1.0)
	player.position = to
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.8).timeout
	await _turn(look, 0.05)
	await hud.fade(0.0, 1.0)
	_rise()

func _go(to: int) -> void:
	step = to
	strayed = 0.0
	next_goal = GOALS[step]

## Shows the heading, once nobody is talking
func _show_goal() -> void:
	if next_goal and not busy and not lines and not speaking:
		hud.aim(next_goal)
		next_goal = ""

func _tomas_label() -> String:
	if lines or speaking:
		return "" # let them finish
	if step == SHARE and world.fire.heat > 0.12:
		return "Share the ration bar"
	if step >= MORNING:
		return two.tomas_label()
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
			elif step >= MORNING:
				two.talk()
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
			elif step == SLEEP:
				say("Tomas", "Put some wood on, and lie down. Nobody's coming tonight.")
			else:
				say("Tomas", "I'm all right. Sit. Get warm.")

func _take_kit() -> void:
	var met := step == FIND_KIT
	kit.visible = false
	world.sound.play("box")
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
	world.sound.later(1.1, "tear")
	world.sound.later(2.3, "tear")
	world.sound.later(3.0, "cloth", Vector3.INF, 4.0)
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

## Left click. He has used his knife on the hare, and from then on it is there (the user, 2026-12-24).
func _slash() -> void:
	if step < COOK and not (step >= MORNING and wild.bear_near()) or busy or over or player.held or player.rolling > 0.0:
		return
	places.found["knife"] = true # he need not be told
	if step == COOK and two.hare_at == "hand":
		await two.belt("On my belt. I need my hand free.")
	if three.near_it(): # the same as E
		three.strike()
		return
	if three.over.stays_hand():
		return
	knife.cut()

func _take_branch(b: MeshInstance3D) -> void:
	knife.stow() # he needs both hands
	if step == COOK:
		await two.belt() # the hare, so that both hands are free
	world.sound.play("branch", world.wood.where(b))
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

## He has a hare to cook and no wood to put on, and the fire is not strong enough
func _too_low() -> bool:
	return step == COOK and world.wood.carried == 0 and not two.can_cook()

func _room() -> bool:
	return world.fire.fuel <= world.fire.MOST - 1.0

func _fire_label() -> String:
	if step >= RACE and step <= FIRESIDE:
		return race.fire_label()
	if _too_low():
		return two.not_yet()
	if step == COOK and two.can_cook() and (world.wood.carried == 0 or not _room()): # the wood in his hands goes on first
		return "Cook the hare"
	if step == LIGHT:
		return "Light the fire"
	if step < WARM or world.wood.carried == 0:
		return ""
	if world.fire.heat <= 0.0:
		return "Light the fire"
	return "Put wood on the fire" if _room() else ""

func _use_fire() -> void:
	if step == FIRESIDE:
		race.feed()
		return
	if _too_low():
		return
	if _fire_label() == "Cook the hare":
		two.cook()
		return
	if world.fire.heat <= 0.0:
		_light_fire()
		return
	busy = true
	_fed()
	while world.wood.carried > 0 and _room():
		world.wood.carry(world.wood.carried - 1)
		world.wood.dip = 0.12
		world.fire.feed()
		_wood_on()
		await get_tree().create_timer(0.28).timeout
	if step == COOK:
		await two.lay_down()
	busy = false

## It lands in the flames, and they flare up
func _wood_on() -> void:
	world.sound.play("wood", world.fire.global_position)
	world.sound.later(0.12, "flare", world.fire.global_position)

## There is new wood on the fire: what Tomas was about to say of it is no longer true
func _fed() -> void:
	quiet = QUIET
	lines = lines.filter(func(l: Array) -> bool: return not l[1] in WARNINGS)
	if speaking and saying[1] in WARNINGS:
		line_left = 0.0

## Tomas watches the fire while Wren is near enough to hear him
func _watch_fire(dt: float) -> void:
	quiet -= dt
	var fire: Node3D = world.fire
	if step < WARM or step == MORNING or step >= RACE and step <= FIRESIDE or fire.catching or busy:
		return
	var state := 2 if fire.heat <= 0.0 else (1 if fire.fuel < DYING and quiet <= 0.0 else 0)
	if state > warned and not lines and not speaking and player.position.distance_to(fire.position) < 30.0:
		say("Tomas", WARNINGS[state])
		warned = state
	elif state < warned:
		warned = state

## Once they have sat by the fire for a while, Tomas thinks of the fuel, and later of food
func _rest(dt: float) -> void:
	if not step in [WARM, HUNGRY, NIGHT] or busy or lines or speaking:
		return
	if player.position.distance_to(tomas.position) > 9.0:
		_call_back(dt)
		return
	strayed = 0.0
	if world.fire.heat < 0.5:
		return
	rested += dt
	world.evening.resting = step == NIGHT # the story is over: only the dark is missing (docs/survival.md)
	if rested < REST:
		return
	if step == NIGHT and (not world.evening.after_dark.visible or _in_the_way(world.evening.after_dark.global_position)):
		if rested > REST + 20.0 and world.evening.after_dark.visible: # the wreck is between him and the light
			rested = REST
			say("Tomas", "Come round here, next to me. It's warmer.")
		return # or it is not dark enough yet
	rested = 0.0
	if step == NIGHT:
		_see_light()
		return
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

## The story goes on when he sits by the fire, so Tomas calls him to it. Not while the fire really needs wood.
func _call_back(dt: float) -> void:
	strayed += dt
	if strayed < AWAY or world.fire.fuel < 2.0:
		return
	strayed = -AWAY # later a little less often
	say("Tomas", COME[asks % COME.size()])
	asks += 1
	next_goal = GOALS[step]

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
	world.sound.play("metal")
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

func put_radio() -> void:
	radio = preload("res://scripts/hand_radio.gd").new()
	add_child(radio)
	radio.position = world.at(2.42, 0.98, 0.0)
	radio.rotation = Vector3(-0.12, atan2(SEAT.x - 2.42, SEAT.y - 0.98), 0.04)

func lay_bed() -> void:
	bed = preload("res://scripts/blanket.gd").new(world, BED, 0.35)
	add_child(bed)

## Tomas calls for help. He knows the kind voice that answers: it is the man who paid him (docs/story.md).
func _call() -> void:
	await _sit(put_radio)
	var face: Vector3 = tomas.global_position + Vector3.UP * 0.74
	var set_at: Vector3 = radio.global_position + Vector3.UP * 0.13
	var wide: float = player.cam.fov
	tomas.gaze = set_at
	world.sound.play("click", radio.position)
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
	say("Radio", "It'll be six days. Stay warm. Stay with the wreck.")
	say("Radio", "We'll come for you. I promise.")
	say("Radio", "Are there any other survivors?")
	await _said()
	tomas.gaze = player.cam.global_position # he looks at Wren
	_turn(face, 3.0, 26.0)
	await get_tree().create_timer(3.4).timeout
	say("Tomas", "No.")
	await _said()
	say("Radio", "Understood. Six days.")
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
	say("Tomas", "Come and sit. We'll keep each other warm.")

## Whether something close by hides this from him
func _in_the_way(at: Vector3) -> bool:
	var eye: Vector3 = player.cam.global_position
	var q := PhysicsRayQueryParameters3D.create(eye, eye + (at - eye).normalized() * 60.0)
	q.exclude = [player.get_rid()]
	return not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Something blinks across the lake. Tomas wants him to leave it, and Wren wonders whether it is Ines.
func _see_light() -> void:
	busy = true
	player.held = true
	hud.cutscene(true)
	world.wood.aside = true
	var light: Node3D = world.evening.after_dark
	var wide: float = player.cam.fov
	light.clock = light.round_trip - 1.5 # it starts to blink as the view arrives
	await _turn(light.global_position, 2.2, 15.0)
	await get_tree().create_timer(1.2).timeout
	lay_bed()
	say("Wren", "There's a light. Across the lake.")
	await _said()
	await get_tree().create_timer(0.8).timeout
	say("Tomas", "...Leave it alone.")
	say("Wren", "Somebody's out there, Tomas.")
	say("Tomas", "Leave it alone.")
	await _said()
	await _turn(world.fire.global_position + Vector3.UP * 0.5, 2.0, wide)
	ration.hold(ration.PHOTO)
	world.sound.later(0.4, "paper")
	await get_tree().create_timer(4.6).timeout
	say("Wren", "Is that you?")
	await _said()
	await ration.lower()
	_rise()
	_go(SLEEP)

## How many more branches the fire needs before he can sleep. The half is for what burns while he walks to the blanket.
func _wood_missing() -> int:
	return maxi(0, ceili(TO_SLEEP - 0.5 - world.fire.fuel))

func _bed_label() -> String:
	if step == DAY_END:
		return "Sleep"
	if step != SLEEP:
		return ""
	var n := _wood_missing()
	return "Sleep" if n == 0 else "The fire needs %d more %s before you can sleep" % [n, "branch" if n == 1 else "branches"]

func _use_bed() -> void:
	if step == DAY_END:
		three.sleep()
	elif world.fire.heat <= 0.12 or _wood_missing() > 0:
		say("Wren", "Not yet. That fire won't last the night.")
	else:
		_sleep()

## He lies down by the fire, and wakes on the morning of Day 2
func _sleep() -> void:
	busy = true
	player.held = true
	hud.cutscene(true)
	var flames: Vector3 = world.fire.global_position
	await hud.fade(1.0, 1.0)
	world.wood.aside = true
	player.position = world.at(BED.x + 0.55, BED.y + 0.2, 0.03)
	player.velocity = Vector3.ZERO
	player._crouch(true)
	player.lying = 0.34
	world.sound.play("cloth", Vector3.INF, 5.0)
	world.sound.later(0.7, "cloth", Vector3.INF, 2.0)
	await get_tree().create_timer(1.6).timeout
	await _turn(flames + Vector3.UP * 0.35, 0.05)
	await hud.fade(0.0, 1.6)
	say("Wren", "What if it's her?")
	await _said()
	await get_tree().create_timer(1.2).timeout
	say("Tomas", "...Get some sleep.")
	snow = preload("res://scripts/snowfall.gd").new(world, player.position)
	add_child(snow)
	await _said()
	await get_tree().create_timer(2.0).timeout
	_turn(flames + Vector3.UP * 1.5, 4.0) # up to where it comes from, with the fire still in view
	await get_tree().create_timer(1.6).timeout
	say("Wren", "It's snowing.")
	await _said()
	say("Tomas", "Just a little. It'll all be white by morning.")
	await _said()
	_turn(flames + Vector3.UP * 3.0, 6.0)
	await get_tree().create_timer(1.8).timeout
	await hud.fade(1.0, 3.8)
	snow.queue_free() # it has stopped by morning
	world.evening.dawn()
	two.begin()
	cold.his_life = 1.0
	world.fire.burn_to(0.5)
	cold.warmth = 0.7
	hud.aim("Day 2")
	await get_tree().create_timer(4.0).timeout
	player.cam.rotation.x = -0.05
	_turn(world.at(40.0, -60.0, 6.0), 6.0)
	await hud.fade(0.0, 4.5)
	await get_tree().create_timer(1.6).timeout
	player.lying = 0.0
	world.sound.play("cloth", Vector3.INF, 5.0)
	await get_tree().create_timer(1.0).timeout
	_rise()
	_go(MORNING)
	say("Wren", "...Everything's white.")
	say("Tomas", "Pretty, isn't it? That's what cold looks like.")

func _take_ration() -> void:
	ration.bar.visible = false
	world.sound.play("wrapper")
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
	world.sound.play("wrapper")
	world.sound.later(0.7, "snap", Vector3.INF, -4.0)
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
	say("Tomas", "Stay close now. It'll be dark soon.")

## He dies of cold, or in the fire, and Day 1 starts again (docs/story.md)
func _die() -> void:
	busy = true
	over = true
	Save.restart_day()
	player.held = true
	lines.clear()
	line_left = 0.0
	if not cold.burnt and not crossing.drowned and not killed:
		say("Wren", "Ines...")
	await hud.fade(1.0, 1.5 if cold.burnt or crossing.drowned or killed else 5.0)
	hud.aim(killed if killed else "You burned to death" if cold.burnt else "The lake took you" if crossing.drowned else "The cold took you")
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
		world.sound.play("wood", fire.global_position)
		await get_tree().create_timer(0.32).timeout
	say("Wren", "Come on. Catch.")
	await get_tree().create_timer(0.8).timeout
	fire.kindle()
	world.sound.play("catch", fire.global_position)
	_fed()
	await get_tree().create_timer(6.0).timeout
	if step == COOK:
		await two.lay_down()
	hud.cutscene(false)
	player.held = false
	busy = false
	if step >= WARM:
		return # it had gone out
	_go(WARM)
	say("Tomas", "There it is. Come and sit by it.")
	say("Tomas", "Get warm first. The rest can wait.")
	world.evening.hold = world.evening.DUSK # and waits there until they have called for help

func _unhandled_input(e: InputEvent) -> void:
	if asked and Settings.hit(e, "use"):
		asked = ""
	elif Settings.hit(e, "use") and focus and not busy:
		focus.act.call()

## In a scene: says what E does, and waits until it is pressed
func press(what: String) -> void:
	asked = what
	while asked:
		await get_tree().process_frame

func _process(dt: float) -> void:
	_burns(dt)
	_stay_near(dt)
	_keep(dt)
	_speak(dt)
	_watch_fire(dt)
	_rest(dt)
	_show_goal()
	cold.paused = busy
	cold.hungry = step >= MORNING and step < FED or step >= DAWN and step < FOG_END # the hare is the day's one real meal
	cold.in_care = step >= GATHER and step <= FED # afterwards he is away, and the story looks after the fire
	if cold.his_life <= 0.0 and not busy and not over:
		killed = "Tomas froze"
		_die()
	knife.cold = smoothstep(0.5, 0.1, cold.warmth)
	if (busy or player.sliding) and knife.out:
		knife.stow()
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
	hud.ask(asked if asked else focus.label.call() if focus and not busy else hint if not busy else "", asked != "" or (focus.can.call() if focus.has("can") else not focus.is_empty()))

func _speak(dt: float) -> void:
	line_left -= dt
	if line_left > 0.0:
		return
	if speaking:
		speaking = false
		hud.says("", "")
		tomas.talking = false
		if radio and radio.voice:
			world.sound.play("click", radio.position) # he lets go of the button
		if radio:
			radio.voice = false
		line_left = 0.35 # a short pause between lines
		talked = talked or lines.is_empty()
	elif lines:
		speaking = true
		var l: Array = lines.pop_front()
		saying = l
		hud.says(l[0], l[1])
		tomas.talking = l[0] == "Tomas"
		if radio:
			radio.voice = l[0] == "Radio"
		line_left = 1.5 + l[1].length() * 0.055
