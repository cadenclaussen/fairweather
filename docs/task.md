# Tasks

### 1. First playable prototype
- **Status**: IN_PROGRESS (built, waiting for the user to play it)
- **Type**: Feature
- **Requested**: "i like Fairweather, let's make a small playable prototype, let's use html for now. I want it to be a first-person game, create a folder for it in src first"
- **Acceptance Criteria**:
  - [x] Its own folder in `src`
  - [x] Opens in a browser from `index.html`, in first person
  - [x] Five forested mountains with snowy tops, all in one walkable valley
  - [x] Day 1 can be played from the crash to dawn, and on to the first lead of Day 2
  - [x] The cold, the ice, the slopes and the wolves can hurt or kill
  - [ ] User plays it and says what to change (`playtest.md`)
- **Failures**:
  - The camp first stood higher up its mountain, and the way there was too steep to climb. Moved lower.
  - Branches lying downhill were just out of reach. Reach was extended.
  - The radio could not be used until all waiting dialogue had finished. It now can.
- **Solution**: `index.html` and `game.js`, with three.js. A scripted player went from the crash to the camp in headless Chrome, and the map and ending were checked in a separate run. Screenshots were looked at. Not checked: how the mouse feels, the sound, the frame rate and the difficulty.

### 3. Plan the game before building the world
- **Status**: IN_PROGRESS
- **Type**: Design
- **Requested**: "I want to plan this out super super well before we start actually building the world, so let's talk about the game." The game should be special, with something that sets it apart from other games.
- **Acceptance Criteria**:
  - [x] What sets the game apart is decided (`prd.md`, "The heart of the game")
  - [x] The full plot is agreed and written down (`story.md`)
  - [x] The prologue is agreed scene by scene (`story.md`)
  - [x] Each of the five days is agreed scene by scene (`story.md`)
  - [x] The open questions that affect the world are answered (`world.md`)
  - [ ] The user says the plan is ready to build from

### 7. Realistic test in Godot: the wreck at night
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: Make the wreck at night the first Godot test. "everything should be free, yeah that's fine, whatever makes it look as good as possible, sure"
- **Acceptance Criteria**:
  - [x] Every model and texture is free, and its licence allows use in the game and is written down
  - [x] The wreck, Tomas by the fire, snow and stars can be walked around in first person in Godot
  - [x] Tomas has a believable realistic face (task 8)
  - [x] The frame rate on the user's laptop is measured: 45 to 50 frames a second at the laptop's full 2940x1846, with the 3D drawn at about 1600 wide and scaled up. 46 to 52 in a 1600x900 window
  - [ ] The user says whether it looks right
- **Failures**:
  - Full-detail trees: about 100 million triangles and 16 to 22 frames a second. Lighter copies by distance fixed most of it.
  - Poly Haven's night sky photo looked grey. Replaced with a sky made in code.
  - Godot's default physics was far too slow on this ground. Jolt fixed it.
- **Still weak**: the wreck's hull looked too smooth, like a balloon. Rebuilt in task 9.

### 9. Rebuild the crashed helicopter
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: "yeah do the helicopter, tomas looks good", in answer to Claude's proposal to rebuild it with real doors, dents, broken glass and a torn tail
- **Acceptance Criteria**:
  - [x] It reads as a real crashed helicopter: real doors, dents, broken glass and a torn tail end, with a cabin inside
  - [x] It stays yellow or white, with nothing in the red of Ines's scarf
  - [x] Everything is free, with licences written down
  - [x] The player cannot walk through it, and Tomas and the fire still fit beside it
  - [ ] The frame rate stays about where it was (41 to 45 at 2940x1846). Measured with the new forest (task 10) and no other tests running: 42 to 46 near the wreck by day and night, but 38 to 39 in the widest view of it (`heli_side`), which is slightly under
  - [ ] The user says whether it looks right
- **Solution**: A free Huey model, scaled to real size, repainted yellow and wrecked by `godot/tools/helicopter/crash.py`, placed by `godot/scripts/wreck.gd`. The nose is crushed, one door is torn off and one hangs open, the windows are cracked or broken, a rotor blade is bent to the ground and another snapped. The torn tail lies about 40 m uphill, as in Day 1 of `story.md`. Checked in day and night pictures and with `walk_check.gd`.
- **Failures**: Free helicopter models with windows painted black, or with a real rescue service's logos, were passed over.
  - The snapped blade floated a metre above the ground (found by the user). Fixed, and `godot/scripts/float_check.gd` now measures every part of the wreck.
- **Still weak**: The cabin is about 1.5 m high, so the player cannot walk in upright. Crouching (task 28) is not enough: walking straight at it from six sides, the crouched player was stopped at the outside. No medical kit lies by the tail yet.

### 10. Make the Godot forest a golden late-autumn one
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: "I wanted the game to be a beautiful forest, but right now its a icy and frigid climate, to keep the lake frozen. How do we fix this?" The user agreed to Claude's proposal: record late autumn as the decision, then change the Godot forest to match.
- **Acceptance Criteria**:
  - [x] The forest floor is leaves, moss and undergrowth, with no snow, and the peaks stay white
  - [x] Golden trees stand among the firs, near and far
  - [x] The lake is still frozen
  - [x] There is a daytime version of the scene as well as the night
  - [x] Nothing is the bright red of Ines's scarf
  - [x] Everything is free, with licences written down
  - [x] The frame rate is measured: 42 to 50 by day at 2940x1846 in the forest (41 to 45 before)
  - [ ] The user says whether it looks right
- **Failures**:
  - The scanned fern looked like solid sheets. Its cut-out shape is a separate picture that has to be downloaded too.
  - No free birch model was found on Poly Haven, so birches are grown in code (`godot/scripts/birch.gd`).
- **Solution**: Birches, gold larches, ferns, fallen and falling leaves, a leaf and moss floor, snow only on the peaks, cloudy and clear ice, and a golden-afternoon scene. Checked in pictures by day and night. Walking is unchanged (`walk_check.gd`).
- **Still weak**: More than about 170 m from the wreck, firs are simple shapes that look wrong up close. The big firs look thin by day.

### 11. Rock and ground textures bend
- **Status**: IN_PROGRESS
- **Type**: Bug
- **Requested**: "there is this super strange effect where rock is like bending maybe it's lighting or something, there is an example right above the helicopter, but it happens in multiple places with multiple materials"
- **Acceptance Criteria**:
  - [x] The cause is found, and rock, snow, leaves and moss no longer bend or swim, near or far
  - [x] The frame rate stays about where it was
  - [ ] The user says it is gone
- **Solution**: All in `godot/shaders/ground.gdshader`. The size of the rock and snow patterns changed with the distance to the player between 25 and 140 m, so they stretched while walking. Now two fixed sizes fade into each other. Rock and snow are projected onto each face, so steep ground does not smear them. The bumps were mirrored left to right and lit from the wrong side. Checked in still pictures of the slope above the helicopter and the peaks, not while moving. 39 to 53 frames a second in the forest by day, with the user's own copy of the game open.

### 12. Make the leaves on the ground look real
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: "The ground looks a little bit fake, the leaves on the ground, so can you work on that a bit?"
- **Acceptance Criteria**:
  - [x] The leaves on the ground match the birches above them in shape, size and colour
  - [x] Near the player, leaves have real shape and shadow instead of looking printed on
  - [x] Leaves and moss meet leaf by leaf, with no smooth blur between them
  - [x] No visible repeating, and no bending as you walk (task 11): checked in still pictures, not while moving
  - [x] Nothing is the bright red of Ines's scarf
  - [x] The frame rate stays about where it was (old and final version timed a few minutes apart, by day: camp 44 to 42, grove 48 to 46, floor 48 to 47)
  - [ ] The user says whether it looks right
- **Failures**:
  - The first version cost up to 3.5 ms a frame. Nearly all of it was the ground, not the loose leaves. Leaf textures are now read only where leaves show.
- **Solution**: The ground uses Poly Haven's `forest_leaves_03`, tinted gold and brown, laid twice at different angles so it does not repeat, and ending leaf by leaf over the moss (`ground.gdshader`). Loose curled leaves lie on the leafy patches within 60 m of the wreck and are drawn up to 17 m away (`_fallen_leaves()`). Checked in pictures by day and night, and with `walk_check.gd`.
- **Still weak**: Loose leaves cast no shadow of their own. The scene takes about 0.7 s longer to load. The old texture `leaves_forest_ground` is no longer used.

