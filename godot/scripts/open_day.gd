extends "res://scripts/wreck_night.gd"
## The open day by itself (docs/exploring.md): the valley under fresh snow, to walk about in. It has no story yet. It saves by itself (open_save.gd)
## and goes on from there when it is opened again. Backspace, twice: starts over.
##   Godot --path godot res://scenes/open_day.tscn
## M: the paper map, with every place on it.
## For testing only (the user, 2026-12-26): a bear stands near the trapper's cabin, and one cut with the trapper's knife kills it. Every time
## P or O goes to the cabin there is a new one. Going to the bridge that way gives him the rope, and to the old bear the trapper's knife.
## P: on to the next place, where a blue post shows what will stand there. O: back to the one before. F: to the fire, where Ines is. N: the next hour. Esc: quit.

const SPOTS := preload("res://scripts/spot_shots.gd").SPOTS
const Save := preload("res://scripts/open_save.gd")
const Settings := preload("res://scripts/settings.gd")
const NAMES := {"cabin": "Trapper's cabin", "tower": "Lookout tower", "spring": "Hot spring", "waterfall": "Frozen waterfall", "bridge": "Rope bridge", "grove": "Dead grove",
	"graves": "Graves", "crewman": "Missing crewman", "old_bear": "The old bear", "fire_1": "Signal fire 1", "fire_2": "Signal fire 2", "fire_3": "Signal fire 3", "radio_1": "Radio: the hill", "radio_2": "Radio: the mast"}
var on := -1
var places: Node
var fireside: Node3D # Ines and Tomas
var strip: Control
var hud: CanvasLayer # the frost, his health and what he says
var cold: Node
var said := 0.0 # seconds that his words stay
var paper: Control = preload("res://scripts/map.gd").new()
var words := Label.new()
var prompt := Label.new() # what E does here
const BEAR := Vector2(838, 262) # the test bear
var bear: Node3D
var old: Node3D # the old bear (old_bear.gd), where he lives
var last := Vector2.INF # the last place he found: there he comes to if a bear beats him
var falls := false # he has lost
var knife: Node3D
var furs := 0
var asked := "" # a scene waits for E
var skins := false # he is taking its fur
var ready_ := false # the saved game has been loaded, if there is one
var save_wait := 0.0
var deeds := 0 # what he had done at the last save
var over := 0.0 # seconds in which a second Backspace starts over

func _open() -> void:
	fireside = preload("res://scripts/fireside.gd").new(self)
	add_child(fireside)
	paper.hide()
	# Ines is here, so nobody signals from the cave any more
	evening.after_dark.queue_free()
	evening.after_dark = Node3D.new()
	add_child(evening.after_dark)
	if not player.play:
		return
	if get_tree().current_scene == self: # really played, and not a check: what he has set in the menu holds here too
		Settings.read()
	player.position = at(8.4, 12.8, 0.05)
	var screen := CanvasLayer.new()
	add_child(screen)
	words.text = "M: map        P: next place        O: the one before        F: the fire        N: the next hour        Backspace: start over        Esc: quit"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 22)
	words.add_theme_constant_override("outline_size", 6)
	words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	screen.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	words.offset_bottom = -26
	fireside.bed.night.done = func() -> void: # Day 6 is not there yet: the same day begins again
		hud.aim("Day 6")
		words.text = "Day 6 is not built yet: this is the open day again"
		words.show()
	places = preload("res://scripts/open_places.gd").new(self)
	add_child(places)
	feel_cold()
	new_old_bear()
	knife = preload("res://scripts/knife.gd").new(self)
	player.cam.add_child(knife)
	knife.click = func() -> void:
		if not paper.visible and not falls:
			if built.had.has("knife"):
				knife.take_better()
			knife.cut()
	knife.struck.connect(func(b: Node3D, _deep: bool) -> void:
		if b == bear and b.state != b.DEAD: # for testing: one cut
			b.wound = b.tough
			b._die())
	preload("res://scripts/pelt.gd").wear(false)
	preload("res://scripts/skinning.gd").warm(self)
	strip = hud.strip
	strip.places = places
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 26)
	prompt.add_theme_constant_override("outline_size", 6)
	prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	screen.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.anchor_top = 0.66
	screen.add_child(paper)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.06
	pole.height = 4.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("1e6fd0")
	pole.material = m
	for s: Array in SPOTS:
		if not s[0] in ["cabin", "tower", "waterfall", "spring", "bridge", "grove", "graves", "crewman", "old_bear", "fire_1", "fire_2", "fire_3", "radio_1", "radio_2"]: # they stand there already
			place(pole, at(s[1].x, s[1].y, 2.0), 0.0)
	_go_on()

