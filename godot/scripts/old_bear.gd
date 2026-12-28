extends "res://scripts/bear.gd"
## The old bear at the bottom of the north-western pocket (docs/exploring.md, 16; docs/survival.md, "The old bear"): the hardest fight in the
## game. He is a bear like the others (bear.gd), but bigger, and his left eye is blind. What only he does:
## THROW: he scrapes the snow, and sweeps it into Wren's face. Wren sees nothing for a moment unless he looks away, rolls or stands aside.
## BACK, WHEEL: once he is hurt, he backs off to take a run at him, and does not stop after a charge that missed. He slides round in the snow and comes again. Only then is he open.
## On his blind side he notices less, turns more slowly, and loses sight of Wren for a moment. Too long there, and he lashes out.
## Where he lives is old_lair.gd (`haunt`): he sleeps in his bed, gnaws at old bones and rubs his back on a dead tree. Without it he potters about.

const BLIND := Vector2(0.45, 2.7) # from here to here round to his left he sees nothing
const THROWS := 4.3 # metres that the snow flies
var haunt: Node3D
var voice := 0.80 # deeper than theirs
var turned_back := false # he has wheeled round already, and this charge is the last
var lost := 0.0 # seconds that Wren has been on his blind side
var wheels := 0 # for the check
var threw := 0
var blinded := 0
var throws_in := 0.0 # seconds until he does it again
var runs_in := 4.0
var spot := 0 # where he is on his round
var snow := Snow.new()

func _init(w: Node3D, home: Vector3) -> void:
	super(w, home)
	kind = "old_bear"
	big = 1.32 # 1.21 m at the shoulder, 2.2 m long, and over 2.5 m when he stands up: as big as they have ever been measured
	tough = 24.0
	harms = {"swipe": 0.22, "bite": 0.18, "charge": 0.34, "slam": 0.40, "throw": 0.0}
	tells = {"swipe": 0.44, "again": 0.29, "bite": 0.32, "charge": 0.90, "slam": 1.0, "throw": 0.95}
	for all: Array in [posts, lying]:
		for p: Array in all:
			for i in p.size():
				p[i] *= big / 1.14

func _ready() -> void:
	super()
	snow.white = world.get("white") == true
	add_child(snow)

## In his bed, asleep: that is how he is found
func sleep_there() -> void:
	global_position = haunt.bed
	rotation.y = haunt.bed_turn
	den = haunt.bed
	busy_with = "lie"
	next = randf_range(60.0, 140.0)
	since = 10.0
	beast.asleep = 1.0
	beast.want.lie = 1.0
	beast.has.lie = 1.0
	beast.land()

func naps() -> bool:
	return state == CALM and busy_with == "lie" and beast.asleep > 0.5

func open() -> bool:
	return super() or naps()

## Wren is where he cannot see him
func unseen() -> bool:
	var off := _off()
	return off < -BLIND.x and off > -BLIND.y

func _looks() -> Vector3:
	return Vector3.INF if state in [NEAR, WARN, LOOK] and unseen() and lost < 1.3 else super()

func _process(dt: float) -> void:
	lost = lost + dt if angry and unseen() else maxf(0.0, lost - dt * 2.0)
	throws_in -= dt
	runs_in -= dt
	quick = 0.62 if unseen() and lost < 1.3 else 1.0
	super(dt)
	if state == DEAD or not naps():
		beast.asleep = move_toward(beast.asleep, 1.0 if state == CALM and busy_with == "lie" and since > 3.0 else 0.0, dt * 0.8)

func _senses(far: float, sees: float) -> bool:
	if naps():
		return far < _loud() * 1.3 - 0.8
	if unseen() and far > 4.5: # but he hears well
		sees = minf(sees * 0.5, _loud() * 2.2)
	return super(far, sees)

func _notice() -> void:
	if beast.asleep > 0.3:
		_say("growl")
	super()

# ---------- his day

func _amble(dt: float) -> Vector3:
	var move := super(dt)
	if haunt and busy_with == "lie" and goal == Vector3.INF:
		beast.want.low = 0.9
		rotation.y = rotate_toward(rotation.y, haunt.bed_turn, dt * 0.7)
		if naps() and _to_him().length() < 26.0 and fmod(t, 5.46) < dt:
			_say("snore")
	return move

