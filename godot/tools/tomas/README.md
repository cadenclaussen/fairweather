# How Tomas is made

Blender 4.5 with the MPFB add-on (MakeHuman), run without a window. Nothing is installed on the Mac.

1. Set `D` in `lib.py`, and the `sys.path` line at the top of the two stage files, to a work folder. It needs `data/` with the unpacked MakeHuman packs: system assets, skins02, eyebrows01, pants01, shoes03, suits03, faceunits01.
2. `Blender --background --python stage1.py` makes the body, face, clothes and pose. The face is the `FACE` list in `lib.py`.
3. `Blender --background --python stage2.py -- --skin` makes the skin, beard, hat, splint and jacket colours, and writes `godot/assets/characters/tomas/`.

Packs: https://static.makehumancommunity.org/assets/assetpacks.html
