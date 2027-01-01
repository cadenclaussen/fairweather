extends "res://scripts/scene_hands.gd"
## Wren bends over Ines's desk in the weather station and reads her pad (docs/story.md, Day 3, 7 and 9). This node stands where his feet are and he
## looks along -Z. `t` is the time in the scene and everything comes from it. Where it waits for E, `t` stands still (`waits`).
## First he reads two pages (`read(false)`), and later the two after them, the last of which is torn (`read(true)`).

const Station := preload("res://scripts/station.gd")
const SLEEVE := Color(0.100, 0.096, 0.093) # as in cabin.gd
const DESK := 0.765
const TURN := 1.75 # how long a page takes
const GOES := 0.80 # his hand on its way to it
const LETS := 0.52 # how far the page has been turned when he lets it go
const AT := Vector2(0.006, 0.121) # where he holds it: across the page, and from the wire
const INTO := Vector2(-0.50, 0.866) # measured: this way his wrist stays straight enough, and his hand over the desk
const LIFT := 0.9 # how far he bends the edge up to get his thumb under it
const WIDE_VIEW := 29.0
var d: Node
var pad: Node3D
var desk := Transform3D.IDENTITY # the pad in this node's space
var t := 0.0
var on := false
var last := false
var turns := 0.0 # when he goes for the page
var which := 0
var then := INF # when he goes for the one after it
var ends := INF
var waits := ""
var said := {}
var fov := 75.0
signal done

func _init(w: Node3D, day: Node, p: Node3D) -> void:
	world = w
	d = day
	pad = p
	ways["flatR"] = [0, func(h: Node3D) -> Transform3D: return h.flat()]
	ways["flatL"] = [1, func(h: Node3D) -> Transform3D: return h.flat()]
	ways["page"] = [0, func(h: Node3D) -> Transform3D: return h.leaf()]

func _ready() -> void:
	super()
	dress(self)
	desk = transform.affine_inverse() * pad.transform

## The light in the room is for these layers (station.gd)
static func dress(s: Node3D) -> void:
	for h: Node3D in s.hands:
		for m: Node in h.find_children("*", "VisualInstance3D", true, false):
			m.layers = Station.HANDS
	for m: MeshInstance3D in s.sleeves:
		m.layers = Station.HANDS
		(m.material_override as BaseMaterial3D).albedo_color = SLEEVE
	s.fill.light_energy = 0.0

## Begins while the screen is black: he already stands bent over it
func read(torn: bool) -> void:
	last = torn
	which = 1 if torn else 0
	t = 0.0
	turns = 1.2 if torn else INF
	then = INF
	ends = INF
	waits = ""
	said = {}
	take_over(world.player)
	fov = man.cam.fov
	on = true
	_show()

func _once(what: String) -> bool:
	if said.has(what):
		return false
	said[what] = true
	return true

func _process(dt: float) -> void:
	if not on:
		return
	breath += dt
	if not waits:
		t += dt
		_story()
	elif not d.asked:
		waits = ""
	_show()
	if t >= ends:
		on = false
		man.cam.fov = fov
		let_go()
		done.emit()

func _wait(what: String) -> void:
	waits = what
	d.press(what)

func _story() -> void:
	if not last:
		if t > 2.2 and _once("first"):
			_wait("Turn the page")
			turns = t + 0.05
		elif turns < INF and t > turns + GOES + TURN + 1.6 and _once("second"):
			_wait("Stop reading")
			_talk([["Wren", "A test kit. By air."], ["Wren", "That was us. The cargo was for her."]], 2.0)
	elif which == 1 and t > turns + GOES + TURN + 1.6 and _once("third"): # the two men, and the cave that Viktor found
		_wait("Turn the page")
		then = t + 0.05
	elif which == 1 and t >= then: # on to the last one
		which = 2
		turns = then
		then = INF
		said.erase("page")
		said.erase("down")
	elif which == 2 and t > turns + GOES + TURN + 1.6 and _once("last"):
		_wait("Stop reading")
		_talk([["Wren", "She tore it off. So they wouldn't find her."], ["Wren", "Viktor's cave. Above their camp."], ["Wren", "That's where the light was, the first night."]], 1.7)

## He says it still bent over the page, and then he gets up
func _talk(what: Array, after: float) -> void:
	while waits:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	for q: Array in what:
		d.say(q[0], q[1])
	await d._said()
	if not last:
		await get_tree().create_timer(0.7).timeout
		sound("squelch", 4.0, to_local(world.station.to_global(Station.RADIO)))
		d.say("Radio", "...Site 4, come in.") # and he looks up
	ends = t + after + 0.5

func _show() -> void:
	var low := Vector3(0.0, 1.245, -0.400)
	var up := Vector3(0, 1.66, 0.0)
	var k := part(t, ends - 2.1, ends) if ends < INF else 0.0
	# a little nearer as he reads, and never quite still
	var near := 0.018 * part(t, 0.0, 6.0)
	eye = (low + Vector3(0.002 * sin(breath * 0.7), -near, 0)).lerp(up, k)
	yaw = lerpf(0.0, 2.56 if not last else 0.30, k)
	pitch = lerpf(-1.235 + 0.012 * sin(breath * 0.55) - 0.01 * near, -0.25 if not last else -0.02, soft(k))
	show_eyes(0.0)
	man.cam.fov = lerpf(WIDE_VIEW, fov, k)
	_page()
	_hands(k)

