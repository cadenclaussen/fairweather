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
