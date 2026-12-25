# Completed tasks

Moved from `docs/task.md`.

### 2. Docs in the style of Windborne
- **Status**: COMPLETED
- **Type**: Design
- **Requested**: Look at the style of Windborne and how it structures its `.md` files, and do the same for this project. Add the context from this conversation to one of those files.
- **Acceptance Criteria**:
  - [x] `CLAUDE.md` and `docs/` follow Windborne's structure and rules
  - [x] The conversation's context is in one file
  - [x] The user's decisions are kept apart from Claude's suggestions
- **Solution**: `CLAUDE.md` and seven docs. The conversation is in `prd.md`, "How the idea took shape". Docs were made only for systems that already exist.

### 4. Plan the map
- **Status**: COMPLETED
- **Type**: Design
- **Requested**: "let's move to godot, then plan the map use artifacts"
- **Acceptance Criteria**:
  - [x] The move to Godot is recorded
  - [x] A map of the valley, as an artifact, shows every place the story needs
  - [x] The user agrees the layout, and it is written in `world.md`
- **Solution**: https://claude.ai/artifact/D4Am6PcgxS9DZbFjs9DkfY, with a copy in `docs/map/index.html`. The user had the meadow moved to the left. A script checked slopes on every route, that the ice is the only way across, and the sight lines.

### 5. Style pictures
- **Status**: COMPLETED
- **Type**: Design
- **Requested**: Four style pictures on the same artifact as the map: the lake at sunset, the meadow in fog, the night sky, and Tomas by the fire
- **Acceptance Criteria**:
  - [x] The four pictures are on the map's page
  - [x] The user says what to keep or change (`look.md`)
- **Solution**: Four low-poly pictures. The user asked for a realistic style instead (task 6).

### 6. Try a more realistic art style
- **Status**: COMPLETED
- **Type**: Design
- **Requested**: "can you try a more realistic art style"
- **Acceptance Criteria**:
  - [x] The same four moments are made in a more realistic style
  - [x] They are beside the low-poly pictures on the map's page
  - [x] The user chooses a style (`look.md`)
- **Solution**: Four realistic pictures in `docs/map/look/`, beside the low-poly set on the map's page. The user chose "realistic fully".

### 8. Make Tomas look as good as possible without Unreal
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: "I don't really wanna install unreal, so can you just make tomas look as good as possible without installing unreal?"
- **Acceptance Criteria**:
  - [x] Tomas has human proportions, real skin detail, eyes, a beard and winter clothes, all free, with licences written down
  - [x] He sits by the fire with his splinted leg in the Godot scene, in place of the stand-in
  - [x] He has a skeleton and a face that can be animated later
  - [x] The frame rate stays about where it was: 41 to 45 at 2940x1846, from 45 to 50 before
  - [x] The user says whether he looks right: "tomas looks good"
- **Solution**: A MakeHuman body made in Blender, which runs from a temporary folder and is not installed. `godot/scripts/tomas.gd` makes him breathe, blink and look at the player. His movement was checked only for errors and in still pictures, not watched.
- **Still weak**: The beard and eyebrows look coarse very close up, and the jacket folds sharply at the shoulders.

### 15. Ground trees and match collisions to trunks
- **Status**: COMPLETED
- **Type**: Bug | Feature
- **Requested**: "I want you to work on the trees, I feel like there is a lot lacking there, and they just don't look very good, the collisions are not right, the base is not planted correctly"
- **Acceptance Criteria**:
  - [x] Improve close-up trees and how their bases meet slopes
  - [x] Match collisions to the visible trunks and check walking
- **Solution**: Tree bases follow the terrain triangles. Root flares meet the hillside, and nearby trunks use capsules along the stem. Birches have forked twigs, outward-facing bark and consistent branch shapes across detail levels. Rebuilt the distant large fir with a finer merge grid to keep the trunk intact. Reserved space for hand-placed birches and kept random trunks apart.
- **Checks**: `Godot --headless --path godot --fixed-fps 60 -s scripts/tree_check.gd -- shots` passed 573 trunk probes and 8,112 root tip checks, plus three player capsule approaches and passes and four cross-sections of the simplified fir. The same three straight-line goals in walk_check.gd stalled before and after. The laptop screen was unavailable for close-ups. New views are `shots.sh day wide fir_base birch_base`.

### 18. Right-hand woods and small ferns
- **Status**: COMPLETED
- **Type**: Bug | Feature
- **Requested**: "There are still a bunch of trees that are not right, if you go to the right those trees are not correct, also some of the small ferns do not look correct either"
- **Acceptance Criteria**:
  - [x] Check the woods east of spawn at walking distances and fix broken silhouettes
  - [x] Check small fern geometry and placement on slopes
