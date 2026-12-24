extends Node
## Day 1 as far as it is built (docs/story.md): find Tomas, fetch the medical kit from the tail, treat him.
## `step` is where the story is. `things` holds everything the player can use with E.

enum {FIND_TOMAS, FIND_KIT, BRING_KIT, TREATED}
const GOALS := ["Find Tomas", "Find the medical kit in the tail, uphill", "Take the kit back to Tomas", ""]
const KIT := Vector2(-6.6, 31.6) # on the slope just below the torn tail
const LAKE := Vector3(36, 14, -640) # what the view turns to when the kit is taken
const REACH := 3.0

var world: Node3D
var hud: CanvasLayer
var player: CharacterBody3D
var tomas: Node3D
var kit: Node3D
var step := FIND_TOMAS
var things: Array[Dictionary] = []
var focus := {}
var lines: Array = []
var line_left := 0.0
var speaking := false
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
	world.evening.hold = world.evening.GOLD # the sun waits until he is treated
	# where it is, what E does (nothing if empty), and what happens
	things = [
		{"at": func() -> Vector3: return tomas.global_position + Vector3.UP * 0.9, "label": _tomas_label, "act": _use_tomas},
		{"at": func() -> Vector3: return kit.global_position + Vector3.UP * 0.1, "label": func() -> String: return "Take the medical kit" if kit.visible and step <= FIND_KIT else "", "act": _take_kit}]
	hud.black.modulate.a = 1.0
	hud.fade(0.0, 4.0)
	say("Wren", "...Tomas?")
	hud.aim(GOALS[step])

func say(who: String, what: String) -> void:
	lines.append([who, what])

func _go(to: int) -> void:
	step = to
	if GOALS[step]:
		hud.aim(GOALS[step])

func _tomas_label() -> String:
	if lines or speaking:
		return "" # let them finish
	return ["Check on Tomas", "Talk to Tomas", "Bandage his leg", "Talk to Tomas"][step]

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
		TREATED:
			say("Tomas", "I'm all right. Look at that light.")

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
	_go(TREATED)
	say("Tomas", "Ow. Where did you learn that?")
	say("Wren", "I didn't.")
	say("Tomas", "...Sun's going down. It's going to get cold.")
	world.evening.hold = world.evening.NIGHT

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E and focus and not busy:
		focus.act.call()

func _process(dt: float) -> void:
	_speak(dt)
	focus = {}
	var cam: Camera3D = player.cam
	var best := 0.86 # how near the middle of the view a thing must be
	for t in things if player.rolling <= 0.0 else []: # nothing can be used in the middle of a roll
		var to: Vector3 = t.at.call() - cam.global_position
		var facing := to.normalized().dot(-cam.global_basis.z)
		if to.length() < REACH and facing > best and t.label.call():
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
		line_left = 0.35 # a short pause between lines
	elif lines:
		speaking = true
		var l: Array = lines.pop_front()
		hud.says(l[0], l[1])
		tomas.talking = l[0] == "Tomas"
		line_left = 1.5 + l[1].length() * 0.055
