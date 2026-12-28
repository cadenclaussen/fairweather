# How Viktor is made

As Tomas is (`tools/tomas/README.md`), with another face, an older and colder skin, a long grey beard with frost in it, and the blue jacket of the station that Ines wears. He never moves, so in the end he is one still mesh. Run all of it from `godot/`.

1. Set `MAKEHUMAN` to the work folder, as for Ines (`tools/ines/README.md`).
2. `Blender --background --python tools/viktor/make.py -- 1` makes the body, face, clothes and bones, and `-- 2` the skin, beard, hat and jacket colours, into `assets/characters/viktor/`.
3. `godot --headless --path . --import`, then `-s tools/tomas/clothes.gd -- viktor`, which mends the jacket and boots.
4. `godot --headless --path . -s tools/viktor/sit.gd` sits him down, puts his left hand on the note, lays the snow on him and writes `assets/made/viktor.res`, the only model the game loads. It also keeps where the note lies (`note` and `curl` in its metadata).
5. `python3 tools/viktor/note.py` draws the two sides of the note, `assets/made/note.png` and `note_back.png`.

- `viktor.glb`, `jacket.res` and `boots.res` are not in the repository: only steps 3 and 4 need them. Step 2 also writes copies of pictures that are the same as Tomas's (boots, trousers, hair, knit, jacket normal). `scripts/crewman.gd` loads Tomas's, so delete the copies.
- All his pictures need mipmaps (`mipmaps/generate=true` in the `.import` files).
- After sitting him down again run `scripts/crewman_check.gd` with `bench`: Wren's fingers go under the note.
