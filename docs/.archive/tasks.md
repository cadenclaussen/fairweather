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

### 70. A warm fur from the bear
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: "if you kill a bear, you get warm fur, which makes you lose heat 1/2 as fast"
- **Acceptance Criteria**:
  - [x] Once the bear is dead, he can take its fur
  - [x] With it he loses heat half as fast, everywhere he loses heat
  - [x] He can see that he has it
  - [x] The saved game remembers it, and starting the day again or a new game does not keep it wrongly
  - [x] Checks pass, and the docs are current
- **Solution**: E at the dead bear takes the fur (`wildlife.gd`). `coat` in `cold.gd` is 0.5 with it: in the check he loses 0.031 of his warmth where it was 0.061. `pelt.gd` and `pelt.gdshader` grow the fur on his sleeves, and the bear lies there without it. Saved with the dead bear.

### 72. Six days, with Day 5 for exploring
- **Status**: COMPLETED
- **Type**: Design
- **Requested** (2026-12-25): "I wanna make a major change to the story. The player doesn't really have many opportunities to go out and actually explore. So I want to make the rescue in 6 days, move the whole rescue scene to the 6th day, and have the 5th day be purely for exploration, where ines and tomas stay at the camp, and the character has a day for exploration, which they can end at any time by some medium like chatting with ines and tomas, or eventually choosing to go to sleep."
- **Acceptance Criteria**:
  - [x] Every design doc says six days, and the rescue is on Day 6
  - [x] Day 5 is in `story.md`, with what is still open marked OPEN
  - [x] What is already in the game says six days (the radio on Day 1)
- **Solution**: `story.md`, `prd.md`, `world.md`, `survival.md` and `backlog.md`. The radio on Day 1 says six days. The HTML prototype still says five. Days 3 to 6 are not built yet

### 73. Three bear dens, and a fur from each
- **Status**: COMPLETED
- **Type**: Feature
- **Requested** (2026-12-25): "Can you point out to me where the bear den is on the map, and I want to add 2 more across the map in locations that make sense. Each bear fur you pick up gives you reduction to the influence of cold. Can you give me the times on when all of the things happen in relation to cold?"
- **Acceptance Criteria**:
  - [x] Three dens with a bear at each, far apart and off the story's paths
  - [x] Each fur makes the cold weaker, and the saved game remembers which bears are dead (older saves still load)
  - [x] The user is shown where they are, and told the times
- **Solution**: `SITES` in `den.gd`, `dead` and `furs` in `wildlife.gd`. Heat is lost at 1/2, 1/3 and 1/4 the speed. The times are in `survival.md`

### 75. Morning among the hours that N goes through
- **Status**: COMPLETED
- **Type**: Feature
- **Requested** (2026-12-26): "when you press n to cycle through the times of day, can you make it morning + all the ones that are currently there"
- **Acceptance Criteria**:
  - [x] N goes from night to morning, then to the afternoon and through the others as before
  - [x] It does not disturb the hour the story waits for, or the saved game
- **Solution**: `skip()` in `evening.gd`, the frosty morning of Day 2. Checked with `evening_check.gd` and `save_check.sh`

### 76. The bear's day
- **Status**: COMPLETED
- **Type**: Feature
- **Requested** (2026-12-26): asked how the bear wanders, and of Claude's suggestion (asleep in the den at night with its nose showing, out at dawn, walks of 40 to 60 m along fixed trails by day, met away from the den, or sneaked past while it sleeps): "yes, build all of that". And: "also make sure the bear doesn't do any wierd stuff like wandering off a cliff, or walking up hills that it shouldn't be able to, keep it's paths and movement while chasing and moving around the player reasonable"
- **Acceptance Criteria**:
  - [x] At night it sleeps in its den and its nose shows
  - [x] It comes out at dawn, and goes in when it gets dark
  - [x] By day it walks fixed trails of 40 to 60 m, and he can meet it there
  - [x] He can sneak past while it sleeps, and noise wakes it
  - [x] Whatever it does, it never goes over a cliff or up a slope too steep for a bear, nor through trees and rocks
  - [x] If it cannot reach him it gives up
  - [x] The checks pass, and the fight is as hard as before
