extends "res://scripts/scene_hands.gd"
## Ines gives Wren a bottle out of the case, and he brings it back full (docs/exploring.md, 5). This node has her space: she sits at zero and looks
## along +Z, with Tomas to her left (+X). He crouches before her. `t` is the time in the scene, and all he and she do comes from it.
## After the graves he tells her that he found them (names.gd), and lays his hand on her arm.
## They talk about the signal fires (signal_fires.gd): once after the first, and once when all three burn. Tomas has something to say then too.
## And he brings her Viktor's note (bench.gd), which she reads, and stands in the case.
## In built.had: "note" is Viktor's note while he carries it, and "letter" says that she has it. "bottle" is the empty one, "sample" the full one, and "proof" says that she has it. "names" are the names he has read, "told" that they talked about it. "smoke" says that they talked about the first fire, and "three" about all of them.

const Sit := preload("res://scripts/ines_sit.gd")
const Her := preload("res://scripts/ines.gd")
const Bottle := preload("res://scripts/bottle.gd")
const Kit := preload("res://scripts/kit.gd")
const Timber := preload("res://scripts/timber.gd")
const BLOCK := Vector3(-0.505, 0.36, 0.42) # what the case stands on: its place, and how high it is
const SLOT := 3 # the bottle she takes
const HERE := Vector3(0.31, 1.06, 1.13) # his eyes when he crouches before her
const LOW := 0.058 # how high on the bottle his hand is
const GIVEN := 26.0 # how long it takes
const BROUGHT := 28.0
const TOLD := 50.0
const READ := 57.0
const SMOKE := 41.0
const THREE := 35.0
const Note := preload("res://scripts/note.gd")
const STRIP := Vector2(0.043, 0.094) # where she holds the note, on the part that stands out over the flap
const CORNER := Vector2(-0.052, -0.066) # and where her left hand holds the flap
const ARM := 0.047 # how thick her sleeve is where he holds it, from the middle
const ALONG := 0.38 # where that is, from her wrist to her elbow
var ines: Node3D
var kit: Node3D
var bottle: Node3D
var slot: Transform3D
var state := "" # "", "gives", "takes", "tells"
var t := 0.0
var said := {}
var hers_then := Transform3D.IDENTITY # where the bottle was when he had let it go
var in_hand := Transform3D.IDENTITY
var page: MeshInstance3D # Viktor's note
var kept: Transform3D # where it stands in the case

func _init(w: Node3D, her: Node3D) -> void:
	world = w
	ines = her
	ways["bottle"] = [0, func(h: Node3D) -> Transform3D: return h.wrap(Bottle.WIDE, 0.10)]
	ways["page"] = [0, func(h: Node3D) -> Transform3D: return h.leaf()]
	ways["arm"] = [0, func(h: Node3D) -> Transform3D: return h.wrap(ARM, 0.0)]

func _ready() -> void:
	super()
	var timber := Timber.new(world, 85)
	var y: float = world.height(to_global(BLOCK).x, to_global(BLOCK).z) - global_position.y
	var top := to_global(Vector3(BLOCK.x, y + BLOCK.y, BLOCK.z))
	timber.mask = func(p: Vector3) -> float: return smoothstep(0.03, -0.12, p.y - top.y) * 0.8 # she wiped it clean
	timber.rod("bark", top - Vector3.UP * (BLOCK.y + 0.12), top, 0.205, 0.198, 22, 0.1, "end", 4)
	var wood := timber.finish(world)
	wood.name = "block"
	kit = Kit.new()
	add_child(kit)
	kit.transform = Transform3D(Basis(Vector3.UP, 1.10), Vector3(BLOCK.x, y + BLOCK.y + 0.002, BLOCK.z))
	bottle = kit.bottles[SLOT]
	slot = kit.transform * bottle.transform
	bottle.reparent(self)
	var body := StaticBody3D.new()
	add_child(body)
	Timber.solid(body, Vector3(BLOCK.x, y + 0.28, BLOCK.z), Vector3(0.36, 0.56, 0.42), kit.basis)
	ines.learn_clasp()
	ines.learn_leaf(0, true)
	ines.learn_leaf(1, false)
	page = Note.new()
	add_child(page)
	page.hide()
	# in the foam, leaning back on two of the bottles
	var lean := INF
	for k in 12:
		var up := 0.006 + k * 0.008
		lean = minf(lean, atan2(0.122 - Kit.SLOTS[1].y - Bottle.wide(Kit.FOAM - Kit.LOW + up) - 0.0015, up))
	kept = kit.transform * Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(-0.040, Kit.FOAM + 0.001, 0.122))

## What is in the case, as `had` says (a saved game)
func resume() -> void:
	var had: Dictionary = world.built.had
	bottle.transform = slot
	bottle.visible = not had.has("bottle") and not had.has("sample")
	if had.has("proof"):
		bottle.full = FILLED
		bottle.live(0.0)
	if had.has("letter"):
		page.fold = Note.REST + 0.06
		page.sag = 0.0
		page.curl = 0.4
		page.transform = kept
		page.show_so()
		page.show()

