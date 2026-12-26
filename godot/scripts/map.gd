extends Control
## Wren's folded paper map, over the view out of focus. scripts/menu.gd opens it and stops the game while it is open.
## The land is one picture, drawn by docs/map/maps/source/paper.html from the land of the game. What can change is
## drawn here: the fire, the places found, the flags, the goal, the marks, and where Wren stands.

const Settings := preload("res://scripts/settings.gd")
const Places := preload("res://scripts/places.gd")
const INK := Color("33271a")
const PAPER := Color(0.918, 0.878, 0.76, 0.9)
const FIRE := Color("c4661a")
const GOAL := Color("a8660c")
const GOLD := Color("ffd28a")
const BOX := 50.0 # the room for each flag to choose from
# what the picture shows, in metres from the wreck
const FROM := Vector2(-1280, -1720)
const LAND := Vector2(2560, 2240)
var places: Node
var sheet := Control.new()
var land := TextureRect.new()
var over := Control.new()
var hint := Label.new()
var tray := Control.new() # the eight flags to choose from
var colour := 0 # the one chosen
var hand := FontVariation.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.base_font = load("res://assets/fonts/Caveat.ttf")
	hand.variation_opentype = {"wght": 700}
	add_child(sheet)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.gui_input.connect(_touched)
	sheet.draw.connect(_shadow)
	land.texture = load("res://assets/made/map.jpg")
	var worn := ShaderMaterial.new()
	worn.shader = load("res://shaders/old_paper.gdshader")
	land.material = worn
	land.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	land.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for c: Control in [land, over]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.add_child(c)
	over.draw.connect(_draw_over)
	var plain := SystemFont.new()
	plain.font_names = PackedStringArray(["Avenir Next", "Segoe UI", "sans-serif"])
	hint.add_theme_font_override("font", plain)
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(0.953, 0.929, 0.886, 0.85))
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_left = 40
	hint.offset_bottom = -34
	add_child(hint)
	tray.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	tray.offset_left = 32
	tray.offset_right = 32 + BOX * 4
	tray.offset_top = -152 - BOX * 2
	tray.offset_bottom = -152
	tray.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tray.gui_input.connect(_choose)
	tray.draw.connect(_draw_tray)
	add_child(tray)
	resized.connect(_lay)
	_lay()

func _lay() -> void:
	var tall := minf(size.y * 0.94, size.x * 0.94 * LAND.y / LAND.x)
	sheet.size = Vector2(tall * LAND.x / LAND.y, tall)
	sheet.position = (size - sheet.size) / 2.0
	(land.material as ShaderMaterial).set_shader_parameter("big", sheet.size)
	sheet.pivot_offset = sheet.size / 2.0
	sheet.rotation = -0.008

func unfold(p: Node) -> void:
	places = p
	places.found["hint"] = true
	hint.text = "%s   Close\nClick   Put a flag down,\nor take one away" % Settings.key_name("map")
	over.queue_redraw()
	modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(self, "modulate:a", 1.0, 0.25)

func on_paper(at: Vector2) -> Vector2:
	return (at - FROM) / LAND * sheet.size

func on_land(p: Vector2) -> Vector2:
	return FROM + p / sheet.size * LAND

func _click(e: InputEvent) -> bool:
	return e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT

## A click puts the chosen flag down, or takes away the one it hits
func _touched(e: InputEvent) -> void:
	if not _click(e) or not Rect2(Vector2.ZERO, sheet.size).has_point(e.position):
		return
	var hit := -1
	var near := 14.0
	for i in places.marks.size():
		var foot := on_paper(Vector2(places.marks[i].x, places.marks[i].y))
		var d: float = minf(e.position.distance_to(foot), e.position.distance_to(foot + Vector2(5, -13)))
		if d < near:
			near = d
			hit = i
	if hit >= 0:
		places.marks.remove_at(hit)
	else:
		places.plant(on_land(e.position), colour)
	over.queue_redraw()

func _choose(e: InputEvent) -> void:
	if _click(e):
		colour = clampi(int(e.position.y / BOX), 0, 1) * 4 + clampi(int(e.position.x / BOX), 0, 3)
		tray.queue_redraw()

