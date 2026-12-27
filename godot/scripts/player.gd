extends CharacterBody3D
## First-person walking: WASD to move, Shift to run, hold C to crouch, right click to roll, hold R to slide on ice,
## mouse to look. The keys can be changed (scripts/settings.gd), and Esc belongs to scripts/menu.gd.

const Settings := preload("res://scripts/settings.gd")
const WALK := 1.9
const RUN := 4.2
const CROUCH := 1.0
const TALL := 1.75
const LOW := 1.1
const ROLL := 0.95 # seconds a roll takes
const ROLL_SPEED := 6.4 # at the start of a roll: it slows to walking speed by the end
const TUCK := 0.44 # the moment of a roll, from 0 to 1, when his face is in his coat and nothing can be seen
const ROLL_DOWN := 1.30 # how far the view has tipped when the dark comes, in radians
const ROLL_UP := 0.80 # how far it still has to come round when the dark goes
const ROLL_LEAN := 0.16 # how far it leans when he rolls sideways
const ROLL_LOW := 0.42 # how high the eyes are at the lowest
const EYES := 0.09 # how far the eyes are below the top of the head
const GLIDE := 9.0 # metres a second at most when he slides over the ice
const PUSH := 1.15 # seconds from one push to the next
const BRAKES := 6.0 # how hard he can brake, in metres a second, a second
const STEERS := 1.5 # radians a second
const TIRES := 28.0 # seconds he can run, rested and fed
const RESTS := 11.0 # seconds until he has his breath back, standing still. Walking it takes longer
const READY := 0.4 # worn out he cannot run until he has this much of it back
const SLIDE_LOW := 0.13 # how far his knees bend
var cam := Camera3D.new()
var neck := Node3D.new() # tips the camera in a roll, and is still otherwise
var cap := CapsuleShape3D.new()
var shape := CollisionShape3D.new()
var crouched := false
var eyes := TALL - EYES
var rolling := 0.0 # seconds left of the roll
var pushed := false # the hands are down behind him in a backward roll
var roll_from := 0.0 # how high the eyes were when it began
var body: Node3D = preload("res://scripts/roll_body.gd").new()
var roll_dir := Vector3.ZERO
var white := Callable() # how many metres of ice that holds lie ahead (lake.gd). Without a lake he cannot slide.
var sliding := false
var slide_dir := Vector3.FORWARD
var glide := 0.0 # how fast he slides
var stride := 0.0 # counts his pushes
var strong := 0.0 # how hard he pushes
var lean := 0.0
var slid := 0.0 # metres, all together
var slider: Node3D # what he sees of himself. Made when he first gets near the ice.
signal pushes
var bob := 0.0
var breath := 1.0 # 1 is rested, 0 worn out. No bar shows it: the view heaves (docs/survival.md)
var winded := false # he cannot run until he has caught his breath
var tires := 1.0 # how quickly he does: hunger makes it more, fear less (cold.gd)
var huff := 0.0
var play := true
var pace := 1.0 # the cold slows him down
var water := 0.0 # how deep he stands in warm water (wade.gd)
var aside := 1.0 # the share of his speed that he keeps when he steps sideways (wade.gd)
var sunk := 0.0 # how much lower his eyes are on a slope there
var rides := Vector3.ZERO # how far what he stands on has moved with him (bridge.gd)
var lying := 0.0 # in a scene: how high his eyes are when he lies down
var held := false # during a cutscene: no walking and no looking round

func _ready() -> void:
	cap.radius = 0.3
	cap.height = TALL
	shape.shape = cap
	shape.position.y = TALL / 2.0
	add_child(shape)
	cam.position.y = eyes
	cam.fov = 62
	cam.near = 0.05
	cam.far = 6000
	neck.add_child(cam)
	add_child(neck)
	add_child(body)
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.4
	if play:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not held and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= e.relative.x * Settings.turn()
		cam.rotation.x = clampf(cam.rotation.x - e.relative.y * Settings.turn(), -1.45, 1.45)
	elif e is InputEventMouseButton and e.pressed and play and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED # this click only takes the mouse back
	elif Settings.hit(e, "roll"):
		_roll()

func _crouch(on: bool) -> void:
	if not on and test_move(global_transform, Vector3.UP * (TALL - LOW)):
		return # no room to stand up here: he does as soon as there is
	crouched = on
	cap.height = LOW if on else TALL
	shape.position.y = cap.height / 2.0