# ---------- what E does here

func ready_for(p: CharacterBody3D) -> bool:
	if state or p.held or p.rolling > 0.0 or p.crouched or grips[0].is_empty():
		return false
	if not _about():
		return false
	var at := to_local(p.global_position)
	if Vector2(at.x, at.z).length() > 2.3 or at.z < 0.35:
		return false
	return (-p.cam.global_basis.z).dot((ines.eyes_at() - p.cam.global_position).normalized()) > 0.86

## What there is to talk about, the most important first
func _about() -> String:
	var had: Dictionary = world.built.had
	var burn: int = had.get("fires", {}).size()
	if had.get("names", {}).size() == 3 and not had.has("told"):
		return "tells"
	if burn == 3 and not had.has("three"):
		return "three"
	if had.has("note"):
		return "reads"
	if burn and not had.has("smoke") and not had.has("three"):
		return "smoke"
	if had.has("sample"):
		return "takes"
	return "" if had.has("proof") or had.has("bottle") else "gives"

func words(_p: CharacterBody3D) -> String:
	return {"tells": "Tell Ines about the graves", "reads": "Give Ines the note", "takes": "Give Ines the water", "gives": "Talk to Ines", "smoke": "Talk about the smoke", "three": "Tell them all three burn", "": ""}[_about()]

func use(p: CharacterBody3D) -> void:
	var about := _about()
	take_over(p)
	from[2] = clampf(from[2], -1.2, 1.2)
	cutscene(true)
	state = about
	t = 0.0
	said = {}
	ines.by_leaf = state == "reads"
	if state == "reads":
		if world.sound:
			world.sound.hush = 0.6
	elif state in ["gives", "takes"]:
		bottle.show()
		bottle.full = FILLED if state == "takes" else 0.0
	elif state == "tells" and world.sound:
		world.sound.hush = 0.6
	ines.warm_to = 0.0
	ines.next_warm = 99.0
	ines.next_shift = 99.0
	ines.side_to = 0.0

const FILLED := 0.86 # how full he brings it (sample.gd)

func _process(dt: float) -> void:
	if not state:
		return
	t += dt
	pose(dt)
	if t >= {"gives": GIVEN, "takes": BROUGHT, "tells": TOLD, "reads": READ, "smoke": SMOKE, "three": THREE}[state]:
		_end()

func _end() -> void:
	var had: Dictionary = world.built.had
	if state == "tells":
		had["told"] = true
		if world.sound:
			world.sound.hush = 0.0
	elif state == "reads":
		had.erase("note")
		had["letter"] = true
		ines.left = 0.0
		ines.by_leaf = false
		if world.sound:
			world.sound.hush = 0.0
	elif state in ["smoke", "three"]:
		had[state] = true
		tomas_until = 0.0
		if state == "three":
			world.tomas.talking = false
			world.tomas.gaze = Vector3.ZERO
	elif state == "gives":
		had["bottle"] = true
	else:
		had.erase("sample")
		had["proof"] = true
	state = ""
	ines.gaze = Vector3.INF
	ines.reach = 0.0
	ines.next_warm = 8.0
	ines.next_shift = 6.0
	cutscene(false)
	let_go()

func _once(what: String, when: float) -> bool:
	if t < when or said.has(what):
		return false
	said[what] = true
	return true

func _line(when: float, who: String, what: String) -> void:
	if _once(what, when):
		say(who, what)
		if who == "Ines":
			ines.speaks = 0.35 + what.length() * 0.055
		elif who == "Tomas":
			tomas_until = t + 0.35 + what.length() * 0.055

func _sound(when: float, n: String, louder := 0.0, at := Vector3.INF) -> void:
	if _once("%s %.2f" % [n, when], when):
		sound(n, louder, at)

## Her hand: keys are [when, how the bottle stands or would stand in it, roughly where her fingers point]
func _her(keys: Array, begins: float, ends: float, clasps: Array) -> void:
	var i := 0
	while i < keys.size() - 2 and t >= keys[i + 1][0]:
		i += 1
	var x := part(t, keys[i][0], keys[i + 1][0])
	var g := mix(keys[i][1], keys[i + 1][1], x)
	var a := Sit.for_bottle(g, (keys[i][2] as Vector3).slerp(keys[i + 1][2], x))
	ines.reach = part(t, begins, keys[0][0] if keys[0][0] > begins else begins + 0.01) * (1.0 - part(t, ends, ends + 1.3))
	ines.wrist_to = a[0]
	# off her knee and back to it she goes a little upwards, and not through her leg
	ines.wrist_to += Vector3(0, 0.05, 0.03) * sin(PI * ines.reach)
	ines.fingers_to = a[1]
	ines.back_to = a[2]
	ines.clasp = part(t, clasps[0], clasps[0] + 0.40) * (1.0 - part(t, clasps[1], clasps[1] + 0.40))

func _look_at(what: Vector3) -> void:
	ines.gaze = to_global(what)