### 13. Rock and snow repeat like tiles
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Bug
- **Requested**: "the issue is that the rocks and snow look really fake cuz its the same texture tiled over and over"
- **Acceptance Criteria**:
  - [x] No visible grid on the peaks, the cliffs by the lake or the slope above the wreck
  - [x] Rock and snow vary across a mountain, and snow meets rock along its cracks
  - [ ] Nothing bends or swims with distance (task 11). Pattern sizes are still fixed, but this was checked only in still pictures, not while moving
  - [ ] The frame rate stays about where it was. Old and new timed in turn, twice, before the last small changes: about 1 ms a frame slower looking at snow or cliffs. In the forest, other programs using the computer made the timings too uneven to compare
  - [ ] The user says whether it looks right
- **Failures**:
  - Snow drifts laid from one direction made slanted streaks on steep faces. They are now laid from each side, like the rock.
  - Too much random patchiness made the snow look like cow spots. Steepness now mostly decides where snow lies.
- **Solution**: All in `godot/shaders/ground.gdshader`. The ground is split into uneven patches that each show a different piece of the scan, and a third, larger size of rock fades in far away. Rock has bands and slow colour changes. Distant snow is shaped by drifts instead of the scan, lies first in the dark cracks, and leaves the steepest faces bare, so the peaks show more rock than before. `shots.sh day wide snow cliff` takes two new views.
- **Still weak**: The peaks themselves are smooth, with sharp little spikes on the ridges. That is the shape of the land, not the texture.

### 14. Make the trees less regular
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: "The tree pattern is too regular, some places like the meadow shouldn't have trees, and some palces you could make a litte bit more packed with trees and make them more dense"
- **Acceptance Criteria**:
  - [x] Trees grow in thick woods, thin woods and glades instead of an even spread
  - [x] The meadow has no trees, with a ragged edge
  - [x] Some places are clearly denser than before
  - [x] The player can still walk the same routes (`walk_check.gd`)
  - [x] The frame rate stays near where it was. Old and new timed in turn, by day: start 35 to 39, grove 38 to 36, forest 43 to 38, slope 44 to 38. After the last change (more detail round the meadow): start 35, grove 43, meadow 73. The user's own copy of the game was open, so expect a few frames either way
  - [ ] The user says whether it looks right
- **Failures**:
  - The first dense version ran at 27 to 36 frames a second. Tree detail now depends on the distance from the player, not from the wreck.
- **Solution**: `_woods()` in `godot/scripts/wreck_night.gd` sets how thick the forest is at each spot, and `OPEN` keeps trees off the meadow, camp, station, mine, cave and avalanche slope, as on the map. Birches often grow in clumps, steep ground has fewer trees, and thick woods mix sizes. `shots.sh day wide meadow meadow_in above` takes three new views. Checked in still pictures by day and night, not while moving.
- **Still weak**: Trees change to simple shapes about 130 m from the player (175 m round the meadow), which may show as a jump while walking.

### 16. Make the meadow look like a real meadow
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: "Can you make the meadow look a lot better, like an actual meadow"
- **Acceptance Criteria**:
  - [x] Standing grass covers the meadow near and far, thinning into the trees, with no leaf-litter floor showing as patches
  - [x] Heights and colours vary, with seed heads, dried stalks and a few late flowers, and nothing bright red
  - [x] It moves in the wind, and bends around the player (compared in pictures)
  - [x] Grass stands on the ground, not above it or on the ice
  - [x] The frame rate in the meadow is measured: 44 from the edge (73 when it was bare), 39 from the middle
  - [ ] The user says whether it looks right
- **Failures**:
  - The first version ran at 17 frames a second: every flower and seed head was sent to the graphics chip, even where none grew.
- **Solution**: `godot/scripts/undergrowth.gd` with `grass.gdshader` and `weeds.gdshader`. Grass is real blades in three layers that thin out with distance. Seed-head grass, cow parsley, thistles, yarrow and pale asters grow in patches. An elk path crosses to the lake, and boulders you cannot walk through lie round the edge, with the middle clear for the helicopter to land.

### 17. Make the ground look real, not like pictures laid on it
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Bug | Feature
- **Requested**: "also the ground just looks super wierd because you jsut took images and put them on the groudn, it doesn't look real at all, and the images don't really fit with what ewe currenyly have, they don't look real"
- **Acceptance Criteria**:
  - [x] No enlarged leaf pictures on far slopes, and no photo tinted green as moss
  - [x] Real grass, low plants and loose leaves stand on the forest floor wherever the player goes, not only by the wreck
  - [x] No grass inside the helicopter or the fire, or on ice, bare rock or snow
  - [x] Plants match the ground colour behind them, by day and night
  - [x] The frame rate is measured by day: start 36, floor 41, grove 40 (start 35, grove 43 in task 14)
  - [ ] The user says whether it looks right
- **Failures**:
  - Earth made only from noise looked like camouflage cloth. It now takes its crumbs and twigs from a soil scan, with our own colours.
- **Solution**: Beyond about 30 m the ground was one leaf photo enlarged 11 times. `ground.gdshader` now uses scans only close up at true size, and plain matching colours further off. `undergrowth.gd` moves squares of grass, bilberry and curled leaves along with the camera, placed by `growth()` in `meadow.gdshaderinc`. It replaces `_fallen_leaves()` and the old scanned tufts, one of which stood in the cabin. Checked in still pictures, not while walking.
- **Still weak**: The grass casts no shadows. Slopes beyond about 60 m have only sparse grass and look smooth. The leaf floor close up is still partly a scan, with real leaves on top.

### 19. Bright flowers in the meadow
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: "why dont you add a couple of brightly colored flowers tothe meadow, not bright red though"
- **Acceptance Criteria**:
  - [x] Two kinds of brightly coloured flower show above the grass, in patches
  - [x] Neither is red or close to it
  - [x] The frame rate stays about where it was: meadow 44 to 41, meadow_in 39 to 37
  - [ ] The user says whether it looks right
- **Failures**:
  - The first yellow flowers looked like cut paper up close. Petals now stand in three rings, shade towards the middle, and catch the light by the way they face.
- **Solution**: Deep blue gentians and golden hawkweed (`_gentian()`, `_hawkweed()` in `godot/scripts/undergrowth.gd`), in patches that stay put when other plants change. Seed heads were made finer too. Checked in pictures by day, from afar and close up.

### 21. See the meadow's flowers from further away
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: "can you make the flowers visible from slightly farther away, so when you are inthe middle of the meadow you can see like 2/3 of the madows flowers"
- **Acceptance Criteria**:
  - [x] From the middle, about two thirds of the flowers are within the distance they are drawn at (counted by 16 m block: 58% within 70 m, 78% within 84 m; they fade between 70 and 92 m)
  - [x] They can be made out in a picture
  - [ ] No visible jump where the simple shape takes over, at 34 m: not seen in still pictures, not checked while walking
  - [x] They cost little: 30.1 ms a frame without the far flowers, 30.5 with, timed in turn six times. The meadow itself is slower than in task 19 (meadow 39, meadow_in 33), and most of that is not the flowers. The fir trees were made fuller at the same time, which is the likely cause but was not timed
  - [ ] The user says whether it looks right
- **Solution**: Gentians, hawkweed, yarrow and asters were only drawn to 30 to 48 m. Beyond 34 m each is now a few triangles (`_far_flower()` in `godot/scripts/undergrowth.gd`). Distances are `FLOWERS_FULL`, `FLOWERS_GONE` and `FLOWERS_SIMPLE` at its top.

### 23. A moving sun
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: The first step of Claude's plan for a playable first evening in Godot: golden afternoon, sunset, then stars, in one scene. The user answered the plan with "first, let's get it on github" (task 22)
- **Acceptance Criteria**:
  - [x] The afternoon turns into sunset, dusk and night in one scene, with no sudden jumps in light
  - [x] The afternoon and the night look as they did (compared with pictures taken before)
  - [x] The sun can wait for the story, as in `survival.md`
  - [x] The frame rate stays where it was: a moving sun adds 0.2 to 0.5 ms a frame. Sunset and dusk are faster than the afternoon, because the sun's shadows are off
  - [ ] The user says whether it looks right
- **Failures**:
  - The land turned black at golden hour and sunset. One sum in the new sky could give an impossible number, which spread into the light on the land.
- **Solution**: `godot/scripts/evening.gd` and one sky, `shaders/sky.gdshader`, in place of the two old ones. The sun sinks into the lowest gap in the ridge, the valley falls into shade first, and the peaks facing the sunset keep a pink light (`last_light.gdshaderinc`). The light across the lake appears after dark. Checked with `evening_check.gd`, `walk_check.gd`, `tree_check.gd` and still pictures of five hours, not watched while playing.
- **Still weak**: The fire is already burning in the afternoon, until the player can light it. Near the wreck the afternoon runs at 24 to 29 frames a second with Godot's editor open, the same as just before this change but lower than earlier tasks measured.

