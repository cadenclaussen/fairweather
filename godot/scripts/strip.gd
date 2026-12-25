extends Control
## The thin strip at the top of the screen: which way things are, and nothing about the land (docs/look.md, "The map").

const Places := preload("res://scripts/places.gd")
const WIDE := deg_to_rad(72.0) # how far to each side it reaches
const PALE := Color("f3ede2")
const FIRE := Color("ffb648")
const GOAL := Color("ffd28a")
const APART := 26.0 # the least room between the flame and the diamond
const DARK := Color(0.024, 0.035, 0.063, 0.75)
const LINE := 42.0
const ROW := 59.0 # where the things are, under the line
var places: Node
var font := FontVariation.new()
var back := GradientTexture2D.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font.base_font = load("res://assets/fonts/Cinzel.ttf")
	font.variation_opentype = {"wght": 600}
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(DARK, 0.42), Color(DARK, 0.0)])
	back.gradient = g
	back.fill_to = Vector2(0.0, 1.0)

func _process(_dt: float) -> void:
	if modulate.a > 0.0:
		queue_redraw()

## How far to the side of the view this is, from -PI to PI
func side(at: Vector2) -> float:
	var to: Vector2 = at - places.here()
	return angle_difference(places.facing(), atan2(to.x, -to.y))

func _x(a: float) -> float:
	return size.x * (0.5 + a / WIDE * 0.47)

func _clear(a: float) -> float:
	return clampf((WIDE - absf(a)) / 0.2, 0.0, 1.0) # things fade in and out at the ends

func _word(text: String, x: float, y: float, big: int, a: float) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_string_outline(font, Vector2(x - w / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 6, Color(DARK, DARK.a * a))
	draw_string(font, Vector2(x - w / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(PALE, a))

## Something behind him waits at the end of the strip, with an arrow. Gives where to draw it.
func _held(at: Vector2, colour: Color) -> float:
	var a := side(at)
	if absf(a) <= WIDE:
		return _x(a)
	var s := signf(a)
	var x := _x(s * WIDE)
	draw_polyline(PackedVector2Array([Vector2(x + s * 19, ROW - 6), Vector2(x + s * 25, ROW), Vector2(x + s * 19, ROW + 6)]), colour, 2.5, true)
	return x

func _draw() -> void:
	if not places:
		return
	draw_texture_rect(back, Rect2(-global_position, Vector2(get_viewport_rect().size.x, size.y * 1.5)), false) # across the whole screen, so that it has no sides
	draw_line(Vector2(size.x * 0.03, LINE), Vector2(size.x * 0.97, LINE), Color(PALE, 0.5), 1.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(size.x / 2 - 6, 2), Vector2(size.x / 2 + 6, 2), Vector2(size.x / 2, 10)]), PALE)
	for i in 24:
		var a := angle_difference(places.facing(), i * TAU / 24.0)
		if absf(a) > WIDE:
			continue
		if i % 3:
			draw_line(Vector2(_x(a), LINE - 11), Vector2(_x(a), LINE - 3), Color(PALE, 0.6 * _clear(a)), 1.5, true)
		else:
			_word(["N", "NE", "E", "SE", "S", "SW", "W", "NW"][i / 3], _x(a), LINE - 7, 17 if i % 6 else 25, _clear(a))
	for m: Vector3 in places.marks:
		var a := side(Vector2(m.x, m.y))
		Places.flag(self, Vector2(_x(a) - 4.0, ROW + 9), Places.COLOURS[int(m.z)], PALE if int(m.z) == 7 else DARK, 0.95, _clear(a))
	if places.found.has("flags"):
		for f: Vector2 in places.FLAGS:
			var a := side(f)
			var p := Vector2(_x(a), ROW)
			draw_line(p + Vector2(0, 8), p - Vector2(0, 9), Color(PALE, _clear(a)), 1.5, true)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(10, -5), p + Vector2(0, -1)]), Color(1.0, 0.82, 0.12, _clear(a)))
	# names that would run into each other are left out, and the one nearest the middle is kept
	var all: Array = places.shown()
	all.sort_custom(func(p: Array, q: Array) -> bool: return absf(side(p[1])) < absf(side(q[1])))
	var taken: Array[Vector2] = []
	for p: Array in all:
		var a := side(p[1])
		if absf(a) > WIDE:
			continue
		draw_circle(Vector2(_x(a), ROW), 5.0, Color(PALE, _clear(a)), true, -1.0, true)
		var half := font.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / 2.0 + 8.0
		if taken.all(func(t: Vector2) -> bool: return absf(t.x - _x(a)) > t.y + half):
			taken.append(Vector2(_x(a), half))
			_word(p[0], _x(a), ROW + 25, 16, _clear(a))
	# the diamond stays where the goal is, and the flame moves aside for it
	var g: Variant = places.goal()
	var x := _held(places.home(), FIRE)
	if g != null:
		var there := _held(g, GOAL)
		if absf(x - there) < APART:
			var way := signf(x - there) if absf(x - there) > 1.0 else 1.0
			if absf(there + way * APART - size.x / 2.0) > size.x * 0.47:
				way = -way # there is no room beyond the end of the strip
			x = there + way * APART
		Places.diamond(self, Vector2(there, ROW), GOAL, DARK)
	var f := Places.flame(Vector2(x, ROW), 0.95)
	draw_polyline(f, DARK, 4.0, true)
	draw_colored_polygon(f, FIRE)