## His hand on the bottle
func _his(b: Transform3D, far: Transform3D, u: float) -> void:
	take(0, "bottle", b * Transform3D(lies(Vector3.UP, b.basis.inverse() * Basis(Vector3.UP, yaw) * Vector3(0.62, -0.30, 0.72)), Vector3(0, LOW, 0)), far, u)

func pose(dt: float) -> void:
	breath += dt
	var low := 1.0
	if state == "gives":
		eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, 0.16, -0.10], [19.0, HERE, 0.16, -0.10], [20.0, HERE + Vector3(0.0, 0.0, 0.03), 0.15, -0.16], [21.7, HERE + Vector3(0.0, 0.0, 0.03), 0.15, -0.16], [22.5, HERE, 0.16, -0.02], [GIVEN - 1.3, HERE, 0.16, -0.02], [GIVEN, Vector3(HERE.x + 0.06, 1.66 + _ground(1.35), 1.35), 0.16, -0.05]], t)
		low = part(t, 0.2, 1.5) * (1.0 - part(t, GIVEN - 1.3, GIVEN))
		_give(dt)
	elif state == "tells":
		var near := HERE + Vector3(-0.10, -0.03, -0.17) # he leans over to her
		eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, 0.16, -0.10], [8.6, HERE, 0.16, -0.10], [10.2, HERE, 0.20, -0.20], [14.4, HERE, 0.20, -0.20], [15.8, HERE, 0.16, -0.09], [35.6, HERE, 0.16, -0.08], [37.2, near, 0.20, -0.30], [39.4, near, 0.20, -0.30], [40.8, near, 0.21, -0.03], [44.2, near, 0.21, -0.03], [45.8, HERE, 0.16, -0.05], [TOLD - 1.3, HERE, 0.16, -0.02], [TOLD, Vector3(HERE.x + 0.06, 1.66 + _ground(1.35), 1.35), 0.16, -0.05]], t)
		low = part(t, 0.2, 1.5) * (1.0 - part(t, TOLD - 1.3, TOLD))
		_tell(dt)
	elif state == "reads":
		eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, 0.16, -0.06], [5.4, HERE, 0.16, -0.06], [6.6, HERE, 0.17, -0.17], [9.0, HERE, 0.17, -0.17], [10.6, HERE, 0.17, -0.08], [44.0, HERE, 0.17, -0.06], [45.6, HERE, 0.26, -0.20], [48.6, HERE, 0.26, -0.20], [50.2, HERE, 0.16, -0.04], [READ - 1.3, HERE, 0.16, -0.04], [READ, Vector3(HERE.x, _ground(1.25) + 1.66, 1.25), 0.16, -0.06]], t)
		low = part(t, 0.2, 1.5) * (1.0 - part(t, READ - 1.3, READ))
		_letter(dt)
	elif state in ["smoke", "three"]:
		var ends := SMOKE if state == "smoke" else THREE
		var smoke := _to_smoke() # he looks round at it when she does
		var tomas := _to_tomas()
		if state == "smoke":
			eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, 0.16, -0.08], [ends - 1.3, HERE, 0.16, -0.03], [ends, Vector3(HERE.x + 0.06, 1.66 + _ground(1.35), 1.35), 0.16, -0.05]], t)
		else:
			eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, 0.16, -0.08], [2.8, HERE, 0.16, -0.06], [4.7, HERE, tomas.x, tomas.y], [8.3, HERE, tomas.x, tomas.y], [10.2, HERE, 0.16, -0.04], [12.0, HERE, 0.16, -0.04], [13.9, HERE, tomas.x, tomas.y], [17.9, HERE, tomas.x, tomas.y], [19.8, HERE, 0.16, -0.04], [ends - 1.3, HERE, 0.16, -0.03], [ends, Vector3(HERE.x + 0.06, 1.66 + _ground(1.35), 1.35), 0.16, -0.05]], t)
		low = part(t, 0.2, 1.5) * (1.0 - part(t, ends - 1.3, ends))
		if state == "smoke":
			_smoke(dt, smoke)
		else:
			_three(dt, smoke)
	else:
		eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, 0.16, -0.12], [4.6, HERE, 0.16, -0.12], [6.2, HERE, 0.17, 0.0], [21.0, HERE, 0.17, -0.02], [22.5, HERE, 0.24, -0.16], [24.6, HERE, 0.16, -0.02], [BROUGHT - 1.3, HERE, 0.16, -0.02], [BROUGHT, Vector3(HERE.x + 0.06, 1.66 + _ground(1.35), 1.35), 0.16, -0.05]], t)
		low = part(t, 0.2, 1.5) * (1.0 - part(t, BROUGHT - 1.3, BROUGHT))
		_take(dt)
	if t < 1.5: # his steps
		eye.y += 0.02 * sin(t * 8.0) * sin(PI * t / 1.5)
	show_eyes(_ground(eye.z) - 0.05 * low)
	if state in ["gives", "takes"]:
		bottle.live(dt)

