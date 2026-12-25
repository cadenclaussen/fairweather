extends CharacterBody3D
## First-person walking: WASD to move, Shift to run, hold C to crouch, right click to roll,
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
var bob := 0.0
var play := true
var pace := 1.0 # the cold slows him down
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

## Which way the keys point, over the ground. Zero if none is pressed.
func _way() -> Vector3:
	var k := func(a: String) -> float: return 1.0 if Settings.down(a) else 0.0
	return (global_basis * Vector3(k.call("right") - k.call("left"), 0, k.call("back") - k.call("forward"))).normalized()

## Rolls the way he is walking, or forwards if he is standing still
func _roll() -> void:
	if rolling > 0.0 or held or not is_on_floor():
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
	var dir := _way() * (CROUCH if crouched else (RUN if Settings.down("run") else WALK)) * pace
	if rolling > 0.0:
		dir = roll_dir * lerpf(ROLL_SPEED, WALK, done)
	if held:
		dir = Vector3.ZERO
	velocity.x = lerpf(velocity.x, dir.x, minf(1.0, dt * 8.0))
	velocity.z = lerpf(velocity.z, dir.z, minf(1.0, dt * 8.0))
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * dt
	move_and_slide()
	var speed := Vector2(velocity.x, velocity.z).length()
	if rolling <= 0.0:
		bob += speed * dt * 4.2
	eyes = lerpf(eyes, lying if lying > 0.0 else cap.height - EYES, 1.0 - exp(-dt * (2.5 if lying > 0.0 else 9.0)))
	if rolling > 0.0:
		_tumble(done)
		return
	if body.visible:
		eyes = LOW - EYES # up from here
		body.done()
	cam.position.y = eyes + sin(bob) * 0.022 * Settings.sway() * minf(speed, 1.0)
	neck.transform = Transform3D.IDENTITY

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
