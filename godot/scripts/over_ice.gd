extends Node
## Day 3, midday: over the lake in the fog (docs/story.md, "Day 3 in detail", 4 and 5). Wren follows the lookouts' flags (flags.gd). The two of
## them (lookout.gd) come towards him along the same flags: he gets down beside the way, they stop close by and talk, and so he learns that Ines is
## alive. One goes on to the shore. The other waits at a flag further on, and Wren has to get round him. They are always seen: nothing
## has to be found by listening. The steps, from FOG_END to STATION, are scripts/day_one.gd's.

const Flags := preload("res://scripts/flags.gd")
const Lookout := preload("res://scripts/lookout.gd")
const FROM := 150.0 # metres along the flags: where he is when the picture comes back. The way there is not played
const MEETS := 212.0 # he hears them here
const AWAY := 37.0 # and they are so much further on
const PACE := 1.35
const TALKS := 8.2 # how near they stop
const BESIDE := 3.0 # they do not leave the flags by more than this, or he would be found
const POST := 470.0 # where the first man waits
const SEES := 19.0 # how far a man can just be made out in the fog
const LOST := 27.0 # and nothing at all
const SHORE := 622.0 # the end
const LOOKS := [0.0, 2.2, 3.3, 5.1] # which way he turns while he waits, from the way he came along
const LEDGE := Vector2(-172, -1144) # below the station: out of the fog, with the lake under him and no tree in the way
# how near Wren can be before they know, in metres: [still, moving]
const LOW := [3.4, 6.0]
const TALL := [8.5, 11.0]
const LOUD := 26.0 # running, sliding or rolling
const TALK := [["Lookout", "She took the scarf. Nobody else would want it."], ["Lookout 2", "So she's alive."],
	["Lookout", "And she's close. She's hurt. She can't have gone far."], ["Lookout 2", "In this? She could be ten metres from us."],
	["Lookout", "Then listen for her. You take the shore. I'll go back up the flags and wait."]]

var d: Node
var w: Node3D
var flags: Node3D
var men: Array[Node3D] = []
var told := {}
var stage := 0 # 1 they come, 2 they talk, 3 they part, 4 one of them waits ahead
var sure := 0.0 # how sure they are that somebody is there
var who := 0 # which of them noticed
var wait := 0.0
var voiced: Array = [] # the line whose voice has been shown
var stop_at := Vector2.ZERO
var shot := false
var startled := false
var alarms := 0 # how often that was
var still := 0.0

func _init(day: Node) -> void:
	d = day
	w = d.world

func keep() -> Dictionary:
	return {"told": told}

func resume(s: Dictionary) -> void:
	told = s.get("told", {})
	if d.step < d.OVER_ICE:
		return
	begin()
	if d.step >= d.ONWARD and d.step < d.STATION:
		_post()

## The ice and the flags, in the dark or for a saved game
func begin() -> void:
	if flags:
		return
	d.crossing.begin()
	d.crossing.falls = 0
	w.lake.soften()
	w.lake.hole(Vector3.ZERO, false)
	w.lake.strain = 0.0
	flags = Flags.new(w)
	add_child(flags)

func here() -> Vector2:
	return Vector2(d.player.position.x, d.player.position.z)

func _on(p: Vector2) -> Vector3:
	return Vector3(p.x, maxf(w.height(p.x, p.y), w.lake.TOP), p.y)

func near_men() -> bool:
	return shot or stage in [1, 2, 3] or stage == 4 and men and _far(men[0]) < 32.0

func _far(m: Node3D) -> float:
	return Vector2(m.position.x, m.position.z).distance_to(here())

func goal() -> Variant:
	if not flags or d.step >= d.STATION or stage in [1, 2, 3]:
		return null
	var n: Array = flags.near(d.player.position)
	if n[0] < 9.0:
		return null # the flags show the way
	return _on(flags.at(minf(n[1] + 14.0, flags.long)))

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _once(what: String) -> bool:
	if told.has(what):
		return false
	told[what] = true
	return true

# ---------- he goes