func _ground(z: float) -> float:
	var p := to_global(Vector3(eye.x, 0, z))
	return world.height(p.x, p.z) - global_position.y

func _stands(at: Vector3, tilt := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(tilt), at)

func _give(dt: float) -> void:
	var up := Transform3D(slot.basis, slot.origin + Vector3(0.03, 0.17, 0.02))
	var near := _stands(Vector3(-0.135, 0.566, 0.325), Vector3(0.04, 0.5, 0.05)) # it stands on her leg
	var out := _stands(Vector3(0.040, 0.770, 0.560), Vector3(0.12, 0.3, -0.05))
	var side := Vector3(-0.70, -0.05, 0.62)
	var ahead := Vector3(0.12, 0, 1)
	var before := Transform3D(slot.basis, slot.origin + Vector3(0.055, 0.050, -0.045))
	_her([[5.0, before, side], [5.5, slot, side], [6.0, slot, side], [6.7, up, Vector3(-0.35, 0, 0.9)], [7.9, near, ahead], [16.4, near, ahead], [17.4, out, ahead], [20.0, out, ahead]], 4.0, 19.6, [5.5, 18.9])
	ines.lean_to = 0.09 * part(t, 4.0, 5.2) * (1.0 - part(t, 6.4, 7.4)) + 0.07 * part(t, 16.2, 17.2) * (1.0 - part(t, 19.4, 20.4))
	ines.mood = Her.KIND if t < 4.0 or t > 22.0 else Her.CALM
	if t < 3.6:
		ines.gaze = _his_eyes()
	elif t < 7.0:
		_look_at(slot.origin + Vector3.UP * 0.15)
	elif t < 9.0 or t > 17.0 and t < 19.2:
		_look_at(bottle.position + Vector3.UP * 0.1)
	elif t > 11.8 and t < 13.6: # towards the mountain
		_look_at(Vector3(-3.0, 2.2, 6.0))
	else:
		ines.gaze = _his_eyes()
	ines.live(dt)
	# the bottle: in the case, in her hand, in his
	var hers: Transform3D = ines.bottle_in_hand()
	if t < 5.95:
		bottle.transform = slot
	elif t < 18.9:
		bottle.transform = mix(slot, hers, part(t, 5.95, 6.2))
		in_hand = bottle.transform
	var look := seen(Transform3D(Basis.from_euler(Vector3(0.10, 0.25 + 0.5 * sin((t - 20.0) * 1.1), -0.10)), Vector3(0.045, -0.155, -0.37)))
	var gone := seen(Transform3D(Basis.from_euler(Vector3(0.3, 0.3, -0.5)), Vector3(0.26, -0.80, -0.20)))
	if t >= 18.9:
		bottle.transform = mix(mix(in_hand, look, part(t, 19.35, 20.5)), gone, part(t, 21.7, 22.5))
	if t > 17.2 and t < 22.5:
		_his(bottle.transform, gone, clampf((t - 17.2) / 1.65, 0.0, 1.0))
	else:
		away(0)
	bottle.visible = t < 22.5
	_line(0.5, "Ines", "There you are. Sit down a second.")
	_line(4.2, "Ines", "This is what was in the case. It's for testing water.")
	_line(8.4, "Ines", "I only have water from the lake. They'll say it came from anywhere.")
	_line(12.4, "Ines", "It runs out of the mountain somewhere, below the mine. I never got across.")
	_line(16.4, "Ines", "If you find it, fill this. Look for the bluest water you've ever seen.")
	_line(20.6, "Ines", "And don't touch it.")
	_line(23.0, "Wren", "I won't. Blue water, below the mine.")
	_sound(0.7, "cloth", -2.0)
	_sound(4.1, "cloth", -6.0, slot.origin)
	_sound(5.95, "bottle_tap", -4.0, slot.origin)
	_sound(18.6, "cloth", -5.0)
	_sound(21.8, "cloth")
	_sound(GIVEN - 1.2, "cloth")