## Running wears him out, and standing still gives him his breath back
func _breathe(dt: float, speed: float) -> void:
	if speed > (RUN + WALK) * 0.5 * pace and not sliding and rolling <= 0.0:
		breath = maxf(0.0, breath - dt / TIRES * tires)
	else:
		breath = minf(1.0, breath + dt / RESTS * lerpf(1.0, 0.6, minf(1.0, speed / WALK)))
	if breath <= 0.0:
		winded = true
	elif breath >= READY:
		winded = false
	huff += dt * TAU / lerpf(3.0, 1.15, tired()) # one breath

## How hard he breathes, from 0 to 1. Nothing shows until half of it is gone.
func tired() -> float:
	return smoothstep(0.5, 0.0, breath)

## Which way the keys point, over the ground. Zero if none is pressed.
func _way() -> Vector3:
	var k := func(a: String) -> float: return 1.0 if Settings.down(a) else 0.0
	return (global_basis * Vector3(k.call("right") - k.call("left"), 0, k.call("back") - k.call("forward"))).normalized()

func get_ready_to_slide() -> void:
	if not slider:
		slider = preload("res://scripts/slide_body.gd").new()
		add_child(slider)

## Hold R on white ice: he pushes off like a skater, goes the way he looks, over narrow dark cracks, and brakes by himself before wider ones and the shore
func _slide(dt: float) -> void:
	var wants := Settings.down("slide") and not held and not crouched and rolling <= 0.0
	if not sliding:
		if not wants or not white.is_valid() or not is_on_floor():
			return
		var start := _way() if _way() else -global_basis.z
		if white.call(position, start, 8.0) < 6.0:
			return
		get_ready_to_slide()
		sliding = true
		slide_dir = start
		glide = maxf(1.4, Vector2(velocity.x, velocity.z).length())
		stride = floorf(stride)
		pushes.emit()
	var ahead := -global_basis.z
	var off := slide_dir.signed_angle_to(ahead, Vector3.UP)
	var turned := clampf(off, -STEERS * dt, STEERS * dt)
	slide_dir = slide_dir.rotated(Vector3.UP, turned).normalized()
	lean = lerpf(lean, clampf(turned / dt / STEERS, -1.0, 1.0), 1.0 - exp(-dt * 4.0))
	strong = move_toward(strong, 1.0 if wants else 0.0, dt * 2.5)
	if wants:
		var before := floorf(stride)
		stride += dt / PUSH
		if floorf(stride) > before:
			pushes.emit()
		var t := fposmod(stride, 1.0)
		glide += dt * (6.2 * sin(PI * t / 0.55) if t < 0.55 else -0.35)
	else:
		glide -= dt * (BRAKES if Settings.down("back") else 2.6)
	var room: float = white.call(position, slide_dir, 14.0)
	glide = minf(glide, minf(GLIDE * pace, sqrt(2.0 * BRAKES * maxf(0.0, room - 1.5))))
	slid += glide * dt
	if glide < 1.3 or held or crouched or rolling > 0.0:
		sliding = false

## Rolls the way he is walking, or forwards if he is standing still
func _roll() -> void:
	var wood: Node = get_parent().get("wood")
	if rolling > 0.0 or held or water > 0.15 or not is_on_floor() or wood and wood.carried > 0: # not with his arms full (the user, 2026-12-25)
		return
	roll_dir = _way()
	if not roll_dir:
		roll_dir = -global_basis.z
	rolling = ROLL
	roll_from = cam.position.y
	pushed = false
	body.start(1.15)

