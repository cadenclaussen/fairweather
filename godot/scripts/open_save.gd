extends RefCounted
## The saved game of the open day (docs/exploring.md), in user://open_day.dat. It has a file of its own, so that it never touches the one of
## Days 1 and 2 (save.gd). open_day.gd saves every few seconds and when something has happened, never in the middle of a scene, and goes on from
## it when it is opened again. Anything new that changes on this day must be added to both keep() and restore(), unless it is in `had` of built.gd.
## Everything is static. `on` is only set when the game itself is played, so checks and picture runs never touch it.

const VERSION := 1
const EVERY := 8.0 # seconds between saves
static var file := "user://open_day.dat"
static var on := false

## The saved game, or an empty dictionary if there is none that can be used
static func read() -> Dictionary:
	if not on or not FileAccess.file_exists(file):
		return {}
	var f := FileAccess.open(file, FileAccess.READ)
	if not f or f.get_length() < 8:
		return {}
	var all: Variant = f.get_var()
	return all if all is Dictionary and all.get("version") == VERSION and all.get("had") is Dictionary else {}

static func clear() -> void:
	if on and FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)

## What tells that something has happened, and not only that time has gone by
static func deeds(w: Node3D) -> int:
	var had: Dictionary = w.built.had.duplicate()
	had["fires"] = had.get("fires", {}).keys()
	return hash([had, w.furs, w.built.bridge.whole, w.built.cabin.stove.state, _dead(w.bear), _dead(w.old), w.places.marks])

static func _dead(b: Node3D) -> bool:
	return b != null and b.state == b.DEAD

