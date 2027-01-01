extends Node3D
## The night of Day 5 (docs/exploring.md, 17): Wren goes to bed, and the northern lights come. This node has the space of the bed (bed.gd): he looks along -Z.
## `t` is the time since he opened his eyes in the dark. From `FREE` on the player looks round by himself, as long as he likes, and E closes his eyes.
## Then the day is over: `done` is called in the dark.

const Aurora := preload("res://scripts/aurora.gd")
const Settings := preload("res://scripts/settings.gd")
const EYES := Vector3(0, 0.50, 0.0)
const LIGHTS := 6.0 # when the first light shows
const FREE := 32.0
const ASKS := 65.0 # from here on he can close his eyes
const NEAR := 1.9
const TURNS := 1.75 # how far he can turn his head on the pillow
const LOOKS := [[0.0, 0.62, 0.02], [7.6, 0.62, 0.02], [11.4, 0.06, 0.30], [15.6, 0.02, 0.34], [18.6, 1.36, 0.10], [23.4, 1.36, 0.10], [27.0, 0.10, 0.40], [33.0, 0.04, 0.46], [42.0, -0.05, 0.98], [56.0, 0.10, 0.84], [72.0, 0.0, 0.50]] # when, yaw, pitch
const SAYS := [[2.8, "Tomas", "Get some sleep. Tomorrow's the day."], [6.0, "Wren", "I know."], [14.6, "Wren", "Ines. Look."], [18.9, "Ines", "Northern lights."],
	[21.6, "Ines", "You only see them like this when it's this cold, and this clear."], [27.6, "Tomas", "I flew under them once. I forgot to look at my instruments."],
	[44.5, "Wren", "It's beautiful."], [51.0, "Ines", "Viktor would have woken us all up for this."], [58.0, "Ines", "No clouds, no wind. You'll have your fog in the morning."], [62.6, "Wren", "Good."]]
const CLOSES := 7.0 # seconds from E until it is dark
var world: Node3D
var bed: Node3D
var man: CharacterBody3D
var state := "" # "down", "looks", "closes", "dark"
var t := 0.0
var shut := 0.0 # since E
var said := 0
var lights: Node3D
var look := Vector2(0.62, 0.02) # yaw and pitch now
var want := Vector2.ZERO # where the player turns it
var his := false # the player has taken over
var at_end := Vector2.ZERO
var lids := ColorRect.new()
var next_ice := 24.0
var done := Callable()

func _init(w: Node3D, b: Node3D) -> void:
	world = w
	bed = b

func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lids.gdshader")
	lids.material = m
	lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lids.hide()

func ready_for(p: CharacterBody3D) -> bool:
	if state or p.held or p.rolling > 0.0 or p.crouched or world.fireside.talk.state or world.fireside.lend.state:
		return false
	var to: Vector3 = to_global(Vector3(0, 0.15, -0.75)) - p.cam.global_position
	return Vector2(to.x, to.z).length() < NEAR and (-p.cam.global_basis.z).dot(to.normalized()) > 0.80

func words(_p: CharacterBody3D) -> String:
	return "Go to bed, and end the day"

func use(p: CharacterBody3D) -> void:
	man = p
	state = "down"
	p.held = true
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	_hud("cutscene", [true])
	if world.get("words") is Label:
		world.words.hide()
	# he bends down to it as the day goes dark
	var low := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var to: Vector3 = to_global(Vector3(0, 0.1, -0.6)) - p.cam.global_position
	low.tween_property(p, "rotation:y", p.rotation.y + angle_difference(p.rotation.y, atan2(-to.x, -to.z)), 1.3)
	low.tween_property(p.cam, "position:y", 1.05, 1.5)
	low.tween_property(p.cam, "rotation:x", -0.62, 1.3)
	_sound("cloth")
	_hud("fade", [1.0, 1.4])
	await get_tree().create_timer(1.6).timeout
	_sound("cloth", 4.0)
	begin(p)
	await get_tree().create_timer(1.5).timeout
	_sound("cloth", 1.0)
	_hud("fade", [0.0, 3.0])
	state = "looks"

