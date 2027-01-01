extends "res://scripts/scene_hands.gd"
## The company's radio in the weather station (docs/story.md, Day 3, 8): Wren bends down to it, turns it up, and hears the kind voice that promised to
## come for them. This node stands where his feet are and he looks along -Z. `t` is the time in the scene and everything he does comes from it.

const Read := preload("res://scripts/read_pad.gd")
const Company := preload("res://scripts/company_radio.gd")
const TAKES := 2.35 # he has the knob
const TURNS := [2.50, 3.55]
const LEAVES := 4.1
const VOICE := 4.3
const TALK := [["Lookout", "How many of you are coming?", 0.0], ["Radio", "Four of us, in three days.", 0.6], ["Radio", "Collect the case. Nobody walks out.", 0.7],
	["Lookout", "And the pilot? He thinks you're coming to save him.", 1.1], ["Radio", "Good. Let him think so.", 0.9], ["Wren", "That's him. That's the voice.", 2.2], ["Wren", "He promised.", 0.7]]
var d: Node
var radio: Node3D
var box := Transform3D.IDENTITY # the radio in this node's space
var t := 0.0
var on := false
var heard := 0.0 # when the last line is over, once it is known
var ends := INF
var fov := 75.0
var said := {}
signal done

func _init(w: Node3D, day: Node, r: Node3D) -> void:
	world = w
	d = day
	radio = r
	ways["knob"] = [0, func(h: Node3D) -> Transform3D:
		var g: Transform3D = h.pinch(Company.KNOB_R * 1.08)
		# his fingers point at the set, and the knob stands out of it towards him
		var across: Vector3 = (h._at_joint(2, 1) - h._at_joint(5, 1)).normalized()
		var way: Vector3 = (h._tip(2) - h._at_joint(2, 1)).normalized()
		way = (way - across * way.dot(across)).normalized()
		var b: Basis = h._handle(across * cos(DOWN) - way * sin(DOWN))
		# the knob is broad: a little further from the hand, or it would go into the sides of two fingers (measured)
		var off := g.origin - Vector3(-0.069, 0.024, -0.109)
		return Transform3D(b, g.origin + (off - b.y * off.dot(b.y)).normalized() * 0.0030)]

const DOWN := 1.57 # measured, with `wrist` below: so his wrist bends least as he turns it

func _ready() -> void:
	super()
	Read.dress(self)
	box = transform.affine_inverse() * radio.transform

func begin() -> void:
	take_over(world.player)
	from[2] = clampf(from[2], -1.2, 1.2)
	fov = man.cam.fov
	t = 0.0
	ends = INF
	said = {}
	on = true
	_talk()

func _once(what: String, when: float) -> void:
	if t >= when and not said.has(what):
		said[what] = true
		sound(what.get_slice(" ", 0), float(what.get_slice(" ", 1)), box * Company.KNOB)

func _process(dt: float) -> void:
	if not on:
		return
	breath += dt
	t += dt
	_show()
	if t >= ends:
		on = false
		radio.voice = false
		man.cam.fov = fov
		let_go()
		done.emit()

func _talk() -> void:
	while t < VOICE:
		await get_tree().process_frame
	for q: Array in TALK:
		await get_tree().create_timer(q[2]).timeout
		if q[0] != "Wren":
			sound("squelch", 2.0, box.origin)
			radio.voice = true
		d.say(q[0], q[1])
		await d._said()
		if radio.voice:
			sound("squelch", -3.0, box.origin)
		radio.voice = false
	ends = t + 1.9

## How loud it is, for sound.gd
func hiss() -> float:
	return 0.05 + 0.13 * radio.tune + (0.20 * radio.tune if radio.voice else 0.0)

func _show() -> void:
	var up := Vector3(0, 1.66, 0)
	var low := Vector3(-0.015, 1.315, -0.235)
	var k := part(t, ends - 1.9, ends) if ends < INF else 0.0
	var keys := [[0.0, from[0], from[1], from[2]], [1.75, low, -0.10, -0.80], [LEAVES + 0.6, low, -0.10, -0.80], [LEAVES + 4.5, low + Vector3(0.0, -0.035, -0.010), 0.02, -0.74], [999.0, low + Vector3(0.0, -0.035, -0.010), 0.02, -0.74]]
	eyes(keys, t)
	if t < 1.75: # his steps
		eye.y += 0.014 * sin(t * 8.0) * sin(PI * t / 1.75)
	eye = eye.lerp(up, k)
	pitch = lerpf(pitch, -0.42, k)
	show_eyes(0.0)
	man.cam.fov = lerpf(lerpf(fov, 46.0, part(t, 0.5, 2.2)), fov, k)
	radio.tune = part(t, TURNS[0], TURNS[1])
	radio._process(0.0)
	_once("cloth -5", 0.5)
	_once("dial 3", TURNS[0] + 0.05)
	_once("dial 2", TURNS[0] + 0.5)
	# his hand: to the knob, round with it, and away
	const POLE := Vector3(1.0, -0.10, 0.40)
	var turn := lerpf(-0.5, 0.5, radio.tune) * Company.SPIN
	var wrist := Vector3(0.966, 0.259, 0.0).rotated(Vector3.BACK, -turn)
	var g := box * Transform3D(lies(Vector3.BACK, wrist), Company.KNOB + Vector3(0, 0, 0.0))
	var far := easy(0, "knob", eye + Basis(Vector3.UP, yaw) * Vector3(0.27, -0.46, 0.07))
	var out := 0.0
	if t < TURNS[0]:
		out = clampf((t - 1.15) / (TAKES - 1.15), 0.0, 1.0)
	elif t < LEAVES - 0.35:
		out = 1.0
	else:
		out = 1.0 - clampf((t - LEAVES + 0.35) / 1.25, 0.0, 1.0)
	if out <= 0.0:
		away(0)
		return
	# straight to it along its axis at the end
	var before := g.translated(box.basis * Vector3(0.012, -0.008, 0.055))
	var at := mix(far, before, soft(out / 0.74))
	at.origin += Vector3(0.01, 0.115, 0.03) * sin(PI * soft(out / 0.74)) # over the edge of the table
	at = mix(at, g, soft((out - 0.58) / 0.42))
	hold(0, "knob", at, lerpf(0.55, 1.0, soft((out - 0.74) / 0.26)), POLE)