func _near_home() -> Vector3:
	if not haunt:
		return super()
	spot = (spot + 1) % haunt.round_.size()
	return haunt.round_[spot]

func _do_something() -> void:
	if not haunt:
		super()
		return
	since = 0.0
	var does: Array = haunt.does[spot]
	busy_with = todo.pop_front() if todo else does.pick_random()
	next = randf_range(60.0, 140.0) if busy_with == "lie" else 1.0 if busy_with == "shake" else 2.4 if busy_with == "yawn" else randf_range(7.0, 14.0)

# ---------- his own attacks

func _may(can: Dictionary, gap: float, off: float) -> void:
	if unseen() and lost < 1.3:
		can.clear()
		return
	if throws_in < 0.0 and gap > 1.4 and gap < THROWS - 0.3 and off < 0.45:
		can.throw = 1.4
	if wound >= tough * 0.3 and runs_in < 0.0 and gap < 3.0 and off < 0.6 and _can_walk(_ahead() * -5.0) and not _blocked(_ahead() * -4.0):
		can.back = 2.0

func attack(n: String) -> void:
	turned_back = false
	super(n)
	if n == "throw":
		threw += 1
		throws_in = randf_range(5.5, 9.0) # a bit more often than at first (the user, 2026-12-28)
		_say("huff")
		_go(THROW)
	elif n == "back":
		runs_in = randf_range(11.0, 17.0)
		_say("growl")
		_go(BACK)

func _ran_past() -> void:
	if wound >= tough * 0.3 and not turned_back:
		turned_back = true
		wheels += 1
		slip = way * speed * 0.62
		_say("roar")
		_go(WHEEL)
		return
	slip = way * speed * 0.55
	_after(1.95, true) # he is old, and that took his breath

func _own(dt: float, far: float) -> Array:
	return _wheel(dt, far) if state == WHEEL else _back(far) if state == BACK else _throw(dt)

## Backwards, with his eye on him, until there is room for a run
func _back(far: float) -> Array:
	beast.want.low = 0.8
	beast.want.ears = 1.0
	beast.want.jaw = 0.4 if fmod(t, 0.5) < 0.14 else 0.0
	if t > 0.4 and (far > 8.0 or t > 2.3):
		if far > 5.0:
			super.attack("charge")
		else:
			_after(0.1, false) # he kept up with him
	return [-_ahead() * 4.8 * smoothstep(0.0, 0.3, t), _to_him(), 2.4, Vector3(0, -0.02, -0.04)]

## Round on his front legs, and the hind ones slide after them through the snow
func _wheel(dt: float, far: float) -> Array:
	var k := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.65, 0.95, t))
	var s := signf(_off())
	beast.want.low = 1.0
	beast.want.ears = 1.0
	beast.want.jaw = 0.7 * (1.0 - smoothstep(0.5, 0.8, t))
	beast.want.crouch = 0.55 * k
	beast.twist = lerpf(beast.twist, -0.42 * s * k, 1.0 - exp(-dt * 10.0))
	var move := slip
	slip *= exp(-dt * 3.4)
	if t < 0.5 and fmod(t, 0.09) < dt:
		var back := beast.where("hips") - _ahead() * 0.2
		snow.burst(Vector3(back.x, _soil(back.x, back.z) + 0.10, back.z), (slip.normalized() + Vector3.UP * 0.7).normalized(), 0.45)
	if t - dt < 0.02:
		world.sound.play("snow_throw", global_position, -3.0)
	if t > 0.72 and absf(_off()) < 0.22 or t > 1.3:
		way = _to_him().normalized()
		if far > 2.6 and absf(_off()) < 0.5 and Solid.fits(world, global_position, player.global_position, 0.6):
			_go(CHARGE)
		else:
			_after(0.7, false)
	return [move, _to_him(), 5.6 * smoothstep(0.05, 0.25, t), Vector3(-0.07 * s * k, -0.07 * k, 0.05 * k)]

