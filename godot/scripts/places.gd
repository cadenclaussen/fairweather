extends Node
## What the strip (scripts/strip.gd) and the paper map (scripts/map.gd) show (docs/look.md, "The map"): the fire by the
## wreck, the places the player has found, the flags once found, the next goal, and the marks he puts down himself.
## Everything is in metres from the wreck: x is east and y is south.

const Settings := preload("res://scripts/settings.gd")
# from docs/world.md: how near he must come to have found it, and on which side of its dot the map writes the name
const ALL := {
	"The meadow": [Vector2(-130, -126), 45.0, -1],
	"The camp": [Vector2(340, -850), 40.0, 1],
	"Weather station": [Vector2(-240, -1270), 40.0, -1],
	"The mine": [Vector2(-750, -760), 130.0, -1], # it is only ever seen from a distance
	"The cave": [Vector2(610, -970), 30.0, 1]}
# the lookouts' way over the ice, from the camp to the meadow. Day 2 sets found["flags"] when Wren takes their map.
const FLAGS := [Vector2(256, -780), Vector2(228, -600), Vector2(144, -404), Vector2(-52, -256)]
const MOST := 30 # marks
# the player's flags. No bright red, which is only for Ines's scarf, and no yellow, which is for the lookouts' flags.
const COLOURS: Array[Color] = [Color("2f6fb8"), Color("7cc4e0"), Color("3f8f4a"), Color("a9c34a"), Color("7d4fa8"), Color("d77fae"), Color("f7f3e8"), Color("2b2b30")]

var day: Node
var found := {}
var marks: Array[Vector3] = [] # x, y, and which of COLOURS

func _init(d: Node) -> void:
	day = d

func here() -> Vector2:
	return Vector2(day.player.position.x, day.player.position.z)

## Which way he looks: 0 is north, and it grows to the right
func facing() -> float:
	return -day.player.rotation.y

func home() -> Vector2:
	return Vector2(day.world.fire.position.x, day.world.fire.position.z)

## Name, where it is, and the side its name is written on
func shown() -> Array:
	var out := []
	for n: String in ALL:
		if found.has(n):
			out.append([n, ALL[n][0], ALL[n][2]])
	if day.step >= day.SLEEP and not found.has("The cave"): # not found before Day 4: crossing.gd turns him back
		out.append(["The light", ALL["The cave"][0], 1]) # he has seen it blink, and does not know what it is
	return out

## Where the story goes next, or null when it could be anywhere
func goal() -> Variant:
	var w: Node3D = day.world
	var at: Vector3
	if day.next_goal and day.next_goal == day.GOALS[day.step]:
		return null # nobody has told him yet
	match day.step:
		day.FIND_TOMAS, day.BRING_KIT, day.TELL, day.RADIO, day.SHARE:
			at = day.tomas.global_position
		day.FIND_KIT:
			at = day.kit.global_position
		day.LIGHT, day.WARM, day.HUNGRY, day.NIGHT:
			at = w.fire.global_position
		day.FUEL:
			at = w.wreck.line.cut.call()
		day.FETCH:
			at = day.ration.bar.global_position
		day.SLEEP:
			at = w.at(day.BED.x, day.BED.y)
		_:
			var to: Variant = day.three.goal() if day.step > day.DAY_END else null if day.step < day.MORNING else day.two.goal() if day.step < day.FED else day.crossing.goal()
			if to == null:
				return null
			at = to
	return Vector2(at.x, at.z)

## Puts a flag here, in one of COLOURS
func plant(at: Vector2, colour: int) -> void:
	if marks.size() < MOST:
		marks.append(Vector3(at.x, at.y, colour))

func _process(_dt: float) -> void:
	for n: String in ALL:
		if not found.has(n) and here().distance_to(ALL[n][0]) < ALL[n][1]:
			found[n] = true
			day.hud.aim(n)
	if not found.has("knife") and day.step >= day.COOK and day.hud.goal_left <= 0.0 and not day.next_goal and not day.busy:
		found["knife"] = true
		day.hud.aim("%s   Use your knife" % Settings.key_name("cut"))
	if not found.has("hint") and not day.race.fighting() and day.step >= day.FIND_KIT and day.hud.goal_left <= 0.0 and not day.next_goal and not day.busy:
		found["hint"] = true
		day.hud.aim("%s   Look at the map" % Settings.key_name("map"))

## Draws a small flag on `c`, with the foot of its pole here
static func flag(c: CanvasItem, foot: Vector2, colour: Color, pole: Color, big := 1.0, a := 1.0) -> void:
	var top := foot - Vector2(0, 19) * big
	var cloth := PackedVector2Array([top, top + Vector2(13, 5) * big, top + Vector2(0, 10) * big])
	c.draw_line(foot, top, Color(pole, a), 2.0 * big, true)
	c.draw_colored_polygon(cloth, Color(colour, a))
	cloth.append(top)
	c.draw_polyline(cloth, Color(pole, a), 1.2 * big, true)

## Draws the diamond that marks the next goal, with its middle here
static func diamond(c: CanvasItem, at: Vector2, colour: Color, edge: Color) -> void:
	var shape := PackedVector2Array([Vector2(0, -14), Vector2(11, 0), Vector2(0, 14), Vector2(-11, 0), Vector2(0, -14), Vector2(11, 0)])
	var out := Transform2D(0.0, at) * shape
	c.draw_polyline(out, edge, 4.5, true)
	c.draw_colored_polygon(out.slice(0, 4), colour)
	c.draw_colored_polygon((Transform2D(0.0, Vector2.ONE * 0.33, 0.0, at) * shape).slice(0, 4), edge)

## The outline of a small flame, about 24 high, with its middle at 0
static func flame(at: Vector2, size := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Array in [[Vector2(0, -15), Vector2(2, -8), Vector2(9, -5), Vector2(9, 3)], [Vector2(9, 3), Vector2(9, 15), Vector2(-9, 15), Vector2(-9, 3)], [Vector2(-9, 3), Vector2(-9, -1), Vector2(-6, -3), Vector2(-5, -7)], [Vector2(-5, -7), Vector2(-3, -5), Vector2(-2, -4), Vector2(-2, -2)], [Vector2(-2, -2), Vector2(1, -5), Vector2(1, -10), Vector2(0, -15)]]:
		for i in 7:
			out.append(at + c[0].bezier_interpolate(c[1], c[2], c[3], i / 7.0) * size)
	return out