## Goes on from the saved game, once everything stands. The screen is black until then.
func _go_on() -> void:
	Save.on = get_tree().current_scene == self
	if Save.read():
		hud.black.modulate.a = 1.0
		player.held = true
		for i in 4: # the scenes at the fire and the hands that learn their grips come a little later
			await get_tree().process_frame
		Save.restore(self)
		await get_tree().create_timer(0.8).timeout
		player.held = false
		hud.fade(0.0, 1.6)
	deeds = Save.deeds(self)
	ready_ = true

## Saves every few seconds and when he has done something, but never in a scene, a roll, a fall or a fight
func _keep(dt: float) -> void:
	save_wait -= dt
	if save_wait > 0.0 or not can_save():
		return
	save_wait = 0.25 # how often it looks
	var now := Save.deeds(self)
	if now != deeds:
		hud.kept_left = 2.5 # not every few seconds, only when something has happened
	elif Time.get_ticks_msec() - saved_at < Save.EVERY * 1000.0:
		return
	deeds = now
	saved_at = Time.get_ticks_msec()
	Save.keep(self)

var saved_at := 0

func can_save() -> bool:
	if not ready_ or not Save.on or player.held or falls or skins or fireside.busy() or player.rolling > 0.0 or not player.is_on_floor() or cold.health <= 0.0:
		return false
	for b: Node3D in [bear, old]:
		if b and (b.angry and b.state != b.DEAD or b.state == b.DEAD and b.beast.fallen < 1.0):
			return false
	return built.graves.names.snows.all(func(s: Node) -> bool: return s.fall.is_empty())

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and ready_ and can_save():
		Save.keep(self)

func _quit() -> void:
	if can_save():
		Save.keep(self)
	get_tree().quit()

func _start_over() -> void:
	if over <= 0.0:
		over = 4.0
		words.text = "Backspace again: lose this day and start over"
		return
	ready_ = false
	Save.clear()
	get_tree().reload_current_scene()

## Asleep in his bed, and whole
func new_old_bear() -> void:
	if old:
		old.queue_free()
	old = preload("res://scripts/old_bear.gd").new(self, built.haunt.bed)
	old.haunt = built.haunt
	add_child(old)
	old.sleep_there()
	_listen(old, old.voice)

func new_bear() -> void:
	if bear:
		bear.queue_free()
	bear = preload("res://scripts/bear.gd").new(self, at(BEAR.x, BEAR.y))
	bear.position = bear.den
	add_child(bear)
	_listen(bear, 1.0)

func _listen(b: Node3D, voice: float) -> void:
	b.says.connect(func(what: String) -> void: sound.bear(what, b.global_position + Vector3.UP * 1.2, voice))
	b.hits.connect(func(harm: float, side: float, how: String) -> void:
		if skins or falls or not cold or how == "throw": # the snow in his eyes is old_bear.gd's
			return
		cold.health = maxf(0.0, cold.health - harm)
		hud.bitten = 1.0
		knife.hurt(side)
		sound.play("bite" if how == "bite" else "tear")
		sound.play("thud", Vector3.INF, 4.0)
		if cold.health <= 0.0:
			_lose(b))