func _take(dt: float) -> void:
	var offer := _stands(Vector3(0.045, 0.765, 0.565), Vector3(-0.10, 0.3, -0.05))
	var light := _stands(Vector3(-0.055, 0.930, 0.515), Vector3(0.05, 0.4 + 0.35 * sin((t - 6.0) * 0.8), 0.07 + 0.10 * sin((t - 6.0) * 1.3)))
	var lap := _stands(Vector3(-0.135, 0.566, 0.325), Vector3(0.04, 0.5, 0.05)) # it stands on her leg
	var up := Transform3D(slot.basis, slot.origin + Vector3(0.03, 0.17, 0.02))
	var side := Vector3(-0.70, -0.05, 0.62)
	var ahead := Vector3(0.12, 0, 1)
	var before := _stands(offer.origin + Vector3(-0.055, 0.0, -0.075), Vector3(-0.10, 0.3, -0.05))
	_her([[3.3, before, ahead], [3.8, offer, ahead], [5.0, offer, ahead], [6.4, light, Vector3(0.25, 0, 1)], [11.6, light, Vector3(0.25, 0, 1)], [12.8, lap, ahead], [21.4, lap, ahead], [22.6, up, Vector3(-0.35, 0, 0.9)], [23.4, slot, side], [23.8, slot, side], [24.3, Transform3D(slot.basis, slot.origin + Vector3(0.055, 0.060, -0.045)), side]], 2.3, 24.2, [3.8, 23.5])
	ines.lean_to = 0.07 * part(t, 2.4, 3.6) * (1.0 - part(t, 4.6, 5.6)) + 0.09 * part(t, 21.6, 22.8) * (1.0 - part(t, 24.0, 25.2))
	ines.mood = Her.CALM if t < 21.0 else Her.KIND
	if t < 2.2 or t > 24.4:
		ines.gaze = _his_eyes()
	elif t < 11.4:
		_look_at(bottle.transform * Vector3(0, 0.08, 0))
	elif t > 21.4:
		_look_at(slot.origin + Vector3.UP * 0.15)
	else:
		ines.gaze = _his_eyes()
	ines.live(dt)
	var gone := seen(Transform3D(Basis.from_euler(Vector3(0.3, 0.3, -0.5)), Vector3(0.26, -0.80, -0.20)))
	var hers: Transform3D = ines.bottle_in_hand()
	if t < 4.2:
		bottle.transform = mix(gone, offer, part(t, 0.9, 2.1))
	elif t < 23.5:
		bottle.transform = mix(mix(offer, hers, part(t, 4.2, 4.5)), slot, part(t, 23.2, 23.5))
	else:
		bottle.transform = slot
	in_hand = bottle.transform
	if t > 0.9 and t < 6.0:
		_his(bottle.transform if t < 4.9 else hers_then, gone, 1.0 - clampf((t - 4.45) / 1.45, 0.0, 1.0))
		if t < 4.9:
			hers_then = bottle.transform
	else:
		away(0)
	_line(0.6, "Wren", "Is this blue enough?")
	_line(5.4, "Ines", "God. Look at it.")
	_line(8.6, "Wren", "Every tree up there is dead. Nothing makes a sound.")
	_line(12.8, "Ines", "Then it isn't the lake. It comes straight out of their mine.")
	_line(17.0, "Ines", "They can't explain this away, Wren. This is enough to finish them.")
	_line(24.4, "Ines", "Thank you.")
	_sound(0.7, "cloth", -2.0)
	_sound(4.0, "bottle_tap", -8.0, offer.origin)
	_sound(5.0, "cloth", -5.0)
	_sound(23.3, "bottle_tap", -4.0, slot.origin)
	_sound(BROUGHT - 1.2, "cloth")

## He found the graves. She looks into the fire, at her hands, up to the mountain, and at him
func _tell(dt: float) -> void:
	var fire: Vector3 = Vector3(world.FIRE.x, world.height(world.FIRE.x, world.FIRE.y) + 0.25, world.FIRE.y)
	var sad: Dictionary = Her.GRIEF
	var plain: Dictionary = Her.PLAIN
	# she turns her right hand up and looks at what the shovel did to it
	var up := part(t, 13.0, 14.6) * (1.0 - part(t, 18.4, 20.0))
	ines.reach = up
	ines.clasp = 0.0
	ines.wrist_to = Vector3(-0.115, 0.640, 0.330) + Vector3(0, 0.05, 0.02) * sin(PI * up)
	ines.fingers_to = Vector3(0.42, 0.02, 0.90).normalized()
	ines.back_to = Vector3(-0.42, -0.80, 0.18).normalized()
	ines.lean_to = 0.06 * part(t, 5.0, 7.0) * (1.0 - part(t, 40.0, 42.0)) + 0.03 * up
	if t < 4.4 or t > 9.4 and t < 11.6 or t > 40.2:
		ines.gaze = _his_eyes()
	elif t < 9.4: # down
		_look_at(Vector3(0.10, 0.22, 0.95))
	elif t < 18.4:
		_look_at(ines.wrist_to + Vector3(0.05, 0.02, 0.10))
	elif t < 24.4:
		ines.gaze = fire
	elif t < 27.4:
		ines.gaze = _his_eyes()
	elif t < 30.0:
		ines.gaze = fire
	elif t < 36.4: # towards the mountain
		_look_at(Vector3(-3.2, 2.0, 6.0))
	else: # his hand on her arm
		_look_at(_arm_at().origin)
	ines.mood = Her.CALM.merged(plain) if t < 4.2 else (sad if t < 24.6 or t > 29.4 and t < 41.0 else (Her.KIND.merged(plain) if t > 41.0 else Her.KIND.merged(plain).merged({"browInnerUp": 0.45}, true)))
	ines.live(dt)
	if t > 35.7 and t < 45.9:
		var u := clampf((t - 35.7) / 2.25, 0.0, 1.0) * (1.0 - clampf((t - 43.6) / 2.25, 0.0, 1.0))
		take(0, "arm", _arm_at(), seen(Transform3D(lies(Vector3(-0.75, 0.15, 0.35), Vector3(0.40, -0.35, 0.80)), Vector3(0.30, -0.74, -0.22))), u)
	else:
		away(0)
	_line(0.6, "Wren", "I found the graves, Ines.")
	_line(5.6, "Ines", "I should have told you.")
	_line(9.6, "Wren", "You did all that by yourself?")
	_line(13.4, "Ines", "The ground was frozen. I couldn't dig deep, so I carried stones.")
	_line(19.6, "Ines", "Marta always left that lantern lit, so we'd find our way home.")
	_line(24.8, "Ines", "Elias made terrible coffee. And Jonas was blind without his glasses.")
	_line(30.4, "Ines", "There were four of them. I never found Viktor.")
	_line(34.4, "Ines", "He climbed up to watch the sunrise every morning. Even in the snow.")
	_line(40.0, "Wren", "I'll look for him.")
	_line(43.4, "Ines", "Thank you.")
	_sound(0.7, "cloth", -2.0)
	_sound(13.1, "cloth", -7.0)
	_sound(18.8, "cloth", -8.0)
	_sound(36.1, "cloth", -5.0)
	_sound(37.4, "cloth", -9.0)
	_sound(44.0, "cloth", -7.0)
	_sound(TOLD - 1.2, "cloth")

