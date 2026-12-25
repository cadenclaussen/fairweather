extends Node
## The end of Day 2 (docs/story.md, 9 to 11): the men come back along their flags, so Wren crosses the ice that the sun has
## worn thin. In the dark two wolves come for him between the shore and the fire, and he fights his way to it. Tomas is
## alive, and cannot look at Ines's scarf. The steps are scripts/day_one.gd's, from RACE to DAY_END.

const Men := preload("res://scripts/men.gd")
const Foe := preload("res://scripts/foe.gd")
const Wolf := preload("res://scripts/wolf.gd")
# the lookouts' way home, from the shore below the meadow to their camp (lake.gd's EAST)
const WAY := [Vector2(-60, -225), Vector2(-52, -256), Vector2(144, -404), Vector2(228, -600), Vector2(256, -780), Vector2(326, -838)]
const PACE := 1.35 # metres a second
const START := 0.50 # the sun as he sets out, and as he reaches the shore (evening.gd)
const LATE := 0.80
const WARN := 165.0 # metres from the men: he says so
const SEEN := 125.0 # and they see him, out on the ice. Crouching, he can be nearer
const SPOTS := 3.0 # seconds until they are sure
const HOWL := 165.0 # metres from the fire
const COME := 128.0 # the wolves are there
const ATTACK := 92.0
const SAFE := 9.5 # the firelight: no wolf comes this near
const BITE := 0.10
const DARK := 0.86 # evening.now: they wait for it
const EYES := 1.75 # how much more he sees in the dark wood, away from the fire
const PILE := Vector2(1.15, 3.0) # branches Tomas could not reach

var d: Node # day_one.gd
var w: Node3D
var men: Array[Node3D] = []
var walked := 0.0 # how far the men have come, in metres
var seen := 0.0 # how sure they are
var said := {}
var stage := 0 # of the wolves: 0 none, 1 a howl, 2 they are there, 3 they attack, 4 over
var wait := 0.0
var wolves: Array[Node3D] = []
var beaten := 0
var pile: Array[MeshInstance3D] = []

func _init(day: Node) -> void:
	d = day
	w = d.world

func keep() -> Dictionary:
	return {"walked": walked, "said": said}

func resume(s: Dictionary) -> void:
	if d.step < d.RACE:
		return
	walked = s.get("walked", 0.0)
	said = s.get("said", {})
	_set_out()
	if d.step >= d.BRUISED:
		_clear_pile()

func fighting() -> bool:
	return stage in [2, 3]

func goal() -> Variant:
	return w.fire.global_position if d.step in [d.RACE, d.HOWL, d.FIRESIDE] else d.tomas.global_position if d.step == d.BRUISED else null

# ---------- the race back

## Everything as it is while he races back. In the dark, after the binoculars, or when a saved game is loaded.
func _set_out() -> void:
	w.lake.soften()
	w.lake.on = true
	w.tomas.beat()
	if d.step < d.BRUISED:
		_low_fire()
		for i in 3:
			var b := MeshInstance3D.new()
			b.mesh = w.wood.lying[i + 1].mesh
			b.material_override = w.wood.lying[i + 1].material_override
			w.add_child(b)
			b.transform = Transform3D(Basis(Vector3.UP, 0.5 + 0.16 * i) * Basis.from_scale(Vector3.ONE * 1.35), w.at(PILE.x + 0.10 * i, PILE.y + 0.13 * i, 0.05 + 0.035 * i))
			pile.append(b)
	if d.step == d.RACE:
		_send_men()

func begin() -> void:
	w.evening.morning = false # it is the evening of Day 1 again, without the frost
	w.evening.hold = START
	w.evening.show_at(START)
	d.crossing.falls = 0
	w.lake.hole(Vector3.ZERO, false)
	w.lake.strain = 0.0
	walked = 0.0
	d.step = d.RACE
	_set_out()

## Tomas could not put anything on it for hours
func _low_fire() -> void:
	w.fire.burn_to(0.12)
	w.fire.burning = false # it stays like this until he comes

func way_length() -> float:
	var out := 0.0
	for i in WAY.size() - 1:
		out += (WAY[i] as Vector2).distance_to(WAY[i + 1])
	return out

