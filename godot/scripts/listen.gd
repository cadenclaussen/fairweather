extends "res://scripts/scene_hands.gd"
## Wren listens to the company on Tomas's radio (docs/exploring.md, 14). He only ever listens. This node stands where his feet are and he looks along
## -Z, at what they talk about. `t` is the time in the scene and all he does comes from it: his left hand brings the radio up, his right draws the aerial
## out and turns the knob until the hiss clears, he holds it to his ear and looks out over the valley, and at the end he pushes the aerial in again.
## The same radio hisses in his coat as he walks: near one of the places it breaks up, and that leads him there (`hiss()`).
## In built.had: "radio" says that Tomas lent it to him, and "heard" which calls he has heard: "hill", "tower", "mast".

const Radio := preload("res://scripts/field_radio.gd")
const Spots := preload("res://scripts/radio_spots.gd")
const HOLDS := 0.047 # how high on the radio his left hand is
const GRIP := Vector2(Radio.WIDE, Radio.DEEP) * 0.5
const SLANT := 0.62
const HIGH := 1.66 # his eyes
const NEAR := 2.0 # how far from the place E still does it
const HEARS := 105.0 # how far off the hiss begins to change
const SIGNAL := 0.62 # where on the dial they are
const VOICE := 11.6 # the first words he can make out
## Each call: who says what, and how long to wait before it. "look" turns his eyes to another place: [yaw, pitch] from what lies ahead
const CALLS := {
	"hill": [["Radio", "...forecast for tomorrow?", 0.0], ["Radio", "Clear. Not a breath of wind. You won't see a better morning this year.", 0.7], ["Radio", "Good. Then we land at sunrise. Same meadow.", 0.8],
		["Radio", "And the pilot? He says he'll have the case ready.", 0.9], ["Radio", "Then it won't take long.", 0.9], ["Wren", "Sunrise.", 1.8], ["Wren", "That's when the fog comes.", 0.5]],
	"tower": [["Radio", "...still stuck behind that avalanche?", 0.0], ["Radio", "Till morning. We'll find a way round.", 0.7], ["Radio", "When you hear the helicopter, come straight over the lake.", 0.8],
		["Radio", "That ice talks all night. I don't like it.", 0.8], ["Radio", "Then stay on your flags. That's what you put them there for.", 0.8], ["Wren", "They don't trust the ice. Only the flags.", 1.8]],
	"mast": [["Radio", "...and how many am I flying out?", 0.0], ["Radio", "The case. Nobody else.", 0.8], ["Radio", "That's not what I signed up for.", 1.2], ["Radio", "You stay with the machine. That's all you have to do.", 0.8],
		["Radio", "If it goes wrong, I'm gone. I'm not waiting for anybody.", 0.9], ["Wren", "He's scared. He'll run.", 1.8], ["Wren", "This mast is theirs. If I break it, they'll know.", 0.9]]}
const SMOKE := [["Radio", "There's smoke up on the mountain.", 0.9], ["Radio", "Let it burn. After tomorrow it won't matter.", 0.8]] # and this in between on the tower, if a signal fire burns
var places := {} # by name: where he stands
var radio := Radio.new()
var state := "" # which place he listens at
var t := 0.0
var said := {}
var lines := [] # [when, who, what, until]
var done := 0.0 # he has heard it all, and puts the radio away
var ends := 0.0
var speaking := false
var clock := 0.0
var noise := FastNoiseLite.new()
var body := Transform3D.IDENTITY # how he has turned round with the radio at his ear

func _init(w: Node3D) -> void:
	world = w
	noise.frequency = 1.0
	ways["radio"] = [1, func(h: Node3D) -> Transform3D: return h.palm_box(GRIP, SLANT, 0.010)]
	ways["tip"] = [0, func(h: Node3D) -> Transform3D: return h.pinch(Radio.TIP)]
	ways["knob"] = [0, func(h: Node3D) -> Transform3D:
		var g: Transform3D = h.pinch(Radio.KNOB_R * 0.95)
		# the knob stands across his fingers, which come down to it from above, so that the bent ones stay clear of the case
		var across: Vector3 = (h._at_joint(2, 1) - h._at_joint(5, 1)).normalized()
		var way: Vector3 = (h._tip(2) - h._at_joint(2, 1)).normalized()
		way = (way - across * way.dot(across)).normalized()
		return Transform3D(h._handle(across * cos(DOWN) - way * sin(DOWN)), g.origin)]