## Viktor's note. He holds it out to her, she looks at her name on it, brings the flap down with her other hand, reads, and stands it in the case
func _letter(dt: float) -> void:
	var fire: Vector3 = Vector3(world.FIRE.x, world.height(world.FIRE.x, world.FIRE.y) + 0.25, world.FIRE.y)
	# the note: X to her right, so towards -X, and Z to her eyes
	var facing := func(at: Vector3, back: float, turn: float, roll: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, PI + turn) * Basis(Vector3.RIGHT, -back) * Basis(Vector3.BACK, roll), at)
	var gone := seen(Transform3D(Basis(Vector3.UP, PI) * Basis.from_euler(Vector3(-0.5, 0.2, 0.5)), Vector3(0.22, -0.78, -0.20)))
	var offer: Transform3D = facing.call(Vector3(0.020, 0.715, 0.600), 0.85, -0.10, 0.05)
	var name_: Transform3D = facing.call(Vector3(0.000, 0.775, 0.500), 0.62, 0.0, -0.03)
	var read: Transform3D = facing.call(Vector3(0.000, 0.815 + 0.002 * sin(breath * 1.6), 0.500), 0.52, 0.0, -0.02 + 0.008 * sin(breath * 0.8))
	var lowered: Transform3D = facing.call(Vector3(-0.010, 0.735, 0.455), 0.95, 0.0, -0.05)
	var over := Transform3D(kept.basis, kept.origin + Vector3(0.035, 0.150, 0.0))
	var keys := [[7.3, offer], [8.1, offer], [9.9, name_], [11.4, name_], [13.6, read], [24.0, read], [25.6, lowered], [44.2, lowered], [46.0, over], [47.0, kept], [47.5, kept]]
	var g := along(keys, t)
	# the flap
	var fold := lerpf(PI, Note.REST, part(t, 1.0, 2.0))
	fold = lerpf(fold, 1.05, part(t, 12.75, 13.95))
	if t > 13.95:
		fold = Note.FLAT + (1.05 - Note.FLAT) * exp(-(t - 13.95) * 5.5) * cos((t - 13.95) * 8.0)
	fold = lerpf(fold, PI - 0.06, part(t, 41.7, 43.0))
	fold = lerpf(fold, Note.REST + 0.06, part(t, 43.6, 44.6))
	page.fold = fold
	page.sag = 2.4 * (sin(PI * part(t, 12.75, 14.1)) - sin(PI * part(t, 41.7, 43.1)))
	page.curl = 0.4
	page.visible = t > 3.9
	# her right hand: open beside it, then round it, and it stays there until the note stands in the case
	var strip: Transform3D = page.held(STRIP, Vector2(-1, 0))
	var hand := g * strip
	var aside := part(t, 6.0, 7.3)
	hand = hand.translated_local(Vector3(0, -0.060 * (1.0 - aside), 0.010 * (1.0 - aside)))
	hand = hand.translated_local(Vector3(0, -0.065 * part(t, 47.45, 48.3), 0.006 * part(t, 47.45, 48.0)))
	var a: Array = ines.for_leaf(1, hand)
	ines.reach = part(t, 4.9, 6.6) * (1.0 - part(t, 48.1, 49.6))
	ines.wrist_to = a[0] + Vector3(0, 0.05, 0.03) * sin(PI * ines.reach)
	ines.fingers_to = a[1]
	ines.back_to = a[2]
	ines.clasp = part(t, 7.2, 7.7) * (1.0 - part(t, 47.15, 47.6))
	# her left hand
	var down := part(t, 11.2, 12.7) * (1.0 - part(t, 14.0, 15.4))
	var up := part(t, 40.0, 41.6) * (1.0 - part(t, 43.2, 44.6))
	var flap: Transform3D = page.held(CORNER, Vector2(1, 0), true)
	var off := 1.0 - part(t, 12.0, 12.6) + part(t, 13.95, 14.4) if t < 30.0 else 1.0 - part(t, 40.9, 41.5) + part(t, 43.1, 43.6)
	if t > 13.95 and t < 30.0 or t > 43.05:
		pass # it stays where she let go
	else:
		flap_at = g * flap
	var b: Array = ines.for_leaf(0, flap_at.translated_local(Vector3(0, -0.060 * off, 0.008 * off)))
	ines.left = down + up
	ines.left_to = b[0] + Vector3(0, 0.03, 0.03) * sin(PI * ines.left)
	ines.left_fingers = b[1]
	ines.left_back = b[2]
	ines.left_clasp = 1.0 - clampf(off, 0.0, 1.0)
	ines.lean_to = 0.07 * part(t, 5.0, 6.4) * (1.0 - part(t, 8.2, 9.4)) + 0.04 * part(t, 13.0, 15.0) * (1.0 - part(t, 24.0, 26.0)) + 0.09 * part(t, 44.4, 45.8) * (1.0 - part(t, 48.2, 49.6))
	# where she looks
	var lines: Vector3 = g * Vector3(0.05 * sin(t * 2.3), lerpf(0.075, -0.070, clampf((t - 14.6) / 8.6, 0.0, 1.0)), 0)
	if t < 5.6:
		ines.gaze = _his_eyes()
	elif t < 14.4:
		_look_at(g * Vector3(0, 0.045, 0))
	elif t < 25.0:
		_look_at(lines)
	elif t < 27.6 or t > 32.4 and t < 38.6 or t > 49.8:
		ines.gaze = _his_eyes()
	elif t < 32.4:
		ines.gaze = fire
	elif t < 40.4: # up to where he sat
		_look_at(Vector3(-3.2, 2.2, 6.0))
	elif t < 44.2:
		_look_at(g * Vector3(0, 0.02, 0))
	else:
		_look_at(kept * Vector3(0, 0.06, 0))
	var plain: Dictionary = Her.PLAIN
	ines.mood = Her.CALM.merged(plain) if t < 2.4 else (Her.GRIEF if t < 22.5 or t > 27.0 and t < 33.0 else Her.KIND.merged(plain).merged({"browInnerUp": 0.45}, true))
	ines.live(dt)
	# it goes exactly with the hand that holds it
	if t < 7.7:
		page.transform = mix(gone, offer, part(t, 3.9, 5.5))
		in_hand = page.transform
	elif t < 47.0:
		var hers: Transform3D = ines.leaf_in(1) * strip.affine_inverse()
		page.transform = mix(in_hand, hers, part(t, 7.7, 8.1))
	else:
		page.transform = mix(ines.leaf_in(1) * strip.affine_inverse() if t < 47.2 else page.transform, kept, part(t, 47.0, 47.2))
	page.show_so()
	# his hand
	if t > 3.9 and t < 9.6:
		var side: Transform3D = page.held(Vector2(-0.047, 0.046), Vector2(1, 0), true)
		if t < 8.15:
			hers_then = page.transform * side
		var let := part(t, 8.15, 8.6)
		var goes := part(t, 8.35, 9.6)
		var h := hers_then.translated_local(Vector3(0, -0.060 * let, 0.008 * let))
		h = mix(h, gone * side, goes)
		hold(0, "page", h, 1.0 - 0.5 * let)
	else:
		away(0)
	_line(0.6, "Wren", "I found Viktor.")
	_line(2.8, "Wren", "He's up on the ridge, where he watched the sun come up.")
	_line(6.2, "Wren", "He left you this.")
	_line(24.6, "Ines", "He was looking for me.")
	_line(28.0, "Ines", "I never lit a fire. I was afraid they'd see it.")
	_line(32.6, "Wren", "He knew you got away. He wasn't afraid for you.")
	_line(36.4, "Ines", "He always said that ridge had the best view in the valley.")
	_line(40.6, "Wren", "It does. He built a bench up there. For two.")
	_line(50.4, "Ines", "When this is over, I'm going to go and sit on it.")
	_sound(0.7, "cloth", -2.0)
	_sound(4.2, "cloth", -5.0)
	_sound(7.6, "paper", -6.0, offer.origin)
	_sound(8.7, "cloth", -7.0)
	_sound(12.9, "paper", 0.0, read.origin)
	_sound(42.0, "paper", -2.0, lowered.origin)
	_sound(47.1, "paper", -8.0, kept.origin)
	_sound(READ - 1.2, "cloth")