### 24. A moon for the moonlight
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Bug
- **Requested**: "there is moonlight, but no moon, and the sun is not too slow, it's alright"
- **Acceptance Criteria**:
  - [x] A moon stands where the moonlight comes from, and fades in as night falls
  - [x] It can be seen from the wreck and the meadow
  - [ ] The user says whether it looks right
- **Solution**: Drawn in `godot/shaders/sky.gdshader`, at the direction `MOON` in `scripts/evening.gd`, which also turns the light, so the two always match. It is lit from where the sun is below the horizon. It does not move during the night. Checked in still pictures (`shots.sh night wide moon moon_close moon_fire`).

### 25. Make the scene run faster near the wreck
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Bug
- **Requested**: "yes", to Claude's proposal to measure what each part of the scene costs and fix the most expensive ones without changing how the forest looks
- **Acceptance Criteria**:
  - [x] The cost of each part is measured: trees about 11 ms of 35 (half of it their shadows), undergrowth 7, edge smoothing 5 to 7, screen-space shading 3, blurred sun shadows 2
  - [x] The views near the wreck run faster. Best of four, old and new in turn, by day at 1600x900: camp 38.2 to 33.2 ms, grove 32.1 to 27.0, start 27.6 to 26.6. Chrome was using the graphics chip, so single runs varied a lot
  - [x] The forest looks the same in pictures from before and after
  - [x] Walking, tree and evening checks still pass
  - [ ] The user says whether it feels smooth
- **Failures**:
  - Evenly blurred sun shadows saved 2 ms but made the shade by day dark and heavy. Put back.
  - The test window opened full screen on some launches and at 1600x900 on others, so frame rates in earlier tasks may mix the two. `shots.gd` now sets the size and prints it.
- **Solution**: The land, ferns and young birches are drawn in squares, so what is out of sight or out of reach of a shadow is skipped. Trees more than about 50 m away cast their shadow from a lighter copy that is never seen (`_caster()`, `FULL_SHADOW` in `tree_views.gd`). The fire's shadows have an even blur. Triangles near the camp fell from 25.7 to 15.8 million. Edges are smoothed with SMAA instead of MSAA, which saves about 5 ms more. The user left the choice to Claude ("do whatever you think would be best"). Turning the camera a quarter of a pixel at a time, SMAA changed the picture about 8% more a step, with slightly fewer pixels that jump. Distant grass is a little more speckled in still pictures.
- **Still weak**: Not timed in full screen, as the game is played, and the change from full to light shadows was not watched while walking.

### 26. Find Tomas, fetch the medical kit and treat him
- **Status**: IN_PROGRESS (made, waiting for the user to play it)
- **Type**: Feature
- **Requested**: "yes", to Claude's proposal for the first real gameplay in Godot: finding Tomas, fetching the medical kit from the torn tail and treating him, with a simple "press E" to use things. The kit moves from beside Tomas to the tail, as in `story.md`
- **Acceptance Criteria**:
  - [x] Looking at something usable within reach shows what E does, and E does it
  - [x] Tomas can be found and spoken to, and says where the kit is
  - [x] The kit is by the torn tail, can be reached on foot and taken
  - [x] Tomas can only be treated with the kit, and looks treated afterwards
  - [x] The sun waits for this part of the story, as in `survival.md`
  - [x] Played through from start to end by a script, by walking and pressing keys
  - [ ] The user plays it and says what to change
- **Failures**:
  - A larch stood on the way up and trees hid the lake from the tail. `_torn()` in `wreck_night.gd` leaves out the trees in a lane from the tail past the wreck. The rest of the forest did not move.
  - Tomas was just out of reach from where a player naturally stops. Reach went from 2.6 to 3 m.
- **Solution**: `godot/scripts/day_one.gd` (steps, usable things, dialogue) and `scripts/hud.gd` (prompt, subtitles, a goal that fades away). Tomas's jaw moves while he speaks, and his splint appears once he is treated. The sun waits at golden light until then. Taking the kit before finding Tomas also works. `scripts/day_one_check.gd` plays it all by walking and pressing keys, and each moment was looked at in pictures, except the treatment itself.
- **Still weak**: The dialogue is Claude's, except what `story.md` gives. There is no sound. The fire is still burning from the start, and the splint is put on behind a black screen. The jaw moves without matching the words.

### 27. A short cutscene of the lake
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: "have the game pause when he picks up the med kit, a short cutscene (short) where the camera points to the lake, and then the line about the lake, then let the player have control again"
- **Acceptance Criteria**:
  - [x] Taking the kit stops the player, and the view turns to the lake
  - [x] The line about the lake comes once the lake is in view
  - [x] The player gets control back, without the view jumping
  - [x] The lake can be seen from wherever the kit is picked up
  - [ ] The user says whether it looks right
- **Solution**: `_see_lake()` in `godot/scripts/day_one.gd`, about 7 seconds: black strips slide in, the view turns to the lake and closes in a little, Wren speaks, and the view widens again as control comes back. The line "The medical kit." is gone, so that his only words are about the lake. Wind, fire and water keep moving. `day_one_check.gd` checks the turn and the return of control, and pictures from four spots round the kit all show the lake.