- **Solution**: `bear.gd` ("its day", "in its den", `_can_walk()`), and the trails in `den.gd`. Checked with the new `bear_day_check.gd`: six minutes by day at each den (never steeper than 40 degrees, never in a trunk), a night and a morning at each, 42 chases round the dens (at most 38 degrees). `bear_check`, `wild_check` and `save_check.sh` pass

### 78. The valley under fresh snow
- **Status**: COMPLETED
- **Type**: Feature
- **Requested** (2026-12-26): "sure", to Claude's suggestion that Day 5 needs the whole valley under fresh snow, with footprints and gold leaves showing through, and that it is built first because every place sits in it. Also a way to start Day 5 by itself
- **Acceptance Criteria**:
  - [x] Ground, trees, rocks, wreck and lake carry snow, near and far, and look like one snowfall
  - [x] Gold leaves show through
  - [x] Wren leaves footprints
  - [x] It can be started by itself, and Days 1 and 2 look as before
  - [x] The frame rate is no worse than before
  - [x] The snow is a real layer, and buries what is low (user, 2026-12-26)
  - [x] The paper map works in the test version (user, 2026-12-26)
  - [x] The user looks at it and says whether it is right ("The snow is good", 2026-12-26)
- **Failures**: The first snow only coloured the ground. The user (2026-12-26): "the snow needs to be clearly at a higher level, the plants in the beginning are still there, so its clear that the snow is just aesthetic"
- **Solution**: One switch, `white` (a shader global set by `wreck_night.gd`), which every material reads (`shaders/white.gdshaderinc`). `scripts/tracks.gd` keeps every footprint. `scenes/open_day.tscn` starts it, with P to go from place to place. Checked with the new `snow_check.gd`, and with the checks of Days 1 and 2. The frame rate is within 2 ms of before

### 79. Models of the trapper's cabin and the lookout tower
- **Status**: COMPLETED
- **Type**: Feature
- **Requested** (2026-12-26): both picked from the list for Day 5 (`exploring.md`, plans 1 and 2). Pictures of the models first, and only after a yes are they animated. "put the axe in the trapper's cabin". Nothing that clips, floats or looks like basic AI artwork
- **Acceptance Criteria**:
  - [x] Both stand on the real ground, with nothing floating
  - [x] Scanned materials, listed in `CREDITS.md`, and snow on them
  - [x] He can walk into the cabin
  - [x] The user walked round them. Only three things to change (task 80), and "the waterfall is good" (2026-12-26)
- **Failures**: The sun shone through the cabin's roof onto its back wall. The cause was the sun's soft shadows (`light_angular_distance`), which let light through when trees far away stand before it too. Near the cabin they are now sharp (`built.gd`)
- **Solution**: `scripts/timber.gd` builds logs, boards, cloth, hides and snow, `cabin.gd` and `tower.gd` use it, and `built.gd` puts them in the valley. The door, the stove, the axe and the ladder do nothing yet. The waterfall moved to (-795, -306). `scripts/built_check.gd` walks him in

### 80. The cabin's snow and door, and the tower's braces
- **Status**: COMPLETED
- **Type**: Bug, Feature
- **Requested** (2026-12-26): "the snow on the trappers cabin looks diffeent from that on the ground"; "e to open the door to the trappers cabin, closes automatically after a moment behind you with animations for both"; "the wood in between poles doesn't have collision for the tower"
- **Acceptance Criteria**:
  - [x] The cabin's snow looks like the snow beside it
  - [x] E opens the door from both sides, with his hand on the handle, and it never swings through him
  - [x] It shuts by itself behind him, and waits while he stands in the way
  - [x] The braces and the ladder of the tower are solid
  - [x] The user tries it ("ok it was all good", 2026-12-26)