var flap_at := Transform3D.IDENTITY
var tomas_until := 0.0 # he speaks until then

## The first signal fire: she has seen the smoke. `smoke` is where it stands in the sky, in her space
func _smoke(dt: float, smoke: Vector3) -> void:
	var fire: Vector3 = Vector3(world.FIRE.x, world.height(world.FIRE.x, world.FIRE.y) + 0.25, world.FIRE.y)
	var plain: Dictionary = Her.PLAIN
	ines.reach = 0.0
	ines.warm_to = 1.0 if t > 12.6 and t < 27.0 else 0.0
	ines.lean_to = 0.06 * part(t, 12.6, 14.6) * (1.0 - part(t, 26.0, 28.0))
	if t > 1.4 and t < 4.0:
		_look_at(smoke)
	elif t > 13.0 and t < 18.6 or t > 27.6 and t < 30.0:
		ines.gaze = fire
	elif t > 31.4 and t < 34.0: # to the pass
		_look_at(Vector3(-3.0, 2.2, 6.0))
	else:
		ines.gaze = _his_eyes()
	ines.mood = Her.CALM.merged(plain) if t < 5.0 or t > 23.0 and t < 35.0 else (Her.GRIEF if t > 12.6 and t < 19.0 else Her.KIND.merged(plain).merged({"browInnerUp": 0.35}, true))
	ines.live(dt)
	away(0)
	_line(0.6, "Ines", "That smoke. That was you.")
	_line(4.0, "Wren", "There are three stacks of wood up there. I lit one.")
	_line(8.2, "Ines", "We built those the first summer, for the day the radio died.")
	_line(13.2, "Ines", "I never dared. I was afraid of who would see it first.")
	_line(18.6, "Wren", "They saw it. They sent up a flare." if world.built.signals.answered.size() else "Let them see it.")
	_line(22.6, "Ines", "Then they know we're here. But so could someone else.")
	_line(27.8, "Ines", "The pass is still full of snow. They can't come before tomorrow.")
	_line(32.8, "Wren", "And nobody can come for us.")
	_line(35.8, "Ines", "No. But one fire is only a camp. Three is a call for help.")
	_sound(0.7, "cloth", -2.0)
	_sound(12.7, "cloth", -7.0)
	_sound(27.1, "cloth", -8.0)
	_sound(SMOKE - 1.2, "cloth")

