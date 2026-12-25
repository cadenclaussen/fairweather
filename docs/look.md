# Look

**Status:** the style is decided: fully realistic. How the realistic people and other models are made is open.

## Decided (user, 2026-12-24)

- **Fully realistic**, the world and the people. The user chose this after seeing both styles side by side, over low-poly and over a mix of a realistic world with simpler people. It replaces the low-poly style agreed earlier the same day.
- **Ready-made models and textures are allowed, and everything must be free.** Among free options, pick whatever looks best (user, 2026-12-24).
- **The game stays in Godot, and Unreal is not installed.** Tomas is made to look as good as possible without it (user, 2026-12-24).
- **The first Godot test is the wreck at night**, with Tomas by the fire (user, 2026-12-24).
- **Late autumn, with no snow in the forest until the Day 4 storm** (user, 2026-12-24, `world.md`). It replaces the snowy ground of the first Godot test. Leaves are gold, never bright red.
- Nothing but Ines's scarf is bright red (`world.md`).

## Menus (user, 2026-12-24)

Picked from the options on the map page, https://claude.ai/artifact/D4Am6PcgxS9DZbFjs9DkfY#menus:

- **Title screen:** the camp at dusk (T2), with the wreck and the fire already burning.
- **Esc screen:** out of focus (E2). It blurs whatever is on the screen at that moment, not a separate picture.
- **Settings:** three tabs (S2), over the same screen as before, without the blur.
- **Lettering:** Carved, which is the free font Cinzel.
- **What can be set:** mouse speed, brightness, sound, music, subtitle size, picture quality, less head movement, and the keys.

## The pictures

On the map page, https://claude.ai/artifact/D4Am6PcgxS9DZbFjs9DkfY, with copies in `map/look/`:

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

- MetaHuman is out, because it needs Unreal Engine. Tried instead: MakeHuman people, with skin detail, beard and clothes added in code. Tomas is made this way (`godot/tools/tomas/README.md`) and the user approved him (2026-12-24: "tomas looks good").
- OPEN: Which free sources do the realistic people, animals and other models come from? Code alone did not give real-looking faces.

- OPEN: What does the user want changed in the pictures?
- OPEN: Are the characters voiced, or is their speech only text?