## Where on their way they are after so many metres, and which way they walk
func on_way(far: float) -> Array:
	for i in WAY.size() - 1:
		var a: Vector2 = WAY[i]
		var b: Vector2 = WAY[i + 1]
		var l := a.distance_to(b)
		if far <= l or i == WAY.size() - 2:
			return [a.lerp(b, clampf(far / l, 0.0, 1.0)), (b - a).normalized()]
		far -= l
	return []

func _send_men() -> void:
	for i in 2:
		var m := Men.new(i)
		m.walks = 1.0
		w.add_child(m)
		men.append(m)
	_walk_men(0.0)

func _walk_men(dt: float) -> void:
	walked = minf(walked + dt * PACE, way_length())
	for i in men.size():
		var p: Array = on_way(maxf(0.0, walked - i * 3.4)) # one behind the other
		var m := men[i]
		var at: Vector2 = p[0]
		m.position = Vector3(at.x, maxf(w.height(at.x, at.y), w.lake.TOP), at.y)
		m.rotation.y = lerp_angle(m.rotation.y, atan2(p[1].x, p[1].y), 1.0 if dt == 0.0 else 1.0 - exp(-dt * 1.5))
		m.gait = walked + i * 0.6
		m.walks = 1.0 if walked < way_length() else 0.0

func _drop_men() -> void:
	for m in men:
		m.queue_free()
	men.clear()

func _to_men() -> float:
	return minf(d.player.position.distance_to(men[0].position), d.player.position.distance_to(men[1].position))

func _process(dt: float) -> void:
	if d.over or d.step < d.RACE:
		return
	d.cold.ease = 0.45 if d.step <= d.HOWL else 1.0 # he runs for his life, and that keeps him warm
	var dark: float = smoothstep(18.0, 60.0, d.from_fire()) * smoothstep(0.70, 0.90, w.evening.now) if d.step == d.HOWL else 0.0
	w.evening.see(move_toward(w.evening.eyes, lerpf(1.0, EYES, dark), dt * 0.25))
	if d.step == d.RACE and not d.busy:
		_race(dt)
	elif d.step == d.HOWL and not d.busy:
		_night(dt)
	if d.step == d.FIRESIDE and stage == 3:
		_send_off()

func _race(dt: float) -> void:
	var p: CharacterBody3D = d.player
	_walk_men(dt)
	# the sun goes down as he comes nearer
	var on := clampf(inverse_lerp(-800.0, -245.0, p.position.z), 0.0, 1.0)
	w.evening.hold = maxf(w.evening.hold, lerpf(START, LATE, on))
	var out: bool = w.lake.is_ice(p.position)
	if out and not said.has("ice"):
		said["ice"] = true
		d.say("Wren", "It's thinner than this morning. The sun's been on it all day.")
	var far := _to_men()
	var near := SEEN * (0.55 if p.crouched else 1.0) * (1.0 if out else 0.6) * lerpf(1.0, 0.7, on)
	if far < near + WARN - SEEN and not said.has("near"):
		said["near"] = true
		d._shout("Wren", "They'll see me. Not this way.")
	seen = clampf(seen + (dt / SPOTS * (2.0 if far < near * 0.5 else 1.0) if far < near else -dt / 6.0), 0.0, 1.0)
	if seen >= 1.0:
		_shot()
		return
	if not out and p.position.z > -262.0 and p.position.y > 0.8 and p.is_on_floor() and not d.lines and not d.speaking:
		_drop_men()
		w.evening.hold = w.evening.NIGHT
		d._go(d.HOWL) # saved here: losing to the wolves leads back to the shore

func _shot() -> void:
	d.busy = true
	d.player.held = true
	d.lines.clear()
	d.line_left = 0.0
	d.killed = "They saw you"
	d._turn(men[0].position + Vector3.UP * 1.4, 0.5)
	await get_tree().create_timer(0.7).timeout
	w.sound.play("shot")
	d.hud.black.modulate.a = 1.0
	d.cold.health = 0.0
	d.busy = false
	d._die()

# ---------- the wolves