- **Solution**: Snow on made things is drawn by the ground's own shader (`laid_snow()` in `wreck_night.gd`), and takes footprints against the cabin. The door is `scripts/door.gd`. Checked by `scripts/built_check.gd`, filmed by `tools/open_shots.sh door` and `door in`

### 81. Using the tower and the cabin
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: Plans 1, 2, 9, 10 and 12 of `exploring.md`. The user said yes to both models and to the door (2026-12-26), which is the go-ahead to animate the rest
- **Acceptance Criteria**:
  - [x] He climbs the tower's ladder up and down, hand over hand, with his hands on the rungs. One rung breaks, not more than two
  - [x] The stove can be lit, burns, and warms the room
  - [x] He can take the axe, the better knife and the peaches, each with his hand on it
  - [x] The tin has a label of its own
  - [x] Steps sound like wood on wood
  - [x] The user tried it: "yeah they are all good" (2026-12-26)
- **Solution**: The ladder is `scripts/climb.gd`: everything follows from how far up he is, so he can stop and turn back anywhere. One rung breaks, the first time. The stove is `scripts/stove.gd` (its warmth counts in `cold.gd`, which the open day does not have yet), taking things `scripts/take.gd`, the knife and the tin `scripts/finds.gd`, the label `tools/label/peaches.py`. Double damage is `take_better()` in `knife.gd`, for the story to call once there is a fight on Day 5. The rusted tin from Poly Haven was an open one full of soil, so one sealed tin was made instead of three. Steps on boards from a CC0 recording. Checked by `climb_check.gd` and `cabin_check.gd`, filmed by `tools/open_shots.sh climb`, `take` and `stove`. Not done: saving any of it, eating the peaches (plan 12), using the axe (plan 4)
- **Failures**: The user, 2026-12-26: the hand in the cabin "is super wierd, it's clipping, looks alien and unnatural", and "where does he get the matches from???". The old grip let handles sink up to 12 mm into the glove (a tin 18 mm), the knife stuck straight out of the wall so that he took it palm up, the light made the glove look like skin, and his arm went through the front of the stove with each log. Claude had only looked at small pictures. Now: `wrap()` and `pinch()` follow the real skin of the glove (ladder and door too), the knife lies in a rack, he pushes the logs in from outside, and he takes a match from an old box on a chopping block beside the stove. `cabin_check.gd` measures all of it. The box, the block and the rack are Claude's choices, not yet confirmed

### 82. The stool, the map, the hatch and his body on the ladder
- **Status**: COMPLETED
- **Type**: Bug
- **Requested**: "the small stool does not have collision, the map doesn't look very good, you can clim down from inside the building, and when you look around your hands are just floating and cut clean, so it looks super wierd" (user, 2026-12-26)
- **Acceptance Criteria**:
    - [x] Everything that stands in the cabin and the tower stops him: both stools, the bucket, the chopping block
    - [x] The ladder cannot be taken through the wall of the tower's room, nor anything in the cabin from outside
    - [x] On the ladder he has shoulders, a coat, legs, and boots on the rungs, wherever he looks
    - [x] The map is redrawn: slopes in ink instead of grey smudges, a frame, a compass, worn edges, a small picture for each place
    - [x] The user tried it: "yeah they are all good" (2026-12-26)
- **Solution**: `solid_thing()` in `timber.gd`, `holds()` in `cabin.gd`, `scripts/climb_body.gd`, `docs/map/maps/source/paper.html`, `shaders/old_paper.gdshader` and `SIGNS` in `map.gd`. Checked by `built_check.gd`. The same map is used in the story, on the lookouts' table and on the tower's fire finder. The user likes the map

