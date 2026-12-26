# How Ines is made

As Tomas is (`tools/tomas/README.md`): Blender 4.5 with the MPFB add-on (MakeHuman), run without a window. Nothing is installed on the Mac.

1. Set the environment variable `MAKEHUMAN` to a work folder with the add-on and `data/`, the unpacked MakeHuman packs: system assets, skins, eyebrows, pants01, shirts02, shoes03, suits03, faceunits01.
2. `Blender --background --python stage1.py` makes the body, face, clothes and bones. The face is the `FACE` list in `lib.py`.
3. `Blender --background --python stage2.py -- --skin` makes everything else and writes `godot/assets/characters/ines/`: the skin (freckles, the cut), hair, brows, braid, scarf, collar and jacket colours, four bones for the braid, and how she stands. Without `--skin` it keeps the skin and takes 10 seconds; the hairline (`grows()`) is painted on the skin, so use it after changing that.
4. `godot --headless --path godot --import`, then `-s tools/tomas/clothes.gd -- ines`, which mends the jacket and boots.
5. `tools/ines_shots.sh` takes pictures.

- Her pictures need mipmaps (`mipmaps/generate=true` in the `.import` files), or her hair turns into dots.
- There are two braids: `braid` lies over the coat, `braid2` goes under the scarf. `scarf()` in `scripts/ines.gd` shows the right one.
- Look at her from behind and close by too: the collar and the braid went wrong where the front did not show it.
