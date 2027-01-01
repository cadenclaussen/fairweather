extends "res://scripts/places.gd"
## What the strip and the paper map show while the open day is only a test (open_day.gd): every place, found or not.
## The goal is the place P last went to.

# the side of its dot each name is written on
const SIDES := {"cabin": -1, "tower": -1, "spring": 1, "waterfall": 1, "bridge": 1, "grove": 1, "graves": -1, "crewman": 1, "old_bear": 1, "fire_1": -1, "fire_2": 1, "fire_3": -1, "radio_1": 1, "radio_2": 1}

func home() -> Vector2:
	return day.FIRE

func shown() -> Array:
	var out := []
	for s: Array in day.SPOTS:
		out.append([day.NAMES[s[0]], s[1], SIDES[s[0]]])
	for n: String in ["The meadow", "The camp", "Weather station", "The mine", "The cave"]:
		out.append([n, ALL[n][0], 1 if n == "Weather station" else ALL[n][2]])
	return out

func goal() -> Variant:
	return null if day.on < 0 else day.SPOTS[day.on][1]

func _process(_dt: float) -> void:
	pass # nothing has to be found