## It is night, and he lies there
func begin(p: CharacterBody3D) -> void:
	man = p
	p.held = true
	p.set_physics_process(false)
	t = 0.0
	said = 0
	shut = 0.0
	his = false
	look = Vector2(LOOKS[0][1], LOOKS[0][2])
	next_ice = 24.0
	var e: Node = world.evening
	e.morning = false
	e.peek = false
	e.skip_to = -1.0
	e.show_at(e.NIGHT)
	world.fire.set_heat(0.55)
	world.sound.hush = 0.75
	if world.get("cold"):
		world.cold.warmth = 1.0
	lights = Aurora.new(world)
	world.add_child(lights)
	lights.set_process(false) # after add_child, which turns it on
	if world.get("hud") and not lids.get_parent():
		world.hud.add_child(lids)
		lids.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lids(0.0)
	pose(0.0)

func _lids(to: float) -> void:
	lids.visible = to > 0.0
	(lids.material as ShaderMaterial).set_shader_parameter("shut", to)

func _hud(what: String, with: Array) -> void:
	if world.get("hud"):
		world.hud.callv(what, with)

func _sound(n: String, louder := 0.0) -> void:
	world.sound.play(n, Vector3.INF, louder)

func _unhandled_input(e: InputEvent) -> void:
	if state != "looks" or t < FREE:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(e.relative * Settings.turn())
	elif Settings.hit(e, "use") and t >= ASKS:
		close()

## The player turns his head
func turn(by: Vector2) -> void:
	if not his:
		his = true
		want = look
	want.x = clampf(want.x - by.x, -TURNS, TURNS)
	want.y = clampf(want.y - by.y, -0.16, 1.42)

func can_close() -> bool:
	return state == "looks" and t >= ASKS

func close() -> void:
	state = "closes"
	shut = 0.0
	at_end = look
	_sound("cloth", -2.0)

static func soft(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

static func leads(at: float) -> Vector2:
	var i := 0
	while i < LOOKS.size() - 2 and at >= LOOKS[i + 1][0]:
		i += 1
	var k := soft(inverse_lerp(LOOKS[i][0], LOOKS[i + 1][0], at))
	return Vector2(lerpf(LOOKS[i][1], LOOKS[i + 1][1], k), lerpf(LOOKS[i][2], LOOKS[i + 1][2], k))

func _process(dt: float) -> void:
	if state in ["looks", "closes"]:
		pose(dt)

func pose(dt: float) -> void:
	t += dt
	if t > LIGHTS:
		lights.step(dt)
	if state == "closes":
		shut += dt
		look = at_end.lerp(Vector2(clampf(at_end.x, -0.35, 0.35), 0.52), soft(shut / 3.6))
		# once heavy, then shut
		_lids(maxf(0.72 * soft((shut - 2.2) / 1.1) * (1.0 - soft((shut - 3.5) / 1.0)), soft((shut - 4.7) / 2.0)))
		if shut > CLOSES:
			state = "dark"
			_morning()
	elif his:
		look = look.lerp(want, 1.0 - exp(-dt * 7.0))
	else:
		look = leads(t)
	_show_eyes()
	_others()
	_talk()
	# far away the lake's ice sings in the cold
	next_ice -= dt
	if next_ice < 0.0:
		next_ice = randf_range(13.0, 24.0)
		world.sound._far("ice_sing", Vector3(randf_range(-90.0, 90.0), 0.0, -160.0))

func _show_eyes() -> void:
	var slow := sin(t * 1.35) # he breathes
	var at := to_global(EYES + Vector3(0, 0.004 * slow, 0))
	# the back of his head stays on the pillow, and his eyes go round it
	var head := Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, look.y)
	at += head * Vector3(0, 0.02, -0.085) - Vector3(0, 0.02, -0.085)
	man.global_position = Vector3(at.x, global_position.y, at.z)
	man.rotation.y = look.x + global_rotation.y
	man.neck.transform = Transform3D.IDENTITY
	man.cam.position = Vector3(0, at.y - man.global_position.y, 0)
	man.cam.rotation = Vector3(look.y, 0, 0)
	man.cam.fov = lerpf(62.0, 38.0, soft((t - 16.2) / 2.0) * (1.0 - soft((t - 23.4) / 2.6))) # closer, when he looks at the others
	bed.over(0.5 + 0.5 * slow, soft((shut - 0.3) / 2.4), world.get("furs") != null and world.furs > 0)

