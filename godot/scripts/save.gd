extends RefCounted
## The saved game, in user://save.dat: it outlives closing, building and exporting the game. Saved by itself at each step
## of the story and every few seconds, never in the middle of a scene. scripts/menu.gd loads it with Continue.
## Everything is static. `on` is only set when the game itself is played, so checks and picture runs never touch it.

const VERSION := 1
const EVERY := 8.0 # seconds between saves
static var file := "user://save.dat"
static var on := false

## The saved game, or an empty dictionary if there is none that can be used
static func read() -> Dictionary:
	if not on or not FileAccess.file_exists(file):
		return {}
	var f := FileAccess.open(file, FileAccess.READ)
	if not f or f.get_length() < 8:
		return {}
	var all: Variant = f.get_var()
	if all is Dictionary and all.get("version") == VERSION and all.get("now") is Dictionary and _steps().has(all.now.get("step")):
		return all
	return {}

static func exists() -> bool:
	return not read().is_empty()

## Where Continue goes on, in words
static func where() -> String:
	var all := read()
	if not all:
		return ""
	var one: GDScript = load("res://scripts/day_one.gd")
	var step: int = _steps()[all.now.step]
	var t := Time.get_datetime_dict_from_unix_time(FileAccess.get_modified_time(file) + Time.get_time_zone_from_system().bias * 60)
	return "Day %d: %s   ·   Saved %d %s, %02d:%02d" % [3 if step >= one.DAWN else 2 if step >= one.MORNING else 1, one.GOALS[step], t.day, ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][t.month - 1], t.hour, t.minute]

static func _write(all: Dictionary) -> void:
	# written beside the old one and then put in its place, so that a crash cannot leave half a save
	var f := FileAccess.open(file + ".new", FileAccess.WRITE)
	if not f:
		push_warning("The game could not be saved: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_var(all)
	f.close()
	DirAccess.rename_absolute(file + ".new", file)

static func clear() -> void:
	if on and FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)

## Goes back to the start of this day (docs/story.md): the morning if there has been one, or else no save at all
static func restart_day() -> void:
	var all := read()
	if all.has("left") or all.has("dawn"):
		all.now = all.left if all.has("left") else all.dawn
		_write(all)
	else:
		clear()

## Steps of the story are saved by name, so that new ones can be put in between
static func _steps() -> Dictionary:
	var out := {}
	var all: Dictionary = load("res://scripts/day_one.gd").get_script_constant_map()
	for n: String in all:
		if all[n] is int:
			out[n] = all[n]
	return out

static func keep(d: Node) -> void:
	if not on:
		return
	var w: Node3D = d.world
	var c: Node = d.cold
	var lying := []
	for b: MeshInstance3D in w.wood.lying:
		lying.append([b.transform, b.visible])
	var now := {
		"step": _steps().find_key(d.step), "rested": d.rested, "warned": d.warned, "calls": d.calls, "hare": d.two.hare_at,
		"at": w.player.position, "turn": w.player.rotation.y, "tilt": w.player.cam.rotation.x,
		"hour": w.evening.now, "hold": w.evening.hold, "morning": w.evening.morning and not w.evening.peek,
		"fuel": w.fire.fuel, "heat": w.fire.heat, "used": w.fire.used, "burning": w.fire.burning, "catching": w.fire.catching,
		"carried": w.wood.carried, "lying": lying,
		"kit": w.kit.global_transform, "kit_there": w.kit.visible, "bar_there": d.ration.bar.visible, "eaten": d.ration.eaten if d.ration.his else 0.0,
		"warmth": c.warmth, "health": c.health, "food": c.food, "said": c.said,
		"found": d.places.found, "marks": d.places.marks, "wet": c.wet, "his": c.his_life, "breath": w.player.breath, "noon": w.evening.noon, "melted": w.evening.melted, "crossing": d.crossing.keep(), "wild": d.wild.keep(), "three": d.three.keep()}
	var all := {"version": VERSION, "now": now}
	var old := read()
	if d.step >= d.MORNING:
		all.dawn = old.get("dawn", now)
	if d.step >= d.ICE: # from here on dying leads back to when he left for the lake (docs/story.md)
		all.left = old.get("left", now)
		all.mark = old.get("mark", "ICE")
		# and on the way back to the camp, or to the shore before the wolves come, and on Day 3 to the morning or the end of the trail
		var mark := "STATION" if d.step >= d.STATION else "ONWARD" if d.step >= d.ONWARD else "OVER_ICE" if d.step >= d.OVER_ICE else "BLOOD" if d.step >= d.BLOOD else "DAWN" if d.step >= d.DAWN else "HOWL" if d.step >= d.HOWL else "RACE" if d.step >= d.RACE else "ICE"
		if all.mark != mark:
			all.mark = mark
			all.left = now.duplicate(true)
			all.left.health = maxf(now.health, 0.9) # never so weak that it cannot be won
			all.left.warmth = maxf(now.warmth, 0.6)
			all.left.wet = 0.0
	_write(all)

