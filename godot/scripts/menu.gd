extends CanvasLayer
## The title screen (the camp at dusk), the Esc screen (whatever is on the screen, out of focus), the settings over
## either of them, and the paper map (docs/look.md, "Menus" and "The map"). wreck_night.gd adds it only when the game itself is played, not in checks.
## Esc stops the tree and time as well: the scenes run on timers that go on in a stopped tree, and the wind in the shaders.

enum {NONE, TITLE, ESC, SETTINGS, MAP}
const Settings := preload("res://scripts/settings.gd")
const Save := preload("res://scripts/save.gd")
const DUSK := 0.72
const GOLD := Color("ffd28a")
const PALE := Color(0.953, 0.929, 0.886, 0.8)
const BRIGHT := Color("f3ede2")
const NAMES := {"forward": "Walk forward", "back": "Walk back", "left": "Walk left", "right": "Walk right", "run": "Run", "crouch": "Crouch", "roll": "Roll", "slide": "Slide on ice", "cut": "Slash the knife", "use": "Use", "map": "Map"}
static var begun := false # true once a day has been started: loading the scene again then goes straight into it

var world: Node3D
var now := NONE
var from := NONE # what the settings go back to
var tab := "Picture"
var waiting := "" # the action whose new key is being asked for
var blur := ColorRect.new()
var shade := ColorRect.new() # behind the settings
var black := ColorRect.new()
var pages := {} # TITLE, ESC, SETTINGS and MAP
var paper: Control = preload("res://scripts/map.gd").new()
var rows: VBoxContainer
var tabs := {}
var plain := SystemFont.new()
var carved := FontVariation.new()
var face: Vector3 # which way the player looks when the day begins
var easing: Tween
var soft := 0.0 # how far out of focus the picture is

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	plain.font_names = PackedStringArray(["Avenir Next", "Segoe UI", "sans-serif"])
	plain.font_weight = 600
	carved.base_font = load("res://assets/fonts/Cinzel.ttf")
	carved.variation_opentype = {"wght": 500}
	Settings.read()
	Save.on = world.player.play and get_tree().current_scene == world
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/blur.gdshader")
	blur.material = m
	shade.color = Color(0.024, 0.035, 0.063, 0.6)
	black.color = Color.BLACK
	for r: ColorRect in [blur, shade]:
		_fill(r)
		r.visible = false
	_title_page()
	_esc_page()
	_settings_page()
	_page(MAP).add_child(paper)
	_fill(black)
	black.modulate.a = 0.0
	Settings.apply(world)
	if world.day and not begun:
		_title()
	else:
		begin()

func _fill(c: Control, parent: Node = self) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)

func _place(c: Control, a: Array, parent: Node) -> void:
	c.anchor_left = a[0]
	c.anchor_top = a[1]
	c.anchor_right = a[2]
	c.anchor_bottom = a[3]
	parent.add_child(c)

func _page(which: int) -> Control:
	var p := Control.new()
	_fill(p)
	p.visible = false
	pages[which] = p
	return p

func _words(text: String, font: Font, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", BRIGHT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## A word that can be chosen, with the mouse or the arrow keys
func _choice(text: String, size: int, act: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", plain)
	b.add_theme_font_size_override("font_size", size)
	for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", PALE)
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, GOLD)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_entered.connect(b.grab_focus) # so that only one is lit
	b.pressed.connect(act)
	return b

func _title_page() -> void:
	var p := _page(TITLE)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.62, 1.0])
	var deep := Color(0.024, 0.035, 0.063)
	g.colors = PackedColorArray([Color(deep, 0.5), Color(deep, 0.0), Color(deep, 0.0), Color(deep, 0.75)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	var dim := TextureRect.new()
	dim.texture = t
	_fill(dim, p)
	var n := _words("FAIRWEATHER", carved, 112)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(n, [0.0, 0.10, 1.0, 0.27], p)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 72)
	if Save.exists():
		line.add_child(_choice("Continue", 34, _start))
		line.add_child(_twice("New game", "Start over?", _new_game, 34))
	else:
		line.add_child(_choice("New game", 34, _new_game))
	line.add_child(_choice("Settings", 34, _settings))
	line.add_child(_choice("Quit", 34, get_tree().quit))
	_place(line, [0.0, 0.85, 1.0, 0.91], p)
	var kept := _words(Save.where(), plain, 18)
	kept.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kept.modulate.a = 0.75
	_place(kept, [0.0, 0.925, 1.0, 0.955], p)

func _esc_page() -> void:
	var p := _page(ESC)
	var n := _words("Paused", carved, 72)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(n, [0.0, 0.19, 1.0, 0.31], p)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.add_child(_choice("Resume", 36, _resume))
	list.add_child(_choice("Settings", 36, _settings))
	list.add_child(_twice("Restart the day", "Lose today so far?", _again.bind(true)))
	list.add_child(_choice("Quit to title", 36, _again.bind(false)))
	_place(list, [0.3, 0.40, 0.7, 0.75], p)

## Asks again first, because what has been played is lost
func _twice(text: String, sure: String, act: Callable, size := 36) -> Button:
	var b := _choice(text, size, func() -> void: pass)
	b.pressed.connect(func() -> void:
		if b.text == sure:
			act.call()
		b.text = sure)
	b.focus_exited.connect(func() -> void: b.text = text)
	return b

func _settings_page() -> void:
	var p := _page(SETTINGS)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 72)
	for t: String in ["Picture", "Sound", "Controls"]:
		var b := _choice(t, 44, _show_tab.bind(t))
		var mark := ColorRect.new()
		mark.color = GOLD
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(mark, [0.0, 1.0, 1.0, 1.0], b)
		mark.offset_bottom = 5
		tabs[t] = [b, mark]
		line.add_child(b)
	_place(line, [0.14, 0.12, 0.86, 0.20], p)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	_place(rows, [0.14, 0.27, 0.86, 0.86], p)
	var back := _choice("Back", 32, _back)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_place(back, [0.14, 0.88, 0.24, 0.93], p)