static func keep(w: Node3D) -> void:
	if not on:
		return
	var p: CharacterBody3D = w.player
	var c: Node = w.cold
	var e: Node = w.evening
	var b: Node3D = w.built
	var all := {"version": VERSION, "had": b.had,
		"at": p.position, "turn": p.rotation.y, "tilt": p.cam.rotation.x, "breath": p.breath, "last": w.last, "goal": w.on,
		"hour": {"now": e.now, "hold": e.hold, "skip_to": e.skip_to, "morning": e.morning, "peek": e.peek, "noon": e.noon, "melted": e.melted},
		"warmth": c.warmth, "health": c.health, "food": c.food, "wet": c.wet, "said": c.said,
		"clothes": [w.wade.wet, w.wade.marked, w.wade.cuffs, w.wade.out],
		"furs": w.furs, "bear": _keep_bear(w.bear), "old": _keep_bear(w.old),
		"bridge": b.bridge.whole, "rung": b.tower.climb.broke >= 0.0, "stove": _keep_stove(b.cabin.stove),
		"taken": _takes(w).filter(func(t: Node3D) -> bool: return t.state == t.GONE).map(func(t: Node3D) -> String: return t.name_),
		"answered": b.signals.answered, "flare_told": b.signals.told, "water_told": w.grove.sample.told,
		"boards": b.graves.names.snows.map(func(s: Node) -> Dictionary: return s.keep()),
		"tin": w.fireside.meal.tin.global_transform if b.had.has("ate") and is_instance_valid(w.fireside.meal.tin) else null,
		"prints": w.tracks.keep(), "marks": w.places.marks, "found": w.places.found}
	# written beside the old one and then put in its place, so that a crash cannot leave half a save
	var f := FileAccess.open(file + ".new", FileAccess.WRITE)
	if not f:
		push_warning("The game could not be saved: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_var(all)
	f.close()
	if f.get_error() == OK:
		DirAccess.rename_absolute(file + ".new", file)

static func _takes(w: Node3D) -> Array:
	return w.built.cabin.takes + [w.fall.take]

static func _keep_stove(s: Node3D) -> Dictionary:
	return {"burns": s.state == s.BURNS, "fuel": s.fire.fuel, "heat": s.fire.heat, "empty": not s.logs[0].visible}

static func _keep_bear(b: Node3D) -> Dictionary:
	if not b:
		return {}
	if b.state != b.DEAD: # it is where it lives when he comes back
		return {"dead": false}
	return {"dead": true, "at": b.global_position, "turn": b.rotation.y, "falls": b.beast.falls, "skinned": b.has_meta("skinned"),
		"hurts": b.hurts, "cuts": b.cuts, "ways": b.ways, "outs": b.outs, "held_by": b.held_by, "flows": b.flows}

## Puts a day that has just begun back to where it was saved
static func restore(w: Node3D) -> bool:
	var s := read()
	if not s:
		return false
	var p: CharacterBody3D = w.player
	var c: Node = w.cold
	var b: Node3D = w.built
	b.had = s.had
	# the world
	for n: String in s.hour:
		w.evening.set(n, s.hour[n])
	w.evening.show_at(s.hour.now)
	b.bridge.whole = s.bridge
	if s.rung:
		b.tower.climb.was_broken()
	_restore_stove(b.cabin.stove, s.stove)
	for t: Node3D in _takes(w):
		if s.taken.has(t.name_):
			t.state = t.GONE
			t.thing.hide()
	var fires: Dictionary = s.had.get("fires", {}).duplicate()
	for i: int in fires:
		b.signals.resume(i, fires[i])
	b.signals.answered = s.answered
	b.signals.told = s.flare_told
	w.grove.sample.told = s.water_told
	for i in s.boards.size():
		b.graves.names.snows[i].restore(s.boards[i])
	w.fireside.talk.resume()
	if s.tin != null:
		w.fireside.meal.lay_empty(s.tin)
	w.tracks.restore(s.prints)
	# the bears
	if s.bear:
		w.new_bear()
		_restore_bear(w.bear, s.bear)
	_restore_bear(w.old, s.old)
	# himself
	p.velocity = Vector3.ZERO
	p.position = s.at + Vector3.UP * 0.03
	p.rotation.y = s.turn
	p.cam.rotation.x = s.tilt
	p.breath = s.breath
	p.winded = p.breath < p.READY * 0.5
	w.last = s.last
	w.on = s.goal
	c.warmth = s.warmth
	c.health = s.health
	c.food = s.food
	c.wet = s.wet
	c.said = s.said
	w.wade.wet = s.clothes[0]
	w.wade.marked = s.clothes[1]
	w.wade.cuffs = s.clothes[2]
	w.wade.out = s.clothes[3]
	w.furs = s.furs
	if s.furs > 0:
		c.coat = c.through(s.furs)
		preload("res://scripts/pelt.gd").wear(true)
	w.places.found = s.found
	w.places.marks.assign(s.marks)
	w.bases.last = Vector2i.MAX
	w.bases.update_around(p.position)
	w.forest.update_around(p.position)
	return true

static func _restore_stove(s: Node3D, was: Dictionary) -> void:
	if was.empty:
		for l: Node3D in s.logs:
			l.hide()
	if not was.burns:
		return
	for i in s.logs.size():
		s.logs[i].transform = s.lie[i][1]
	s.stick.hide()
	s.state = s.BURNS
	s.fire.lay(0)
	s.fire.fuel = was.fuel
	s._heat(1.0) # as sooty as it has been
	s._heat(was.heat)

static func _restore_bear(b: Node3D, was: Dictionary) -> void:
	if not was.get("dead", false):
		return
	b.remove_from_group("foes")
	b.global_position = was.at
	b.rotation.y = was.turn
	b.busy_with = ""
	for n: String in b.beast.want:
		b.beast.want[n] = 0.0
	for n: String in b.beast.has:
		b.beast.has[n] = 0.0
	b.beast.asleep = 0.0
	b.beast.falls = was.falls
	b.beast.land()
	b.lie_dead()
	b.pooled = false # its blood comes back too
	for n: String in ["hurts", "cuts", "ways", "outs", "held_by", "flows"]:
		b.set(n, was[n])
	for m: ShaderMaterial in b.skin:
		m.set_shader_parameter("ways", b.ways)
		m.set_shader_parameter("outs", b.outs)
	if was.skinned:
		b.skin_it()
		b.set_meta("skinned", true)