## Puts a day that has just begun back to where it was saved
static func restore(d: Node) -> bool:
	var all := read()
	if not all:
		return false
	var s: Dictionary = all.now
	var w: Node3D = d.world
	d.step = _steps()[s.step]
	d.lines.clear()
	d.rested = s.rested
	d.warned = s.warned
	d.calls = s.calls
	w.player.position = s.at + Vector3.UP * 0.03
	w.player.velocity = Vector3.ZERO
	w.player.rotation.y = s.turn
	w.player.cam.rotation.x = s.tilt
	d.safe = s.at
	w.evening.peek = false
	w.evening.morning = s.morning
	w.evening.hold = s.hold
	w.evening.noon = s.get("noon", 0.0)
	w.evening.melted = s.get("melted", 0.0)
	w.evening.show_at(s.hour)
	w.tomas.set_treated(d.step >= d.GATHER)
	w.kit.global_transform = s.kit
	w.kit.visible = s.kit_there
	for i in mini(s.lying.size(), w.wood.lying.size()):
		w.wood.lying[i].transform = s.lying[i][0]
		w.wood.lying[i].visible = s.lying[i][1]
	w.wood.carry(s.carried)
	if s.used > 0.0:
		w.fire.lay(ceili(s.fuel))
		w.fire.fuel = s.fuel
		w.fire.set_heat(s.used) # the soot and ash of the hottest it has been
		w.fire.set_heat(s.heat)
		w.fire._draw_wood(s.fuel)
		w.fire.burning = s.burning
		w.fire.catching = s.catching
	d.ration.bar.visible = s.bar_there
	if s.eaten > 0.0 and d.step < d.MORNING:
		d.ration.give(w.tomas)
		d.ration.eaten = s.eaten
	if d.step > d.RADIO:
		d.put_radio()
	if d.step >= d.SLEEP:
		d.lay_bed()
	if d.step >= d.MORNING:
		d.two.hare_at = s.get("hare", "hand")
		d.two.resume()
	d.cold.warmth = s.warmth
	d.cold.health = s.health
	d.cold.food = s.food
	d.cold.wet = s.get("wet", 0.0)
	d.cold.his_life = s.get("his", 1.0)
	w.player.breath = s.get("breath", 1.0)
	w.player.winded = w.player.breath < w.player.READY * 0.5
	d.crossing.resume(s.get("crossing", {}))
	d.wild.resume(s.get("wild", {}))
	d.three.resume(s.get("three", {}))
	d.cold.said = s.said
	d.places.found = s.get("found", {}) # older saves have no map
	d.places.marks.clear()
	for m: Variant in s.get("marks", []):
		d.places.marks.append(m if m is Vector3 else Vector3(m.x, m.y, 0)) # the first marks had no colour
	d.next_goal = ""
	if d.GOALS[d.step]:
		d.hud.aim(d.GOALS[d.step])
	else:
		d.hud.goal_left = 0.0
	return true
