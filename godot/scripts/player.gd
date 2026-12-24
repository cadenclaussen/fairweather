extends CharacterBody3D
## First-person walking: WASD to move, Shift to run, C to crouch or stand up, mouse to look, Esc to free the mouse.

const WALK := 1.9
const RUN := 4.2
const CROUCH := 1.0
const TALL := 1.75
const LOW := 1.1
const EYES := 0.09 # how far the eyes are below the top of the head
var cam := Camera3D.new()
var cap := CapsuleShape3D.new()
var shape := CollisionShape3D.new()
var crouched := false
var eyes := TALL - EYES
var bob := 0.0
var play := true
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
	add_child(cam)
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.4
	if play:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not held and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= e.relative.x * 0.0022
		cam.rotation.x = clampf(cam.rotation.x - e.relative.y * 0.0022, -1.45, 1.45)
	elif e is InputEventMouseButton and e.pressed and play:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_C and not held:
		_crouch(not crouched)
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			get_tree().quit()

func _crouch(on: bool) -> void:
	if not on and test_move(global_transform, Vector3.UP * (TALL - LOW)):
		return # no room to stand up here
	crouched = on
	cap.height = LOW if on else TALL
	shape.position.y = cap.height / 2.0

func _physics_process(dt: float) -> void:
	var k := func(a: Key) -> float: return 1.0 if Input.is_physical_key_pressed(a) else 0.0
	var dir := Vector3(k.call(KEY_D) - k.call(KEY_A), 0, k.call(KEY_S) - k.call(KEY_W))
	dir = (global_basis * dir).normalized() * (CROUCH if crouched else (RUN if Input.is_physical_key_pressed(KEY_SHIFT) else WALK))
	if held:
		dir = Vector3.ZERO
	velocity.x = lerpf(velocity.x, dir.x, minf(1.0, dt * 8.0))
	velocity.z = lerpf(velocity.z, dir.z, minf(1.0, dt * 8.0))
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * dt
	move_and_slide()
	var speed := Vector2(velocity.x, velocity.z).length()
	bob += speed * dt * 4.2
	eyes = lerpf(eyes, cap.height - EYES, 1.0 - exp(-dt * 9.0))
	cam.position.y = eyes + sin(bob) * 0.022 * minf(speed, 1.0)
