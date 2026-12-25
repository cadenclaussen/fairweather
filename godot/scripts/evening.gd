extends Node
## Moves the sun from golden afternoon through sunset to the stars, and changes everything that follows it.
## The story moves the sun, not a clock (docs/survival.md): it slows down as it nears `hold`, almost stops
## there, and goes on when the story raises `hold`.

const MINUTES := 12.0 # the sun's whole way, from 0 to 1. Day 1 starts part of the way along it
const AFTERNOON := 0.30 # where Day 1 starts: late enough that night has come when its story is over
const GOLD := 0.40
const SUNSET := 0.56
const DUSK := 0.72
const NIGHT := 1.0
const MARKS := [AFTERNOON, GOLD, SUNSET, DUSK, NIGHT]
const SLOWING := 0.08 # how long before `hold` the sun begins to slow down
const HURRY := 5.0 # how much faster it gets dark while he rests by the fire with nothing left to do
const CREEP := 0.01 # the speed it never drops below, until it reaches `hold`

# The sun slides right as it sinks, into the lowest gap in the ridge as seen from the wreck, 6 degrees up.
const HIGH := 24.53
const LOW := -14.0
const FROM := 214.78
const TO := 256.0
const MOON := Vector3(-34, -52, 0) # how the moonlight is turned, in degrees; the sky draws the moon where it comes from

# The first column is the sun's height in degrees. The top row is the afternoon and the bottom row the night.
const COLUMNS := ["sky_share", "ambient", "exposure", "bloom", "fog_light", "fog", "scatter", "mist", "mist_glow", "contrast", "saturation", "frost"]
const LOOK := [
	[HIGH, 1.0, 0.75, 1.0, 0.01, 0.6, 0.00022, 0.12, 0.0022, 0.6, 1.12, 1.1, 0.06],
	[9.0, 1.0, 0.75, 1.0, 0.015, 0.55, 0.00026, 0.20, 0.0030, 0.6, 1.12, 1.12, 0.06],
	[3.0, 1.0, 0.72, 1.05, 0.02, 0.42, 0.00032, 0.10, 0.0036, 0.4, 1.10, 1.10, 0.10],
	[-5.0, 0.8, 0.45, 1.25, 0.03, 0.22, 0.00045, 0.0, 0.0050, 0.2, 1.05, 1.03, 0.16],
	[LOW, 0.35, 0.16, 1.5, 0.03, 0.10, 0.00055, 0.0, 0.006, 0.2, 1.0, 1.0, 0.2]]
# sunlight, haze, mist
const COLOURS := [
	[HIGH, Color("ffdcb4"), Color("c9b89c"), Color("ffe9cc")],
	[9.0, Color("ffb877"), Color("d2a582"), Color("ffdcb8")],
	[3.0, Color("ff8a55"), Color("b48a8c"), Color("f0d0c8")],
	[-5.0, Color("ff6a5a"), Color("4c5478"), Color("ccd0e2")],
	[LOW, Color("ff6a5a"), Color("1c2c50"), Color("c8d4ea")]]

var now := AFTERNOON
var hold := NIGHT
var resting := false # set by the story for one frame at a time
var skip_to := -1.0 # while this is set, the evening runs quickly up to it
var env: Environment
var lamp: DirectionalLight3D # the sun, and after dark the moon
var sky: ShaderMaterial
var grounds: Array[ShaderMaterial] # what catches the last light on the peaks
var after_dark: Node3D # the light across the lake
var shown := -1.0
var eyes := 1.0
var morning := false # the same low sun, but from the other side, and frost on everything
var frosted: Array[ShaderMaterial] = []
var peek := false # it is only morning because N was pressed, and the story knows nothing of it: the sun stands still
var noon := 0.0 # on Day 2: how far the sun has gone from where it rises (0) to where it sets (1)
var melted := 0.0 # how much of the frost is gone

func _process(dt: float) -> void:
	if resting:
		dt *= HURRY
	resting = false
	if peek and morning:
		return
	if skip_to >= 0.0:
		now = move_toward(now, skip_to, dt * 0.05)
		if now == skip_to:
			skip_to = -1.0
	elif now < hold:
		now = minf(hold, now + dt / (MINUTES * 60.0) * clampf((hold - now) / SLOWING, CREEP, 1.0) if hold < NIGHT else now + dt / (MINUTES * 60.0))
	# the sky's light on the land is worked out again each time, so do it in steps too small to see
	if absf(now - shown) > 0.0003 or (now != shown and (now == hold or skip_to < 0.0 and now == NIGHT)):
		show_at(now)

## The sun is up on a new, clear day. It stays where it is: the later days are not built yet.
func dawn() -> void:
	peek = false
	morning = true
	noon = 0.0
	melted = 0.0
	skip_to = -1.0
	hold = GOLD
	show_at(GOLD)

## The middle of Day 2: a high sun over the lake, and frost only left in patches. The sun waits there.
func midday(at: float) -> void:
	morning = true
	skip_to = -1.0
	noon = 0.5
	melted = 0.55
	hold = at
	show_at(at)

