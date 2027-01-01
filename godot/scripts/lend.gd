extends "res://scripts/scene_hands.gd"
## Tomas lends Wren his radio, and Wren tells them both what he heard on it (listen.gd, docs/exploring.md, 14). This node has Tomas's space: he sits at
## zero and looks along +Z, with Ines to his right (-X) and the fire before him. The radio stands on a piece of a log at his left side.
## `t` is the time in the scene. In built.had: "radio" says that Wren has it, "told_radio" which calls he has told them about.

const Radio := preload("res://scripts/field_radio.gd")
const Timber := preload("res://scripts/timber.gd")
const BLOCK := Vector3(0.71, 0.34, 0.70) # what the radio stands on: its place, and how high it is
const HERE := Vector3(0.50, 1.03, 1.42) # his eyes when he crouches before Tomas
const HOLDS := 0.062
const LENT := 29.0
const NEAR := 2.4
const TELLS := {
	"hill": [["Wren", "They're coming at sunrise. They said it'll be the best morning of the year."], ["Ines", "Clear and still, right after a storm. That's when the fog is thickest."]],
	"tower": [["Wren", "When the helicopter comes, the two on the other side cross the lake. They'll stay on their flags."], ["Tomas", "They never look at the ice. Only at the next flag."], ["Wren", "Then somebody should move the flags."]],
	"mast": [["Wren", "Their pilot doesn't want to be there. If it goes wrong, he leaves without them."], ["Tomas", "I was him, once. Walk up to that door, and he'll run."]]}
const ALL_HEARD := [["Tomas", "Sunrise. The flags. The pilot."], ["Tomas", "That's more than they know about us."]]
var ines: Node3D
var radio := Radio.new()
var state := "" # "lends" or "tells"
var t := 0.0
var ends := LENT
var said := {}
var lines := [] # [when, who, what, until]
var stand := Transform3D.IDENTITY # how the radio stands on its block

func _init(w: Node3D, her: Node3D) -> void:
	world = w
	ines = her
	ways["radio"] = [0, func(h: Node3D) -> Transform3D: return h.palm_box(Vector2(Radio.WIDE, Radio.DEEP) * 0.5, 0.2, 0.010)]

func _ready() -> void:
	super()
	var p := to_global(BLOCK)
	var y: float = world.height(p.x, p.z) - global_position.y
	var top := to_global(Vector3(BLOCK.x, y + BLOCK.y, BLOCK.z))
	var timber := Timber.new(world, 87)
	timber.mask = func(_q: Vector3) -> float: return 0.0 # they swept it
	timber.rod("bark", top - Vector3.UP * (BLOCK.y + 0.10), top, 0.125, 0.120, 20, 0.1, "end", 4)
	timber.finish(world.fireside)
	var body := StaticBody3D.new()
	add_child(body)
	Timber.solid(body, Vector3(BLOCK.x, y + BLOCK.y * 0.5, BLOCK.z), Vector3(0.22, BLOCK.y, 0.22))
	stand = Transform3D(Basis(Vector3.UP, FACES), Vector3(BLOCK.x, y + BLOCK.y + 0.001, BLOCK.z))
	add_child(radio)
	radio.transform = stand

func _untold() -> Array:
	var had: Dictionary = world.built.had
	return TELLS.keys().filter(func(n: String) -> bool: return had.get("heard", {}).has(n) and not had.get("told_radio", {}).has(n))

func _about() -> String:
	if not world.built.had.has("radio"):
		return "lends"
	return "tells" if _untold() else ""

func ready_for(p: CharacterBody3D) -> bool:
	if state or world.fireside.talk.state or p.held or p.rolling > 0.0 or p.crouched or grips[0].is_empty() or not _about():
		return false
	var at := to_local(p.global_position)
	if Vector2(at.x, at.z).length() > NEAR or at.z < 0.5:
		return false
	return (-p.cam.global_basis.z).dot((_his_face() - p.cam.global_position).normalized()) > 0.86

func words(_p: CharacterBody3D) -> String:
	return "Talk to Tomas" if _about() == "lends" else "Tell them what you heard"

