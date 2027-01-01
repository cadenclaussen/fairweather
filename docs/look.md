# Look

**Status:** the style is decided: fully realistic. How the realistic people and other models are made is open.

## Decided (user, 2026-12-24)

- **Fully realistic**, the world and the people. The user chose this after seeing both styles side by side, over low-poly and over a mix of a realistic world with simpler people. It replaces the low-poly style agreed earlier the same day.
- **Ready-made models and textures are allowed, and everything must be free.** Among free options, pick whatever looks best (user, 2026-12-24).
- **The game stays in Godot. Unreal may be installed, only as a workshop for making the characters** (user, 2027-01-01), because the user wants them far better, near Red Dead Redemption 2 and Assassin's Creed. It replaces "Unreal is not installed" (user, 2026-12-24).
- **The first Godot test is the wreck at night**, with Tomas by the fire (user, 2026-12-24).
- **Late autumn, with no snow in the forest until the Day 4 storm** (user, 2026-12-24, `world.md`). It replaces the snowy ground of the first Godot test. Leaves are gold, never bright red.
- Nothing but Ines's scarf is bright red (`world.md`). The hare's blood on Day 2 is dark red, and so is the wolves'.

## Menus (user, 2026-12-24)

Picked from the options on the map page, `map/index.html#menus`:

- **Title screen:** the camp at dusk (T2), with the wreck and the fire already burning.
- **Esc screen:** out of focus (E2). It blurs whatever is on the screen at that moment, not a separate picture.
- **Settings:** three tabs (S2), over the same screen as before, without the blur.
- **Lettering:** Carved, which is the free font Cinzel.
- **What can be set:** mouse speed, brightness, sound, music, subtitle size, showing where sounds come from, picture quality, less head movement, and the keys.

## The map (user, 2026-12-24)

Picked from the options on the map page, `map/index.html#maps`:

- **While playing:** only directions (M4), a thin strip at the top of the screen. No land. Always there.
- **The big map:** Wren's folded paper map (B1), with north always up. The game stops while it is open. He has it from the start.
- **What they show:** the wreck and the fire, places the player has found, the flags once found, north, the next goal, and the player's own marks: small flags in eight colours (user; Claude chose the colours, with no red because of the scarf and no yellow because of the lookouts' flags). Not where he has walked, and no warning about thin ice.
- **The next goal:** a gold diamond with a small hole (G1, picked from 10 on the map page, `map/index.html#goal`). At the camp it sits beside or above the flame, never on it.
- **How it is drawn:** accurate, but not very detailed, on old paper with the names written by hand. The gorges have water in both halves. One mountain at each spot, never a crowd of little drawn peaks: "don't take my handrawn thing so literally" (user). No icons on the summits (user).
- **Redrawn (2026-12-26)** after "the map doesn't look very good" (user). The user likes it: slopes in short pen strokes instead of soft grey, the land filling a drawn frame, a compass rose, worn edges, and a small ink picture for each place instead of a dot (none on the summits).
- **Claude's choices, free to change:** M opens it, not in the middle of a scene. The light Wren sees on the first night is written on it as "The light" until he finds the cave. A place is found by walking up to it.

## Showing sounds

The user asked about a ring like "Visualize Sound Effects" in Fortnite, which shows where a sound comes from, and for about 20 designs of it (2027-01-01). They are in `designs.md`, drawn in `map/index.html#sounds`.

Picked (user, 2027-01-01): **V1, the soft arc**, coloured by kind, for animals, lookouts, cracking ice and falling stones. Off at the start, without small pictures, and shown always, not only in danger. And "a lot more classy and a lot better, AAA quality".

How that was built (Claude's choices, free to change):

- **The stroke:** full in the middle and drawn out to a fine point at both ends, like one stroke of a pen. Nearly white in its heart when the sound has just been heard, its own colour towards the points. A soft shade and a fine dark edge under it, so that it can be read in bright fog and on snow.
- **How it moves:** it opens from its middle in about a tenth of a second, settles outwards, and drifts on as it fades, in a good second. When he turns, it moves with him. The same sound again from the same side lights up the same mark, so steps do not flicker. A near sound sends one hair-thin line outwards.
- **Near and far:** short, full and bright is near. Wide, thin and faint is far.
- **Colours:** ivory for animals, amber for lookouts, pale blue for ice, sand for stones.
- **Right under him:** ice that cracks under his feet has no direction, so a thin ring goes all the way round.
- **The lookouts' voices** in the fog have a mark too, although nobody has recorded them yet.
- It hides in cutscenes, like the strip. The setting is "Show where sounds come from", under Sound.

## The pictures

On the map page, `map/index.html#look`, from `map/look/`:

| Picture | Shows |
|---------|-------|
| `lake-sunset.jpg` | Day 3, from the weather station, on the real terrain |
| `meadow-fog.jpg` | Day 3 at sunrise, with the elk |
| `first-night.jpg` | Day 1, from the wreck, on the real terrain |
| `tomas-fire.jpg` | The faces of Tomas and Ines |

They are rendered in three.js by `map/look/source/look.html#1` to `#4`. They are a guide for Godot, not game code.

### The realistic trial

The same four moments, in `map/look/` as `*-real.jpg`, shown beside the low-poly set on the map page. Rendered by `map/look/source/realistic/real.html#1` to `#4`.

What the trial showed: landscape, fog, ice and night get close to realistic with code alone. The faces do not: they look sculpted, not real.

## Open questions

- OPEN: Do MetaHumans replace the MakeHuman people? Ines's head is tested first, beside the one she has now. MetaHuman was out on 2026-12-24 because it needs Unreal Engine. Made instead so far: MakeHuman people, with skin detail, beard and clothes added in code. Tomas is made this way (`godot/tools/tomas/README.md`) and the user approved him (2026-12-24: "tomas looks good").
- OPEN: Which free sources do the realistic people, animals and other models come from? Code alone did not give real-looking faces.

- OPEN: What does the user want changed in the pictures?
- OPEN: Are the characters voiced, or is their speech only text?