func leave() -> void:
	await d._sit()
	var t: Node3D = d.tomas
	var wide: float = d.player.cam.fov
	var face: Vector3 = t.global_position + Vector3.UP * 0.72
	await _pause(0.8)
	d.say("Wren", "I'm going up to the station. Where Ines worked.")
	await d._said()
	t.feel(t.SHOCKED)
	d._turn(face, 1.4, 42.0)
	d.say("Tomas", "That's past their camp.")
	d.say("Wren", "You said it yourself. Nobody sees anything in this.")
	await d._said()
	t.feel(t.WORN)
	await _pause(0.9)
	d.say("Tomas", "No. So they'll listen. Walk, don't run.")
	d.say("Tomas", "If you see anyone, get off their flags, get down, and don't move.")
	await d._said()
	await _pause(0.5)
	await d.hud.fade(1.0, 0.9)
	begin()
	var p: CharacterBody3D = d.player
	var at: Vector2 = flags.at(FROM) + Vector2(0.8, 0.0)
	p.position = _on(at) + Vector3.UP * 0.03
	p.velocity = Vector3.ZERO
	w.wood.aside = false
	w.fire.fuel = maxf(w.fire.fuel, 6.0)
	d._turn(_on(flags.at(FROM + 14.0)) + Vector3.UP * 1.3, 0.05, wide)
	d.hud.aim("Out on the lake")
	await _pause(2.0)
	await d.hud.fade(0.0, 1.8)
	d._rise()
	d._go(d.OVER_ICE)

# ---------- on the way

func _process(dt: float) -> void:
	if not flags or d.over or d.step < d.OVER_ICE or d.step >= d.STATION or shot:
		return
	_tread()
	if d.busy:
		return
	_moves(dt)
	_notice(dt)
	_step_on()

func _step_on() -> void:
	var s: float = flags.near(d.player.position)[1]
	if stage == 0 and d.step == d.OVER_ICE:
		if s > FROM + 12.0 and _once("flags"):
			d.say("Wren", "Flag to flag. Just keep to the flags.")
		if s > MEETS:
			_meet(s)
	if d.step >= d.ONWARD and (s > SHORE or d.player.position.z < -760.0 and not w.lake.is_ice(d.player.position)):
		_ashore()

## They come out of the fog, one beside the other
func _meet(s: float) -> void:
	stage = 1
	sure = 0.0
	d.lines.clear()
	d.line_left = 0.0
	d._shout("Wren", "Voices. They're on the flags. Get down.")
	d._go(d.DOWN)
	for i in 2:
		var m: Node3D = Lookout.new(i)
		w.add_child(m)
		m.treads = _boot.bind(m)
		var at: Vector2 = flags.at(s + AWAY + i * 1.5) + _side(s, i)
		m.walk_in(_on(at), flags.at(s) + _side(s, i), PACE)
		men.append(m)

func _side(s: float, i: int) -> Vector2:
	var a: Vector2 = flags.ahead(s)
	return Vector2(-a.y, a.x) * (0.95 if i == 0 else -1.05)

func _boot(at: Vector3, m: Node3D) -> void:
	w.sound.play("step_snow", at, 7.0 if m.speed > 0.3 else 2.0)
	w.sound.mark("men", at)

func _tread() -> void:
	var out: bool = stage in [1, 2] and not d.player.crouched
	d.hint = "Hold %s   Get down" % d.Settings.key_name("crouch") if out else ""

func _moves(dt: float) -> void:
	if d.speaking and not is_same(d.saying, voiced): # where the voice comes from, for the marks on the screen
		voiced = d.saying
		var speaker := ["Lookout", "Lookout 2"].find(voiced[0])
		if speaker >= 0 and speaker < men.size() and is_instance_valid(men[speaker]):
			w.sound.mark("men", men[speaker].position + Vector3.UP * 1.6)
	var s: float = flags.near(d.player.position)[1]
	if stage == 1:
		wait += dt
		var near := INF
		for i in 2:
			var m := men[i]
			near = minf(near, _far(m))
			# along the flags to where he lies, and a little to his side
			var ms: float = flags.near(m.position)[1]
			var to: Vector2 = flags.at(maxf(ms - 7.0, s)) + _side(ms, i)
			if ms < s + 9.0:
				to += (here() - flags.at(s)).limit_length(BESIDE)
			m.head_for = to
			m.heeds = _on(flags.at(ms - 30.0)) + Vector3.UP * 1.5
			if sure < 0.35:
				m.want = PACE
		var first: float = flags.near(men[0].position)[1]
		if near < TALKS or first < s + 1.5 or wait > 75.0:
			_talk()
	elif stage == 3:
		for i in 2:
			var m := men[i]
			if not is_instance_valid(m):
				continue
			var ms: float = flags.near(m.position)[1]
			m.head_for = flags.at(ms + (7.0 if i == 0 else -7.0)) + _side(ms, i)
			if m.want > 0.0 and sure < 0.35 and i == 0 and ms > POST:
				m.want = 0.0
		if d.step == d.DOWN and men.all(func(m: Node3D) -> bool: return _far(m) > SEES + 3.0) and not d.lines and not d.speaking:
			_gone()
	elif stage == 4:
		_wait_there(dt)