func use(p: CharacterBody3D) -> void:
	state = _about()
	take_over(p)
	from[2] = clampf(from[2], -1.2, 1.2)
	cutscene(true)
	t = 0.0
	said = {}
	lines = []
	if state == "lends":
		ends = LENT
		for q: Array in [[0.7, "Wren", "Can I take the radio?"], [2.7, "Tomas", "It's no good down here. The mountains are in the way."], [6.6, "Tomas", "Take it up high, out of the trees. When the hiss starts to break up, you're close."],
			[12.4, "Wren", "And then?"], [14.0, "Tomas", "Then you listen. They talk to each other all day."], [18.0, "Tomas", "Just listen, Wren. Don't press that button. If they hear your voice, they'll know about you."], [24.9, "Wren", "I won't."]]:
			lines.append([q[0], q[1], q[2], q[0] + _long(q[2])])
		return
	var at := 1.2
	var all: Array = []
	for n: String in _untold():
		all.append_array(TELLS[n])
	if world.built.had.heard.size() == TELLS.size():
		all.append_array(ALL_HEARD)
	for q: Array in all:
		lines.append([at, q[0], q[1], at + _long(q[1])])
		at += _long(q[1]) + 0.75
	ends = at + 1.6

static func _long(what: String) -> float:
	return 0.9 + what.length() * 0.058

func _process(dt: float) -> void:
	radio.visible = state == "lends" or not world.built.had.has("radio")
	if not state:
		radio.transform = stand
		if radio.visible and world.player.global_position.distance_to(global_position) < 30.0:
			radio.show_so(dt)
		return
	t += dt
	pose(dt)
	if t >= ends:
		_end()

func _end() -> void:
	var had: Dictionary = world.built.had
	if state == "lends":
		had["radio"] = true
	else:
		if not had.has("told_radio"):
			had["told_radio"] = {}
		for n: String in _untold():
			had["told_radio"][n] = true
	state = ""
	radio.hide()
	world.tomas.talking = false
	world.tomas.gaze = Vector3.ZERO
	cutscene(false)
	let_go()

func _his_face() -> Vector3:
	var h: Node3D = world.tomas
	return h.skel.global_transform * h.skel.get_bone_global_pose(h.rest["head"][0]).origin + Vector3.UP * 0.06

## Which way he turns his eyes from `at` to see this: [yaw, pitch]
func _to(at: Vector3, what: Vector3) -> Vector2:
	var d := what - at
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func pose(dt: float) -> void:
	breath += dt
	var speaker := ""
	for q: Array in lines:
		if t >= q[0]:
			speaker = q[1] if t < float(q[3]) - 0.3 else ""
			if not said.has(q[0]):
				said[q[0]] = true
				say(q[1], q[2])
				if q[1] == "Ines":
					ines.speaks = 0.35 + (q[2] as String).length() * 0.055
	world.tomas.talking = speaker == "Tomas"
	away(0)
	away(1)
	if state == "lends":
		_lends(dt)
	else:
		_tells()
	if not said.has("down"):
		said["down"] = true
		sound("cloth", -2.0)
	if t > ends - 1.3 and not said.has("up"):
		said["up"] = true
		sound("cloth")

func _stands_up() -> Array:
	return [ends, Vector3(HERE.x, 1.66, HERE.z + 0.12), 0.0, -0.32]