## Where Ines and Tomas look: into the fire, and then up
func _others() -> void:
	var fire := Vector3(world.FIRE.x, world.height(world.FIRE.x, world.FIRE.y) + 0.3, world.FIRE.y)
	var ines: Node3D = world.fireside.ines
	var tomas: Node3D = world.tomas
	ines.warm_to = 0.0
	ines.next_warm = 9.0
	var away := 60.0
	ines.gaze = ines.eyes_at() + Vector3(0.22, 0.52, -1.0) * away if t > 15.9 and not (t > 57.6 and t < 62.0) else (man.cam.global_position if t > 15.0 else fire)
	tomas.tips = lerpf(tomas.tips, 0.80 if t > 16.8 else 0.35, 0.03)
	tomas.gaze = tomas.global_position + Vector3(0.75, 0.70, -1.0) * away if t > 16.8 and not (t > 27.2 and t < 29.4) else (man.cam.global_position if t > 2.2 and t < 6.5 or t > 27.0 else fire)

func _lines() -> Array:
	var had: Dictionary = world.built.had
	return SAYS if had.has("told") or had.has("letter") else SAYS.filter(func(q: Array) -> bool: return not (q[2] as String).begins_with("Viktor")) # only once she has spoken of him

func _talk() -> void:
	var all := _lines()
	var talks := false
	for q: Array in all:
		if q[1] == "Tomas" and t > q[0] and t < float(q[0]) + 0.5 + (q[2] as String).length() * 0.055:
			talks = true
	world.tomas.talking = talks
	if said < all.size() and t >= all[said][0]:
		_say(all[said][1], all[said][2])
		said += 1
	if state == "closes" and shut > 2.6 and said < 100:
		said = 100
		_say("Ines", "Good night, Wren.")

func _say(who: String, what: String) -> void:
	if who == "Ines":
		world.fireside.ines.speaks = 0.35 + what.length() * 0.055
	if world.get("cold"):
		world.cold.say.call(who, what)

## It is over: everything as it was, in the dark
func _morning() -> void:
	_hud("fade", [1.0, 0.05])
	await get_tree().create_timer(2.6).timeout
	_lids(0.0)
	lights.queue_free()
	lights = null
	bed.lies_empty()
	world.fire.set_heat(1.0)
	world.sound.hush = 0.0
	world.fireside.ines.gaze = Vector3.INF
	world.tomas.gaze = Vector3.ZERO
	world.tomas.tips = 0.35
	world.tomas.talking = false
	await get_tree().process_frame # the lights give the sky back first
	world.evening.dawn()
	var p: Vector3 = to_global(Vector3(-1.05, 0, -0.5))
	man.global_position = Vector3(p.x, world.height(p.x, p.z) + 0.05, p.z)
	man.rotation.y = 0.35
	man.cam.rotation = Vector3.ZERO
	man.cam.fov = 62.0
	man.set_physics_process(true)
	if done.is_valid():
		done.call()
	await get_tree().create_timer(3.4).timeout
	_hud("fade", [0.0, 3.0])
	_hud("cutscene", [false])
	man.held = false
	state = ""