func _physics_process(dt: float) -> void:
	rolling = maxf(0.0, rolling - dt)
	var done := 1.0 - rolling / ROLL
	var low := rolling > 0.0 or Settings.down("crouch")
	if low != crouched and not held:
		_crouch(low)
	_slide(dt)
	var runs := Settings.down("run") and not crouched and not winded and water < 0.55
	var dir := _way() * (CROUCH if crouched else (RUN if runs else WALK)) * pace * lerpf(1.0, 0.36, smoothstep(0.03, 0.95, water))
	dir -= global_basis.x * dir.dot(global_basis.x) * (1.0 - aside)
	if rolling > 0.0:
		dir = roll_dir * lerpf(ROLL_SPEED, WALK, done)
	if held:
		dir = Vector3.ZERO
	var quick := minf(1.0, dt * lerpf(8.0, 3.2, smoothstep(0.1, 0.9, water))) # water gives way slowly, and carries him on a little
	velocity.x = lerpf(velocity.x, dir.x, quick)
	velocity.z = lerpf(velocity.z, dir.z, quick)
	if sliding:
		velocity.x = slide_dir.x * glide
		velocity.z = slide_dir.z * glide
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * dt
	move_and_slide()
	var speed := Vector2(velocity.x, velocity.z).length()
	_breathe(dt, speed)
	if rolling <= 0.0 and not sliding:
		bob += speed * dt * 4.2
	var tall := cap.height - EYES - (SLIDE_LOW if sliding else 0.0)
	if water > 0.0:
		tall = maxf(tall, water + 0.20) # he sinks in up to his neck, and no further
	eyes = lerpf(eyes, lying if lying > 0.0 else tall, 1.0 - exp(-dt * (2.5 if lying > 0.0 else lerpf(9.0, 3.0, smoothstep(0.1, 0.6, water)))))
	if rolling > 0.0:
		_tumble(done)
		return
	if body.visible:
		eyes = LOW - EYES # up from here
		body.done()
	cam.position.y = eyes - sunk + (sin(bob) * 0.022 * minf(speed, 1.0) + sin(huff) * 0.016 * tired()) * Settings.sway()
	neck.transform = Transform3D(Basis.IDENTITY, rides)
	if slider and (sliding or slider.visible):
		if not sliding:
			lean = lerpf(lean, 0.0, 1.0 - exp(-dt * 5.0))
			strong = move_toward(strong, 0.0, dt * 3.0)
		# a little from side to side with each push, and into a turn. Only a little: a tipped horizon is hard to look at
		var side := 1.0 if int(floorf(stride)) % 2 == 0 else -1.0
		var push: float = sin(PI * smoothstep(0.0, 0.8, fposmod(stride, 1.0))) * strong * slider.out
		cam.position.y -= 0.028 * push * Settings.sway()
		var tip: float = (0.022 * side * push + 0.035 * lean) * Settings.sway()
		var turn := Basis(Vector3.BACK, tip)
		neck.transform = Transform3D(turn, cam.position - turn * cam.position)
		var wood: Node = get_parent().get("wood")
		slider.glide(dt, cam.position, stride, strong, lean, not (wood and wood.carried > 0), not sliding)

## The view in a roll, at moment `t` from 0 to 1. A full turn seen from the eyes is dizzying (the user, and players of
## Mirror's Edge), so only its two ends are seen: down to the hands, dark while he is upside down, and up from the sky.
func _tumble(t: float) -> void:
	var way := global_basis.inverse() * roll_dir
	var back := way.z > 0.5
	if back and t > TUCK and not pushed:
		pushed = true
		body.start(0.15) # rolling backwards, the hands go down after the dark and push him up
	var angle := ROLL_DOWN * smoothstep(0.0, TUCK, t) if t < TUCK else -ROLL_UP * (1.0 - smoothstep(TUCK, 0.92, t))
	# sideways he goes over one shoulder: the same roll with a slight lean, because a tipped horizon is hard to look at
	var lean := -way.x * ROLL_LEAN * Settings.sway() * sin(t * PI)
	var high := lerpf(roll_from, ROLL_LOW, smoothstep(0.0, TUCK - 0.08, t))
	if t > TUCK:
		high = lerpf(ROLL_LOW, LOW - EYES, smoothstep(TUCK + 0.12, 1.0, t))
	cam.position.y = high
	# whatever he was looking at, he looks ahead during the roll and back at it afterwards
	var level := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.7, 1.0, t))
	var pitch := angle if back else -angle
	var turn := Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, pitch - cam.rotation.x * level)
	neck.transform = Transform3D(turn, cam.position - turn * cam.position)
	# rolling backwards is the same thing the other way round: sky first, then the ground
	var flow := Vector2(way.x * 0.4, -1.0 if back else 1.0).normalized()
	body.pose(1.0 - t if back else t, cam.position, pitch, flow, clampf((t - TUCK) / 0.17, -1.0, 1.0))