## Later that day: the same sun as on the afternoon of Day 1
func afternoon(at: float) -> void:
	morning = true
	skip_to = -1.0
	noon = 1.0
	melted = 0.8
	hold = at
	show_at(at)

## Runs on to the next mark. After the night comes the morning, and then the afternoon again. `hold` stays as the story has it.
func skip() -> void:
	if morning and noon == 0.0:
		peek = false
		morning = false
		skip_to = -1.0
		show_at(AFTERNOON)
		return
	for m: float in MARKS:
		if m > maxf(now, skip_to) + 0.001:
			skip_to = m
			return
	skip_to = -1.0
	peek = true
	morning = true
	noon = 0.0
	melted = 0.0
	show_at(GOLD)

func height() -> float:
	return lerpf(HIGH, LOW, now) + 12.0 * _noonday()

## How near it is to the middle of Day 2, from 0 to 1
func _noonday() -> float:
	return 1.0 - absf(noon - 0.5) * 2.0 if morning else 0.0

func sun_at() -> Vector3:
	var up := deg_to_rad(height())
	var round_to := deg_to_rad(lerpf(FROM, TO, now))
	if morning: # it comes up on the other side, and crosses over during the day
		round_to = lerpf(3.0 * PI - round_to, round_to, noon)
	return Vector3(cos(round_to) * cos(up), sin(up), sin(round_to) * cos(up))

## His eyes get used to the dark: how much brighter he sees
func see(k: float) -> void:
	if k != eyes:
		env.tonemap_exposure *= k / eyes
		eyes = k

func show_at(t: float) -> void:
	now = t
	shown = t
	var up := height()
	var sun := sun_at()
	var k := 0
	while k < LOOK.size() - 2 and up < LOOK[k + 1][0]:
		k += 1
	var f := clampf(inverse_lerp(LOOK[k][0], LOOK[k + 1][0], up), 0.0, 1.0)
	var v := {}
	for i in COLUMNS.size():
		v[COLUMNS[i]] = lerpf(LOOK[k][i + 1], LOOK[k + 1][i + 1], f)
	var light: Color = COLOURS[k][1].lerp(COLOURS[k + 1][1], f)
	# at midday the light is white and the air is clear, and the lake shows its blue
	var bright := _noonday()
	light = light.lerp(Color("fff4e4"), bright)
	v.scatter *= 1.0 - 0.8 * bright
	v.fog *= 1.0 - 0.3 * bright
	env.ambient_light_sky_contribution = v.sky_share
	env.ambient_light_energy = v.ambient
	env.tonemap_exposure = v.exposure * eyes
	env.glow_bloom = v.bloom
	env.fog_light_color = COLOURS[k][2].lerp(COLOURS[k + 1][2], f).lerp(Color("b9c8d6"), bright)
	env.fog_light_energy = v.fog_light
	env.fog_density = v.fog
	env.fog_sun_scatter = v.scatter
	env.volumetric_fog_density = v.mist
	env.volumetric_fog_albedo = COLOURS[k][3].lerp(COLOURS[k + 1][3], f)
	env.volumetric_fog_anisotropy = v.mist_glow
	env.adjustment_enabled = true
	env.adjustment_contrast = v.contrast
	env.adjustment_saturation = v.saturation

	# The valley loses the sun behind the ridge. The peaks keep it until the shade has climbed over them.
	var full := lerpf(1.5, 2.6, smoothstep(0.0, 14.0, up)) * smoothstep(-5.0, 0.0, up)
	var moonlight := Basis.from_euler(MOON * (PI / 180.0))
	var in_valley := smoothstep(4.5, 8.0, up)
	if up > -5.0:
		lamp.basis = Basis.looking_at(-sun)
		lamp.light_color = light
		lamp.light_energy = full * in_valley
	else:
		lamp.basis = moonlight
		lamp.light_color = Color("a9c1ff")
		lamp.light_energy = 0.17 * smoothstep(-6.0, LOW, up)
	lamp.visible = lamp.light_energy > 0.0
	var last := light.srgb_to_linear() * full * (1.0 - in_valley)
	for m in grounds:
		m.set_shader_parameter("last_sun", Vector3(last.r, last.g, last.b))
		m.set_shader_parameter("last_dir", sun)
		m.set_shader_parameter("shade_line", remap(up, 8.0, -4.0, 40.0, 560.0))
	grounds[0].set_shader_parameter("frost", v.frost)
	for m in frosted:
		m.set_shader_parameter("hoar", 1.0 - melted if morning else 0.0)

	sky.set_shader_parameter("sun_dir", sun)
	sky.set_shader_parameter("moon_dir", moonlight.z)
	sky.set_shader_parameter("sunset", smoothstep(14.0, 2.0, up))
	var left := smoothstep(LOW, 3.0, up)
	sky.set_shader_parameter("light", left * left)
	sky.set_shader_parameter("night", smoothstep(-3.0, LOW, up))
	after_dark.visible = up < -10.0
