extends ColorRect
## Shows where a sound comes from, for players who cannot hear it or not tell its direction (docs/look.md, "Showing sounds").
## It is off until it is turned on in the settings. Short and bright is near, wide and faint is far away, up is ahead. A sound right
## under his feet has no direction: it goes all the way round. sound.gd says what is heard (`marked`), shaders/sound_marks.gdshader draws.

const Settings := preload("res://scripts/settings.gd")
# quiet colours, told apart by how light they are as well. No red: that is Ines's scarf
const TINTS := {"animal": Color("f4efe6"), "men": Color("ffa640"), "ice": Color("8fd0ea"), "stone": Color("c9b48f")}
const MANY := 8 # as in the shader
const RING := 0.235 # of the height of the screen
const HOLDS := 0.30 # seconds it stays before it fades
const FADES := 1.15
const COMES := 0.13
const SAME := 0.42 # the same kind of sound from nearly the same side is the same mark, which lights up again
const UNDER := 1.2 # nearer than this it is all round him

var world: Node3D
var marks: Array[Dictionary] = []
var always := false # for the practice place and the pictures
var mat := ShaderMaterial.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.shader = load("res://shaders/sound_marks.gdshader")
	material = mat
	visible = false

func listen(w: Node3D) -> void:
	world = w
	if w.sound:
		w.sound.marked.connect(heard)

func on() -> bool:
	return always or Settings.marks

## Where it is from him: its direction (0 is ahead, to the right) and how far
func _from(at: Vector3) -> Vector2:
	var eye: Transform3D = world.player.cam.global_transform
	var to := at - eye.origin
	# level with the ground, also when he looks at his feet or straight up
	var side := Vector2(eye.basis.x.x, eye.basis.x.z).normalized()
	var flat := Vector2(to.x, to.z)
	return Vector2(atan2(flat.dot(side), flat.dot(Vector2(side.y, -side.x))), flat.length())

func heard(kind: String, at: Vector3, far_off: bool) -> void:
	if not on() or not world:
		return
	var f := _from(at)
	var round_him := f.y < UNDER
	var near := 0.0 if far_off else clampf(1.0 - sqrt(f.y / 60.0), 0.0, 1.0)
	for m in marks:
		if m.kind == kind and m.round == round_him and (round_him or absf(angle_difference(m.a, f.x)) < SAME):
			m.at = at
			m.near = near
			m.left = HOLDS
			m.fresh = 1.0
			return
	if marks.size() == MANY: # the one that has faded most makes room
		marks.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.shown > q.shown)
		marks.pop_back()
	marks.append({"kind": kind, "at": at, "a": f.x, "off": 0.0, "round": round_him, "near": near, "size": near, "left": HOLDS, "fresh": 1.0, "shown": 0.0, "open": 0.0})

func _process(dt: float) -> void:
	if not on():
		marks.clear()
	for m in marks:
		m.left -= dt
		m.shown = move_toward(m.shown, 1.0 if m.left > 0.0 else 0.0, dt / (COMES if m.left > 0.0 else FADES))
		m.open = lerpf(m.open, 1.0, 1.0 - exp(-dt * 13.0))
		m.fresh *= exp(-dt * 3.2)
		m.size = lerpf(m.size, m.near, 1.0 - exp(-dt * 9.0))
		# when he turns it moves with him at once, but it glides to a sound that has moved
		var was: Vector3 = m.get("seen", m.at)
		m.seen = was.lerp(m.at, 1.0 - exp(-dt * 9.0))
		m.a = _from(m.seen).x
	marks = marks.filter(func(m: Dictionary) -> bool: return m.shown > 0.0 or m.left > 0.0)
	visible = not marks.is_empty()
	if visible:
		_show()

func _show() -> void:
	var screen := get_viewport_rect().size
	var px := get_viewport().get_screen_transform().get_scale().y # real pixels for one of ours, so that the edges stay sharp
	var unit := screen.y / 900.0
	var wide := screen.y * RING * 2.0 + 110.0 * unit
	size = Vector2(wide, wide)
	position = (screen - size) / 2.0
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var c := PackedColorArray()
	for i in MANY:
		if i >= marks.size():
			a.append(Vector4.ZERO)
			b.append(Vector4.ZERO)
			c.append(Color.BLACK)
			continue
		var m := marks[i]
		var s := smoothstep(0.0, 1.0, m.shown)
		var half: float = lerpf(0.40, 0.19, m.size) * lerpf(0.35, 1.0, m.open)
		var thick: float = lerpf(1.5, 3.7, m.size) * lerpf(0.6, 1.0, s) * (1.0 + 0.22 * m.fresh) * unit
		var gone: float = (1.0 - s) if m.left <= 0.0 else 0.0
		var r: float = screen.y * RING + (6.0 * gone - 5.0 * (1.0 - m.open)) * unit # it settles outwards, and drifts on as it goes
		if m.round:
			thick *= 0.45
		a.append(Vector4(m.a, half, thick * px, s * lerpf(0.62, 1.0, m.size) * (0.7 if m.round else 1.0)))
		b.append(Vector4(r * px, m.fresh, m.size, 1.0 if m.round else 0.0))
		c.append(TINTS[m.kind])
	mat.set_shader_parameter("marks", a)
	mat.set_shader_parameter("more", b)
	mat.set_shader_parameter("tints", c)
	mat.set_shader_parameter("side", wide * px)
	mat.set_shader_parameter("unit", unit * px)