## They stop, face each other, and talk. Once the ice groans and one of them listens.
func _talk() -> void:
	stage = 2
	for m in men:
		m.want = 0.0
		m.heeds = Vector3.INF
	var a := men[0]
	var b := men[1]
	await _pause(0.9)
	await _quiet()
	if shot:
		return
	await _pause(0.9)
	for i in TALK.size():
		var speaks := men[i % 2]
		var hears := men[1 - i % 2]
		var was := -1
		while was != alarms and not shot: # what he interrupts they say again
			await _quiet()
			was = alarms
			speaks.heeds = hears.position + Vector3.UP * 1.6
			hears.heeds = speaks.position + Vector3.UP * 1.6
			_say(TALK[i])
			await d._said()
		if i == 2: # she is alive
			await _pause(1.5)
			if shot:
				return
			w.sound.play("groan", d.player.position + Vector3(3, 0, 2), 2.0)
			a.heeds = d.player.position + Vector3.UP * 0.5
			await _pause(0.8)
			_say(["Lookout", "What was that?"])
			await d._said()
			await _pause(1.0)
			_say(["Lookout 2", "The ice. It does that all day."])
			await d._said()
		await _pause(0.35)
	if shot:
		return
	stage = 3
	for i in 2:
		men[i].heeds = Vector3.INF
		men[i].face = INF
	a.want = 1.55
	await _pause(0.7)
	if not shot:
		b.want = PACE

## Waits until they have calmed down, and turns them to each other
func _quiet() -> void:
	while startled and not shot:
		await get_tree().process_frame
	if shot:
		return
	var a := men[0].position
	var b := men[1].position
	men[0].face = atan2(b.x - a.x, b.z - a.z) - 0.55
	men[1].face = atan2(a.x - b.x, a.z - b.z) + 0.55

func _say(l: Array) -> void:
	d.say(l[0], l[1])

## Both are out of sight
func _gone() -> void:
	d.say("Wren", "She's alive.")
	d.say("Wren", "They think she took it. They don't know about me.")
	d.say("Wren", "One's gone to the shore. The other one's ahead of me.") # or he seems to be a third man (the user, 2027-01-01)
	d._go(d.ONWARD)
	_post()

## Only the first is left, and he stands at a flag further on
func _post() -> void:
	stage = 4
	if men.size() > 1:
		men[1].queue_free()
		men.resize(1)
	if men.is_empty():
		var m: Node3D = Lookout.new(0)
		w.add_child(m)
		m.treads = _boot.bind(m)
		men.append(m)
		m.stand(_on(flags.at(POST) + _side(POST, 0)), _back(POST))
	elif _far(men[0]) > LOST and absf(flags.near(d.player.position)[1] - POST) > LOST:
		men[0].stand(_on(flags.at(POST) + _side(POST, 0)), _back(POST)) # nobody sees him go there
	wait = 0.0

func _back(s: float) -> float:
	var a: Vector2 = -flags.ahead(s)
	return atan2(a.x, a.y)

## He looks one way for a while, turns, and looks another
func _wait_there(dt: float) -> void:
	var m := men[0]
	var ms: float = flags.near(m.position)[1]
	if m.want > 0.0 and ms < POST:
		m.head_for = flags.at(ms + 7.0) + _side(ms, 0)
		return
	if sure < 0.35:
		m.want = 0.0
		wait += dt
		m.face = _back(POST) + float(LOOKS[int(wait / 6.5) % LOOKS.size()])
	var far := _far(m)
	if d.step == d.ONWARD and far < SEES + 0.5:
		d.lines.clear()
		d._shout("Wren", "There he is again. Right on the flags.")
		d._go(d.AROUND)
	elif d.step == d.AROUND and flags.near(d.player.position)[1] > ms + 16.0 and far > SEES and _once("past"):
		d.say("Wren", "Past him. Not far now.")
		d._go(d.ONWARD)
		told["passed"] = true

# ---------- what they notice

## How near he can be now before this man knows that somebody is there
func _reach(m: Node3D) -> float:
	var p: CharacterBody3D = d.player
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	if p.sliding or p.rolling > 0.0 or speed > 2.5:
		return LOUD
	var to := p.position - m.position
	var off := absf(angle_difference(m.rotation.y + m.turn, atan2(to.x, to.z)))
	var out: float = (LOW if p.crouched else TALL)[1 if speed > 0.35 else 0]
	return out * lerpf(1.0, 0.55, smoothstep(1.2, 2.4, off)) # behind his back