## All three burn
func _three(dt: float, smoke: Vector3) -> void:
	var plain: Dictionary = Her.PLAIN
	var tomas: Node3D = world.tomas
	ines.reach = 0.0
	ines.lean_to = 0.0
	if t > 3.2 and t < 8.4 or t > 12.4 and t < 17.6:
		ines.gaze = _tomas_eyes()
	elif t > 9.6 and t < 11.8:
		_look_at(smoke)
	else:
		ines.gaze = _his_eyes()
	ines.mood = Her.CALM.merged(plain) if t > 8.4 and t < 22.0 else Her.KIND.merged(plain)
	ines.live(dt)
	tomas.gaze = to_global(smoke) if t > 13.0 and t < 15.4 else (ines.eyes_at() if t > 9.2 and t < 12.0 else _his_eyes())
	tomas.talking = t < tomas_until
	away(0)
	_line(0.6, "Wren", "All three are burning.")
	_line(3.4, "Tomas", "Three fires. Every pilot alive knows what that means.")
	_line(8.8, "Ines", "If anyone flies over.")
	_line(12.4, "Tomas", "They're missing a helicopter. Sooner or later someone flies over to look.")
	_line(18.2, "Ines", "The company can see them too.")
	_line(21.6, "Wren", "Good. They can't hide three fires.")
	_line(25.8, "Ines", "The others stacked that wood. I wish they could see it.")
	_sound(0.7, "cloth", -2.0)
	_sound(THREE - 1.2, "cloth")

## The smoke of the last fire he lit, as she sees it: she can only turn her head so far
func _to_smoke() -> Vector3:
	var all: Node3D = world.built.signals
	var at := Vector3(0, 120, 0)
	var young := INF
	for p: Node3D in all.pyres:
		if p.age >= 0.0 and p.age < young:
			young = p.age
			at = p.global_position + Vector3.UP * 90.0
	var q := to_local(at)
	var side := clampf(atan2(q.x, q.z), -1.0, 1.0)
	return Vector3(sin(side), 0.0, cos(side)) * 6.0 + Vector3.UP * 2.6

func _tomas_eyes() -> Vector3:
	var h: Node3D = world.tomas
	return h.skel.global_transform * h.skel.get_bone_global_pose(h.rest["head"][0]).origin + Vector3.UP * 0.05

## Which way Wren turns to look at Tomas: round, and up or down
func _to_tomas() -> Vector2:
	var d := to_local(_tomas_eyes()) - HERE
	return Vector2(wrapf(atan2(-d.x, -d.z), -PI, PI), atan2(d.y, Vector2(d.x, d.z).length()))

## Her left forearm where he lays his hand: Y runs along it to her wrist
func _arm_at() -> Transform3D:
	var w: Vector3 = ines.wrists[0]
	var e: Vector3 = ines.elbows[0]
	return Transform3D(lies(w - e, Vector3(0.80, 0.62, 0.30)), w.lerp(e, ALONG))

func _his_eyes() -> Vector3:
	return man.cam.global_position