func _ready() -> void:
	super()
	add_child(radio)
	radio.hide()
	var stands := func(p: Vector2, y: float, to: Vector2) -> Transform3D: return Transform3D(Basis(Vector3.UP, atan2(p.x - to.x, p.y - to.y)), Vector3(p.x, y, p.y))
	places["hill"] = stands.call(Spots.HILL, world.height(Spots.HILL.x, Spots.HILL.y), Spots.MEADOW)
	var tower: Node3D = world.built.tower
	places["tower"] = stands.call(Vector2(tower.position.x + 2.12, tower.position.z + 0.95), tower.position.y + tower.DECK + 0.01, preload("res://scripts/places.gd").FLAGS[2])
	places["mast"] = stands.call(Spots.CREST, world.height(Spots.CREST.x, Spots.CREST.y), Spots.MEADOW)

# ---------- finding a place, and what E does there

func _has() -> bool:
	return world.built.had.has("radio")

func heard() -> Dictionary:
	return world.built.had.get("heard", {})

## The nearest place he has not listened at, or ""
func nearest(at: Vector3) -> String:
	var best := ""
	var least := INF
	for n: String in places:
		if not heard().has(n) and at.distance_to(places[n].origin) < least:
			least = at.distance_to(places[n].origin)
			best = n
	return best

func ready_for(p: CharacterBody3D) -> bool:
	if state or p.held or p.rolling > 0.0 or p.crouched or not _has() or grips[1].is_empty():
		return false
	var n := nearest(p.global_position)
	if not n:
		return false
	var d: Vector3 = p.global_position - (places[n] as Transform3D).origin
	return absf(d.y) < 1.6 and Vector2(d.x, d.z).length() < (1.2 if n == "tower" else NEAR)

func words(_p: CharacterBody3D) -> String:
	return "Listen to the radio"

func use(p: CharacterBody3D) -> void:
	begin(p, nearest(p.global_position))

func begin(p: CharacterBody3D, n: String) -> void:
	global_transform = places[n]
	take_over(p)
	from[2] = clampf(from[2], -1.2, 1.2)
	cutscene(true)
	state = n
	t = 0.0
	said = {}
	radio.show()
	radio.pulled = 0.0
	radio.tune = 0.30
	lines = []
	var call_: Array = CALLS[n].duplicate()
	if n == "tower" and world.built.signals.burning() > 0:
		call_ = call_.slice(0, 5) + SMOKE + call_.slice(5)
	var at := VOICE
	for q: Array in call_:
		at += q[2]
		var long: float = 1.0 + (q[1] as String).length() * 0.058
		lines.append([at, q[0], q[1], at + long])
		at += long
	done = at + 0.6
	ends = done + 4.9

func _process(dt: float) -> void:
	clock += dt
	if not state:
		return
	t += dt
	pose(dt)
	if t >= ends:
		finish()

func finish() -> void:
	if not world.built.had.has("heard"):
		world.built.had["heard"] = {}
	world.built.had["heard"][state] = true
	state = ""
	speaking = false
	radio.hide()
	cutscene(false)
	let_go()

## How well they come in, by the knob: 0 is only hiss
func clear() -> float:
	return exp(-pow((radio.tune - SIGNAL) / 0.065, 2.0)) * radio.pulled

## What the radio sounds like now, for sound.gd: how loud (0 to 1), and where from
func hiss() -> Array:
	if state:
		var on := part(t, 1.7, 2.6) * (1.0 - part(t, done + 2.9, done + 3.5))
		var crackle := 0.75 + 0.5 * absf(noise.get_noise_1d(clock * 7.0))
		return [on * (lerpf(0.24 * crackle, 0.045, clear()) + (0.24 if speaking else 0.0)), radio.global_position]
	var p: CharacterBody3D = world.player
	if not _has() or not p.play:
		return [0.0, p.global_position]
	var n := nearest(p.global_position)
	var near := smoothstep(HEARS, 6.0, p.global_position.distance_to(places[n].origin)) if n else 0.0
	# far off it is nothing. Then the hiss comes, and close by it breaks up more and more often
	var gap := smoothstep(0.10, 0.22, noise.get_noise_1d(clock * 2.6) + 0.36 - 0.34 * near)
	return [near * 0.11 * lerpf(gap, 1.0, 0.12), p.global_position + Vector3.UP * 1.1]