func _draw_tray() -> void:
	for i in 8:
		var at := Vector2(i % 4, i / 4) * BOX
		var chosen := i == colour
		tray.draw_rect(Rect2(at + Vector2(3, 3), Vector2(BOX - 6, BOX - 6)), Color(PAPER, 1.0 if chosen else 0.72))
		if chosen:
			tray.draw_rect(Rect2(at + Vector2(3, 3), Vector2(BOX - 6, BOX - 6)), GOLD, false, 3.0)
		Places.flag(tray, at + Vector2(19, 38), Places.COLOURS[i], INK, 1.3)

func _shadow() -> void:
	for i in 10:
		sheet.draw_rect(Rect2(Vector2(-i * 2.0, 10.0 - i * 2.0), sheet.size + Vector2.ONE * i * 4.0), Color(0, 0, 0, 0.035))

func _word(text: String, at: Vector2, side: int, big := 27) -> void:
	var w := hand.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var p := at + Vector2(18.0 if side > 0 else -18.0 - w if side < 0 else -w / 2.0, big * 0.3)
	var frame := on_paper(Vector2.ZERO + FROM + Vector2(80, 80)).x + 2.0 # the names stay inside it
	p.x = clampf(p.x, frame, sheet.size.x - frame - w)
	over.draw_string_outline(hand, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 9, PAPER)
	over.draw_string(hand, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, INK)

## A small picture in ink for each place, so that he knows it without reading. Lines of x, y, about 22 across.
const SIGNS := {
	"Trapper's cabin": [[-10, -1, 0, -10, 10, -1], [-7, -3, -7, 8, 7, 8, 7, -3], [-2, 8, -2, 2, 2, 2, 2, 8], [5, -6, 5, -11]],
	"Lookout tower": [[-5, -3, -8, 10], [5, -3, 8, 10], [-7, 5, 6, 0], [7, 5, -6, 0], [-6, -3, 6, -3], [-5, -3, -5, -8, 5, -8, 5, -3], [-8, -8, 0, -13, 8, -8]],
	"Hot spring": [[-9, 5, -5, 8, 0, 9, 5, 8, 9, 5, 5, 3, 0, 2, -5, 3, -9, 5], [-4, -1, -6, -4, -3, -7, -5, -10], [0, -1, -2, -4, 1, -7, -1, -11], [4, -1, 2, -4, 5, -7, 3, -10]],
	"Frozen waterfall": [[-10, -8, -5, -9, 5, -9, 10, -8], [-5, -9, -5, 3], [-2, -9, -2, 7], [1, -9, 1, 5], [4, -9, 4, 8], [-9, 9, -5, 7, 0, 10, 5, 8, 9, 9]],
	"Rope bridge": [[-10, -8, -10, 6], [10, -8, 10, 6], [-10, -7, -5, -2, 0, -1, 5, -2, 10, -7], [-10, 2, -5, 5, 0, 6, 5, 5, 10, 2], [-5, -2, -5, 5], [0, -1, 0, 6], [5, -2, 5, 5]],
	"Dead grove": [[0, 10, 0, -10], [0, 2, -6, -5, -6, -9], [-4, -3, -9, -4], [0, -1, 6, -7], [3, -4, 8, -3], [0, -6, -3, -11]],
	"Graves": [[-5, 9, -5, -6], [-9, -2, -1, -2], [5, 9, 5, -3], [2, 1, 8, 1]],
	"Missing crewman": [[-7, -7, 7, 7], [7, -7, -7, 7]],
	"The old bear": [[-6, 4, -4, 0, 0, -2, 4, 0, 6, 4, 4, 8, 0, 7, -4, 8, -6, 4], [-8, -3, -8, -5], [-3, -7, -3, -9], [3, -7, 3, -9], [8, -3, 8, -5]],
	"Signal fire 1": [[-9, 9, 8, 4], [9, 9, -8, 4], [0, 4, -5, 0, -3, -5, -2, -3, 1, -11, 5, -3, 4, 2, 0, 4]],
	"The camp": [[-10, 8, 0, -9, 10, 8, -10, 8], [0, -9, -3, 8], [0, -9, 3, 8]],
	"Weather station": [[0, 9, 0, -9], [-6, 9, 0, 0, 6, 9], [-7, -9, 7, -9], [-7, -9, -7, -5], [7, -9, 9, -6, 5, -6, 7, -9]],
	"The mine": [[-9, 8, -9, -3, -5, -8, 5, -8, 9, -3, 9, 8], [-5, 8, -5, -3, 5, -3, 5, 8]],
	"The cave": [[-10, 8, -8, -3, -3, -8, 4, -7, 9, -1, 10, 8, -10, 8], [-5, 8, -4, 1, 0, -2, 4, 1, 5, 8]],
	"The light": [[0, -3, 0, -10], [0, 3, 0, 10], [-3, 0, -10, 0], [3, 0, 10, 0], [-3, -3, -6, -6], [3, 3, 6, 6], [3, -3, 6, -6], [-3, 3, -6, 6]],
	"The meadow": [[0, 9, 0, -2], [0, 4, -5, 0], [0, 6, 5, 2], [0, -2, -4, -5, -3, -9, 0, -7, 3, -9, 4, -5, 0, -2]]}

