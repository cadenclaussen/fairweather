extends "res://scripts/scene_hands.gd"
## Ines gives Wren a bottle out of the case, and he brings it back full (docs/exploring.md, 5). This node has her space: she sits at zero and looks
## along +Z, with Tomas to her left (+X). He crouches before her. `t` is the time in the scene, and all he and she do comes from it.
## In built.had: "bottle" is the empty one, "sample" the full one, and "proof" says that she has it.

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
var ines: Node3D
var kit: Node3D
var bottle: Node3D
var slot: Transform3D
var state := "" # "", "gives", "takes"
var t := 0.0
var said := {}
var hers_then := Transform3D.IDENTITY # where the bottle was when he had let it go
var in_hand := Transform3D.IDENTITY

func _init(w: Node3D, her: Node3D) -> void:
	world = w
	ines = her
	ways["bottle"] = [0, func(h: Node3D) -> Transform3D: return h.wrap(Bottle.WIDE, 0.10)]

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

# ---------- what E does here

func ready_for(p: CharacterBody3D) -> bool:
	if state or p.held or p.rolling > 0.0 or p.crouched or grips[0].is_empty():
		return false
	var had: Dictionary = world.built.had
	if had.has("proof") or had.has("bottle"):
		return false
	var at := to_local(p.global_position)
	if Vector2(at.x, at.z).length() > 2.3 or at.z < 0.35:
		return false
	return (-p.cam.global_basis.z).dot((ines.eyes_at() - p.cam.global_position).normalized()) > 0.86

func words(_p: CharacterBody3D) -> String:
	return "Give Ines the water" if world.built.had.has("sample") else "Talk to Ines"

func use(p: CharacterBody3D) -> void:
	take_over(p)
	from[2] = clampf(from[2], -1.2, 1.2)
	cutscene(true)
	state = "takes" if world.built.had.has("sample") else "gives"
	t = 0.0
	said = {}
	bottle.show()
	bottle.full = FILLED if state == "takes" else 0.0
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
	if t >= (GIVEN if state == "gives" else BROUGHT):
		_end()

func _end() -> void:
	var had: Dictionary = world.built.had
	if state == "gives":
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
	else:
		eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, 0.16, -0.12], [4.6, HERE, 0.16, -0.12], [6.2, HERE, 0.17, 0.0], [21.0, HERE, 0.17, -0.02], [22.5, HERE, 0.24, -0.16], [24.6, HERE, 0.16, -0.02], [BROUGHT - 1.3, HERE, 0.16, -0.02], [BROUGHT, Vector3(HERE.x + 0.06, 1.66 + _ground(1.35), 1.35), 0.16, -0.05]], t)
		low = part(t, 0.2, 1.5) * (1.0 - part(t, BROUGHT - 1.3, BROUGHT))
		_take(dt)
	if t < 1.5: # his steps
		eye.y += 0.02 * sin(t * 8.0) * sin(PI * t / 1.5)
	show_eyes(_ground(eye.z) - 0.05 * low)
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

func _his_eyes() -> Vector3:
	return man.cam.global_position