func _once(what: String, when: float) -> bool:
	if t < when or said.has(what):
		return false
	said[what] = true
	return true

func _sound(when: float, n: String, louder := 0.0, at := Vector3.INF) -> void:
	if _once("%s %.2f" % [n, when], when):
		sound(n, louder, at)

# ---------- the scene

static var KNOB_WRIST := Vector3(0.853, 0, 0.523) # where his wrist is as he turns the knob
static var TIP_OUT := Vector3(0.10, 0.03, 0.05)
static var KNOB_OUT := Vector3(0.04, 0.065, -0.04)
static var GONE := Vector3(0.35, -0.80, 0.50)
static var OVER := Vector3(0.03, 0.05, -0.03)
static var HALF := 0.85 # how far his fingers are closed already as they come
static var LOOSE := 0.10
static var LIFT := 0.010 # and how far his fingers leave it when he turns back
const DOWN := 0.75 # how steeply his fingers come down to the knob
const REACH := 3.05 # his right hand goes for the aerial
const TAKES := 4.05
const DRAWN := 5.35
const KNOB := 7.15 # and has the knob
const TUNED := 10.15
const EAR := 11.0

func _turned(q: Vector3) -> Basis:
	return Basis(Vector3.UP, q.y) * Basis(Vector3.RIGHT, q.x) * Basis(Vector3.BACK, q.z)

func pose(dt: float) -> void:
	breath += dt
	var here := Vector3(0, HIGH, 0)
	var down := here + Vector3(0, -0.012, -0.020)
	var far := {"hill": Vector2(0.0, -0.22), "tower": Vector2(0.0, -0.17), "mast": Vector2(0.0, -0.10)}
	var a: Vector2 = far[state]
	var talk := done - VOICE
	var keys := [[0.0, from[0], from[1], from[2]], [1.7, here, 0.0, -0.10], [2.75, down, 0.04, -0.52], [TAKES, down, 0.03, -0.44], [DRAWN, down, 0.02, -0.24], [6.4, down, 0.0, -0.50], [10.3, down, 0.0, -0.50], [EAR + 1.5, here, a.x, a.y]]
	var sweeps := {"hill": [0.22, -0.26], "tower": [-0.26, 0.20], "mast": [0.16, -0.12]} # he looks over what they talk about
	keys.append_array([[VOICE + talk * 0.28, here, a.x, a.y], [VOICE + talk * 0.46, here, a.x + sweeps[state][0], a.y - 0.03], [VOICE + talk * 0.60, here, a.x + sweeps[state][0], a.y - 0.03], [VOICE + talk * 0.78, here, a.x + sweeps[state][1] * 0.4, a.y]])
	if state == "mast": # up at the mast
		var last: float = lines[-1][0]
		keys.append_array([[last - 2.0, here, a.x + sweeps[state][1] * 0.4, a.y], [last + 0.6, here, -1.45, 0.16]])
	var b: float = keys[-1][2] # and he stays turned that way
	keys.append_array([[done - 0.1, here, b, keys[-1][3]], [done + 1.1, down, b + 0.03, -0.38], [done + 2.7, down, b + 0.02, -0.46], [ends - 0.3, here, b, -0.10], [ends, here, b, -0.10]])
	eyes(keys, t)
	if t < 1.7: # his steps
		eye.y += 0.02 * sin(t * 8.0) * sin(PI * t / 1.7)
	show_eyes(0.0)
	body = Transform3D(Basis(Vector3.UP, yaw * part(t, EAR - 0.2, EAR + 1.4)))
	_tune()
	_radio(dt)
	_right()
	_words()
	_sound(0.4, "step_snow" if state != "tower" else "step_wood", -4.0)
	_sound(1.35, "cloth", -2.0)
	_sound(2.9, "cloth", -7.0)
	_sound(TAKES + 0.12, "aerial", 0.0, radio.position)
	for k in TURNS.size():
		_sound(TURNS[k][0] + 0.1, "dial", 0.0, radio.position)
	_sound(EAR, "cloth", -6.0)
	_sound(done + 0.1, "cloth", -6.0)
	_sound(done + 1.95, "aerial", -3.0, radio.position)
	_sound(done + 3.1, "cloth", -2.0)