### 29. Roll with right click
- **Status**: IN_PROGRESS (third version made, waiting for the user's opinion)
- **Type**: Feature
- **Requested**: "can you add a right click to roll, and rolling works while crouched as well", then "do some research of how to make a first person roll, look at some other games, it has to make sense and actually seem like a roll"
- **Acceptance Criteria**:
  - [x] Right click rolls, standing or crouched
  - [x] After a roll he is crouched if C is held, and standing if not
  - [x] He stays down if the roll ends where there is no room to stand
  - [x] The story can still be played through
  - [ ] The user says it looks like a roll and is not dizzying
- **Failures**:
  - The view turned a full circle: "wayyy too trippy". Players of Mirror's Edge complained of the same.
  - The view only dipped and leaned 8 degrees: "definitely doesn't work". Nothing in it showed a roll.
  - Tipping the horizon for sideways rolls looked wrong in pictures. They now go over one shoulder with a slight lean.
- **Solution**: From DICE's talk on Mirror's Edge: animate what the movement is like from the eyes, not what the head does, and keep the body in view. The hands go down on the ground, the dark of his coat hides the moment he is upside down, then the boots swing over against the sky and the view comes level. Backwards runs the other way round. The camera is `_tumble()` in `godot/scripts/player.gd`; the body is `godot/scripts/roll_body.gd` (parts of Tomas's model, bent in code) and the dark `godot/shaders/tuck.gdshader`. It takes 0.95 s and goes about 4 m (3 m at first; the user asked for "a bit more"). Checked frame by frame in pictures forwards, right and backwards, and with `roll_check.gd`, `crouch_check.gd` and `day_one_check.gd`. How it feels in motion was not checked.
- **Still weak**: Wren has Tomas's hands, trousers and boots, and his jacket in another colour, until Wren has a look of his own. The body is only seen in a roll. There is no sound.

### 30. Gather wood and light the fire, and a better-looking fire
- **Status**: IN_PROGRESS (made, waiting for the user to play it)
- **Type**: Feature
- **Requested**: "perfect, lets do all of the fire stuff, and while we are doing that can we make the fire look a lot better?", to Claude's proposal: a cold ring of stones at the start, gathering fallen branches with E and seeing them in your arms, lighting the fire with five of them so that it catches slowly from smoke to a full fire, and the sun waiting at sunset until it is lit. For now the fire stays lit; feeding it comes with the cold
- **Acceptance Criteria**:
  - [x] There is no fire at the start of Day 1, only a cold ring of stones
  - [x] Once Tomas is treated he asks for a fire, and branches can be picked up under the trees with E
  - [x] The branches carried can be seen in Wren's arms
  - [x] With five branches the fire can be lit. It grows from smoke to small flames to a full fire, and lights the camp
  - [x] The sun waits at sunset until the fire is lit, then night comes
  - [x] The fire looks clearly better: real-looking flames, burning wood, coals, smoke and sparks, no white blob
  - [x] The frame rate by the fire is not clearly worse than before
  - [x] Played through from start to end by the script
  - [ ] The user plays it and says whether it looks right
- **Failures**:
  - Smoke lit by the fire turned into a white ball above it. Its light is now limited in `shaders/smoke.gdshader`.
  - Wren's jacket model tore when his palms turned up, so the carrying arms have sleeves made in code.
  - The user: the hands "look SUPER SUPER WEIRD AND DISGUSTING". The palms were turned up and each finger joint passed its bend on to the next. He now holds the wood from above with the fingers closed round it, in leather gloves.
  - The user: held from above it "still looks super weird and robotic, make the hands carry the branches from under". The wood now lies on his palms and forearms with the fingers curled up round it, the two arms differ, and the load lags when he turns, rocks as he walks and dips when he picks one up.
  - The user: "two of his fingers are together and it still looks a bit unnatural". The thumb stood up against the first finger. It now opens out along the near side of the wood, and each finger bends in its own plane.
  - The user: "some super weird shadow stuff" once the fire is lit. The light began inside the wood and rose through it, so the sticks threw shadows across the whole camp. It now stays above the wood, which casts no shadow from it.
  - Scanned branches were too dark to find among the leaves. The ones to pick up are larger and paler.
- **Solution**: `godot/scripts/fire.gd` is the fire, and `heat` (0 to 1) sets all of it: simulated flames (Unity Labs, CC0), wood that chars and glows, coals, sparks, smoke, and a light that wavers. `scripts/wood.gd` lays 14 branches under the trees 9 to 27 m from the fire and one in the camp, and shows the ones he carries. Lighting it is a short scene of about 10 seconds in `day_one.gd`: he kneels, puts the wood in, it catches, and it grows to a full fire about 8 seconds after he has control back. `day_one_check.gd` plays it all, and `tools/fire_shots.sh` takes pictures. The flames, wood, coals, sparks and smoke cost 0.8 to 1.4 ms a frame (at night, 1.2 and 2.5 m away). The old fire was not timed beside it.
- **Still weak**: Only seen in still pictures, not in motion. No sound. How he lights it is not shown or said. The knife is not used to cut branches, as `story.md` has it. Skipping with N still brings night without a fire. The dialogue is Claude's.

### 31. The cold, and a fire that needs feeding
- **Status**: IN_PROGRESS (made, waiting for the user to play it)
- **Type**: Feature
- **Requested**: "yes", to Claude's proposal: "the cold: visible breath, frost creeping in from the edges of the screen, and the fire warming you and needing more wood. That's what makes the fire matter."
- **Acceptance Criteria**:
  - [x] Wren's breath shows once the air cools, and Tomas's too
  - [x] Frost grows in from the edges of the screen as he gets colder, and melts by the fire
  - [x] The later signs in `survival.md` follow: shaking hands, then pale colours, slow steps and falling health, with a health bar on screen
  - [x] The fire burns down, shrinks and goes out, and can be fed or lit again
  - [x] There is always more wood to find
  - [x] Freezing to death starts Day 1 again
  - [x] A normal playthrough reaches the fire without being hurt by the cold
  - [x] Standing in the fire hurts fast, and Tomas shouts ("standing in the fire should cause you to rapidly take fire, and an excalamtion from tomas", taken to mean damage)
  - [x] Rolling through the fire hurts for a moment ("rolling through the fire should make you take damage for a tick or two")
  - [x] The cost in frame time is measured
  - [ ] The user plays it and says whether it feels right
- **Failures**:
  - The first frost looked like blur with scratches. The crystals are now thicker and catch the light, with less blur behind them.
  - The user: "i dont really like how the frost on the side of the screen looks, everything else is good". The long crossing crystals looked like scratches. It is now a white rime of tiny crystals that stays near the edges and only brightens what is behind it.
  - The user: "it takes a little bit too long to re-heat up". The fire now warms him twice as fast, and from a little further away.
  - The user: "you should not be able to gain health by sitting by the fire, you can only gain health by eating food". Warmth no longer heals him.
  - The user: branches sometimes lie inside rocks. 3 of the 15 did at the start, and about 1 in 15 of those laid later. They are now turned or moved until no part touches a rock (`branch_check.gd`).
  - Tomas's breath was a round ball in front of his face. It now leaves his mouth and spreads unevenly.
- **Solution**: Rules and numbers are in `survival.md`. `godot/scripts/cold.gd` holds warmth and health, `breath.gd` the breath, `shaders/frost.gdshader` the frost, and `fire.gd` burns down its fuel. `cold_check.gd` checks all the rules, `day_one_check.gd` still plays Day 1 through, and starting again after freezing was checked in the real scene. With the first frost and breath a frame took 0.2 to 1.0 ms longer (17 ms at 1600x900 at sunset). The new frost costs no more: at most 0.8 ms.
- **Still weak**: Seen only in still pictures, not in motion. The balance is only tried by scripts. No sound. Night has no end yet, so the fire can only be kept going. Tomas does not weaken without a fire. The dialogue is Claude's.

### 32. The ration bar on Day 1
- **Status**: IN_PROGRESS (made, waiting for the user to play it)
- **Type**: Feature
- **Requested**: The user questioned berries as food, since hunting is planned. Claude proposed no berries, a ration bar on Day 1, snares from Day 2 and the elk on Day 3. The user: "yeah also track elk day 3 by footprints as well". The plan is in `survival.md`; this task is only the ration bar.
- **Acceptance Criteria**:
  - [x] Tomas mentions food some time after the fire is lit, and the bar can be found in the wreck's cabin, by night too
  - [x] Taking it before he mentions it works as well
  - [x] It can only be shared by a burning fire, in a short scene, and the player gets control back
  - [x] It gives back some health, once
  - [x] The hand and the bar look natural in pictures
  - [x] The fire can still be fed at every step after it is lit
  - [x] Day 1 still plays through from start to end by the script
  - [ ] The user plays it and says whether it feels right
- **Failures**:
  - The first hand held the bar on an open palm and looked like a claw. The fingers and thumb now close round it.
- **Solution**: `godot/scripts/ration.gd` makes the bar, the hand and Tomas's half. The scene, about 30 seconds, is `_share()` in `day_one.gd`, with three new steps after `WARM`. `scripts/arms.gd` holds the gloves and sleeves, now shared with the branches. `cold.gd` gives health back from `food`. `day_one_check.gd` plays it all, and `tools/ration_shots.sh` takes a picture every second. The cold, branch, evening, crouch and roll checks still pass.
- **Still weak**: Only seen in still pictures. No sound: the bar does not snap or rustle. Breaking it happens below the view, and Tomas holds his half but is not seen to eat it. The dialogue is Claude's.

### 33. The cut fuel line and the radio call
- **Status**: IN_PROGRESS (made, waiting for the user to play it)
- **Type**: Feature
- **Requested**: "yeah", to Claude's proposal: the cut fuel line and the radio call from `story.md` (Day 1, scenes 7 and 8), with the ration bar moved to after the call.
- **Acceptance Criteria**:
  - [x] After the fire is lit Tomas asks Wren to look for fuel, and a hose cut clean through can be found where the tail tore off
  - [x] The cut looks different from the torn wires round it
  - [x] Tomas is shocked when he is told
  - [x] The radio call plays as in `story.md`: the kind voice, the storm, five days, "Are there any other survivors?", the look at Wren, and "No."
  - [x] The sky waits at dusk until the call is over, and then night falls
  - [x] The ration bar comes after the call
  - [x] The fire can be fed at every step, and the player always gets control back
  - [x] Day 1 still plays through from start to end by the script
  - [ ] The user plays it and says whether it feels right
- **Failures**:
  - The hose first looked like chrome with holes in it: `wreck.gd` paints everything under the wreck like the hull. It is now attached after that.
  - The radio could not be seen among the leaves. It is paler, and the view moves in on it.
- **Solution**: Four new steps in `day_one.gd` between `WARM` and the ration bar. `fuel_line.gd` makes the hose, with a bright flat end and a last drop of fuel, and `hand_radio.gd` the radio, whose lamp follows the voice. Tomas can now change expression (`feel()`) and look at a chosen place (`gaze`). The call takes 58 seconds. `day_one_check.gd` plays it all, and `tools/call_shots.sh` takes the pictures.
- **Still weak**: Only seen in still pictures. No sound: the voice on the radio is only words on screen. The dialogue that `story.md` does not give is Claude's.

### 35. Options for the title, Esc and settings screens
- **Status**: COMPLETED
- **Type**: Design
- **Requested**: "can you work the in the claude code artifact that is for this project, and determine some ideas for title screen + esc screen /setting screen configurations and have a ton of options for me to pick from, all fitting in with the theme, and not necessarily overcomplicating"
- **Acceptance Criteria**:
  - [x] Many options for each of the three screens, drawn on the game's own pictures, on the project's artifact
  - [x] They fit the theme: no bright red, no exact time shown, no story given away
  - [x] The user can mark the ones they like and send them back
  - [x] The user picks, and the picks are recorded in `docs/look.md`
- **Solution**: A "Choose the menus" section on the map page, https://claude.ai/artifact/D4Am6PcgxS9DZbFjs9DkfY#menus, with 12 title screens, 12 Esc screens, 8 settings screens, 6 letterings and a list of settings to include. The copy is `docs/map/index.html` with `docs/map/menus/`. All ideas are Claude's. Checked in headless Chrome at laptop and phone width. The user picked T2, E2, S2 and the Carved lettering, and building them is task 36.

### 34. The light across the lake, and sleeping
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: "yes", to Claude's proposal to finish Day 1: the light blinking across the lake, Tomas saying "Leave it alone", and sleeping, which ends the night (`story.md`, Day 1, scenes 10 and 11).
- **Acceptance Criteria**:
  - [x] The light can be seen from the fire at night, and it blinks (before, it was too small to see and did not blink)
  - [x] In a short scene the view turns to it, Tomas says "Leave it alone", and Wren takes out the photo of Ines
  - [x] After that Wren can sleep by the fire, but only if there is enough wood on it
  - [x] Sleeping ends the night: Day 2 begins on a clear, frozen morning, and the player gets control back
  - [x] The night cannot be slept through before the story of the day is finished
  - [x] Day 1 plays through from start to end by the script
  - [ ] The user plays it and says whether it feels right
- **Failures**: Fades to black never went dark, because the black rectangle had no size: this also affected the earlier scenes. The first light was too faint, and the first blanket was too pale with grass growing through it.
- **Solution**: Made, waiting for the user to play it. New: `beacon.gd`, `blanket.gd`, the photo in `ration.gd`, `_see_light()` and `_sleep()` in `day_one.gd`, `dawn()` in `evening.gd`, and frost in the ground and plant shaders. The fade is fixed in `hud.gd`. The checks for Day 1, the cold, the branches, the evening, crouching and rolling all pass, and the scenes were looked at in still pictures. Day 2 has no story yet.

### 36. Build the title, Esc and settings screens
- **Status**: IN_PROGRESS (made, waiting for the user to play it)
- **Type**: Feature
- **Requested**: The user's picks from task 35: "Title screen: T2 The camp at dusk. Esc screen: E2 Out of focus. Settings screen: S2 Three tabs. Lettering: Carved. Settings to include: Mouse speed, Brightness, Sound, Music, Subtitle size, Picture quality, Less head movement, Change the keys". And: "These settings are good. When the blur happens, just blur what's currently on the screen right now, and the settings should be the same screen with the settings overlay, just without the blur"
- **Acceptance Criteria**:
  - [x] The game opens on the camp at dusk with the fire burning, and New game starts Day 1
  - [x] Esc freezes the game and blurs exactly what is on the screen, at any moment, cutscenes too, and Resume goes on from there
  - [x] Settings opens over the same picture without the blur, from the title and from Esc
  - [x] All eight settings work, and are remembered the next time the game is opened
  - [x] The checks for Day 1, walking, crouching, rolling, the cold and the evening still pass
  - [ ] The user plays it and says whether it feels right
- **Solution**: `godot/scripts/menu.gd`, `settings.gd` and `shaders/blur.gdshader`, with small changes in `player.gd`, `cold.gd`, `hud.gd`, `day_one.gd` and `wreck_night.gd`. Esc stops the scenes, the wind and the fire. Restart the day and Quit to title ask again first, because the day is lost. `menu_check.gd` presses the keys (19 checks pass), the older checks still pass, and pictures of every screen were looked at.
- **Failures**: Stopping only Godot's tree is not enough: timers in the scenes go on. Time is stopped too.
- **Still weak**: Sound and Music are remembered but change nothing, because the game has no sound yet. A slight dark layer lies behind the settings so that they can be read. Less head movement takes out most of the walking sway, the shivering and the lean of a roll, but a roll still tips the view.

### 37. Start Day 1 later in the day
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: "can we start the game a little bit later so that the sleeping actually makaes sense, because i usually finish the story really early before night"
- **Acceptance Criteria**:
  - [x] Day 1 starts later in the afternoon, from the title screen too
  - [x] A quick player who finishes the story does not wait long for night
  - [x] The cold does not hurt a player before the fire is lit
  - [ ] The user plays it and says whether it feels right
- **Solution**: Made, waiting for the user to play it. `AFTERNOON` in `evening.gd` is 0.30 instead of 0, which the title screen uses too, and `resting` hurries the dark by the fire once the ration bar is shared. Breath begins to show a little later, so there is none at the start. Timed with a script that never dawdles: its story ends after 6.4 minutes with the sun at 0.79 (before: 0.54, still daylight), and it can sleep at 7.1 minutes, after the scene with the light. Warmth is 0.83 when the fire is lit. The checks for Day 1, the evening, the cold and the menus pass.

### 38. Sleep only beside a fuelled fire
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: "make sure to only let the player sleep after they have fuled the fire to a certain amount"
- **Acceptance Criteria**:
  - [x] Sleeping is impossible until the fire holds 5 branches
  - [x] The player can see how many are missing
  - [x] One full armful on a dead fire is enough, even after walking to the blanket
  - [ ] The user plays it and says whether it feels right
- **Solution**: The rule existed since task 34, but the prompt said "Sleep" even when it was refused, and an armful of 5 had burned to just under 5 before he reached the blanket. Now the blanket says what is missing, and half a branch is allowed for the walk (`_wood_missing()` in `day_one.gd`). `day_one_check.gd` covers all of it.

### 39. Snow before Wren falls asleep
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: "can you do some allusion to the fact that its going to be snowy in the morning, like right before wren falls asleep, show a little bit of snow falling, and have a line or two about it snowing"
- **Acceptance Criteria**:
  - [x] A little snow can be seen falling before the screen goes dark
  - [x] A line or two about it
  - [x] It has stopped by morning, and Day 1 still plays through
  - [ ] The user plays it and says whether it feels right
- **Failures**: The first flakes were so small and dim that they looked like stars.
- **Solution**: `scripts/snowfall.gd` and `shaders/snowflake.gdshader`, started in `_sleep()` in `day_one.gd` after "...Get some sleep." and removed in the dark. The view rises into the falling snow for the two new lines. `day_one_check.gd` passes and the scene was looked at in still pictures. `world.md` now allows a light dusting before Day 2.

### 40. How far the player can go from the fire on Day 1
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: "on day one, set a reasonable limit for how far the player can travel from the fireplace, something that allows them to travel a little bit to get the med kit and sticks, and have a bit of freedom, but not too much that they get lost. IF they reach the border, tomas should call out something, and there should be a hard way that the player get's brought back or blocked, i'll let you decide that"
- **Acceptance Criteria**:
  - [x] The medical kit and all branches lie well inside the limit
  - [x] Tomas calls out before the limit
  - [x] In every direction the player is brought back, and then has control again
  - [x] Day 1 still plays through
  - [ ] The user plays it and says whether it feels right
- **Solution**: `_stay_near()` and `_turn_back()` in `day_one.gd`. Not a wall, because `world.md` rules those out: Tomas calls at 42 m, and at 54 m Wren turns back by himself and is put where he last stood within 38 m. The new `camp_check.gd` runs away from the fire in 12 directions: he never gets further than 55 m, and control comes back each time. The checks for Day 1, the cold and the menus pass.

### 41. Saving, and Continue on the title (was B2)
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: "the save files do not persist when i close the game and build it again, I have to start a new game every time"
- **Acceptance Criteria**:
  - [x] After closing the game and opening it again, Continue goes on from the same moment
  - [x] Dying still starts the day again (user, 2026-12-24)
  - [x] New game asks before it replaces a saved game
  - [x] The checks never touch the player's own save
  - [ ] The user plays it and says whether it works
- **Solution**: There was no saving at all, only the settings were kept. `scripts/save.gd` saves at each step of the story, every 8 seconds and on Quit to title, but never in the middle of a scene. `tools/save_check.sh` plays, closes, opens the game as a second program and continues. The checks for Day 1, the camp limit and the menus pass.

### 42. Options for the minimap and the expanded map
- **Status**: COMPLETED
- **Type**: Design
- **Requested**: "I want you to do the same kind of planning + options thing on the same artifact for the minimap, with the same styling ideas, and a minimap + expanded map version"
- **Acceptance Criteria**:
  - [x] Many designs on the project's artifact, each drawn both as a minimap over the game and as an expanded map
  - [x] They use the real shape and places of the valley, and fit the theme and the menus already picked
  - [x] The user can mark the ones they like and send them back
  - [x] The user picks, and the picks are recorded in `docs/look.md`
- **Solution**: A "Choose the minimap" section on the map page, https://claude.ai/artifact/D4Am6PcgxS9DZbFjs9DkfY#maps, with 12 designs drawn both ways, 10 things the map can show and 5 choices for how it works. The copy is `docs/map/index.html` with `docs/map/maps/`; `maps/source/draw.sh` draws the maps from the terrain code in the page. All ideas are Claude's. Checked in headless Chrome at laptop and phone width, and the buttons by script. The user picked M4 and B1, and building them is task 43.

### 43. Build the direction strip and the paper map
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: The picks from task 42: minimap M4 Directions only, expanded map B1 Folded paper. It shows the wreck and the fire, places found, the flags once found, north, the next goal, and marks the player puts down. Always there, north always up, the game stops while the big map is open, and he has it from the start. "I like these, but make the map a little bit more accurate, but nothyper-detailed since the idea is that it looks handwritten. Like for example the gorges look really bad, and there isn't water in one half of them"
- **Acceptance Criteria**:
  - [x] The paper map is drawn again from the game's own land and forest, still looks drawn by hand, and both gorges have water all the way
  - [x] The strip and the map show the six things picked, and nothing else
  - [x] The game stops while the map is open, and marks can be put down and taken away
  - [x] Places found and marks are saved
  - [ ] The user plays it and says whether it feels right
- **Failures**: The second drawing had pen strokes and dozens of small drawn peaks. The user: "no i dont like that map, there is one mountain, not a 100 at each spot, redraw that, don't take my handrawn thing so literally". Half of one river had looked empty because it was drawn grey above the mine.
- **Solution**: `scripts/places.gd`, `strip.gd` and `map.gd`, opened with M by `menu.gd`. The land is shaded from the game's own heights and forest (`tools/map_land.gd`, then `docs/map/maps/source/draw.sh paper`). `map_check.gd` passes, and so do the checks for Day 1, the camp limit, the cold, the menus and saving. The pictures were looked at. Later requests, both done: "get rid of the little mountain icons on the map", and "instead of x's, use 8 different markers of differently small colored flags". The lookouts' flags and the far places cannot be found yet, because Day 2 is not built.

### 44. Options for the icon of the current goal
- **Status**: COMPLETED
- **Type**: Design
- **Requested**: "I want a better icon for where the mission currently is poitning you to, gimme 10 options on the artifact"
- **Acceptance Criteria**:
  - [x] 10 icons on the map page, each drawn on the strip and on the paper map
  - [x] None can be taken for the fire, a place, a flag or the lookouts' flags, and none is bright red
  - [x] The user can pick one and send it back
  - [x] The user picks, and the pick is recorded in `docs/look.md`
- **Solution**: A "Choose the goal icon" section on the map page, https://claude.ai/artifact/D4Am6PcgxS9DZbFjs9DkfY#goal, with 10 icons in 4 colours (`docs/map/maps/goal.js`). All ideas are Claude's. Checked in headless Chrome. The user picked G1 and asked for it in the game: `Places.diamond()`, drawn by `strip.gd` and `map.gd`. `map_check.gd` and `day_one_check.gd` pass, and the pictures were looked at.

### 45. The morning of Day 2: the snare and the hare
- **Status**: IN_PROGRESS
- **Type**: Feature
- **Requested**: "begin on the snare and hare", after hearing the plot of Day 2. Beats 1 and 2 of Day 2 in `story.md`: Tomas teaches Wren to set a snare, he catches a hare, finishes it with his knife, and they eat. Beat 3, leaving for the lake, is not part of this task.
- **Acceptance Criteria**:
  - [x] Tomas teaches it in the story, and the player always knows what to do next, also on the strip and the map
  - [x] Hare tracks can be seen in the frost and followed to where the snare goes
  - [x] The player sets the snare, comes back later, and it has always caught a hare (`survival.md`)
  - [x] He finishes it with his knife. It is not bloody (changed by the user in task 46)
  - [x] It is cooked on a burning fire and shared, and gives back health, once
  - [x] Hands, hare and snare look right in pictures
  - [x] Saving, Continue and dying on Day 2 work at every new step
  - [x] A check plays it all without a window, and the older checks still pass
- **Solution**: Made, waiting for the user to play it. Eight new steps after `MORNING`, played by `godot/scripts/day_two.gd`. The hare is a free rigged rabbit, given longer ears with black tips, longer legs and greyer fur. The tracks are prints in the frost. `day_two_check.gd` walks through the whole morning from the sleep scene on, and saves and loads at every step. The checks for Day 1, the camp, the cold, the evening, the menus, the map, saving, branches, crouching and rolling pass. The tracks, the snare and the hare add nothing that could be measured to the time a frame takes.
- **Failures**: The wire was a coil floating beside the tail, and was only there on Day 2, which made no sense (user). It is now copper inside one of the wreck's own torn cables (`split_cable.gd`), beside the fuel hose from Day 1 on. The empty cover stays when he takes it.
- **Still weak**: Only seen in still pictures, not in motion. No sound. The dialogue is Claude's. Tomas's meat hardly shows behind his knee. The first snare is the only one that can be set.

### 46. The hare again: the kill, carrying it, cooking it and the fire's warnings
- **Status**: IN_PROGRESS
- **Type**: Bug
- **Requested**: After playing Day 2: "when tomas holds the meal after, it clips through his leg"; "when you pick up wood while lighting a new campfire, the hare dissapears and reappears"; "when you light a flame with only 2 peieces of wood, the warning 'the flame is getting low' is immediately said"; the kill is "too on the middle", with no blood, "not gorey enough, but not completely peaceful"; and the hare can be cooked with the wood still in his hand although the fire is not high enough. The user agreed to Claude's plan, with one change: "its fine if the cut is visible, just dont show any insides, just a red streak", and "make sure the hands are all good, i agere that is 100% the hardest part".
- **Acceptance Criteria**:
  - [ ] The kill is shown: he holds the hare down with one hand, the player presses E, the cut is a red streak with no insides, it kicks and goes still, and the blood stays in the frost
  - [ ] Both hands look natural in every part of the kill, from the player's eyes
  - [x] With the first branch he hangs the hare on his belt, and it does not come back by itself. By the fire he lays it down, and it stays in sight
  - [x] Cooking needs three branches in the fire and strong flames. Wood in his hands goes on first, and the words say how many are missing
  - [x] Adding wood stops the warning, and it is not said again soon after
  - [x] Tomas's meal touches neither his leg nor his body, seen from several sides
  - [x] Saving works in every new state, and all checks pass
- **Solution**: The kill was rebuilt after the user's second look, and waits for them to play it. `godot/scripts/hand.gd` closes each finger on the handle until it touches. `godot/scripts/kill.gd` puts the knife on the hare first, then the hand on the knife, then an arm with bones of true length from a shoulder below his eyes, and he leans in close. The cut is opened by the blade's own movement, so it only shows where the knife has passed. The blood wells up, runs down through the fur (`fur.gdshader`), and then soaks into the ground between the leaves (`ground.gdshader`) in place of a picture laid on top. Tomas lifts his arm and closes his hand round the stick (`take()` in `tomas.gd`). The warning came from Tomas's line still waiting to be said when wood was added, and is now dropped. Looked at in pictures taken in quick succession, and every check passes.
- **Still weak**: Seen in pictures, not played. No sound, which the kill needs most.
- **Failures**: The user played it and did not like the animation (2026-12-25): the knife is not held properly, the hands look really weird, the arms look too long, the cut appears before he makes it, the blood just appears on the ground, and it looks fake. The arms had been stretched to reach, and the fingers were bent by fixed angles instead of closing on the handle.

### 47. Tomas's boots and jacket
- **Status**: IN_PROGRESS
- **Type**: Bug
- **Requested**: "tomas looks kinda weird, his boot clips through his pants, and something is off with his jacket"
- **Acceptance Criteria**:
  - [x] No boot shows through his trousers, or trousers through a boot, in any pose he takes
  - [x] His jacket looks right from every side the player can see, in every pose
  - [x] All checks pass
- **Solution**: Made, waiting for the user to see it. The boots reached almost to his knees inside the trousers: `godot/tools/tomas/clothes.gd` cuts off what is hidden and draws the bandages in to the leg. The jacket model had large flat faces with sharp corners, and neighbouring points followed different bones: the faces are split and rounded, the pockets lie flat, and the cloth moves together. A badge with lettering on the chest and dark stains that looked like camouflage are gone. Looked at from all sides, sitting and eating, and in the game, and every check passes.

### 48. Sound for Day 1 and Day 2
- **Status**: IN_PROGRESS (made, waiting for the user to hear it)
- **Type**: Feature
- **Requested**: "the kill scene is pretty good. sounds good, continue with sound and in fact add it for both day 1 and dday 2, leave the dialgoue sound out for now, we will worry about that later."
- **Acceptance Criteria**:
  - [x] The places sound alive: wind, forest and lake, changing from afternoon to night to frosty morning
  - [x] The fire is heard from where it burns, and follows how strongly it burns
  - [x] Steps, crouching and rolling are heard, and fit the ground
  - [x] Everything the player does with E on both days has a sound, and the kill has its own
  - [x] No voices: dialogue stays silent for now
  - [x] The volume setting works, and the sound stops with the pause
  - [x] Every sound is free, with its licence in `CREDITS.md`
  - [x] All checks pass
- **Solution**: `godot/scripts/sound.gd` plays everything, and `godot/tools/sound/make.py` makes its 88 files from fourteen free recordings (links in `CREDITS.md`) and noise made in code. `docs/sound.md` says what is heard when. Checked with `sound_check.gd`, new tests in both days' checks, and by measuring the game's own mix.
- **Still weak**: Claude cannot hear. Levels, lengths and pitches were measured, but whether it sounds right is for the user to say. Made without a recording, so the likeliest to sound artificial: the knife, the cut, the cloth, the wire, the wind and the owl.
- **Failures**: Freesound, OpenGameArt, Kenney and BigSoundBank do not allow AI programs, so nothing was taken from them. The free owl recording had only beak-clacking.

### 49. A squishing sound while running and on branches
- **Status**: IN_PROGRESS (fixed, waiting for the user to hear it)
- **Type**: Bug
- **Requested**: "there is a raelly weird squishing sound while running or stepping on a branch"
- **Acceptance Criteria**:
  - [x] Steps in leaves, on frost and on earth sound dry, walking and running
  - [x] Branches sound like dry wood
  - [ ] The user no longer hears squishing
- **Failures**: The steps, twigs, branches and the fire's crackle used a recording called "bones breaking", which is a wet crunch. Each step also swelled twice, softly, with a low note falling in pitch under it.
- **Solution**: In `tools/sound/make.py` the steps are now cut from real recordings of walking through leaves and sticks. Each starts at once and dies away. Twigs, branches and wood come from a snapped twig and a knocked wooden pole. The wet recording is gone everywhere.

### 50. The fire, the copper, the snare, the cut and the drops sound weird
- **Status**: IN_PROGRESS (changed, waiting for the user to hear it)
- **Type**: Bug
- **Requested**: "there is a short almost radio noise, i dont know where it is coming from, maybe the fire? in fact, the fire generally sounds wierd"; "copper sounds wierd"; "setting up the snare sounds wierd"; "the sound of the cut is wierd"; "the blood dropping is wierd"
- **Acceptance Criteria**:
  - [x] The short radio noise is found and gone
  - [x] The fire is a real recording of a fire
  - [x] The copper wire, setting the snare and the cut come from real recordings
  - [x] No strange drops
  - [ ] The user says they sound right
- **Failures**: The radio noise was most likely the fire's "pop", 0.16 seconds of noise every 4 to 14 seconds. The flames, the sizzle, the copper, the cut and the drops were made in code from noise and tones. A first new wire, from a cord pulled through a hole, had a rising tone and was replaced before the user heard it.
- **Solution**: In `tools/sound/make.py` the fire, its catching, flaring up and the cooking are now two real camp fires, with the recordings' hiss turned down between the pops. The copper is real thin metal ticking over a faint real rub, the snare rustling leaves and that wire, the knife and the cut real leather. The drops are gone.

### 51. Quieter, softer footsteps
- **Status**: IN_PROGRESS (made, waiting for the user to hear it)
- **Type**: Feature
- **Requested**: "can you make the footsteps sounds a lot more lowk, i dont like what you have here, just make them quiter andl ike the snow/grass sounds"
- **Acceptance Criteria**:
  - [x] Much quieter, walking and running
  - [x] Soft, like grass on Day 1 and thin snow on the frosty morning, with no crackling sticks
  - [ ] The user likes them
- **Solution**: `footfall()` in `tools/sound/make.py` uses only the recording of leaves, without the bright part and with single crackles held back. The loudness is in `TAKES` in `scripts/sound.gd`.
- **Failures**: On the bare earth by the fire, a low thump under each step "sounds like someone is banging on a door" (user, 2026-12-25). The thump is gone.
  - "honestly the footsteps sounds are just horrible, can you please just make them simpler and better" (user, 2026-12-25): steps built from filtered and layered pieces are gone. Now `footsteps()` only cuts single steps out of a real walk on grass (all of Day 1) and in snow (the morning of Day 2).

### 52. Day 2, first half: the lake and the camp
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: "I want you to begin working on the next section of the plot, talk to me first, then plan it". Beats 3 to 8 of Day 2 in `story.md`, from leaving to the binoculars.
- **Acceptance Criteria**:
  - [x] The user agrees to the plan, and to Claude's three fixes to the plot: the men cross at dawn and are hidden in the meadow when Wren leaves, Tomas hides every sign of Wren, and the cave cannot be reached before Day 4
  - [x] White and clear ice can be told apart, and clear ice breaks as `survival.md` says
  - [x] The camp can be explored in any order, and is quiet
  - [x] It ends with the two men seen through the binoculars
  - [x] Dying after leaving goes back to when he left
  - [x] Saving works at every new step, and all checks pass
- **Failures**: No way over the white ice existed at first: it was left to chance. Two ways are now always white. The tent could not be seen from the ice until it stood on the brow, and trees hid one of the men.
- **Solution**: `crossing.gd`, `lake.gd`, `camp.gd` and `men.gd` (see `CLAUDE.md`). Checked with `crossing_check.gd` (all four parts), every older check, and pictures of each place and scene. 61 to 149 pictures a second in the new places, 42 by the wreck. Not judged yet by the user: how it plays, and the new sounds, which Claude cannot hear.

### 53. Fighting with the knife
- **Status**: IN_PROGRESS (made, waiting for the user to try it)
- **Type**: Feature
- **Requested**: "you will also have to create the animations for knife fighting, which will become important later, so you should do that first before you do any of the second part. left click is to slash the knife, think about how to make combat interesting without it being the whole focus, and come to me with a plan before you begin"
- **Acceptance Criteria**:
  - [x] The user agrees to the plan (`survival.md`, "Fighting")
  - [x] Left click slashes, and the key can be changed in the settings
  - [x] The animations are looked at in motion, not only in single pictures
  - [ ] The user tries it and says whether it feels right
- **Solution**: `knife.gd`, `foe.gd` and the practice scene (see `CLAUDE.md`). Checked with `knife_check.gd`, and every move filmed frame by frame.

### 54. Day 2, second half: the race back, the wolves and Tomas
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: The rest of Day 2 in `story.md`, beats 9 to 11, split off from task 52 with the user's agreement. "a real fight is fine as well, but if you reach the fire, then the wolves run off". Then: "the wolves are next right, can you build that?", and "yes" to the plan below (2026-12-24).
- **Acceptance Criteria**:
  - [x] After the binoculars the men walk back along the flags. If they see Wren there is a shot, and he starts again at the camp
  - [x] He crosses the clear ice as the light goes: no running, and he has to keep moving
  - [x] Between the shore and the fire: a howl close by, eyes between the trees, then two wolves. One holds his eyes while the other circles
  - [x] He can fight or back away to the fire. Running with his back turned brings them in sooner. Three good cuts drive one off, and it limps away. At the firelight the rest run
  - [x] The wolves look real up close: stalking, growling, lunging, biting, limping. They go round trees
  - [x] Tomas is bruised but alive and the fire nearly out. Wren feeds it, they talk, he holds up the scarf, and Day 2 ends
  - [x] Losing to the wolves goes back to the shore just before the howl. Losing to the ice or the men goes back to the camp
  - [x] It can be saved and continued, and all checks pass
- **Failures**: The first free wolf looked like a cartoon up close (round blue eyes, human teeth), so another was used. In the first pictures the fight was too dark to read, the bruises were painted inside the eyelids, and the scarf hid Tomas's face.
- **Solution**: `scripts/race.gd`, with `wolf.gd`, `foe.gd`, `men.gd`, `lake.gd`, `tomas.gd`, `show_scarf.gd` and `save.gd`. The wolf is "Fully Rigged IK/FK Wolf" by stephenmmichie (CC-BY 4.0), with fur, face and most moves made in code. Played by the new `race_check.gd` in seven parts, and looked at in pictures (`tools/race_shots.sh`). Two wolves close by cost about 4 pictures a second (44 to 40). Not yet played by the user, and Claude cannot hear the new sounds.

### 60. The wolves are too hard, and their eyes too creepy
- **Status**: COMPLETED
- **Type**: Bug
- **Requested**: "the wolves are way too hard, they track you down, outrun you, and are literally unkillable. their eyes are also a little bit too creepy, not the vibe i was going for, so let's fix that" (2026-12-24)
- **Acceptance Criteria**:
  - [x] They can be killed, also by someone who plays badly
  - [x] He can outrun them, and they give up
  - [x] Their eyes look like a wolf's and do not glow
  - [x] The checks for the knife and the end of Day 2 pass
- **Solution**: `foe.gd`, `knife.gd`, `wolf.gd`, `race.gd`. A cut only counted in full for about a quarter of a second in the lunge, and they growled out of the knife's reach. Now every cut that lands counts, three kill, and the second wolf runs when the first dies. They run 3.7 metres a second at most and he runs 4.2. A new part of `race_check.gd`, `clumsy`, turns slowly and clicks at random: it won four times out of four with 70 to 90% health left. Not yet played by the user.

### 61. The wolves move weirdly from side to side
- **Status**: COMPLETED
- **Type**: Bug
- **Requested**: "also the way that the wolves move side to side is really really weird" (2026-12-24)
- **Acceptance Criteria**:
  - [x] They walk the way their body points, and only the head watches him
  - [x] They do not keep changing direction
  - [x] The checks for the knife and the wolves pass
- **Solution**: In `foe.gd` the body kept pointing at him while it slid sideways, and could change direction from one moment to the next. Now it steers like an animal: it turns first and walks forwards, and keeps its way round for at least 3.5 seconds. `knife_check.gd` measures it: 1641 steps in 20 seconds, none sideways, 3 turns. Looked at with `tools/race_shots.sh circle`.

### 62. A shorter trek across the lake
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: "i feel like the trek across the ice takes really really long, both ways, and we have to do it multiple times." Then, to Claude's ideas: "ok yeah lets do 1, 2, and 3, and use r to slide on ice, you are going to have to make an animation for that, and introduce the key somewhere that makes sense" (2026-12-24). 1: the walk through the woods is skipped with a fade. 2: he slides on white ice. 3: no crossing is played twice, each has one new thing (Days 3 and 4, in the plan only)
- **Acceptance Criteria**:
  - [x] After leaving Tomas he is at the edge of the ice, and after the binoculars at the edge on the camp's side
  - [x] R slides on the ice, much faster than running, and never carries him onto thin ice
  - [x] What is seen of him while he slides is animated, and looks right up close
  - [x] The key is explained the first time he stands on the ice, and is in the settings
  - [x] Both crossings of Day 2 are measured before and after
  - [x] `story.md` says what each crossing on Days 3 and 4 is for
  - [x] Saving works, and all checks pass
- **Solution**: `to_ice()` in `crossing.gd` fades to the edge of the ice both ways. `_slide()` in `player.gd` is the slide: up to 9 m a second, and he stops by himself before thin ice and the shore, so thin ice is always walked (11 tries straight at it, no strain). `scripts/slide_body.gd` is what he sees: arms out for balance and legs that push in turn. The scrape is made from the snow recording. Measured by the scripted player: there 273 s to 132 s, back 322 s to 195 s. The thin stretch on the way back was also halved (114 to 56 m). All checks pass, also saving. Not judged by a person yet: how it feels and sounds.

### 52. Saving seems not to work
- **Status**: IN_PROGRESS (made, waiting for the user to try it)
- **Type**: Bug
- **Requested**: "also the saving is not working properly, it should auto-save but it isn't, i have to restart the day every time i restart my game, not just restart from the very last thing or the auto-saving every 8 seconds or right after dialogue also aren't working"
- **Acceptance Criteria**:
  - [x] Found out why, on a copy of the user's own save
  - [x] It also saves after dialogue, when the game is paused and when the window is closed
  - [x] The player sees that the game has been saved, and where Continue goes on
  - [x] The end of the story so far says so
  - [ ] The user can go on from where they were
- **Solution**: Nothing was being lost: the user's save was right (Day 2, after the meal), the game saved every 8 seconds, and Continue came back to the right place from 22 of the 23 steps (all but the very first). But that save is past the last thing built, so Continue led to a place with nothing to do and no goal. Now the goal there says so, the title says where Continue goes on and when it was saved, "Saved" shows after each step or conversation, and it also saves on pause and when the window is closed. Checked with `tools/save_check.sh`.
- **Still weak**: The editor's Stop button ends the game at once, so up to 8 seconds are lost. A scene that is left halfway starts again from its beginning.

### 55. Picking up the scarf looks wrong
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Bug
- **Requested**: "the animation whree he picks up the scarf is not correct"
- **Acceptance Criteria**:
  - [x] He is seen moving the crate, reaching down, closing his hand on the scarf and lifting it
  - [x] The scarf hangs from his hand like cloth, and he looks at it
  - [x] Looked at frame by frame, and `crossing_check.gd` passes
  - [ ] The user says it is right
- **Failures**: The first version went dark instead of showing him reach for it, the crate never moved, the scarf was two stiff strips that did not touch his hand, and he looked at the trees.
- **Solution**: One movement without a cut: he tips the crate back, closes his hand on the scarf, draws it out, lifts it and lays it over his other hand (`take_scarf.gd`). The scarf is moving cloth (`scarf.gd`). Filmed three times a second from start to end, and checked with `crossing_check.gd`.

### 56. The knife from the hare onwards
- **Status**: IN_PROGRESS (made, the user is testing it in the game)
- **Type**: Feature
- **Requested**: "also can you implement knife swings after you are reminded that you have a knife to kill the rabbit, so from then on you can left-click to use the knife"
- **Acceptance Criteria**:
  - [x] Left click does nothing before the hare is killed, and draws and slashes the knife from then on, also after loading a save
  - [x] The game says once which button it is
  - [x] It does not clash with the hare or the branches he carries, a roll, the scenes, the map or the menu
  - [x] All checks pass
- **Solution**: `_slash()` in `day_one.gd`, `stow()` in `knife.gd` and the hint in `places.gd`. Checked with `day_two_check.gd -- knife` (new) and the Day 1, Day 2, camp, menu, map, saves and knife checks.

### 57. The knife's swing back
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Bug
- **Requested**: "i like the forward swing, but not the one going back"
- **Acceptance Criteria**:
  - [x] The forward swing is unchanged
  - [x] The swing going back is replaced, looked at frame by frame, and `knife_check.gd` passes
  - [ ] The user likes it
- **Solution**: Every slash is now the forward one (`SLASH` in `knife.gd`), and the hand comes back low, out of view. Filmed with `tools/knife_shots.sh slash`; `knife_check.gd` and `day_two_check.gd -- knife` pass.

### 58. The men seen through the binoculars
- **Status**: IN_PROGRESS (made, waiting for the user's opinion)
- **Type**: Bug
- **Requested**: "I really really really don't like the cutscene where he looks through the binoculars. The hands look horrible, the boot collisions are bad, the person isn't actaully holding the rifle, I MEAN THE HANDS WTH. LOCK IN. FIX THIS."
- **Acceptance Criteria**:
  - [x] Each man's hands look like hands, up close and from several sides, and at every moment of the scene
  - [x] The rifle is held: one hand round the grip, the other under the fore-end, the stock at the shoulder or under the arm
  - [x] Boots stand on the ground: not in it, not above it, not through each other or the trousers, and not sliding
  - [x] The whole scene is filmed and looked at, and `crossing_check.gd` passes
  - [ ] The user likes it
- **Failures**: The first version was only looked at from far away. The palms faced outwards, because the arm code was written for Wren, who faces the other way. The rifles were not held, the soles were 2.7 cm in the ground, and the boot tops came through the trousers.
- **Solution**: `men.gd` written again. Gloved hands closed round the rifles, boots set on the ground with bent knees, and the second man crouches with a hand on Tomas's shoulder while Tomas looks at him. Claude also added collars over their noses, so that they do not have Tomas's face. The view is a little higher, closer and to the side, so nothing is in line with them. Looked at up close from several sides and in the scene; the crossing, Day 2, knife and roll checks pass.

### 59. Snow steps a little too crunchy
- **Status**: IN_PROGRESS
- **Type**: Bug
- **Requested**: "ok the sound is not too bad for the snow, its just a little bit too crunchy for me"
- **Acceptance Criteria**:
  - [x] The same snow steps, with less crunch; the grass steps stay as they are
  - [x] `sound_check.gd` passes
  - [ ] The user likes it
- **Solution**: `even()` in `tools/sound/make.py` turns down the sharp grains inside each step, and the highest notes are softened. Measured: about a quarter less jumpy, and a fifth of the sound above 2.5 kHz that there was.