### 83. The frozen waterfall
- **Status**: COMPLETED ("great, it looks good", user, 2026-12-26)
- **Type**: Feature
- **Requested**: "begin on the frozen waterfall" (user, 2026-12-26). Plans 4 and 11 of `exploring.md`: climbed with the axe, with the rope in a hollow behind the ice
- **Acceptance Criteria**:
    - [x] The fall stands in the natural dip in the cliff, with the trees in front of it cleared
    - [x] Its rock and ice join the land with no gap, step or floating part
    - [x] There is a hollow behind the ice that he can stand in, with the rope in it
    - [x] The water comes from somewhere: "it appears to come from nowhere, can you have a beliavable crevice above where the water comes from, not to deep, and it eventually goes off screen to a point where we cant see, into the mountain". The base "looks good" (user)
    - [x] The axe is an ice pick, "since that obviously makes more sense" (user)
    - [x] The user says yes to the pictures, before anything is animated
    - [x] He climbs it with the ice pick, takes the rope and gets down again
    - [x] The user tries it
- **Solution**: So far the model, not animated. `tools/icefall/make.py` cuts a bay and a hollow into the real cliff and models the ice as one solid shape. `scripts/icefall.gd` puts it there, `shaders/icefall.gdshader` is the ice, `rope()` in `finds.gd` the rope. The lower wall of ice is about 12 m, up to a ledge; the hollow is behind the pillars above it. Checked by `scripts/fall_check.gd`: the rock meets the valley within 1 cm, and he can walk in to the rope and out again
- **Second round**: the strip of ice up the open slope is gone. The stream now comes down in steps out of a cleft in the cliff (`CLEFT`, `bed()` and `half()` in `make.py`), which bends away into the dark. The small falls at the sides seep from cracks. `ice_pick()` in `finds.gd` replaces the axe in the cabin
- **The climb**: `scripts/ice_climb.gd`, `scripts/ice_check.gd`, `scripts/ice_shots.gd`, holds planned by `tools/icefall/climb.gd`. The lip was frozen over where he climbs across, because his arms went through a column there. `take.gd` can now bend down and let a thing swing in his hand (the rope). New sounds `ice_pick` and `ice_kick`, from the recording of the lake's cracks. The ice costs about half of what it did (`tools/icefall/slopes.py`). The tops of his legs on the tower's ladder were stretched out of sight: fixed there too
- **Failures**: holds from a 5 cm grid went up to 9 cm into small ribs of ice, so every hold is measured exactly now, once, and kept in a file
- **After the user tried the climb** (2026-12-26): "there is one step over the brink where his foot just jumps like crazy, also can you make the pick go deeper into the ice, while still making it look good"
  - [x] No foot jumps, up or down
  - [x] The pick goes in deeper and still looks good
  - [x] The user tries it again
  - Solution: his left boot skipped a hold on the wall and went 1.4 m in 0.3 s, to above his hip. It now has that hold, long steps take longer (`_time()`), the step over the edge goes round the corner, and he bends forwards and pushes himself up on his arms there (`_body()`, `_eye()`). A second, smaller jump higher up had the same cause. The pick goes in 6.5 to 10 cm (it was at most 4.6). He looks down at his hands on the ledge. `ice_check.gd` now measures his feet and shins, which it did not before

### 84. Ines
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: "great, it looks good, build ines next" (user, 2026-12-26). She "gets a body and face, made the way Tomas was. The user sees her before she is animated" (`exploring.md`)
- **Acceptance Criteria**:
  - [x] A body, face, hair and clothes as good as Tomas's, that go with the early pictures (`docs/map/look/tomas-fire.jpg`): long dark hair, warm skin, the bright red scarf
  - [x] Nothing clips or floats (standing still, seen from 13 sides), and every source is free and listed in `CREDITS.md`
  - [x] The user says yes to the pictures, before anything is animated ("yeah", 2026-12-26)
  - [x] She sits by the fire near Tomas: "a scene where she is just sitting next to tomas, not super close but near him around the fire like talking distance" (user, 2026-12-26)
  - [x] She moves as if alive there: breathes, blinks, looks at the fire, Tomas and Wren, with no jumps and nothing clipping, floating or sinking into the snow
  - [x] She looks right by firelight, and what she costs in frame rate is measured
  - [x] The user says yes to the scene ("yep, go ahead", 2026-12-26)
