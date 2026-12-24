# How the crashed helicopter is made

`crash.py` turns a free Huey model into the wreck: it repaints it yellow, crushes it, tears off the tail, breaks the windows and pulls parts loose. It needs Blender 4.5, run without a window:

`Blender --background --factory-startup --python crash.py -- uh1b.glb`

- **The model:** "UH-1 B with (half modeled cockpit)" by TonyWony, CC BY 4.0, https://sketchfab.com/3d-models/uh-1-b-with-half-modeled-cockpit-08d48d13e6ac46a6a2d3fcd68db41799. Sketchfab needs an account, so it came from Objaverse, a public copy of Sketchfab's Creative Commons models.
- **It writes** `wreck.glb`, `loose.glb` (what broke off), `tail.glb` and the textures to `assets/models/helicopter/`.
- **Where things lie** is in `scripts/wreck.gd`. Its `snow` puts snow on top, for after the Day 4 storm.
- **Dents** are the `DENT` list: where, how wide, and which way.
