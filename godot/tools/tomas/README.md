# How Tomas is made

Blender 4.5 with the MPFB add-on (MakeHuman), run without a window. Nothing is installed on the Mac.

1. Set `D` in `lib.py`, and the `sys.path` line at the top of the two stage files, to a work folder. It needs `data/` with the unpacked MakeHuman packs: system assets, skins02, eyebrows01, pants01, shoes03, suits03, faceunits01.
2. `Blender --background --python stage1.py` makes the body, face, clothes and pose. The face is the `FACE` list in `lib.py`.
3. `Blender --background --python stage2.py -- --skin` makes the skin, beard, hat, splint and jacket colours, and writes `godot/assets/characters/tomas/`.
4. `godot --headless --path godot -s tools/tomas/clothes.gd` mends the clothes: it cuts off the boot tops inside the trousers, draws the bandages in, rounds the jacket and takes the badge and stains out of its pictures. It writes `boots.res`, `jacket.res` and `wrap*.res`, which `scripts/tomas.gd` puts on him. Run it after every stage 2, then import.

Packs: https://static.makehumancommunity.org/assets/assetpacks.html