- **Failures**: Hair cut out pixel by pixel, and pictures without mipmaps, gave dots and teeth: soft edges and mipmaps. A braid over the scarf stood off her neck like a handle: it goes under. Its strands were inside out, which looked like shards. The step that rounds the jacket pulled the shoulders through the collar: it leaves the neck alone now. Sitting: her little fingers sank 2.5 cm into her knees, so each finger now bends only until it touches
- **Solution so far**: `tools/ines/`, `scripts/ines.gd`, pictures with `tools/ines_shots.sh`. Claude's own choices, shown to the user, who said yes to how she looks: the braid, the dark blue jacket with silver bands, and the healing cut on her left cheek. The scene by the fire is `scripts/fireside.gd` and `scripts/ines_sit.gd`: she sits 2.15 m from Tomas on a log, warms her hands, looks at the fire, at Tomas and at Wren when he comes; Tomas looks back at her. Claude's own additions: the log with the snow swept off, and her footprints to the wreck. `scripts/fireside_check.gd` passes (30: 90 seconds without a jump, feet still, fingers on her legs and not in them), and the snow, built, cabin, climb, fall, ice, sound and Day 1 checks still pass. She costs about 1.3 ms of a 20 ms frame, and nothing when Wren is more than 60 m away

### 85. The hot spring
- **Status**: COMPLETED ("ok, sick i love the hot spring", user, 2026-12-26)
- **Type**: Feature
- **Requested**: The hot spring of `exploring.md`: he wades in with his clothes on and gets fully warm, and comes out wet, so he then cools fast. "yep, go ahead" (user, 2026-12-26, after Ines). After the first version, one pool in a hollow: "the hot spring is nice, but i feel like you can do so much better. I want a beautiful hot spring, multi tiered, steaming, beautiful springs, different sizes shapes, something that I would actually want to bathe in in real life" (user, 2026-12-26)
- **Acceptance Criteria**:
  - [x] A pool, its source and its stream in the real hollow at -672, -388, with melted snow round it, steam seen from the tower, and frost on the nearest bushes
  - [x] Nobody gets stuck in a pool
  - [x] Nothing floats, and no edge shows where the finer ground meets the valley
  - [x] Many pools on several levels, of different sizes and shapes, water running from one to the next, a lot of steam: a place one would want to bathe in (user)
  - [x] The user says yes to the terraces ("yeah this is great, go ahead and do the animation", and "warmth and sound as wel", 2026-12-26)
  - [x] He wades in: slower with depth, rings on the water, his body and hands as they should look in it, sounds
  - [x] He gets fully warm in it, is wet when he comes out, and cools fast until he is dry
  - [x] The bear's fur, if he wears it, is on him there too, and gets wet ("make sure you make the animations for bearsin as well", user, 2026-12-26, read as "bearskin")
  - [x] He can walk away from the spring: the edge of the snow was a step he could not get over
  - [x] A check script (`scripts/wade_check.gd`)
  - [x] The user tries it: "its all good, one thing though the side to side movement is super strange, evertyhing else is good" (2026-12-26)
  - [x] Side steps: the leading foot goes out, the other closes up, and his legs never cross
  - [x] The user tries the side steps