const TURNS := [[KNOB + 0.15, 0.95, 0.30, 0.48], [KNOB + 1.65, 0.85, 0.48, 0.66], [KNOB + 2.62, 0.38, 0.66, SIGNAL]] # [when, how long, from, to]
const SPIN := 4.6 # how far the knob goes round, from one end of the dial to the other (field_radio.gd)

func _tune() -> void:
	radio.pulled = part(t, TAKES + 0.05, DRAWN) * (1.0 - part(t, done + 1.95, done + 2.75))
	var at: float = TURNS[0][2]
	for q: Array in TURNS:
		at = lerpf(at, q[3], part(t, q[0], q[0] + q[1]))
	radio.tune = at

func _radio(dt: float) -> void:
	var gone := Transform3D(_turned(Vector3(-0.9, 0.5, 0.3)), Vector3(-0.30, HIGH - 0.86, -0.16))
	var work := Transform3D(_turned(Vector3(-0.42, 0.10, 0.05)), Vector3(-0.050, HIGH - 0.335, -0.285))
	var ear := Transform3D(_turned(Vector3(-0.10, 0.62, 0.10)), Vector3(-0.200, HIGH - 0.185, -0.220))
	var sway := Transform3D(Basis(Vector3.BACK, 0.010 * sin(breath * 1.1)), Vector3(0.0015 * sin(breath * 0.9), 0.003 * sin(breath * 2.1 - 0.5), 0))
	var g := along([[1.45, gone], [2.8, work], [EAR - 0.2, work], [EAR + 1.4, ear], [done, ear], [done + 1.25, work], [done + 2.95, work], [done + 4.2, gone]], t)
	# his other hand pulls and turns at it, and it gives a little
	var pull := sin(PI * clampf((t - TAKES) / (DRAWN - TAKES), 0.0, 1.0)) - sin(PI * clampf((t - done - 1.9) / 0.9, 0.0, 1.0))
	g.origin += Vector3(0, 0.006, 0) * pull
	g.origin += Vector3(0, -0.085, 0.0) * (part(t, REACH, DRAWN - 0.1) * (1.0 - part(t, DRAWN + 0.1, KNOB - 0.2)) + part(t, done + 0.6, done + 1.9) * (1.0 - part(t, done + 2.2, done + 3.2))) # one hand goes down as the other goes up
	radio.transform = body * g * sway
	radio.voice = speaking
	radio.strength = clear()
	radio.show_so(dt)
	var hand := radio.transform * Transform3D(lies(Vector3.UP, Vector3.LEFT), Vector3(0, HOLDS, 0))
	if t > 1.45 and t < done + 4.3:
		hold(1, "radio", hand, 1.0, Vector3(0.45, -0.85, 0.30))
	else:
		away(1)