- **Solution**: Built curved needle sprays from the actual branch positions, and switched hillside silhouettes to solid detailed trees near the player. Young ferns now share two staggered sets of fronds. The fern shader follows the terrain under low fronds. Widened birch clumps after a walk to the right got stuck between two trunks 49 m from spawn.
- **Checks**: `tree_check.gd` ran 195.1 m straight right from spawn and verified 792 trunk probes, 14,544 root tips, 146 hillside replacements and 197 young fern pairs. Inspected mesh projections. Live GPU appearance and frame rate still need review. New views for the laptop are `shots.sh day wide right_base east_base hillside_base`.

### 20. Keep trees consistent at a distance
- **Status**: COMPLETED
- **Type**: Bug
- **Requested**: "this may just be a rendering issue, so fix it, but the trees are not correct until you get up close to them"
- **Acceptance Criteria**:
  - [x] Preserve the crown and trunk through the approach
  - [x] Check the eastward route across rendering and physics boundaries
- **Solution**: Tree rendering now follows the camera separately from the collision grid. `scripts/tree_views.gd` keeps the same crowns and trunks in 3D for at least 100 m. Farther out, `shaders/distant_tree.gdshader` selects a view of the same variant with the same placement, rotation and scale. Rebuild the atlas after model changes with `Godot --headless --path godot -s tools/tree_views.gd`. The fir models in use have automatic mesh simplification off. Birch cutouts keep their coverage through the mip chain. The mature fir uses triplanar bark because its source trunk lacks UVs.
- **Checks**: `tree_check.gd` verified 5,164 nearby model selections, all 32 atlas views at four mip levels, 792 trunk probes, 14,544 root tips and the 195 m eastward walk. The atlas was inspected separately. The laptop display was unavailable for a live visual and frame rate check.

### 22. Put the project on GitHub
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: "first, let's get it on github, i created a repo called fairweather, so commit it all there"
- **Acceptance Criteria**:
  - [x] Everything needed to run both versions is committed and pushed
  - [x] No secrets or private email address in it
- **Solution**: https://github.com/cadenclaussen/fairweather, branch `main`. Godot's cache (`godot/.godot/`) and the test pictures (`godot/shots/`) are left out, because both can be made again.

### 28. Crouch with C
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: "allow the player to crouch by pressing c", then "change it to hold to crouch"
- **Acceptance Criteria**:
  - [x] Holding C crouches, and letting go stands up
  - [x] The view moves down and up smoothly
  - [x] The player is really lower (1.1 m instead of 1.75), and slower (1 m/s, no running)
  - [x] He stays down where there is no room to stand, and stands up once there is
  - [x] The story can still be played through
- **Solution**: `_crouch()` in `godot/scripts/player.gd`. C does nothing in a cutscene. Checked with `scripts/crouch_check.gd` and `scripts/day_one_check.gd`. Only in the Godot game, not the HTML prototype. How it feels to play was not checked.

### 29. Roll with right click
- **Status**: COMPLETED: "ok, crouching and rolling is done"
- **Type**: Feature
- **Requested**: "can you add a right click to roll, and rolling works while crouched as well", then "do some research of how to make a first person roll, look at some other games, it has to make sense and actually seem like a roll"
- **Acceptance Criteria**:
  - [x] Right click rolls, standing or crouched
  - [x] After a roll he is crouched if C is held, and standing if not
  - [x] He stays down if the roll ends where there is no room to stand
  - [x] The story can still be played through
  - [x] The user says it looks like a roll and is not dizzying
- **Failures**:
  - The view turned a full circle: "wayyy too trippy". Players of Mirror's Edge complained of the same.
  - The view only dipped and leaned 8 degrees: "definitely doesn't work". Nothing in it showed a roll.
  - Tipping the horizon for sideways rolls looked wrong in pictures. They now go over one shoulder with a slight lean.
