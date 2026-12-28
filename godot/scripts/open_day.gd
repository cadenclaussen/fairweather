extends "res://scripts/wreck_night.gd"
## The open day by itself (docs/exploring.md): the valley under fresh snow, to walk about in. It has no story yet and saves nothing.
##   Godot --path godot res://scenes/open_day.tscn
## M: the paper map, with every place on it.
## For testing only (the user, 2026-12-26): a bear stands near the trapper's cabin, and one cut with the trapper's knife kills it. Every time
## P or O goes to the cabin there is a new one. Going to the bridge that way gives him the rope.
## P: on to the next place, where a blue post shows what will stand there. O: back to the one before. F: to the fire, where Ines is. N: the next hour. Esc: quit.

const SPOTS := preload("res://scripts/spot_shots.gd").SPOTS
const Settings := preload("res://scripts/settings.gd")
const NAMES := {"cabin": "Trapper's cabin", "tower": "Lookout tower", "spring": "Hot spring", "waterfall": "Frozen waterfall", "bridge": "Rope bridge", "grove": "Dead grove",
	"graves": "Graves", "crewman": "Missing crewman", "old_bear": "The old bear", "fire_1": "Signal fire 1", "fire_2": "Signal fire 2", "fire_3": "Signal fire 3"}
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
var knife: Node3D
var furs := 0
var asked := "" # a scene waits for E
var skins := false # he is taking its fur

func _open() -> void:
	fireside = preload("res://scripts/fireside.gd").new(self)
	add_child(fireside)
	paper.hide()
	if not player.play:
		return
	player.position = at(8.4, 12.8, 0.05)
	var screen := CanvasLayer.new()
	add_child(screen)
	words.text = "M: map        P: next place        O: the one before        F: the fire        N: the next hour        Esc: quit"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 22)
	words.add_theme_constant_override("outline_size", 6)
	words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	screen.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	words.offset_bottom = -26
	places = preload("res://scripts/open_places.gd").new(self)
	add_child(places)
	feel_cold()
	knife = preload("res://scripts/knife.gd").new(self)
	player.cam.add_child(knife)
	knife.click = func() -> void:
		if built.had.has("knife") and not paper.visible:
			knife.take_better()
			knife.cut()
	knife.struck.connect(func(b: Node3D, _deep: bool) -> void:
		if b == bear and b.state != b.DEAD: # for testing: one cut
			b.wound = b.TOUGH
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
		if not s[0] in ["cabin", "tower", "waterfall", "spring", "bridge", "grove", "graves", "crewman"]: # they stand there already
			place(pole, at(s[1].x, s[1].y, 2.0), 0.0)

func new_bear() -> void:
	if bear:
		bear.queue_free()
	bear = preload("res://scripts/bear.gd").new(self, at(BEAR.x, BEAR.y))
	bear.position = bear.den
	add_child(bear)
	bear.says.connect(func(what: String) -> void: sound.bear(what, bear.global_position + Vector3.UP * 1.2))
	bear.hits.connect(func(harm: float, side: float, how: String) -> void:
		if skins:
			return
		cold.health -= harm
		hud.bitten = 1.0
		knife.hurt(side)
		sound.play("bite" if how == "bite" else "tear")
		sound.play("thud", Vector3.INF, 4.0))

func can_skin() -> bool:
	return bear != null and not skins and not player.held and player.rolling <= 0.0 and bear.state == bear.DEAD and bear.beast.fallen >= 1.0 and not bear.has_meta("skinned") and bear.middle().distance_to(player.global_position) < 2.6

func press(what: String) -> void:
	asked = what
	while asked:
		await get_tree().process_frame

func take_fur() -> void:
	skins = true
	player.held = true
	hud.cutscene(true)
	words.hide()
	var scene: Node3D = preload("res://scripts/skinning.gd").new(self, bear, press, hud.fade, func() -> void:
		furs += 1
		cold.coat = 1.0 / (1.0 + furs)
		preload("res://scripts/pelt.gd").wear(true))
	scene.better = built.had.has("knife")
	add_child(scene)
	await scene.run()
	scene.queue_free()
	bear.set_meta("skinned", true)
	hud.cutscene(false)
	words.show()
	player.held = false
	skins = false
	cold.say.call("Wren", ["It's heavy. But it's warm.", "Another one. Even warmer.", "Three of them. Let it freeze."][mini(furs, 3) - 1])

## The cold of this day is slow: ten minutes for each step of it, about an hour until it kills (the user, 2026-12-26). Wet clothes are
## another matter. The day has no story yet, so he does not die here: his health stays above a sixth.
func feel_cold() -> void:
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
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
	if cold:
		cold.paused = paper.visible
		cold.health = maxf(cold.health, 0.16)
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
		if not n and not skins and not paper.visible and fall.climb.bare(player):
			prompt.text = "Too steep for bare hands"
		if not n and not skins and not paper.visible and built.bridge.work.bare(player):
			prompt.text = "It needs a new rope"

func _unhandled_input(e: InputEvent) -> void:
	if not paper.visible:
		super(e)
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	if skins:
		if Settings.hit(e, "use"):
			asked = ""
		elif e.physical_keycode == KEY_ESCAPE:
			get_tree().quit()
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
		KEY_P:
			go(posmod(on + 1, SPOTS.size()))
		KEY_O:
			go(posmod(on - 1, SPOTS.size()))
		KEY_F: # for testing only: to the fire, to talk to Ines
			player.velocity = Vector3.ZERO
			player.position = fireside.talk.to_global(Vector3(0.6, 0, 2.1))
			player.position.y = height(player.position.x, player.position.z) + 0.1
			player.rotation.y = fireside.talk.global_rotation.y + 0.2
			bases.last = Vector2i.MAX
			bases.update_around(player.position)
			forest.update_around(player.position)
			words.text = "The fire"
		KEY_ESCAPE:
			get_tree().quit()

func read_map(open: bool) -> void:
	paper.visible = open
	words.visible = not open
	if strip:
		strip.visible = not open
	player.held = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		paper.unfold(places)

## Puts him a little way off, looking at the post
func go(i: int) -> void:
	on = i
	var p: Vector2 = SPOTS[i][1]
	var eye := p
	var least := INF
	for k in 24:
		var q := p + Vector2.from_angle(k * TAU / 24.0) * 14.0
		var steep := _slope(q.x, q.y) + absf(height(q.x, q.y) - height(p.x, p.y)) * 0.1 + (100.0 if height(q.x, q.y) < 1.0 else 0.0)
		if steep < least:
			least = steep
			eye = q
	if SPOTS[i][0] == "crewman": # on the last part of the path, below the ridge
		eye = Vector2(-20.0, -1269.4)
		p = Vector2(-24.7, -1269.6)
	player.velocity = Vector3.ZERO
	player.position = at(eye.x, eye.y, 0.1)
	player.rotation.y = atan2(eye.x - p.x, eye.y - p.y)
	bases.last = Vector2i.MAX
	bases.update_around(player.position)
	forest.update_around(player.position)
	if SPOTS[i][0] == "bridge" and not built.bridge.whole: # for testing only: or he would have to climb the waterfall first
		built.had["rope"] = true
	if SPOTS[i][0] == "grove" and not built.had.has("sample") and not built.had.has("proof"): # the same: Ines gives it to him at the fire
		built.had["bottle"] = true
	if SPOTS[i][0] == "cabin" and cold:
		new_bear()
	words.text = "%d of %d   %s" % [i + 1, SPOTS.size(), NAMES[SPOTS[i][0]]]