func _row(text: String, c: Control) -> void:
	var many := tab == "Controls" # twelve rows must fit above "Back"
	rows.add_theme_constant_override("separation", 0 if many else 6)
	var r := HBoxContainer.new()
	r.custom_minimum_size.y = 43 if many else 50
	var l := _words(text, plain, 26 if many else 30)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	c.custom_minimum_size.x = 390
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(c)
	rows.add_child(r)

func _slider(text: String, value: float, set_it: Callable) -> void:
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.02
	s.value = value
	s.custom_minimum_size.y = 40
	for part: Array in [["slider", Color(1, 1, 1, 0.3)], ["grabber_area", BRIGHT], ["grabber_area_highlight", GOLD]]:
		var line := StyleBoxFlat.new()
		line.bg_color = part[1]
		line.set_corner_radius_all(4)
		line.content_margin_top = 4
		line.content_margin_bottom = 4
		s.add_theme_stylebox_override(part[0], line)
	s.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	s.add_theme_icon_override("grabber", _knob(BRIGHT))
	s.add_theme_icon_override("grabber_highlight", _knob(GOLD))
	s.mouse_entered.connect(s.grab_focus)
	s.value_changed.connect(func(v: float) -> void:
		set_it.call(v)
		Settings.apply(world))
	_row(text, s)