func _lends(dt: float) -> void:
	var him := to_local(_his_face())
	var low := HERE + LOW # he leans over to it
	var a := _to(HERE, him)
	var held := HERE + AT # where he looks at it
	var r := _to(low, stand.origin + Vector3.UP * 0.10)
	var h := _to(HERE, held + Vector3.UP * 0.08)
	eyes([[0.0, from[0], from[1], from[2]], [1.5, HERE, a.x, a.y], [6.9, HERE, a.x, a.y], [8.3, low, r.x, r.y + 0.10], [8.9, low, r.x, r.y + 0.10], [10.2, HERE, h.x, h.y + 0.10], [11.7, HERE, h.x, h.y + 0.10], [12.6, HERE, a.x, a.y],
		[19.4, HERE, a.x, a.y], [20.6, HERE, h.x, h.y + 0.12], [21.8, HERE, h.x, h.y + 0.12], [22.9, HERE, a.x, a.y], [ends - 1.7, HERE, a.x, a.y], _stands_up()], t)
	show_eyes(0.03)
	# Tomas: to the radio, to him, and a nod as he lends it
	var eyes_: Vector3 = man.cam.global_position
	if t > 3.0 and t < 4.6 or t > 19.2 and t < 20.9:
		world.tomas.gaze = radio.global_position + Vector3.UP * 0.05
	else:
		world.tomas.gaze = eyes_ - Vector3.UP * 0.55 * (sin(PI * clampf((t - 6.3) / 0.7, 0.0, 1.0)) + sin(PI * clampf((t - 25.6) / 0.7, 0.0, 1.0)))
	# the radio: up from its block, before him, and into his coat
	var show := Transform3D(Basis.from_euler(SHOW), held)
	var rest := Transform3D(Basis.from_euler(SHOW + Vector3(0.10, -0.15, 0.0)), held + Vector3(0.05, -0.27, 0.07))
	var gone := Transform3D(Basis.from_euler(Vector3(-0.5, 0.5, 0.35)), Vector3(HERE.x - 0.02, HERE.y - 0.60, HERE.z - 0.16))
	var up := Transform3D(stand.basis, stand.origin + Vector3(0, 0.07, 0.05))
	radio.transform = along([[8.75, stand], [9.25, up], [10.4, show], [12.0, show], [13.3, rest], [19.6, rest], [20.7, show], [22.0, show], [23.0, rest], [25.4, rest], [26.7, gone], [30.0, gone]], t) * Transform3D(Basis.IDENTITY, Vector3(0, 0.0015 * sin(breath * 2.1), 0) * part(t, 9.5, 10.5))
	radio.show_so(dt)
	var g := radio.transform * Transform3D(lies(Vector3.UP, Vector3.RIGHT), Vector3(0, HOLDS, 0))
	var far := Transform3D(lies(Vector3(-0.2, 0.2, -1.0), Vector3(-0.2, 1.0, 0.3)), Vector3(HERE.x + 0.34, HERE.y - 0.70, HERE.z - 0.12))
	if t > BEGINS and t < 26.8:
		_reaches(g, far, clampf((t - BEGINS) / (8.72 - BEGINS), 0.0, 1.0))
	for q: Array in [[7.4, "cloth", -5.0], [8.75, "click", -8.0], [25.6, "cloth", -3.0]]:
		if t > q[0] and not said.has(str(q)):
			said[str(q)] = true
			sound(q[1], q[2])

static var LOW := Vector3(0.02, -0.24, -0.24)
static var FACES := -1.0 # it stands turned to Tomas, who used it
static var SHOW := Vector3(-0.40, -0.45, 0.10) # how he holds it before him
static var AT := Vector3(-0.02, -0.265, -0.330)
static var BEGINS := 7.3
static var OUT := Vector3(0.105, 0.02, -0.125) # where his hand is before it closes on the radio, from where it holds it
static var SHUT := 0.62 # when it begins to close
## His hand goes to the radio from its side, open, and closes round it
func _reaches(g: Transform3D, far: Transform3D, u: float) -> void:
	var closed := soft((u - SHUT) / (1.0 - SHUT))
	var k := soft(minf(1.0, u / (SHUT + 0.12)))
	var before := g.origin + stand.basis * OUT
	var at := mix(far, Transform3D(g.basis, before), k)
	at.origin = at.origin.lerp(g.origin, soft((u - SHUT + 0.12) / (1.0 - SHUT)))
	hold(0, "radio", at, 0.25 + 0.75 * closed, Vector3(0.6, -0.8, 0.25))

## He turns from one to the other as they speak
func _tells() -> void:
	var a := _to(HERE, to_local(_his_face()))
	var b := _to(HERE, to_local(ines.eyes_at()))
	b.x = clampf(b.x, -1.45, 1.45)
	var keys := [[0.0, from[0], from[1], from[2]], [1.4, HERE, a.x, a.y]]
	var on := a
	for i in lines.size():
		var q: Array = lines[i]
		var to: Vector2 = {"Tomas": a, "Ines": b, "Wren": a if i % 2 == 0 else b}[q[1]]
		if q[1] == "Wren" and i + 1 < lines.size(): # he says it to who answers
			to = b if lines[i + 1][1] == "Ines" else a
		var when := maxf(float(q[0]) - 0.35, float(keys[-1][0]) + 0.05)
		if to.distance_to(on) > 0.05:
			keys.append([when, HERE, on.x, on.y])
			keys.append([when + 1.15, HERE, to.x, to.y])
			on = to
	keys.append([ends - 1.5, HERE, on.x, on.y])
	keys.append([ends, Vector3(HERE.x, 1.66, HERE.z + 0.12), on.x * 0.6, -0.30])
	eyes(keys, t)
	show_eyes(0.03)
	var who := ""
	for q: Array in lines:
		if t >= float(q[0]) - 0.2:
			who = q[1]
	world.tomas.gaze = ines.eyes_at() if who == "Ines" else man.cam.global_position
	ines.looks_at = 1 if who == "Tomas" else 2 # and she at whoever speaks
	ines.next_look = 2.0