## Twice he scrapes it towards him, reaches far back, and sweeps it forward and up
func _throw(dt: float) -> Array:
	var tell: float = tells.throw
	var hit := smoothstep(tell, tell + 0.20, t)
	var over := 1.0 - smoothstep(tell + 0.26, tell + 0.55, t)
	var rake := fmod(t, 0.30) / 0.30
	var ahead := Vector3(-0.22, 0.03 + 0.10 * sin(PI * smoothstep(0.55, 1.0, rake)), lerpf(0.60, 0.22, smoothstep(0.0, 0.55, rake)) if rake < 0.55 else lerpf(0.22, 0.60, smoothstep(0.55, 1.0, rake)))
	var back := Vector3(-0.50, 0.05, 0.06)
	var low := Vector3(-0.44, 0.02, 0.62)
	var end := Vector3(0.12, 0.62, 1.04)
	var wind := smoothstep(0.58, tell * 0.93, t)
	var at := ahead.lerp(back + Vector3(0, 0.16 * sin(wind * PI), 0), wind)
	at = at.lerp(at.lerp(low, minf(hit * 2.0, 1.0)).lerp(end, smoothstep(0.35, 1.0, hit)), minf(hit * 4.0, 1.0))
	_paw(1, at, smoothstep(0.0, 0.12, t) * over)
	_paw(0, Vector3.ZERO, 0.0)
	beast.want.low = 0.85 * (1.0 - hit)
	beast.want.ears = 1.0
	beast.want.crouch = 0.45 * (1.0 - hit)
	beast.want.jaw = 0.5 * hit * over
	beast.twist = -0.40 * wind * (1.0 - hit) + 0.45 * hit * over
	for beat: float in [0.10, 0.40]:
		if t >= beat and t - dt < beat:
			var p := _paw_at()
			snow.burst(p, (-_ahead() + Vector3.UP * 0.5).normalized(), 0.35)
			world.sound.play("snow_wipe", p, 4.0)
	if t >= tell + 0.07 and t - dt < tell + 0.07:
		var p := _paw_at()
		snow.burst(p + _ahead() * 0.15, (_ahead() + Vector3.UP * 0.30).normalized(), 1.0)
		world.sound.play("snow_throw", p, 3.0)
		_say("growl")
	if t > tell + 0.20 and t < tell + 0.36 and not done:
		_in_his_eyes()
	if t > tell + 0.55:
		if done: # and he comes at once, while Wren sees nothing
			_after(0.25, false)
			rest = 0.18
		else:
			_after(0.95, true)
	return [Vector3.ZERO, _to_him(), 2.6 if t < tell * 0.85 else 0.2, Vector3(0.06, -0.09, -0.05) * wind * (1.0 - hit) + Vector3(-0.04, 0.02, 0.13) * hit * over]

func _paw_at() -> Vector3:
	var p: Vector3 = beast.model.global_transform * (beast.paw_to[1] as Vector3)
	return Vector3(p.x, maxf(p.y, _soil(p.x, p.z) + 0.05), p.z)

## The snow reaches him if he stands before it. It does nothing if he looks away or rolls
func _in_his_eyes() -> void:
	if player.rolling > 0.0 or _gap() > THROWS or absf(_off()) > 0.40 or Solid.between(world, global_position, player):
		return
	var to: Vector3 = (beast.where("head") - player.cam.global_position).normalized()
	if -player.cam.global_basis.z.dot(to) < 0.45:
		return
	done = true
	blinded += 1
	snow.blind()
	hits.emit(0.0, 0.0, "throw")

func _die() -> void:
	snow.clears()
	super()