func _page() -> void:
	var u := clampf((t - turns - GOES) / TURN, 0.0, 1.0) if turns < INF else 0.0
	# his fingers bend its edge up, and it straightens as it stands up
	var x := t - turns if turns < INF else 0.0
	pad.lifted[which] = LIFT * part(x, GOES * 0.50, GOES) * (1.0 - smoothstep(0.1, 0.5, u))
	for i in pad.MANY:
		pad.turned[i] = 1.0 if i < which else u if i == which else 0.0
	pad.show_so()
	if u > 0.02 and _once("page"):
		sound("paper", 2.0, desk.origin)
	if u > 0.80 and _once("down"):
		sound("paper", -5.0, desk.origin)

## Where his hands lie on the desk, beside the pad
func _rest(who: int) -> Transform3D:
	var s := 1.0 if who == 0 else -1.0
	var wrist := Vector3(s * 0.55, 0, 0.84).normalized()
	# X back to the wrist, Y past the thumb, Z into the desk
	return Transform3D(Basis(wrist, Vector3.DOWN.cross(wrist), Vector3.DOWN), Vector3(s * 0.158, DESK, desk.origin.z - (0.035 if who == 0 else 0.075)))

func _hands(k: float) -> void:
	const POLE := Vector3(1.0, -0.10, 0.45)
	if k > 0.55:
		away(0)
		away(1)
		return
	# he pushes himself up from the desk, and then they leave it, out of his sight
	var gone := part(k, 0.16, 0.55)
	var pole := Basis(Vector3.UP, -yaw) * POLE
	for who in 2:
		var s := 1.0 if who == 0 else -1.0
		var g := _rest(who)
		var n := "flatR" if who == 0 else "flatL"
		var off := easy(who, n, (g * (grips[who][n][0] as Transform3D).affine_inverse()).origin + Basis(Vector3.UP, yaw) * Vector3(s * 0.03, 0.10, 0.13), 1.2, 0.35)
		if who == 1 or turns == INF or t < turns or t > turns + GOES + TURN + 0.95:
			hold(who, n, mix(g, off, gone).translated(Vector3(0, 0.035 * sin(PI * gone), 0)), 1.0, pole)
	if turns == INF or t < turns or t > turns + GOES + TURN + 0.95:
		return
	var rest := _rest(0)
	var page := func() -> Transform3D: return desk * (pad.held(which, AT.x, AT.y, INTO, true) as Transform3D)
	var x := t - turns
	var lets := GOES + TURN * LETS
	if x < GOES: # up off the desk, over to the side of the page, and his thumb goes in under its edge
		var bent: float = pad.lifted[which] # his hand comes in as it will hold the page, before the page is bent up
		pad.lifted[which] = LIFT
		var on_: Transform3D = page.call()
		pad.lifted[which] = bent
		var beside := on_.translated_local(Vector3(0, -0.040, 0)).translated(Vector3(0, 0.004, 0))
		if x < GOES * 0.62:
			var u := soft(x / (GOES * 0.62))
			_between(["flatR", rest, 1.0], ["page", beside.translated(Vector3(0, 0.016 * (1.0 - u) + 0.050 * sin(PI * u), 0)), 0.55], u, POLE)
		else:
			var u := soft((x - GOES * 0.62) / (GOES * 0.38))
			hold(0, "page", mix(beside, on_, u), lerpf(0.55, 1.0, u), POLE)
	elif x < lets:
		hold(0, "page", page.call(), 1.0, POLE)
		let = page.call()
	else: # the page falls on by itself, and his hand goes back
		var u := (x - lets) / (TURN * (1.0 - LETS) + 0.95)
		var clear := let.translated_local(Vector3(0, -0.055, 0)).translated(Vector3(0.015, 0.012, 0.030))
		if u < 0.34:
			var q := soft(u / 0.34)
			hold(0, "page", mix(let, clear, q), lerpf(1.0, 0.5, q), POLE)
		else:
			var q := soft((u - 0.34) / 0.66)
			_between(["page", clear, 0.5], ["flatR", rest.translated(Vector3(0, 0.03 * sin(PI * q), 0)), 1.0], q, POLE)

var let := Transform3D.IDENTITY

## His right hand from one way of holding something to another: [which, where, how far closed]
func _between(a: Array, b: Array, x: float, pole: Vector3) -> void:
	hold(0, a[0], a[1], a[2])
	var h := hands[0]
	var one := h.transform
	var was := _pose(h)
	hold(0, b[0], b[1], b[2])
	var two := h.transform
	h.transform = mix(one, two, x)
	for i in was.size():
		h.skel.set_bone_pose_rotation(i, (was[i] as Quaternion).slerp(h.skel.get_bone_pose_rotation(i), x))
	sleeves[0].follow(h, shoulder(0), Basis(Vector3.UP, yaw) * pole)