- **Solution**: From DICE's talk on Mirror's Edge: animate what the movement is like from the eyes, not what the head does, and keep the body in view. The hands go down on the ground, the dark of his coat hides the moment he is upside down, then the boots swing over against the sky and the view comes level. Backwards runs the other way round. The camera is `_tumble()` in `godot/scripts/player.gd`; the body is `godot/scripts/roll_body.gd` (parts of Tomas's model, bent in code) and the dark `godot/shaders/tuck.gdshader`. It takes 0.95 s and goes about 4 m (3 m at first; the user asked for "a bit more"). Checked frame by frame in pictures forwards, right and backwards, and with `roll_check.gd`, `crouch_check.gd` and `day_one_check.gd`. How it feels in motion was not checked.
- **Still weak**: Wren has Tomas's hands, trousers and boots, and his jacket in another colour, until Wren has a look of his own. The body is only seen in a roll. There is no sound.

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

### 46. The hare again: the kill, carrying it, cooking it and the fire's warnings
- **Status**: COMPLETED: "the kill scene is pretty good" (user, 2026-12-25)
- **Type**: Bug
- **Requested**: After playing Day 2: "when tomas holds the meal after, it clips through his leg"; "when you pick up wood while lighting a new campfire, the hare dissapears and reappears"; "when you light a flame with only 2 peieces of wood, the warning 'the flame is getting low' is immediately said"; the kill is "too on the middle", with no blood, "not gorey enough, but not completely peaceful"; and the hare can be cooked with the wood still in his hand although the fire is not high enough. The user agreed to Claude's plan, with one change: "its fine if the cut is visible, just dont show any insides, just a red streak", and "make sure the hands are all good, i agere that is 100% the hardest part".
- **Acceptance Criteria**:
  - [x] The kill is shown: he holds the hare down with one hand, the player presses E, the cut is a red streak with no insides, it kicks and goes still, and the blood stays in the frost
  - [x] Both hands look natural in every part of the kill, from the player's eyes
  - [x] With the first branch he hangs the hare on his belt, and it does not come back by itself. By the fire he lays it down, and it stays in sight
  - [x] Cooking needs three branches in the fire and strong flames. Wood in his hands goes on first, and the words say how many are missing
  - [x] Adding wood stops the warning, and it is not said again soon after
  - [x] Tomas's meal touches neither his leg nor his body, seen from several sides
  - [x] Saving works in every new state, and all checks pass
- **Solution**: The kill was rebuilt after the user's second look, and waits for them to play it. `godot/scripts/hand.gd` closes each finger on the handle until it touches. `godot/scripts/kill.gd` puts the knife on the hare first, then the hand on the knife, then an arm with bones of true length from a shoulder below his eyes, and he leans in close. The cut is opened by the blade's own movement, so it only shows where the knife has passed. The blood wells up, runs down through the fur (`fur.gdshader`), and then soaks into the ground between the leaves (`ground.gdshader`) in place of a picture laid on top. Tomas lifts his arm and closes his hand round the stick (`take()` in `tomas.gd`). The warning came from Tomas's line still waiting to be said when wood was added, and is now dropped. Looked at in pictures taken in quick succession, and every check passes.
- **Still weak**: Seen in pictures, not played. No sound, which the kill needs most.
- **Failures**: The user played it and did not like the animation (2026-12-25): the knife is not held properly, the hands look really weird, the arms look too long, the cut appears before he makes it, the blood just appears on the ground, and it looks fake. The arms had been stretched to reach, and the fingers were bent by fixed angles instead of closing on the handle.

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

### 64. Stamina, and hunger on the morning of Day 2
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: From task 63. The rules are in `survival.md`, "The body": faster breathing, then the view sways, then he cannot run until he catches his breath. Hunger makes him tire quicker and get cold faster
- **Acceptance Criteria**:
  - [x] He tires when he runs, and recovers when he walks or stands
  - [x] Worn out he cannot run until he has caught his breath
  - [x] It is seen without a bar, and "Less head movement" calms it
  - [x] The wolves can still be outrun, also by a bad player
  - [x] It is saved, and all checks pass
- **Solution**: He can run about 28 seconds, then walks until he has his breath back. The view heaves from half of it on. On the morning of Day 2 he gets cold and tires faster until he has eaten. `body_check.gd` is new, and `race_check` run, clumsy, fight and back still win. Not played by a person, and there is no sound for it. All 30 checks pass.

### 65. Tomas weakens without a fire
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: From task 63. `survival.md`: he weakens at night without a lit fire, recovers beside one, and if he dies the player starts the day again (user, 2026-12-24)
- **Acceptance Criteria**:
  - [x] He weakens in the cold with no fire, and recovers beside one
  - [x] The player sees and hears it in time
  - [x] If he dies the day starts again
  - [x] A normal player never comes near it, and it is saved
  - [x] All checks pass
- **Solution**: See `survival.md`, "Tomas". In full night without a fire he lasts about 6 and a half minutes and speaks up three times. Checked with `body_check.gd`, looked at in pictures, saved with the game. All 30 checks pass.

### 66. Waking up at the start of Day 1
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: From task 63. `story.md`, Day 1: "Waking up. Hours after the crash. The forest is quiet and golden, with leaves drifting down. Then Wren sees the wreck."
- **Acceptance Criteria**:
  - [x] He wakes on the ground, looks up into the trees, gets up and sees the wreck
  - [x] It is short, and the player then has control
  - [x] It does not play again after loading a save
  - [x] Looked at in pictures, and all checks pass
- **Solution**: `wake()` in `day_one.gd`, about 15 seconds. The first version looked at empty sky and then into the ground: the wreck's node is at height 0 and the ground there at 41 m. Looked at frame by frame. All 30 checks pass.

### 67. The edge of the valley
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: From task 63. `world.md`, "The border": the land stops him, never an invisible wall, with warnings first: louder wind, quick frost, and a line from Wren
- **Acceptance Criteria**:
  - [x] Tried from inside in many directions: nobody gets out of the valley
  - [x] The wind, the cold and Wren warn him before the ridge
  - [x] It does not disturb the story, and all checks pass
- **Solution**: `border.gd`. A script walked the whole map from the wreck: the only gaps were the two river beds, now closed by Wren turning back. 16 directions checked: behind every warning stands a slope too steep to climb. All 30 checks pass.
