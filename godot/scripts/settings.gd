extends RefCounted
## What the player can set (docs/look.md), remembered in user://settings.cfg. Everything is static, so any script can ask.
## Only the menu reads the file, so the checks and the picture runs always use the values below.

const FILE := "user://settings.cfg"
const SIZES := {"Small": 20, "Medium": 25, "Large": 33}
# how wide the 3D picture is drawn before it is sharpened up to the screen, whether corners are shaded, how far shadows
# reach, and how finely their soft edges are drawn (very low is quicker, but speckles the grass)
const QUALITY := {"Smooth": [1200.0, false, 70.0, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW], "Balanced": [1600.0, true, 120.0, RenderingServer.SHADOW_QUALITY_SOFT_LOW], "Beautiful": [2300.0, true, 160.0, RenderingServer.SHADOW_QUALITY_SOFT_LOW]}
const KEYS := {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "run": KEY_SHIFT, "crouch": KEY_C, "roll": -MOUSE_BUTTON_RIGHT, "slide": KEY_R, "cut": -MOUSE_BUTTON_LEFT, "use": KEY_E, "map": KEY_M}
const TAKEN := [KEY_ESCAPE, KEY_N] # the menu, and skipping ahead (scripts/wreck_night.gd)

static var mouse := 0.5 # the sliders run from 0 to 1, and the middle is how the game was made
static var brightness := 0.5
static var sound := 1.0
static var music := 1.0
static var subtitles := "Medium"
static var quality := "Balanced"
static var marks := false # marks on the screen for what is heard (sound_marks.gd)
static var calm := false # less head movement
static var keys := KEYS.duplicate() # a mouse button is its number below zero

static func read() -> void:
	var f := ConfigFile.new()
	if f.load(FILE) != OK:
		return
	mouse = clampf(float(f.get_value("set", "mouse", mouse)), 0.0, 1.0)
	brightness = clampf(float(f.get_value("set", "brightness", brightness)), 0.0, 1.0)
	sound = clampf(float(f.get_value("set", "sound", sound)), 0.0, 1.0)
	music = clampf(float(f.get_value("set", "music", music)), 0.0, 1.0)
	calm = bool(f.get_value("set", "calm", calm))
	marks = bool(f.get_value("set", "marks", marks))
	var size: String = str(f.get_value("set", "subtitles", subtitles))
	subtitles = size if SIZES.has(size) else subtitles
	var look: String = str(f.get_value("set", "quality", quality))
	quality = look if QUALITY.has(look) else quality
	for what: String in KEYS:
		keys[what] = int(f.get_value("keys", what, keys[what]))

static func write() -> void:
	var f := ConfigFile.new()
	for n: String in ["mouse", "brightness", "sound", "music", "calm", "marks", "subtitles", "quality"]:
		f.set_value("set", n, {"mouse": mouse, "brightness": brightness, "sound": sound, "music": music, "calm": calm, "marks": marks, "subtitles": subtitles, "quality": quality}[n])
	for what: String in keys:
		f.set_value("keys", what, keys[what])
	f.save(FILE)

## Shows the settings in this world
static func apply(world: Node3D) -> void:
	world.env.adjustment_brightness = pow(2.2, brightness * 2.0 - 1.0)
	var q: Array = QUALITY[quality]
	world.get_viewport().scaling_3d_scale = clampf(q[0] / world.get_window().size.x, 0.4, 1.0)
	world.env.ssao_enabled = q[1]
	world.moon.directional_shadow_max_distance = q[2]
	RenderingServer.directional_soft_shadow_filter_set_quality(q[3])
	if world.day_one:
		world.day_one.hud.speech.add_theme_font_size_override("normal_font_size", SIZES[subtitles])
	buses()

## Everything that is heard goes through one of these two. There is no music yet.
static func buses() -> void:
	for bus: Array in [["Sound", sound], ["Music", music]]:
		if AudioServer.get_bus_index(bus[0]) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus[0])
			var top := AudioEffectHardLimiter.new() # many sounds at once must not distort
			top.ceiling_db = -1.0
			AudioServer.add_bus_effect(AudioServer.bus_count - 1, top)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus[0]), linear_to_db(maxf(bus[1], 0.0001)))

## How far the view turns for each step of the mouse
static func turn() -> float:
	return 0.0022 * pow(3.5, mouse * 2.0 - 1.0)

## How much the view sways, leans and shakes
static func sway() -> float:
	return 0.15 if calm else 1.0

static func down(what: String) -> bool:
	var k: int = keys[what]
	return Input.is_mouse_button_pressed(-k as MouseButton) if k < 0 else Input.is_physical_key_pressed(k as Key)

static func hit(e: InputEvent, what: String) -> bool:
	return e.is_pressed() and not e.is_echo() and code(e) == keys[what]

## The key or mouse button of an event, or 0
static func code(e: InputEvent) -> int:
	if e is InputEventKey:
		return e.physical_keycode if e.physical_keycode else e.keycode
	return -e.button_index if e is InputEventMouseButton else 0

## Gives a key to an action. If another one had it, the two change places.
static func give(what: String, k: int) -> void:
	for other: String in keys:
		if keys[other] == k:
			keys[other] = keys[what]
	keys[what] = k

static func key_name(what: String) -> String:
	var k: int = keys[what]
	if k < 0:
		return {1: "Left click", 2: "Right click", 3: "Middle click"}.get(-k, "Mouse %d" % -k)
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(k as Key)
	var here := DisplayServer.keyboard_get_keycode_from_physical(k as Key) # as printed on this keyboard
	return OS.get_keycode_string(here if here else k as Key)
