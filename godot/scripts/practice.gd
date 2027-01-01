extends "res://scripts/wreck_night.gd"
## A place to try the knife, on the open ground by the lookouts' camp (scenes/practice.tscn). It is not part of the story and saves nothing.
##   Godot --path godot res://scenes/practice.tscn
## 1 or 2: how many wolves come. B: the bear. V: the old bear. 3: cold hands on or off. R: again. Esc: quit.

const Knife := preload("res://scripts/knife.gd")
const Foe := preload("res://scripts/foe.gd")
const Bear := preload("res://scripts/bear.gd")
const SPOT := Vector2(343, -850)
const HELP := "Left click: slash        Right click: roll        1 / 2: how many wolves        B: the bear        V: the old bear        3: cold hands        R: again        Esc: quit"
var knife: Knife
var health := 1.0
var many := 1
var bear := false # it comes instead of the wolves
var older := false # the old one
var words := Label.new()
var bar := ColorRect.new()
var red := ColorRect.new()
var marks: ColorRect = preload("res://scripts/sound_marks.gd").new()
var since := 0.0 # seconds since he was bitten
var told := 0.0

func _open() -> void:
	player.position = at(SPOT.x, SPOT.y, 0.05)
	player.rotation.y = PI
	evening.show_at(0.36)
	evening.hold = 0.36
	evening.set_process(false)
	bases.update_around(player.position)
	forest.update_around(player.position)
	knife = Knife.new(self)
	player.cam.add_child(knife)
	knife.struck.connect(func(_f: Node3D, was_deep: bool) -> void: _say("A deep cut" if was_deep else "Hit"))
	knife.missed.connect(func() -> void: _say("Missed"))
	var screen := CanvasLayer.new()
	add_child(screen)
	red.color = Color(0.10, 0.0, 0.0, 0.0)
	for r: ColorRect in [red, bar]:
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE # clicks are for the knife
	screen.add_child(red)
	screen.add_child(marks)
	marks.always = true # here they are always on, to try them
	marks.listen(self)
	red.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var help := Label.new()
	help.text = HELP
	for l: Label in [help, words]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 20 if l == help else 28)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		screen.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		l.offset_top = 24 if l == help else 74
	bar.color = Color(0.85, 0.88, 0.92, 0.7)
	screen.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bar.position = Vector2(48, 850)
	if player.play:
		_again.call_deferred()

func _say(what: String) -> void:
	words.text = what
	told = 1.1

func _again() -> void:
	for f in find_children("*", "Node3D", false, false):
		if f is Foe or f is Bear: # the dead ones too
			f.free()
	health = 1.0
	knife.tired = 0.0
	knife.bloody(0.0)
	preload("res://scripts/spill.gd").of(self).clear()
	if bear:
		come_bear()
		return
	for i in many:
		come(i)

func come(i := 0) -> Node3D:
	var f := Foe.new(self)
	f.add_child(preload("res://scripts/wolf.gd").new(f, 0.15 + 0.5 * (i % 2)))
	f.cut.connect(func(_deep: bool) -> void: sound.play("yelp", f.global_position + Vector3.UP * 0.5))
	var p := player.position - player.global_basis.z.rotated(Vector3.UP, i * 2.2 - 0.3 * many) * 9.0
	f.position = at(p.x, p.z, 0.0)
	add_child(f)
	f.growled.connect(func() -> void: sound.play("growl", f.global_position + Vector3.UP * 0.5))
	f.bit.connect(func(side: float) -> void:
		health = maxf(0.0, health - 0.15)
		since = 0.0
		red.color.a = 0.55
		knife.hurt(side)
		sound.play("bite")
		_say("Bitten" if health > 0.0 else "That was the end of you. Again."))
	f.beaten.connect(func() -> void:
		_say("You killed it")
		get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if get_tree().get_nodes_in_group("foes").size() < many:
				come(randi() % 3)))
	return f

func come_bear() -> Node3D:
	var p := player.position - player.global_basis.z * 13.0
	var b: Bear = (preload("res://scripts/old_bear.gd") if older else Bear).new(self, at(p.x, p.z))
	b.position = b.den
	add_child(b)
	b.rotation.y = player.rotation.y + PI
	b.says.connect(func(what: String) -> void: sound.bear(what, b.global_position + Vector3.UP * 1.2, b.voice if older else 1.0))
	b.hits.connect(func(harm: float, side: float, how: String) -> void:
		if how == "throw":
			_say("Snow in your eyes")
			return
		health = maxf(0.0, health - harm)
		since = 0.0
		red.color.a = 0.6
		knife.hurt(side)
		sound.play("bite" if how == "bite" else "thud", Vector3.INF, 4.0)
		_say(how.capitalize() if health > 0.0 else "The bear killed you. Again: R"))
	b.beaten.connect(func() -> void: _say("You killed the bear"))
	return b

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.physical_keycode:
		KEY_1, KEY_2:
			bear = false
			many = 1 if e.physical_keycode == KEY_1 else 2
			_again()
		KEY_B, KEY_V:
			bear = true
			older = e.physical_keycode == KEY_V
			_again()
		KEY_3:
			knife.cold = 0.0 if knife.cold > 0.0 else 1.0
			_say("Cold hands" if knife.cold > 0.0 else "Warm hands")
		KEY_R:
			_again()
		KEY_ESCAPE:
			get_tree().quit()

func _process(dt: float) -> void:
	super(dt)
	since += dt
	told -= dt
	words.modulate.a = clampf(told * 3.0, 0.0, 1.0)
	red.color.a = move_toward(red.color.a, 0.0, dt * 1.1)
	if health <= 0.0 and since > 1.5 or since > 5.0:
		health = minf(1.0, health + dt * 0.5)
	bar.size = Vector2(240 * health, 5)
