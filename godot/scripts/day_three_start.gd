extends "res://scripts/wreck_night.gd"
## For testing: straight to the morning of Day 3, as if the first two days had been played (scenes/day_three.tscn).
## It has a saved game of its own, so the player's is not touched.
const Save := preload("res://scripts/save.gd")

## On in the scene fog_crossing.tscn: it begins by the fire after the elk, just before he goes over the lake
@export var fed := false
## On in the scene station.tscn: it begins on the ledge below the weather station, when he has crossed the lake
@export var over := false

func _open() -> void:
	Save.file = "user://station.dat" if over else "user://fog_crossing.dat" if fed else "user://day_three.dat"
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
	d.cold.health = 0.7
	if over:
		d.step = d.OVER_ICE
		evening.dawn()
		d.three.begin(3)
		d.three.over.begin()
		fire.burn_to(4.0)
		await d.three.over._ashore()
		return
	if not fed:
		d.step = d.DAY_END
		d.three.wake()
		return
	d.step = d.FOG_END
	evening.dawn()
	d.three.begin(3)
	fire.burn_to(4.0)
	player.position = at(3.4, 2.6, 0.05)
	d._turn(tomas.global_position + Vector3.UP * 0.7, 0.05)
	await get_tree().create_timer(1.0).timeout
	await d.hud.fade(0.0, 2.0)
	d._rise()
	d._go(d.FOG_END)