- **Failures**: The first version was one pool in the hollow: too plain (user). The first terraces had walls too steep to walk out of. A fine grain on the sunlit stone comes from the shadows (it is gone with shadows off); taking away the stone's own shadow did not fully cure it. OPEN: frames take 24 to 27 ms here and 36 ms looking down from the top, against 14 to 21 ms with the first version: to be looked at with the wading. Measured then (`tools/open_shots.sh wade rate`): 25 ms in the pool, 35 ms from the top, but 32 ms at the camp too. Taking the whole spring away saves only 3 to 6 ms, and Wren in the water costs nothing that can be measured: the slow part is the snowy valley itself, still OPEN. Steep snow was drawn as rock, which gave the edge of the snow brown teeth. The valley's mesh was shaded as if it fell away under every finer piece of ground, which drew a dark seam round it (at the bears' dens too). A flow that changes from place to place smears more the longer it runs: two copies in turn instead. A sharp ridge hides the pool from the tower, so the steam had to rise about 60 m
- **Solution so far**: Terraces of pale stone with sixteen pools at sixteen heights, about 9 m from the lowest to the highest, each spilling into the ones below. `tools/spring/make.py` makes the shape, `scripts/spring.gd` shows it, `scripts/spring_check.gd` walks out of every pool. The snow, built, fall, ice, fireside, den, map and day_one checks passed with the terraces
- **The wading**: `scripts/wade.gd`, `wade_body.gd`, `shaders/wet_cloth.gdshader`, rings in `shaders/spring.gdshader`, `scripts/wade_shots.gd`. Claude's own choices, not yet seen by the user: holding C sinks him in up to his neck, wet clothes dry by themselves in 7 minutes, he is fully warm within about 15 seconds, and he cannot freeze to death on the open day yet because it has no story. `cold.wet` is saved with the story; the open day saves nothing yet

- **The side steps**: sideways his feet took walking steps, so his legs went through each other. `_aside()` and `_beside()` in `wade.gd` make real side steps, he is a little slower sideways in the water and within 2 m of it (`aside` in `player.gd`), and a foot rises in time for a step in the ground. `wade_check.gd -- walk` measures it in eight cases

### 86. Taking the bear's fur, animated
- **Status**: COMPLETED
- **Type**: Feature
- **Requested**: "make sure you make the animations for bearsin as well" (user, 2026-12-26), read by Claude as "bearskin". Until now the screen goes dark for three seconds while he takes it (`_take_fur()` in `wildlife.gd`). Confirmed: "go ahead and build that scene, make it good, and make the knife in the cabin one-tap just for testing purposes so i dont actually have to kill the bear every time" (user, 2026-12-26)
- **Acceptance Criteria**:
  - [x] For testing only: with the knife from the cabin one cut kills the bear, and there is a bear to try it on where the cabin is. Must come out again before the game is finished
  - [x] He is seen taking the fur, with his own hands and the knife, with nothing clipping, floating or stiff
  - [x] As grave as the hare: not gory, not peaceful (`docs/story.md`)
  - [x] It works at all three dens and wherever else the bear can die, on any slope
  - [x] He puts it on, and it is on his sleeves afterwards
  - [x] The wild and bear checks pass
  - [x] The user says yes ("yeah, just one thing, the bear has no collisions with the cabin", which is 87)
- **Solution**: `scripts/skinning.gd`, with the hide as cloth worked out by `tools/bearskin/make.py`. About half a minute, E three times: cut, pull, put on; most of the work passes in the dark. If he cannot kneel where the bear died, the screen goes dark and he has dragged it to a better place. The testing bear is near the cabin on the open day (`new_bear()` in `open_day.gd`) and is there again after each jump to the cabin. Checked with `skin_check.gd` (`flat`, `left`, `spots`), the wild, bear and story checks, and films from his eyes of both sides. The sounds are not judged yet: Claude cannot hear
  - The user: "i think it's pretty good, just do a quick pass because the hands at the beginning look really funky" (2026-12-26). The fur now lies flat under his hands (`_press_fur()`), instead of standing up through them; the resting hand is seen whole; the knife is held steeper, so its blade shows; and the hands that take hold lie with their backs up instead of pointing straight away from his eyes

### 87. Animals do not go through things
- **Status**: COMPLETED
- **Type**: Bug
- **Requested**: "the bear has no collisions with the cabin, whcih means that I assume that no animals have any collsiions with the world, so fix that, but you don't have to get my approval, so after you fix that, commit and push" (user, 2026-12-27)
- **Acceptance Criteria**:
  - [x] No part of the bear, the wolves, the ground animals or a flying bird goes into the cabin, the tower, the wreck, rocks or logs
  - [x] They walk round what stands in the way, and are not caught on it
  - [x] The bear does not charge or strike through a wall, and does not lie in one when it dies
  - [x] All animal and story checks pass
- **Solution**: `scripts/solid.gd`. Before, the bear and the wolves looked ahead with one thin ray from their middle, and the others knew only the trunks. Checked with `solid_check.gd`