func _sign(what: String, at: Vector2) -> void:
	var lines: Array = SIGNS["Signal fire 1" if what.begins_with("Signal") else what] if SIGNS.has(what) or what.begins_with("Signal") else []
	if lines.is_empty():
		over.draw_circle(at, 5.0, INK, true, -1.0, true)
	for pass_ in 2: # the paper shows round it, so that it can be read over trees and slopes
		for l: Array in lines:
			var line := PackedVector2Array()
			for i in range(0, l.size(), 2):
				line.append(at + Vector2(l[i], l[i + 1]))
			over.draw_polyline(line, Color(PAPER, 0.95) if pass_ == 0 else INK, 6.5 if pass_ == 0 else 1.9, true)

func _draw_over() -> void:
	if not places:
		return
	# where it was folded
	for i in 4:
		var across := i < 3
		var at := sheet.size.x * (i + 1) / 4.0 if across else sheet.size.y / 2.0
		for l: Array in [[0.0, Color(0.3, 0.22, 0.1, 0.22)], [1.6, Color(1, 1, 1, 0.3)]]:
			var a := Vector2(at + l[0], 0) if across else Vector2(0, at + l[0])
			over.draw_line(a, a + (Vector2(0, sheet.size.y) if across else Vector2(sheet.size.x, 0)), l[1], 1.6, true)
	if places.found.has("flags"):
		for i in places.FLAGS.size() - 1:
			for k in 3:
				var f := on_paper(places.FLAGS[i].lerp(places.FLAGS[i + 1], k / 3.0))
				over.draw_line(f, f - Vector2(0, 15), INK, 1.5, true)
				over.draw_colored_polygon(PackedVector2Array([f + Vector2(0, -15), f + Vector2(9, -11), f + Vector2(0, -7)]), Color("c99a12"))
	for p: Array in places.shown():
		_sign(p[0], on_paper(p[1]))
		_word(p[0], on_paper(p[1]), p[2])
	# close to the camp Wren would stand on top of the flame, so it is drawn beside him
	var me := on_paper(places.here())
	var fire := on_paper(places.home())
	var goal: Variant = places.goal()
	if me.distance_to(fire) < 24.0:
		fire = me + Vector2(25, 1)
	var f := Places.flame(fire, 0.9)
	over.draw_polyline(f, PAPER, 5.0, true)
	over.draw_colored_polygon(f, FIRE)
	_word("The wreck", fire + Vector2(6, 0), 1)
	if goal != null:
		var g := on_paper(goal)
		if g.distance_to(on_paper(places.home())) < 24.0:
			g = fire + Vector2(0, -31) # at the camp: over the flame
		elif places.shown().any(func(p: Array) -> bool: return on_paper(p[1]).distance_to(g) < 12.0):
			var clear := func(q: Vector2) -> float: return places.shown().map(func(p: Array) -> float: return on_paper(p[1]).distance_to(q)).min()
			g += Vector2(0, -27) if clear.call(g + Vector2(0, -27)) >= 26.0 else Vector2(0, 24) # over its little picture, or under it
		Places.diamond(over, g, GOAL, PAPER)
	for m: Vector3 in places.marks:
		Places.flag(over, on_paper(Vector2(m.x, m.y)), Places.COLOURS[int(m.z)], INK, 1.15)
	var arrow := PackedVector2Array()
	for q: Vector2 in [Vector2(0, -15), Vector2(10, 12), Vector2(0, 6), Vector2(-10, 12), Vector2(0, -15)]:
		arrow.append(me + q.rotated(places.facing()) * 0.95)
	over.draw_polyline(arrow, PAPER, 6.0, true)
	over.draw_colored_polygon(arrow.slice(0, 4), INK)