## It has beaten him: he goes down, and comes to at the last place he found, with all he had. It has gone back to where it lives, healed.
func _lose(b: Node3D) -> void:
	falls = true
	player.held = true
	player.velocity = Vector3.ZERO
	knife.stow()
	hud.fade(1.0, 1.5)
	sound.play("cloth", Vector3.INF, 6.0)
	sound.later(0.7, "thud")
	var cam: Camera3D = player.cam
	var high := cam.position.y
	player.set_physics_process(false)
	var down := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	down.tween_property(cam, "position:y", 0.24, 0.75)
	down.tween_property(cam, "rotation:z", 0.42, 0.75)
	down.tween_property(cam, "rotation:x", 0.10, 0.75)
	await get_tree().create_timer(2.6).timeout
	cam.position.y = high
	cam.rotation = Vector3.ZERO
	if b == old:
		new_old_bear()
	else:
		new_bear()
	if last == Vector2.INF:
		_to_fire()
	else:
		_stand_near(last, last)
	player.set_physics_process(true)
	cold.health = 1.0
	cold.warmth = maxf(cold.warmth, 0.7)
	await get_tree().create_timer(0.9).timeout
	hud.fade(0.0, 1.8)
	player.held = false
	falls = false
	cold.say.call("Wren", "I'm alive. How am I alive?" if b != old else "He's too strong. Watch him first. Then move.")

## The dead bear beside him that still has its fur
func lies_here() -> Node3D:
	if skins or falls or player.held or player.rolling > 0.0:
		return null
	for b: Node3D in [bear, old]:
		if b and b.state == b.DEAD and b.beast.fallen >= 1.0 and not b.has_meta("skinned") and b.middle().distance_to(player.global_position) < 2.6 * b.big / 1.14:
			return b
	return null

func can_skin() -> bool:
	return lies_here() != null

func press(what: String) -> void:
	asked = what
	while asked:
		await get_tree().process_frame

func take_fur() -> void:
	var b := lies_here()
	skins = true
	player.held = true
	hud.cutscene(true)
	words.hide()
	var scene: Node3D = preload("res://scripts/skinning.gd").new(self, b, press, hud.fade, func() -> void:
		furs += 1
		cold.coat = cold.through(furs)
		preload("res://scripts/pelt.gd").wear(true))
	scene.better = built.had.has("knife")
	add_child(scene)
	await scene.run()
	scene.queue_free()
	b.set_meta("skinned", true)
	if b == old:
		built.had["old_fur"] = true # so that he can tell them (chat.gd)
	hud.cutscene(false)
	words.show()
	player.held = false
	skins = false
	cold.say.call("Wren", ["It's heavy. But it's warm.", "Another one. Even warmer.", "Three of them. Let it freeze.", "That's four. I can't feel the cold at all."][mini(furs, 4) - 1])

## The cold of this day is slow: ten minutes for each step of it, about an hour until it kills (the user, 2026-12-26). Wet clothes are
## another matter. The day has no story yet, so he does not die here: his health stays above a sixth.
func feel_cold() -> void:
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.marks.listen(self)
	hud.dot.hide()
	cold = preload("res://scripts/cold.gd").new(self, hud)
	cold.mild = 3300.0
	cold.airs = 420.0
	cold.say = func(who: String, what: String) -> void:
		hud.says(who, what)
		said = 4.0
	add_child(cold)

func _process(dt: float) -> void:
	super(dt)
	if ready_:
		_keep(dt)
	over -= dt
	if cold:
		cold.paused = paper.visible or fireside.bed.night.state != ""
		if not falls and cold.health > 0.0: # only a bear can beat him here
			cold.health = maxf(cold.health, 0.16)
		var here := Vector2(player.position.x, player.position.z)
		for s: Array in SPOTS:
			if s[0] != "old_bear" and here.distance_to(s[1]) < 30.0:
				last = s[1]
		if said > 0.0:
			said -= dt
			if said <= 0.0:
				hud.says("", "")
	if player.play:
		var n: Node3D = null if paper.visible else built.near(player)
		var hangs: bool = built.tower.climb.state == built.tower.climb.CLIMBS or fall.climb.state == fall.climb.CLIMBS
		prompt.text = Settings.key_name("use") + "   " + n.words(player) if n else ("%s   Up        %s   Down" % [Settings.key_name("forward"), Settings.key_name("back")] if hangs else "")
		if asked or can_skin() and not n:
			prompt.text = Settings.key_name("use") + "   " + (asked if asked else "Take the bear's fur")
		if skins and not asked:
			prompt.text = ""
		if fireside.bed.night.can_close():
			prompt.text = Settings.key_name("use") + "   Close your eyes"
		if not n and not skins and not paper.visible and fall.climb.bare(player):
			prompt.text = "Too steep for bare hands"
		if not n and not skins and not paper.visible and built.bridge.work.bare(player):
			prompt.text = "It needs a new rope"

