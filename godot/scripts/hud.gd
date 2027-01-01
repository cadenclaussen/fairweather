extends CanvasLayer
## The few words on screen: what E does, what people say, and the goal, which fades away again.

const NAMES := {"Wren": Color("d8dfe8"), "Tomas": Color("ffc26b"), "Ines": Color("f0a8a0"), "Radio": Color("9fd6c0"),
	"Lookout": Color("cfe3b4"), "Lookout 2": Color("e6cdb0")} # two men, told apart by their colour
const Settings := preload("res://scripts/settings.gd")
var prompt := Label.new()
var speech := RichTextLabel.new()
var goal := Label.new()
var dot := Label.new()
var black := ColorRect.new()
var goal_left := 0.0
var rings := ColorRect.new() # the edge of the binoculars
var deep := ColorRect.new() # under water
var kept := Label.new() # says that the game has been saved
var kept_left := 0.0
var ice := ColorRect.new() # frost over the view, under everything else
var ice_mat := ShaderMaterial.new()
var flare := ColorRect.new() # the heat when he stands in the fire
var bite := ColorRect.new() # a wolf has bitten him
var bitten := 0.0
var health := Control.new()
var left := ColorRect.new() # what is left of it
var strip: Control = preload("res://scripts/strip.gd").new() # which way things are
var marks: ColorRect = preload("res://scripts/sound_marks.gd").new() # where sounds come from, if he wants to see it
var bars: Array[ColorRect] = [] # black strips above and below, which show that this is a cutscene

func _ready() -> void:
	var plain := SystemFont.new()
	plain.font_names = PackedStringArray(["Avenir Next", "Segoe UI", "sans-serif"])
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Iowan Old Style", "Palatino", "Georgia", "serif"])
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.modulate.a = 0.0
	ice_mat.shader = load("res://shaders/frost.gdshader")
	ice_mat.set_shader_parameter("grown", load("res://assets/made/frost.png"))
	ice.material = ice_mat
	ice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ice.visible = false
	_place(ice, [0.0, 0.0, 1.0, 1.0])
	add_child(ice)
	var hot := ShaderMaterial.new()
	hot.shader = load("res://shaders/burn.gdshader")
	flare.material = hot
	flare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flare.visible = false
	_place(flare, [0.0, 0.0, 1.0, 1.0])
	add_child(flare)
	var red := ShaderMaterial.new()
	red.shader = load("res://shaders/bite.gdshader")
	bite.material = red
	bite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bite.visible = false
	_place(bite, [0.0, 0.0, 1.0, 1.0])
	add_child(bite)
	var round_mat := ShaderMaterial.new()
	round_mat.shader = load("res://shaders/lenses.gdshader")
	rings.material = round_mat
	rings.visible = false
	var murk := ShaderMaterial.new()
	murk.shader = load("res://shaders/under.gdshader")
	deep.material = murk
	deep.modulate.a = 0.0
	for c: ColorRect in [deep, rings]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(c, [0.0, 0.0, 1.0, 1.0])
		add_child(c)
	_place(health, [0.03, 0.945, 0.15, 0.951])
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: ColorRect in [ColorRect.new(), left]:
		c.color = Color(0.92, 0.95, 1.0, 0.8) if c == left else Color(0.0, 0.0, 0.0, 0.45)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(c, [0.0, 0.0, 1.0, 1.0])
		health.add_child(c)
	add_child(health)
	_place(strip, [0.22, 0.012, 0.78, 0.115])
	add_child(strip)
	add_child(marks)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(bar, [0.0, float(i), 1.0, float(i)])
		add_child(bar)
		bars.append(bar)
	add_child(black)
	_place(black, [0.0, 0.0, 1.0, 1.0]) # a preset would keep its size, which is nothing
	_label(prompt, plain, 21, [0.0, 0.565, 1.0, 0.61])
	prompt.add_theme_constant_override("outline_size", 9) # also to be read on white paper and on snow
	prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label(dot, plain, 18, [0.0, 0.48, 1.0, 0.52])
	dot.text = "·"
	dot.modulate.a = 0.5
	_label(goal, serif, 27, [0.0, 0.125, 1.0, 0.185])
	goal.modulate.a = 0.0
	_label(kept, plain, 17, [0.86, 0.935, 0.98, 0.965])
	kept.text = "Saved"
	kept.modulate.a = 0.0
	speech.bbcode_enabled = true
	speech.scroll_active = false
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech.add_theme_font_override("normal_font", plain)
	speech.add_theme_font_size_override("normal_font_size", 25)
	speech.add_theme_constant_override("outline_size", 7)
	speech.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_place(speech, [0.2, 0.80, 0.8, 0.93])
	add_child(speech)

func _place(c: Control, a: Array) -> void:
	c.anchor_left = a[0]
	c.anchor_top = a[1]
	c.anchor_right = a[2]
	c.anchor_bottom = a[3]

func _label(l: Label, font: Font, size: int, a: Array) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	_place(l, a)
	add_child(l)

## What E does here. With `can` off it only says what is missing, without the key.
func ask(what: String, can := true) -> void:
	prompt.text = (Settings.key_name("use") + "   " if can else "") + what if what else ""

func says(who: String, what: String) -> void:
	speech.text = "[center][color=#%s]%s[/color]   %s[/center]" % [NAMES[who].to_html(false), who.trim_suffix(" 2"), what] if what else ""

func frost(much: float, pale: float) -> void:
	ice.visible = much > 0.004
	ice_mat.set_shader_parameter("amount", much)
	ice_mat.set_shader_parameter("pale", pale)

func burn(much: float) -> void:
	flare.visible = much > 0.0
	(flare.material as ShaderMaterial).set_shader_parameter("amount", much)

## The two round holes of the binoculars
func lenses(on: bool) -> void:
	rings.visible = on

## Dark water over the view
func water(to: float, seconds: float) -> void:
	create_tween().tween_property(deep, "modulate:a", to, seconds)

func show_health(h: float) -> void:
	left.anchor_right = h

func aim(what: String) -> void:
	goal.text = what
	goal_left = 7.0

func cutscene(on: bool) -> void:
	if on:
		goal_left = 0.0 # nothing but the picture and the voice
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(bars[0], "anchor_bottom", 0.09 if on else 0.0, 0.8)
	t.tween_property(bars[1], "anchor_top", 0.91 if on else 1.0, 0.8)
	t.tween_property(health, "modulate:a", 0.0 if on else 1.0, 0.4)
	t.tween_property(strip, "modulate:a", 0.0 if on else 1.0, 0.4)
	t.tween_property(marks, "modulate:a", 0.0 if on else 1.0, 0.4)
	t.tween_property(dot, "modulate:a", 0.0 if on else 0.5, 0.4)

func fade(to: float, seconds: float) -> void:
	await create_tween().tween_property(black, "modulate:a", to, seconds).finished

func _process(dt: float) -> void:
	bitten = move_toward(bitten, 0.0, dt * 0.9)
	bite.visible = bitten > 0.0
	(bite.material as ShaderMaterial).set_shader_parameter("amount", bitten)
	kept_left = maxf(0.0, kept_left - dt)
	kept.modulate.a = 0.75 * clampf(minf(kept_left, 2.5 - kept_left) / 0.4, 0.0, 1.0)
	goal_left = maxf(0.0, goal_left - dt)
	goal.modulate.a = clampf(minf(goal_left, 7.0 - goal_left) / 1.2, 0.0, 1.0)