## Snow that flies, and snow in Wren's eyes
class Snow extends Node3D:
	const LUMPS := 150
	const MIST := 60
	var white := true
	var all: Array = [] # [lumps, mist], several pairs, so that one burst does not cut off the last
	var turn := 0
	var veil := ColorRect.new()
	var much := 0.0

	func _ready() -> void:
		top_level = true
		var lump := SphereMesh.new()
		lump.radius = 0.5
		lump.height = 0.8
		lump.radial_segments = 6
		lump.rings = 3
		var chalk := StandardMaterial3D.new()
		chalk.albedo_color = Color(0.88, 0.92, 0.97) if white else Color(0.13, 0.095, 0.065)
		chalk.roughness = 0.9
		chalk.vertex_color_use_as_albedo = false
		lump.material = chalk
		var puff := QuadMesh.new()
		var haze := StandardMaterial3D.new()
		haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		haze.vertex_color_use_as_albedo = true
		haze.albedo_color = Color(0.93, 0.96, 1.0, 0.42) if white else Color(0.24, 0.19, 0.14, 0.42)
		haze.albedo_texture = _soft()
		haze.roughness = 1.0
		haze.proximity_fade_enabled = true
		haze.proximity_fade_distance = 0.4
		puff.material = haze
		for i in 8:
			all.append([_flies(LUMPS, lump, false), _flies(MIST, puff, true)])
		var screen := CanvasLayer.new()
		screen.layer = 0
		add_child(screen)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/snow_eyes.gdshader")
		m.set_shader_parameter("snow", Color(0.90, 0.94, 1.0) if white else Color(0.10, 0.075, 0.05))
		veil.material = m
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.visible = false
		screen.add_child(veil)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _soft() -> Texture2D:
		var g := GradientTexture2D.new()
		g.width = 64
		g.height = 64
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		var c := Gradient.new()
		c.set_color(0, Color(1, 1, 1, 1))
		c.set_color(1, Color(1, 1, 1, 0))
		c.add_point(0.45, Color(1, 1, 1, 0.42))
		g.gradient = c
		return g

	func _flies(count: int, mesh: Mesh, mist: bool) -> GPUParticles3D:
		var p := GPUParticles3D.new()
		p.amount = count
		p.lifetime = 1.5 if mist else 1.1
		p.one_shot = true
		p.explosiveness = 0.93
		p.emitting = false
		p.draw_pass_1 = mesh
		p.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 10, 16))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = 0.16
		m.direction = Vector3.FORWARD
		m.gravity = Vector3(0, -1.2 if mist else -9.8, 0)
		if mist:
			m.damping_min = 2.5
			m.damping_max = 5.0
			m.scale_min = 0.35
			m.scale_max = 0.95
			var grow := CurveTexture.new()
			grow.curve = Curve.new()
			grow.curve.add_point(Vector2(0, 0.35))
			grow.curve.add_point(Vector2(1, 1))
			m.scale_curve = grow
			var fade := GradientTexture1D.new()
			fade.gradient = Gradient.new()
			fade.gradient.set_color(0, Color(1, 1, 1, 0.50))
			fade.gradient.set_color(1, Color(1, 1, 1, 0))
			m.color_ramp = fade
		else:
			m.scale_min = 0.012
			m.scale_max = 0.065
		p.process_material = m
		add_child(p)
		return p

	## From here that way: a cloud and lumps. `strong` is 1 for the snow he throws
	func burst(at: Vector3, to: Vector3, strong: float) -> void:
		var two: Array = all[turn]
		turn = (turn + 1) % all.size()
		for i in 2:
			var p: GPUParticles3D = two[i]
			p.global_transform = Transform3D(Basis.looking_at(to), at)
			p.amount_ratio = lerpf(0.25, 1.0, strong)
			var m: ParticleProcessMaterial = p.process_material
			m.spread = lerpf(38.0, 17.0, strong)
			m.initial_velocity_min = (3.0 if i else 4.0) * strong + 0.8
			m.initial_velocity_max = (9.5 if i else 10.0) * strong + 1.2
			p.restart()

	func blind() -> void:
		much = 1.0
		veil.visible = true
		(veil.material as ShaderMaterial).set_shader_parameter("where", Vector2(randf(), randf()))

	func clears() -> void:
		much = minf(much, 0.3)

	func _process(dt: float) -> void:
		if much <= 0.0:
			return
		much = maxf(0.0, much - dt / 2.4) # he blinks it away
		veil.visible = much > 0.0
		(veil.material as ShaderMaterial).set_shader_parameter("much", much)
