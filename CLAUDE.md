# Fairweather

First-person survival game about six days stranded in the mountains, built in plain HTML and three.js for now. Start with `docs/prd.md`.

## Docs

| File | Purpose |
|------|---------|
| `docs/prd.md` | What the game is: vision, scope, and how the idea took shape |
| `docs/story.md` | The six days: plot, cast, endings, what is only suggested |
| `docs/world.md` | The five mountains: decisions, layout, look |
| `docs/survival.md` | Warmth, food, fire, ice, slopes, wolves: the rules and numbers |
| `docs/wildlife.md` | The animals: who lives where, the bear |
| `docs/look.md` | The art style: decisions and the first pictures |
| `docs/sound.md` | Sound: decisions, and what is heard when |
| `docs/playtest.md` | The playtest checklist for the prototype |
| `docs/task.md` | Work happening now, and what was completed |
| `docs/backlog.md` | Ideas and work for later |

- One doc per major system. Create it when design on that system starts, not before.
- No kiro workflow: no `.specs/` folder and no requirements/design/tasks file sets.
- The docs follow the structure of `../windborne` (user, 2026-12-24).

## Code

- Double-click `index.html` to play. There is no build step, no server and nothing to install, and it works offline.
- `index.html`: the page, the HUD, the menu and all CSS
- `game.js`: the whole game in one plain script, in sections marked by comments: tuning, noise, terrain, forest, sky, props, fires, wolves, sound, state and story, input, movement, simulation, HUD, frame
- `vendor/three.min.js`: three.js 0.160.1, the plain-script build. Keep scripts plain: a browser blocks local ES modules when a page is opened by double-click.
- In the HTML prototype, all art and sound are made in code. There are no model, picture or sound files.
- Balance numbers are in `CFG` at the top of `game.js`. Rates for cold, hunger and Tomas are in `simulate()`, and wolves in `updateWolves()`.
- The story is a list of steps: `G.step` is where the player is, `GOALS` the text for each step, `TARGET` where the compass points. A new step needs an entry in both.
- `things` holds everything the player can use with E.
- `terrain(x, z)` gives the ground's height, `ground(x, z)` the same but standing on the lake's ice.
- `window.FW` exposes the player, state and helpers in the browser console. `FW.tick(1/30)` steps the game by hand, which is how it was tested.
- There are no tests in the project yet (`docs/backlog.md` B7).
- When Claude runs the game, use Chrome with `--headless=new`: no window, no sound.
- Carried over from Windborne, where the user asked for them: keep testing brief, and put any window that must open on the laptop's own screen, never the main monitor.

## Godot