func _knob(c: Color) -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	g.colors = PackedColorArray([c, c, Color(c, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 26
	t.height = 26
	return t

## A value that goes on to the next one each time it is chosen
func _next(text: String, values: Array, value: Variant, set_it: Callable) -> void:
	var b: Button = _choice(str(value), 30, func() -> void: pass)
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.pressed.connect(func() -> void:
		var v: Variant = values[(values.find(b.text) + 1) % values.size()]
		b.text = str(v)
		set_it.call(v)
		Settings.apply(world))
	_row(text, b)

func _show_tab(t: String) -> void:
	tab = t
	waiting = ""
	for n: String in tabs:
		tabs[n][1].visible = n == t
		tabs[n][0].add_theme_color_override("font_color", BRIGHT if n == t else PALE)
	for r in rows.get_children():
		rows.remove_child(r)
		r.queue_free()
	match t:
		"Picture":
			_slider("Brightness", Settings.brightness, func(v: float) -> void: Settings.brightness = v)
			_next("Picture quality", Settings.QUALITY.keys(), Settings.quality, func(v: String) -> void: Settings.quality = v)
			_next("Less head movement", ["Off", "On"], "On" if Settings.calm else "Off", func(v: String) -> void: Settings.calm = v == "On")
		"Sound":
			_slider("Sound", Settings.sound, func(v: float) -> void: Settings.sound = v)
			_slider("Music", Settings.music, func(v: float) -> void: Settings.music = v)
			_next("Subtitle size", Settings.SIZES.keys(), Settings.subtitles, func(v: String) -> void: Settings.subtitles = v)
			_next("Show where sounds come from", ["Off", "On"], "On" if Settings.marks else "Off", func(v: String) -> void: Settings.marks = v == "On")
		"Controls":
			_slider("Mouse speed", Settings.mouse, func(v: float) -> void: Settings.mouse = v)
			for what: String in NAMES:
				var b := _choice(Settings.key_name(what), 26, func() -> void: pass)
				b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
				b.pressed.connect(func() -> void:
					waiting = what
					b.text = "Press a key")
				_row(NAMES[what], b)

## Heard even while the game stands still
func _tick(n: String, louder := 0.0) -> void:
	if world.sound:
		world.sound.play(n, Vector3.INF, louder, true)

func _show(which: int) -> void:
	now = which
	for p: int in pages:
		pages[p].visible = p == which
	shade.visible = which == SETTINGS
	if which == TITLE:
		pages[TITLE].find_children("*", "Button", true, false)[0].grab_focus()
	elif which == ESC:
		pages[ESC].find_children("*", "Button", true, false)[0].grab_focus()

## Puts the picture out of focus, or back into it
func _focus(to: float, seconds: float) -> void:
	if easing:
		easing.kill()
	blur.visible = true
	easing = create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
	easing.tween_method(_soften, soft, to, seconds)
	if to == 0.0:
		easing.tween_callback(blur.hide)

func _soften(much: float) -> void:
	soft = much
	blur.material.set_shader_parameter("amount", much)

func _title() -> void:
	var p: CharacterBody3D = world.player
	face = p.rotation
	world.set_process_unhandled_input(false)
	p.set_process_unhandled_input(false)
	p.held = true
	var to := Vector2(-60.0 - p.position.x, -60.0 - p.position.z)
	p.rotation.y = atan2(-to.x, -to.y)
	p.cam.rotation.x = 0.09
	world.evening.set_process(false)
	world.evening.show_at(DUSK)
	world.tomas.set_treated(true)
	world.fire.lay(5)
	_mouse(true)
	_show(TITLE)
	black.modulate.a = 1.0
	create_tween().tween_property(black, "modulate:a", 0.0, 2.0).set_delay(0.3)

func _process(_dt: float) -> void:
	if now == TITLE or (now == SETTINGS and from == TITLE):
		world.fire.fuel = 5.0 # it never burns down here
		world.fire.set_heat(1.0)

func _new_game() -> void:
	Save.clear()
	await _start()

## Into the day: where it was saved, or from the beginning
func _start() -> void:
	if black.modulate.a > 0.5 or pages[TITLE].process_mode == Node.PROCESS_MODE_DISABLED:
		return
	pages[TITLE].process_mode = Node.PROCESS_MODE_DISABLED
	await create_tween().tween_property(black, "modulate:a", 1.0, 1.0).finished
	var p: CharacterBody3D = world.player
	world.set_process_unhandled_input(true)
	p.set_process_unhandled_input(true)
	p.held = false
	p.rotation = face
	p.cam.rotation.x = 0.0
	world.evening.show_at(world.evening.AFTERNOON)
	world.evening.set_process(true)
	begin()
	black.modulate.a = 0.0 # the day has a black of its own, and fades it

func begin() -> void:
	begun = true
	_show(NONE)
	_mouse(false)
	world.begin_day()
	if world.day_one:
		if not Save.restore(world.day_one):
			world.day_one.wake()
	Settings.apply(world)

func _pause() -> void:
	if world.day_one:
		world.day_one.keep_now()
	_stop()
	_focus(1.0, 0.35)
	_show(ESC)

func _stop() -> void:
	get_tree().paused = true
	Engine.time_scale = 0.0
	_mouse(true)

## Unfolds the paper map, but not in the middle of a scene
func _open_map() -> void:
	var d: Node = world.day_one
	if not d or d.busy or d.over or world.player.held:
		return
	_stop()
	_focus(1.0, 0.25)
	paper.unfold(d.places)
	_tick("paper", 4.0)
	_show(MAP)

func _mouse(free: bool) -> void:
	if world.player.play: # a picture run leaves the mouse alone
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED

func _go_on() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0

func _resume() -> void:
	_show(NONE)
	_focus(0.0, 0.2)
	_mouse(false)
	_go_on()

func _settings() -> void:
	from = now
	if from == ESC:
		_focus(0.0, 0.25)
	_show(SETTINGS)
	_show_tab(tab)
	tabs[tab][0].grab_focus()

func _back() -> void:
	Settings.write()
	if from == ESC:
		_focus(1.0, 0.25)
	_show(from)

## Loads the day again, or the title
func _again(day: bool) -> void:
	begun = day
	if day:
		Save.restart_day()
	elif world.day_one and world.day_one.can_save():
		Save.keep(world.day_one)
	_go_on()
	get_tree().reload_current_scene()

func _exit_tree() -> void:
	_go_on()

func _input(e: InputEvent) -> void:
	if waiting:
		if not e.is_pressed() or not (e is InputEventKey or e is InputEventMouseButton):
			return
		get_viewport().set_input_as_handled()
		var k := Settings.code(e)
		if e is InputEventKey and k in Settings.TAKEN:
			if k != KEY_ESCAPE:
				return
		elif k:
			Settings.give(waiting, k)
		_show_tab("Controls")
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		match now:
			NONE: _pause()
			ESC, MAP: _resume()
			SETTINGS: _back()
	elif Settings.hit(e, "map") and now in [NONE, MAP]:
		get_viewport().set_input_as_handled()
		if now == MAP:
			_resume()
		else:
			_open_map()