func _notice(dt: float) -> void:
	var most := 0.0
	for i in men.size():
		var far := _far(men[i])
		var reach := _reach(men[i])
		if far < reach:
			var much := lerpf(1.25, 0.42, far / reach)
			if much > most:
				most = much
				who = i
	if most > 0.0:
		sure += most * dt * (0.6 if startled else 1.0) # after the warning there is time to get down
		still = 0.0
	else:
		still += dt
		if still > 1.2:
			sure = maxf(0.0, sure - dt * 0.28)
	if men.is_empty():
		return
	if sure >= 0.35 and not startled:
		startled = true
		alarms += 1
		_hears()
	elif sure < 0.2 and startled:
		startled = false
		_calms()
	if startled:
		for m in men:
			m.heeds = d.player.position + Vector3.UP
			var to: Vector3 = d.player.position - m.position
			m.face = atan2(to.x, to.z)
	if sure >= 1.0:
		_shoot()

## The warning: he stops and turns to where it came from
func _hears() -> void:
	for m in men:
		m.want = 0.0
	d.lines.clear()
	d.speaking = false
	d._shout("Lookout", "Who's there?")
	if _once("warned"):
		d.hud.aim("Stay low, and don't move")

func _calms() -> void:
	for i in men.size():
		men[i].heeds = Vector3.INF
		men[i].face = INF
	d.say("Lookout", "...Nothing.")
	if stage == 3:
		men[0].want = 1.55
		men[1].want = PACE

func _shoot() -> void:
	shot = true
	d.busy = true
	d.player.held = true
	d.lines.clear()
	d.line_left = 0.0
	var p: CharacterBody3D = d.player
	d.killed = "They heard you" if Vector2(p.velocity.x, p.velocity.z).length() > 2.5 or p.sliding else "They saw you"
	var a := men[0]
	for m in men:
		m.want = 0.0
		var to := p.position - m.position
		m.face = atan2(to.x, to.z)
		m.heeds = p.position + Vector3.UP
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var to_him: Vector3 = a.position + Vector3.UP * 1.4 - p.cam.global_position
	t.tween_property(p, "rotation:y", p.rotation.y + angle_difference(p.rotation.y, atan2(-to_him.x, -to_him.z)), 0.7)
	t.parallel().tween_property(p.cam, "rotation:x", atan2(to_him.y, Vector2(to_him.x, to_him.z).length()), 0.7)
	await _pause(0.35)
	a.aims_to = 1.0
	await _pause(1.15)
	w.sound.play("shot")
	d.hud.black.modulate.a = 1.0
	d.cold.health = 0.0
	d.busy = false
	d._die()

## He could reach one of them with the knife: he does not, and says why
func stays_hand() -> bool:
	if not flags or men.is_empty() or d.step >= d.STATION or not men.any(func(m: Node3D) -> bool: return is_instance_valid(m) and _far(m) < 24.0):
		return false
	if not d.lines and not d.speaking:
		d.say("Wren", "Two rifles. Not with a knife." if stage in [1, 2, 3] else "One shot, and the other comes running. No.")
	return true

# ---------- the far shore

func _ashore() -> void:
	d.busy = true
	d.player.held = true
	d.hint = ""
	d.hud.cutscene(true)
	await d.hud.fade(1.0, 1.4)
	for m in men:
		m.queue_free()
	men.clear()
	stage = 0
	sure = 0.0
	w.lake.strain = 0.0
	var p: CharacterBody3D = d.player
	p.position = w.at(LEDGE.x, LEDGE.y, 0.03)
	p.velocity = Vector3.ZERO
	p._crouch(false)
	d.step = d.STATION
	d.three.visit.begin()
	var lake := Vector3(40, 6, -560)
	d._turn(lake + Vector3(-150, 20, 0), 0.05)
	d.hud.aim("Below the third mountain")
	await _pause(2.6)
	await d.hud.fade(0.0, 2.4)
	d._turn(lake + Vector3(90, 20, 0), 7.5)
	await _pause(1.6)
	d.say("Wren", "They're hunting her.")
	await d._said()
	await _pause(0.8)
	d.say("Wren", "What did you find up here, Ines?")
	await d._said()
	await _pause(0.6)
	d._rise()
	d._go(d.STATION)