func _night(dt: float) -> void:
	var p: CharacterBody3D = d.player
	var far: float = d.from_fire()
	if w.evening.now < DARK:
		w.evening.resting = true # it gets dark quickly
	wait -= dt
	match stage:
		0:
			if far < HOWL and w.evening.now > 0.74 and not d.lines and not d.speaking:
				stage = 1
				wait = 6.5
				w.sound.next_far = 90.0
				w.sound._far("wolf", _off(2.2, 60.0), 5.0)
				d.say("Wren", "...That was close.")
		1:
			if wait < 0.0 and (far < COME or wait < -25.0) and w.evening.now > 0.80:
				stage = 2
				wait = 15.0
				w.sound._far("wolf", _off(-0.9, 45.0), 7.0)
				_come()
				d.say("Wren", "Wolves. Two of them.")
				d.hud.aim("%s   Use your knife" % d.Settings.key_name("cut"))
		2:
			var home := Vector2(w.fire.position.x - p.position.x, w.fire.position.z - p.position.z).normalized()
			for i in wolves.size():
				var side: float = -1.0 if i == 0 else 1.0
				var to := home.rotated(side * lerpf(1.15, 0.75, clampf(1.0 - wait / 15.0, 0.0, 1.0))) * lerpf(23.0, 12.0, clampf(1.0 - wait / 15.0, 0.0, 1.0))
				wolves[i].follow = Vector3(to.x, 0, to.y)
			if wait < 0.0 or far < ATTACK or wolves.any(func(f: Node3D) -> bool: return is_instance_valid(f) and f.global_position.distance_to(p.position) < 8.0):
				stage = 3
				d._shout("Wren", "Get back! Get back!")
				for i in wolves.size():
					wolves[i].wait = 1.6 + 3.0 * i
					wolves[i]._go(Foe.CIRCLE)
		3:
			for f in wolves:
				if is_instance_valid(f) and f.state not in [Foe.LEAVE, Foe.DEAD] and f.global_position.distance_to(w.fire.global_position) < SAFE:
					f.scare() # one that has come too near the fire
			if wolves.all(func(f: Variant) -> bool: return not is_instance_valid(f) or f.state in [Foe.LEAVE, Foe.DEAD]) and wait < 0.0:
				stage = 4
				d.say("Wren", "Go on. Go!" if beaten else "They're going.")
	if far < SAFE - 1.0:
		_send_off()
		d.knife.idle = 4.0
		d.places.found["wolves"] = true
		d.lines.clear()
		d.say("Wren", "Tomas!" if stage == 0 or beaten else "They won't come near the fire. Tomas!")
		d.say("Tomas", "Wren... you came back. The fire. I couldn't reach the wood.")
		stage = 4
		d._go(d.FIRESIDE)

## From him, this far away: turned from the way to the fire by so many radians
func _off(angle: float, far: float) -> Vector3:
	var p: Vector3 = d.player.position
	var home := Vector2(w.fire.position.x - p.x, w.fire.position.z - p.z).normalized().rotated(angle) * far
	return Vector3(home.x, 4.0, home.y)

func _come() -> void:
	for i in 2:
		var f := Foe.new(w)
		var look := Wolf.new(f, 0.15 if i == 0 else 0.75)
		look.shine = 1.0
		f.add_child(look)
		var at: Vector3 = d.player.position + _off([-1.2, 1.2][i], 27.0)
		f.position = Vector3(at.x, f.ground(at.x, at.z), at.z)
		f.state = Foe.STALK
		f.follow = _off([-1.1, 1.1][i], 23.0)
		w.add_child(f)
		wolves.append(f)
		f.growled.connect(func() -> void: w.sound.play("growl", f.global_position + Vector3.UP * 0.6, 3.0))
		f.cut.connect(func(deep: bool) -> void:
			d.knife.bloody(clampf(0.35 + f.wound * 0.2, 0.0, 1.0))
			w.sound.play("yelp", f.global_position + Vector3.UP * 0.6, 2.0 if deep else 0.0))
		f.beaten.connect(func() -> void: # the other one has seen enough
			beaten += 1
			_send_off())
		f.bit.connect(_bitten)