- `godot/` holds the Godot 4.8 game. `scenes/wreck_day.tscn` (opens first) starts in the afternoon and `scenes/wreck_night.tscn` at night, both built by `scripts/wreck_night.gd`.
- `scripts/evening.gd` moves the sun from afternoon to night and owns every light, haze and exposure value that changes with the hour. `now` runs from 0 to 1, Day 1 starts at `AFTERNOON` (0.30), and the sun waits at `hold` until the story raises it. N skips ahead: afternoon, golden, sunset, dusk, night, morning, and round again (`peek` is that morning, which the story does not know about).
- `scripts/day_one.gd` is the story so far: `step` is where the player is, `GOALS` the text for each step, `things` what E can use, `say()` a line of speech. `_go()` changes the step, and its heading waits in `next_goal` until nobody is talking. `scripts/hud.gd` draws the words. It only runs in `wreck_day.tscn`, and not in picture runs (`shots`). After changing it run `scripts/day_one_check.gd` (usage at its top). Check it with `scripts/evening_check.gd` (usage at its top).
- `scripts/fire.gd` is the camp fire: `heat` (0 to 1) sets the flames, coals, smoke, sparks and light. It burns in picture runs, and the story puts it out at the start. `scripts/wood.gd` lays the branches to pick up and shows the ones carried; `scripts/branch_check.gd` checks that none touches a rock (run it after moving rocks or trees). `tools/fire_shots.sh` takes pictures of all of it into `godot/shots/fire_*.png`.
- `scripts/cold.gd` is the cold: `warmth` and `health` (1 to 0) set the breath (`scripts/breath.gd`), the frost (`shaders/frost.gdshader`, grown by `tools/frost.gd`), the shivering and the walking speed. The fire burns `fuel`, counted in branches. After changing either run `scripts/cold_check.gd` (usage at its top). `tools/cold_shots.sh` takes pictures into `godot/shots/cold_*.png`.
- Running out of breath is `_breathe()` in `player.gd`, Tomas weakening without a fire `_look_after()` in `cold.gd`, waking up at the start `wake()` in `day_one.gd` (only `menu.gd` calls it, so checks that press New game must wait until `busy` is false), and the edge of the valley `scripts/border.gd`. After changing any of them run `scripts/body_check.gd` (usage at its top), and after changing the running also `scripts/race_check.gd` with `-- run` and `clumsy`. `tools/body_shots.sh` takes pictures into `godot/shots/body_*.png`.
- `scripts/fuel_line.gd` is the cut fuel hose at the torn end of the wreck and `scripts/hand_radio.gd` Tomas's radio. Their scenes are `_find_cut()`, `_tell()` and `_call()` in `day_one.gd`. `tools/call_shots.sh` takes pictures into `godot/shots/call_*.png` (`cut` or `radio` for only one part).
- `scripts/ration.gd` is the ration bar shared on Day 1: `tools/ration_shots.sh` takes pictures of the scene into `godot/shots/ration_*.png`. `scripts/arms.gd` is Wren's gloved hands when he holds something, used by it and by the branches.
- The end of Day 1 is `_see_light()` and `_sleep()` in `day_one.gd`. `scripts/beacon.gd` is the light that blinks across the lake, `scripts/blanket.gd` the bed, `scripts/snowfall.gd` the snow before he falls asleep, and the back of Ines's photo is in `ration.gd`. `evening.dawn()` starts the morning of Day 2, with frost from `hoar` in the ground and plant shaders. `tools/night_shots.sh` takes pictures into `godot/shots/night_*.png` (`light` or `sleep` for only one part).
- The morning of Day 2 is `scripts/day_two.gd`: the wire, the lesson, the tracks, the snare, the knife and the meal. Its steps are still in `day_one.gd`'s list, from `MORNING` to `FED`. `scripts/hare_tracks.gd` prints the tracks into the frost along `PATH`, `scripts/split_cable.gd` is the torn cable with the copper wire, on the wreck from Day 1, `scripts/snare.gd` makes the snare, the knife and the meat, and `scripts/hare.gd` poses the hare bone by bone. `scripts/kill.gd` is Wren's two arms when he kills it, `scripts/hand.gd` one gloved hand that closes round a handle (`hold()`) or rests on something uneven (`rest_on()`), and `scripts/blood.gd` the stain on the gloves. The cut and the wet fur are in `shaders/fur.gdshader`, the blood on the ground in `shaders/ground.gdshader` (`stain()` in `snare.gd`). A scene waits for E with `press()` in `day_one.gd`. What Wren holds goes through `ration.gd` (`add()`, `hold()`). After changing any of them run `scripts/day_two_check.gd` (usage at its top), also with `-- saves`. `tools/snare_shots.sh` takes pictures into `godot/shots/snare_*.png`.
- From leaving Tomas to the binoculars (Day 2) is `scripts/crossing.gd`, steps `ICE` to `GLASSES`. `scripts/lake.gd` is the ice: `thin()` says how clear it is, `strain` how near it is to breaking, and `WEST` and `EAST` are the ways that are always white. The ground under the ice is at -8, so use `lake.TOP` there and not `world.at()`. `scripts/camp.gd` holds the things in the lookouts' camp, and `scripts/men.gd` the lookouts, made from Tomas's body: the rifle is placed first, the hands close round it (`_hold()`), and the boots stay on the ground (`FEET`). Look at them up close after changing them, not only through the binoculars. `scripts/scarf.gd` is Ines's scarf as cloth, and `scripts/take_scarf.gd` his two hands when he finds it. `_in_sight()` in `wreck_night.gd` keeps trees out of the view between the camp, the lake and Tomas. After changing any of them run `scripts/crossing_check.gd` with `-- walk`, `camp`, `ice`, `slide` and `saves` (five runs, side by side). `tools/crossing_shots.sh` takes pictures into `godot/shots/crossing_*.png` (usage at its top), and `rate` prints the frame rate.
- The end of Day 2 is `scripts/race.gd`, steps `RACE` to `DAY_END`: the men on the flags (`men.gd` with `walks`), the ice after a day of sun (`soften()` in `lake.gd`: white plates, and cracks no wider than he can cross, measured by `race_check.gd -- over`), the two wolves (`stage`), and Tomas (`beat()` in `tomas.gd` bruises him). `scripts/show_scarf.gd` is the scarf in Wren's hand. `scripts/wolf.gd` is the wolf's body, fur and moves: it only follows its `foe.gd`. `evening.see()` is how well he sees in the dark. Dying leads back to the camp or the shore (`mark` in `save.gd`). After changing any of them run `scripts/race_check.gd` with `-- over`, `men`, `fight`, `clumsy` (a bad player must win too), `back`, `run`, `end` and `again` (side by side). `tools/race_shots.sh` takes pictures into `godot/shots/race_*.png` (usage at its top; `walkers` is the men's walk from close by). Never run two picture tools at once: a covered window stops drawing and hangs.
- `scripts/knife.gd` is the knife in a fight (`docs/survival.md`, "Fighting"): `POSES` are the places it goes through, `SLASH` and `DEEP` the moves. `scripts/foe.gd` is the mind of what attacks him, and looks (`wolf.gd`, `dummy.gd`) only read its `low`, `leap`, `lean` and `limp`. `scripts/sleeve.gd` is his sleeve, shared with `kill.gd`. Try it in `scenes/practice.tscn` (`scripts/practice.gd`), against the wolves. In the story `_slash()` in `day_one.gd` lets him use it from `COOK` on, and any scene (`busy` or `held`) puts it away with `stow()`: check that with `scripts/day_two_check.gd -- knife`. `scripts/spill.gd` is the blood in a fight: drops, spray and the marks on the ground. A wolf's wounds are `bleed()` in `wolf.gd`, which finds the place the knife hit, and `wounds()` in `shaders/wolf_fur.gdshader`; wolves are on layer 2 so that marks on the ground do not fall on them. After changing any of them run `scripts/knife_check.gd` (usage at its top). `tools/knife_shots.sh` films a move frame by frame into `godot/shots/knife_*.png` (usage at its top).
- `scripts/wildlife.gd` is the wild animals (`docs/wildlife.md`): who is there, where and when. It only runs in the story. `scripts/critter.gd` is the mind of those on the ground, `scripts/fowl.gd` of the birds, `scripts/bear.gd` of the bear, and `scripts/den.gd` its three dens (`SITES`), made by the world and not only in the story: each has finer ground of its own cut into the slope, which `height()` and `_soil()` know once the forest is laid out (`dug`), and `shaders/den.gdshaderinc` keeps the earth bare there for the ground and the plants. `scripts/beast.gd` and `scripts/bird.gd` are the bodies: set `want` and call `live()`. `GOAT_LEDGES`, `DEER_AT` and `ELK_AT` are places seen past the trees, so pick them again if the forest changes. Far from the wreck, stand things on `world._soil()` (the ground as drawn), not `height()`. The models are made by `tools/animals/make.sh` (the bear's body is modelled in `tools/animals/bear.py`, which needs scikit-image), the sounds by `tools/sound/wild.py`. The bear's fur is `_take_fur()` in `wildlife.gd`: each fur lowers `coat` in `cold.gd` (1/2, 1/3, 1/4), and `scripts/pelt.gd` puts it on every sleeve (new sleeves must call `Pelt.over()`). The wounds are `shaders/wounds.gdshaderinc`, shared with the wolves. After changing any of them run `scripts/wild_check.gd` with `small`, `big`, `days`, `bear` and `dens`, and after changing the bear also `scripts/bear_check.gd` with `warn`, `idle`, `hack` and `fight`, and `scripts/bear_day_check.gd` with `round`, `night` and `chase` (side by side, usage at their tops). `tools/wild_shots.sh` takes pictures where they live (`rate` prints the frame rate), `tools/animal_shots.sh` a sheet of any animal's moves, and `tools/bear_shots.sh` the bear's attacks. Try the bear in `scenes/practice.tscn` with B. Its day is `_amble()`, and going in, sleeping and coming out are `_go_in()`, `_sleep()` and `_come_out()` in `bear.gd`; the trails are made by `_lay_trails()` in `den.gd`. Every step it takes outside goes through `_step()`, which keeps it off cliffs and steep slopes (`_can_walk()`): never move it any other way.
- On Day 1 the player is kept near the camp by `_stay_near()` in `day_one.gd`. New Day 1 places must lie within `HOME` (38 m) of the fire. After changing it run `scripts/camp_check.gd` (usage at its top).
- `scripts/menu.gd` is the title, Esc and settings screens (`docs/look.md`, "Menus"). It is added only when the game itself is played, not in checks or picture runs, and starts the day with `begin_day()`. Esc stops the tree and sets `Engine.time_scale` to 0, because the scenes' timers go on in a stopped tree. `scripts/settings.gd` holds every setting and the keys: ask it (`Settings.down("run")`, `Settings.hit(e, "use")`) and never a key directly. After changing either run `scripts/menu_check.gd` (usage at its top). `tools/menu_shots.sh` takes pictures into `godot/shots/menu_*.png`.
- `scripts/strip.gd` is the strip at the top that shows which way things are, and `scripts/map.gd` the paper map (M), opened by `menu.gd` (`docs/look.md`, "The map"). What both show comes from `scripts/places.gd`: `ALL` lists the places to find, `goal()` where each step of the story leads (add new steps there), and `found["flags"] = true` puts the lookouts' flags on. After changing any of them run `scripts/map_check.gd` (usage at its top). `tools/map_shots.sh` takes pictures into `godot/shots/map_*.png`. The land on it is `assets/made/map.jpg`, drawn by `docs/map/maps/source/draw.sh paper`. If the valley or the forest changes, run `tools/map_land.gd` first and then `draw.sh`.
- `scripts/save.gd` is the saved game (`user://save.dat`), written by `_keep()` in `day_one.gd` and loaded by Continue in `menu.gd`. Anything new that changes during a day must be added to both `keep()` and `restore()`. Story steps are saved by name: raise `VERSION` if one is renamed or the format changes, which drops old saves. After changing it run `tools/save_check.sh`.
- `scripts/sound.gd` is every sound (`docs/sound.md`): `world.sound.play("name")` in his ears, `play("name", where)` from a place, `later(seconds, ...)` in a scene. `TAKES` lists the sounds with how many versions and how loud, `LOOPS` what goes on all the time, and `hush` stills the wind in a grave scene. The files in `assets/sound/` are made by `tools/sound/make.py` from free recordings (usage at its top): change them there, then run `Godot --headless --path godot --import`. After changing any of it run `scripts/sound_check.gd` (usage at its top). Claude cannot hear: ask the user how it sounds.
- The season is late autumn (`docs/world.md`): `scripts/birch.gd` grows the birches, `_grove()` decides where the forest is golden, `_woods()` how thick it is, `OPEN` lists the places with no trees (add new story places there), and `snow_line` in `shaders/ground.gdshader` sets where snow begins.
- Grass, low plants, loose leaves and the meadow's flowers are `scripts/undergrowth.gd`. What grows where is `growth()` in `shaders/meadow.gdshaderinc`: its leaf patches must match `cover` in `ground.gdshader`, and it keeps the wreck and the fire clear.
- Models and textures must be free (`docs/look.md`). List each source and licence in `godot/assets/CREDITS.md`.
- `godot/tools/shots.sh` takes test pictures into `godot/shots/` and prints the frame rate, in a window on the laptop's own screen. `shots.sh heli` takes only the helicopter, `shots.sh day wide` takes the forest and lake by day, `shots.sh wide` by night, `gold`, `sunset` and `dusk` work like `day` and several hours can be taken in one run (it stops after 70 s: about 12 pictures), adding view names (`shots.sh day wide floor`) takes only those, and `shots.sh cost` shows what each effect costs. A rate of 145 means another window covered Godot's: ignore it.
- `scripts/player.gd` is walking, running (Shift), crouching (hold C) and rolling (right click). `scripts/crouch_check.gd` and `scripts/roll_check.gd` check the last two (usage at their tops). What the player sees of himself in a roll is `scripts/roll_body.gd`. Never spin the view a full turn: it made the user dizzy.
- Sliding on white ice (hold R) is `_slide()` in `player.gd`, and what he sees of himself `scripts/slide_body.gd`. How far he can slide is `white_ahead()` in `lake.gd`, which looks over cracks up to `GAP` wide. `to_ice()` in `crossing.gd` skips the woods with a fade, at `SHORE` and `BEACH`. After changing any of them run `scripts/crossing_check.gd -- slide` and `walk`, and `scripts/race_check.gd -- over`. `tools/crossing_shots.sh slide` and `edges` take pictures.
- `scripts/walk_check.gd` checks walking without a window (usage at its top). It takes about 2 seconds.
- The crashed helicopter is `scripts/wreck.gd`, with models made by `tools/helicopter/crash.py` (README there). Tomas is `scripts/tomas.gd` and `tools/tomas/`. His boots, jacket and bandages come from `tools/tomas/clothes.gd`, not from `tomas.glb`.
- `scripts/float_check.gd` prints how high each part of the wreck is above the ground (usage at its top). Run it after moving anything.
- Big scanned trees need lighter copies: `tools/lighter_trees.py`.

## Git

- The repo is https://github.com/cadenclaussen/fairweather, branch `main`. It is public. Commit or push only when the user asks.

## Design decisions

- Design docs are the source of truth. Read the relevant one before building a system.
- Record each decision in its doc as soon as the user makes it, with the reason if given.
- Never record a suggestion as a decision. Unanswered questions stay marked OPEN.
- If a new decision contradicts an old one, point it out, then update the old one.

## Task tracking

1. Add requested work to `docs/task.md` before starting. If it is for later, add it to `docs/backlog.md`.
2. Keep status current: TASK, IN_PROGRESS, COMPLETED.
3. Check every acceptance criterion before marking COMPLETED.
4. When `docs/task.md` passes 300 lines, move old completed tasks to `docs/.archive/tasks.md`.

```markdown
### N. Brief description
- **Status**: TASK | IN_PROGRESS | COMPLETED
- **Type**: Bug | Feature | Design
- **Requested**: What the user asked for, in full
- **Acceptance Criteria**: Checkboxes
- **Failures**: What was tried and why it failed (omit if none)
- **Solution**: What changed and how it was verified
```
