extends CanvasLayer
## The few words on screen: what E does, what people say, and the goal, which fades away again.

const NAMES := {"Wren": Color("d8dfe8"), "Tomas": Color("ffc26b")}
var prompt := Label.new()
var speech := RichTextLabel.new()
var goal := Label.new()
var dot := Label.new()
var black := ColorRect.new()
var goal_left := 0.0
var bars: Array[ColorRect] = [] # black strips above and below, which show that this is a cutscene

func _ready() -> void:
	var plain := SystemFont.new()
	plain.font_names = PackedStringArray(["Avenir Next", "Segoe UI", "sans-serif"])
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Iowan Old Style", "Palatino", "Georgia", "serif"])
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.modulate.a = 0.0
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(bar, [0.0, float(i), 1.0, float(i)])
		add_child(bar)
		bars.append(bar)
	add_child(black)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label(prompt, plain, 21, [0.0, 0.565, 1.0, 0.61])
	_label(dot, plain, 18, [0.0, 0.48, 1.0, 0.52])
	dot.text = "·"
	dot.modulate.a = 0.5
	_label(goal, serif, 27, [0.0, 0.10, 1.0, 0.16])
	goal.modulate.a = 0.0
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

func ask(what: String) -> void:
	prompt.text = "E   " + what if what else ""

func says(who: String, what: String) -> void:
	speech.text = "[center][color=#%s]%s[/color]   %s[/center]" % [NAMES[who].to_html(false), who, what] if what else ""

func aim(what: String) -> void:
	goal.text = what
	goal_left = 7.0

func cutscene(on: bool) -> void:
	if on:
		goal_left = 0.0 # nothing but the picture and the voice
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(bars[0], "anchor_bottom", 0.09 if on else 0.0, 0.8)
	t.tween_property(bars[1], "anchor_top", 0.91 if on else 1.0, 0.8)
	t.tween_property(dot, "modulate:a", 0.0 if on else 0.5, 0.4)

func fade(to: float, seconds: float) -> void:
	await create_tween().tween_property(black, "modulate:a", to, seconds).finished

func _process(dt: float) -> void:
	goal_left = maxf(0.0, goal_left - dt)
	goal.modulate.a = clampf(minf(goal_left, 7.0 - goal_left) / 1.2, 0.0, 1.0)
