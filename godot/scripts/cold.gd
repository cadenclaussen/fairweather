extends Node
## The cold (docs/survival.md). `warmth` and `health` run from 1 to 0. Warmth has no bar: breath, frost, shaking hands,
## pale colours and slow steps show it. The air cools as the sun goes down, and the fire warms whoever is beside it.
## Warmth never gives health back: only food does (`food`, docs/survival.md).

# how low the sun is (evening.now), and how many seconds it takes from warm to frozen
const AIR := [[0.25, INF], [0.40, 900.0], [0.56, 420.0], [0.72, 330.0], [1.0, 270.0]]
const THAW := 20.0 # seconds from frozen to warm, close to a full fire
const CLOSE := 3.5 # metres from the fire: all of its warmth, and none of it
const AWAY := 7.0
const WET := 300.0 # seconds from warm to frozen in wet clothes, whatever the hour
const DRY := 25.0 # seconds to dry close to a full fire
const EMBERS := 0.55 # how warm the ashes are, against a full fire
const DYING := 90.0 # seconds from full health to none, once there is no warmth left
const IN_FIRE := 0.65 # metres from the middle: he is standing in the flames
const BURNING := 4.0 # seconds from full health to none in a full fire
const SINGED := 0.4 # seconds his clothes go on burning after he leaves it, so rolling through hurts too
const Breath := preload("res://scripts/breath.gd")
const Settings := preload("res://scripts/settings.gd")
const WORDS := [[0.62, "Getting cold."], [0.32, "I can't feel my hands."], [0.08, "Have to... get warm."]]

var world: Node3D
var hud: CanvasLayer
var warmth := 1.0
var health := 1.0
var food := 0.0 # health still to come from what he has eaten
var burning := 0.0 # how hard the fire is burning him now
var glow := 0.0
var singed := 0.0
var touched := 0.0 # how hot the flames were that he was last in
var burnt := false # the fire hurt him last, not the cold
var paused := false # during cutscenes
var ease := 1.0 # less while he runs for his life (race.gd)
var wet := 0.0 # 1 when he has just climbed out of the lake. It only dries by a fire.
var ashes := Vector3.INF # the lookouts' fire: only warm ashes, but he can dry himself there
var say := Callable()
var said := 0 # how many of WORDS
var clock := 0.0
var effort := 0.0
var mine := Breath.new()
var his := Breath.new()
var shake := FastNoiseLite.new()

func _init(w: Node3D, h: CanvasLayer) -> void:
	world = w
	hud = h

func _ready() -> void:
	shake.frequency = 1.0
	world.player.cam.add_child(mine)
	mine.position = Vector3(0, -0.13, -0.16)
	world.tomas.add_child(his)

## The share of the warmth lost each second
func chill() -> float:
	var now: float = world.evening.now
	for i in AIR.size() - 1:
		if now <= AIR[i + 1][0]:
			return lerpf(1.0 / AIR[i][1], 1.0 / AIR[i + 1][1], clampf(inverse_lerp(AIR[i][0], AIR[i + 1][0], now), 0.0, 1.0))
	return 1.0 / AIR[-1][1]

## How much of the fire's warmth reaches him, from 0 to 1
func by_fire() -> float:
	var near: float = world.fire.heat * (1.0 - smoothstep(CLOSE, AWAY, world.player.global_position.distance_to(world.fire.global_position)))
	return near if ashes == Vector3.INF else maxf(near, EMBERS * (1.0 - smoothstep(1.4, 3.2, world.player.global_position.distance_to(ashes))))

## He has been in the water
func soak(at_most: float) -> void:
	wet = 1.0
	warmth = minf(warmth, at_most)
	health = maxf(0.15, health - 0.15)

## How hot the flames are that he is standing in: 0 if he is not
func in_fire() -> float:
	var to: Vector3 = world.player.global_position - world.fire.global_position
	return world.fire.heat if Vector2(to.x, to.z).length() < IN_FIRE and world.fire.heat > 0.12 else 0.0

func _process(dt: float) -> void:
	clock += dt
	var flames := in_fire()
	singed = SINGED if flames > 0.0 else maxf(0.0, singed - dt)
	if flames > 0.0:
		if burning <= 0.0 and not paused:
			world.sound.play("hiss")
		touched = flames
	burning = touched if singed > 0.0 and not paused else 0.0
	if burning > 0.0:
		health = maxf(0.0, health - dt / BURNING * maxf(burning, 0.35))
		burnt = true
	if not paused:
		var gain := minf(food, dt * 0.12)
		food -= gain
		health = minf(1.0, health + gain)
		var near := by_fire()
		wet = maxf(0.0, wet - near * dt / DRY)
		warmth = clampf(warmth + dt * (near / THAW - (chill() * ease + wet / WET) * (1.0 - near)), 0.0, 1.0)
		if warmth <= 0.0:
			health = maxf(0.0, health - dt / DYING)
			burnt = burning > 0.0
		_speak()
	show_it(dt)

func _speak() -> void:
	if said > 0 and warmth > WORDS[said - 1][0] + 0.25:
		said -= 1
	if said < WORDS.size() and warmth < WORDS[said][0] and say:
		say.call("Wren", WORDS[said][1])
		said += 1

func show_it(dt: float) -> void:
	var p: CharacterBody3D = world.player
	hud.frost(smoothstep(0.72, 0.0, warmth), smoothstep(0.24, 0.0, warmth))
	hud.show_health(health)
	glow = move_toward(glow, 1.0 if burning > 0.0 else 0.0, dt * (6.0 if burning > 0.0 else 1.6))
	hud.burn(glow)
	var shiver := smoothstep(0.5, 0.1, warmth)
	# he shivers in bouts, and the view only just trembles: more would be dizzying
	var bout := shiver * smoothstep(-0.15, 0.35, shake.get_noise_1d(clock * 0.45))
	p.cam.rotation.z = shake.get_noise_1d(500.0 + clock * 9.0) * 0.006 * bout * Settings.sway()
	world.wood.shiver = maxf(bout, shiver * 0.35)
	p.pace = lerpf(1.0, 0.68, smoothstep(0.2, 0.0, warmth))
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	effort = lerpf(effort, smoothstep(2.2, 4.2, speed), 1.0 - exp(-dt * 0.35))
	var air := smoothstep(0.32, 0.56, world.evening.now)
	mine.strength = air * 1.3 if p.rolling <= 0.0 else 0.0
	mine.effort = maxf(effort, shiver * 0.35)
	his.strength = air
	his.effort = 0.1
	his.transform = world.tomas.mouth_at()