func _unhandled_input(e: InputEvent) -> void:
	if fireside.bed.night.state: # night.gd has the keys
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			_quit()
		return
	if not paper.visible:
		super(e)
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	if skins:
		if Settings.hit(e, "use"):
			asked = ""
		elif e.physical_keycode == KEY_ESCAPE:
			_quit()
		return
	if Settings.hit(e, "use") and not paper.visible and can_skin() and not built.near(player):
		take_fur()
		return
	if Settings.hit(e, "map") and (paper.visible or not player.held):
		read_map(not paper.visible)
		return
	if Settings.hit(e, "use") and not paper.visible and built.near(player):
		built.near(player).use(player)
		return
	if paper.visible:
		if e.physical_keycode == KEY_ESCAPE:
			read_map(false)
		return
	if player.held: # on the ladder, or at the door
		return
	match e.physical_keycode:
		KEY_BACKSPACE:
			_start_over()
		KEY_P:
			go(posmod(on + 1, SPOTS.size()))
		KEY_O:
			go(posmod(on - 1, SPOTS.size()))
		KEY_F: # for testing only: to the fire, to talk to Ines and Tomas, with the peaches
			if not built.had.has("ate"):
				built.had["peaches"] = true
			_to_fire()
			last = Vector2.INF
			words.text = "The fire"
		KEY_ESCAPE:
			_quit()

func read_map(open: bool) -> void:
	paper.visible = open
	words.visible = not open
	if strip:
		strip.visible = not open
	player.held = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		paper.unfold(places)

func _to_fire() -> void:
	player.velocity = Vector3.ZERO
	player.position = fireside.talk.to_global(Vector3(0.6, 0, 2.1))
	player.position.y = height(player.position.x, player.position.z) + 0.1
	player.rotation.y = fireside.talk.global_rotation.y + 0.2
	bases.last = Vector2i.MAX
	bases.update_around(player.position)
	forest.update_around(player.position)

## Where he stands to look at a place: a little way off, where the ground is flattest
func _off(p: Vector2) -> Vector2:
	var eye := p
	var least := INF
	for k in 24:
		var q := p + Vector2.from_angle(k * TAU / 24.0) * 14.0
		var steep := _slope(q.x, q.y) + absf(height(q.x, q.y) - height(p.x, p.y)) * 0.1 + (100.0 if height(q.x, q.y) < 1.0 else 0.0)
		if steep < least:
			least = steep
			eye = q
	if p.distance_to(built.crewman.AT) < 30.0: # on the last part of the path, below the ridge
		eye = Vector2(-20.0, -1269.4)
	return eye

func _stand_near(p: Vector2, look: Vector2) -> void:
	var eye := _off(p)
	if p.distance_to(built.crewman.AT) < 30.0:
		look = Vector2(-24.7, -1269.6)
	_put(eye, look)

func _put(eye: Vector2, p: Vector2) -> void:
	player.velocity = Vector3.ZERO
	player.position = at(eye.x, eye.y, 0.1)
	player.rotation.y = atan2(eye.x - p.x, eye.y - p.y)
	bases.last = Vector2i.MAX
	bases.update_around(player.position)
	forest.update_around(player.position)

func go(i: int) -> void:
	on = i
	var p: Vector2 = SPOTS[i][1]
	if SPOTS[i][0] == "old_bear": # at the way in, where his marks begin
		_put(built.haunt.WAY_IN, built.haunt.GATE)
		built.had["knife"] = true # for testing only: or he would have to go by the cabin first
	else:
		_stand_near(p, p)
	if SPOTS[i][0] == "bridge" and not built.bridge.whole: # for testing only: or he would have to climb the waterfall first
		built.had["rope"] = true
	if SPOTS[i][0] == "grove" and not built.had.has("sample") and not built.had.has("proof"): # the same: Ines gives it to him at the fire
		built.had["bottle"] = true
	if SPOTS[i][0] in ["radio_1", "radio_2", "tower"]: # the same: Tomas lends it to him at the fire
		built.had["radio"] = true
	if SPOTS[i][0] == "cabin" and cold:
		new_bear()
	words.text = "%d of %d   %s" % [i + 1, SPOTS.size(), NAMES[SPOTS[i][0]]]