## His right hand: out to the aerial, up with it, over to the knob, and away. At the end it pushes the aerial in
func _right() -> void:
	var gone := body * Transform3D(lies(Vector3(-0.3, 0.8, -0.4), GONE), Vector3(0.36, HIGH - 0.80, -0.12))
	var r := radio.transform
	var tip := r * Transform3D(lies(Vector3.UP, Vector3(0.80, 0, 0.60)), radio.tip())
	var turn := 0.0
	for q: Array in TURNS: # it goes round with the knob, and comes back between
		var goes: float = (float(q[3]) - float(q[2])) * SPIN
		var x := part(t, q[0], q[0] + q[1])
		var back := part(t, q[0] - 0.42, q[0] - 0.06) * (1.0 - part(t, q[0] + q[1] + 0.02, q[0] + q[1] + 0.40))
		if q == TURNS[-1]: # the last one is small, and he does not let go for it
			back = 1.0 - part(t, q[0] + q[1] + 0.02, q[0] + q[1] + 0.40)
			if t < q[0] - 0.1:
				back = part(t, q[0] - 0.45, q[0] - 0.10)
		turn += goes * (0.5 - x) * back
	var open := 0.0
	for k in 2: # his fingers let go as he turns back
		var e: float = TURNS[k][0] + TURNS[k][1]
		open = maxf(open, part(t, e, e + 0.14) * (1.0 - part(t, float(TURNS[k + 1][0]) - 0.16, float(TURNS[k + 1][0]) - 0.02)))
	var knob := r * Transform3D(Basis(Vector3.UP, turn) * lies(Vector3.UP, KNOB_WRIST), Radio.KNOB + Vector3.UP * (Radio.KNOB_H * 0.62 + LIFT * open) + KNOB_WRIST * LIFT * 0.5 * open)
	const POLE := Vector3(0.85, -0.50, 0.25)
	if t < REACH - 0.1:
		away(0)
	elif t < DRAWN + 0.08:
		_comes("tip", tip, gone, clampf((t - REACH) / (TAKES - REACH), 0.0, 1.0), TIP_OUT)
	elif t < KNOB:
		_over(tip, knob, (t - DRAWN - 0.08) / (KNOB - DRAWN - 0.08))
	elif t < TUNED + 1.5:
		var u := 1.0 - clampf((t - TUNED - 0.10) / 1.15, 0.0, 1.0)
		if u >= 1.0:
			hold(0, "knob", knob, 1.0 - LOOSE * open, POLE)
		else:
			_comes("knob", knob, gone, u, KNOB_OUT)
	elif t > done + 0.72 and t < done + 3.95:
		_comes("tip", tip, gone, clampf((t - done - 0.72) / 1.18, 0.0, 1.0) * (1.0 - clampf((t - done - 2.80) / 1.10, 0.0, 1.0)), TIP_OUT)
	else:
		away(0)

## His right hand comes from `far` to something thin, its fingers half closed already: first beside it (`out`, in the radio's space), then in to it
func _comes(n: String, g: Transform3D, far: Transform3D, u: float, out: Vector3) -> void:
	var at := mix(far, Transform3D(g.basis, g.origin + radio.basis * out), soft(u / 0.72))
	at.origin = at.origin.lerp(g.origin, soft((u - 0.56) / 0.40))
	hold(0, n, at, HALF + (1.0 - HALF) * soft((u - 0.76) / 0.24), Vector3(0.60, -0.80, 0.25).lerp(Vector3(0.85, -0.50, 0.25), part(t, DRAWN + 0.2, KNOB - 0.3) * (1.0 - part(t, TUNED + 0.3, TUNED + 1.2))))

## From the aerial down to the knob: his fingers let go, go out round the radio's corner, and close again
func _over(a: Transform3D, b: Transform3D, x: float) -> void:
	hold(0, "tip", a, 1.0)
	var h := hands[0]
	var k := soft(x / 0.78)
	var one := a * (grips[0].tip[0] as Transform3D).affine_inverse()
	var two := b * (grips[0].knob[0] as Transform3D).affine_inverse()
	h.transform = mix(one, two, k)
	h.position += radio.basis * (OVER * k * (1.0 - soft((x - 0.60) / 0.40)) + Vector3(0.05, 0, 0.03) * sin(PI * soft(x / 0.85)))
	var loose := smoothstep(0.0, 0.22, x) * smoothstep(1.0, 0.74, x) * (1.0 - HALF)
	for i in opened[0].size():
		h.skel.set_bone_pose_rotation(i, (grips[0].tip[1][i] as Quaternion).slerp(grips[0].knob[1][i], k).slerp(opened[0][i], loose))
	sleeves[0].follow(h, shoulder(0), Basis(Vector3.UP, yaw) * Vector3(0.60, -0.80, 0.25).lerp(Vector3(0.85, -0.50, 0.25), part(t, DRAWN + 0.2, KNOB - 0.3)))

func _words() -> void:
	speaking = false
	for q: Array in lines:
		if t >= q[0] and t < float(q[3]) - 0.25 and q[1] == "Radio":
			speaking = true
		if _once("line %.2f" % q[0], q[0]):
			say(q[1], q[2])
			if q[1] == "Radio":
				sound("squelch", 0.0, radio.position)
		if q[1] == "Radio":
			if _once("over %.2f" % q[0], float(q[3]) - 0.25):
				sound("squelch", -4.0, radio.position)