func _bitten(side: float) -> void:
	if d.over or d.busy:
		return
	d.cold.health = maxf(0.0, d.cold.health - BITE)
	d.hud.bitten = 1.0
	d.knife.hurt(side)
	w.sound.play("bite")
	w.sound.play("thud", Vector3.INF, 2.0)
	if d.cold.health <= 0.0:
		d.killed = "The wolves took you"

func _send_off() -> void:
	for f in wolves:
		if is_instance_valid(f) and f.state not in [Foe.LEAVE, Foe.DEAD]:
			f.scare()

# ---------- Tomas

## The wood Tomas could not reach lies beside him
func fire_label() -> String:
	return "Put wood on the fire" if d.step == d.FIRESIDE else ""

func _clear_pile() -> void:
	for b in pile:
		b.queue_free()
	pile.clear()

func feed() -> void:
	d.busy = true
	d.player.held = true
	d._turn(w.fire.global_position + Vector3.UP * 0.2, 0.7)
	w.sound.play("branch", w.at(PILE.x, PILE.y, 0.1))
	await get_tree().create_timer(0.9).timeout
	for i in 3 + int(w.wood.carried):
		if pile:
			pile.pop_back().queue_free()
		elif w.wood.carried > 0:
			w.wood.carry(w.wood.carried - 1)
		w.fire.feed()
		w.fire.burning = true
		d._wood_on()
		await get_tree().create_timer(0.35).timeout
	d._fed()
	d.warned = 0
	await get_tree().create_timer(1.6).timeout
	d.player.held = false
	d.busy = false
	d._go(d.BRUISED)

func talk() -> void:
	await d._sit(func() -> void: w.fire.fuel = maxf(w.fire.fuel, 4.0))
	var t: Node3D = d.tomas
	var p: CharacterBody3D = d.player
	var face: Vector3 = t.global_position + Vector3.UP * 0.74
	var wide: float = p.cam.fov
	t.gaze = t.fire
	await get_tree().create_timer(1.2).timeout
	d.say("Wren", "Your face. Tomas, look at me.")
	await d._said()
	d._turn(face, 1.6, 30.0)
	t.gaze = p.cam.global_position
	await get_tree().create_timer(1.8).timeout
	d.say("Tomas", "It looks worse than it is.")
	d.say("Wren", "I saw them. Two men, with rifles.")
	d.say("Tomas", "They were looking for the cargo. I told them nothing.")
	d.say("Tomas", "Nothing about you, either.")
	await d._said()
	await get_tree().create_timer(1.0).timeout
	d._turn(face + Vector3(0, -0.02, 0), 1.4, 44.0)
	var show: Node3D = preload("res://scripts/show_scarf.gd").new(d.crossing.camp.scarf.material_override)
	p.cam.add_child(show)
	w.sound.play("cloth", Vector3.INF, -2.0)
	w.sound.hush = 1.0
	create_tween().tween_property(show, "up", 1.0, 1.8)
	await get_tree().create_timer(2.2).timeout
	d.say("Wren", "I found this in their camp.")
	await d._said()
	t.gaze = p.cam.global_transform * Vector3(0.1, -0.25, -0.5) # he looks at it, and then he cannot
	t.feel(t.SHOCKED)
	await get_tree().create_timer(2.0).timeout
	d.say("Wren", "It's hers. It's Ines's.")
	await d._said()
	t.feel(t.WORN)
	t.gaze = t.fire
	await get_tree().create_timer(3.2).timeout
	d.say("Wren", "Tomas?")
	await d._said()
	await get_tree().create_timer(2.6).timeout
	d.say("Tomas", "...Get some sleep.")
	await d._said()
	await get_tree().create_timer(1.8).timeout
	create_tween().tween_property(show, "up", 0.0, 1.4)
	d._turn(w.fire.global_position + Vector3.UP * 0.4, 3.0, wide)
	await get_tree().create_timer(2.2).timeout
	await d.hud.fade(1.0, 3.0)
	show.queue_free()
	d.hud.aim("The end of Day 2")
	await get_tree().create_timer(5.5).timeout
	t.gaze = Vector3.ZERO
	w.sound.hush = 0.0
	d.crossing.seen["shown"] = true
	await d.hud.fade(0.0, 2.0)
	d._rise()
	d._go(d.DAY_END)
