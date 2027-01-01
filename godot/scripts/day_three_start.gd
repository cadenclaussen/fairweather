extends "res://scripts/wreck_night.gd"
## For testing: straight to the morning of Day 3, as if the first two days had been played (scenes/day_three.tscn).
## It has a saved game of its own, so the player's is not touched.
const Save := preload("res://scripts/save.gd")

func _open() -> void:
	Save.file = "user://day_three.dat"
	super()

## Asked for by day_one.gd in place of how a new game begins
func wakes() -> void:
	var d := day_one
	d.opening.kill()
	d.lines.clear()
	d.hud.goal_left = 0.0
	d.hud.black.modulate.a = 1.0
	evening.hold = 1.0
	tomas.set_treated(true)
	tomas.beat()
	d.two.begin()
	d.lay_bed()
	fire.lay(5)
	d.crossing.seen = {"scarf": true}
	d.places.found["flags"] = true
	d.step = d.DAY_END
	d.cold.health = 0.7
	d.three.wake()
