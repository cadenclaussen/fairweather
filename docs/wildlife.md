# Wildlife

The animals of the valley. Built in Godot on 2026-12-25.

## Decisions

- **Sixteen kinds of animals** (user, 2026-12-25), from a list Claude suggested: all of them.
- **The bear can kill Wren** (user, 2026-12-25). It is challenging but can be killed, attacks the way real bears do, and bleeds where the knife cuts it, like the wolves.
- **Its fur is warm** (user, 2026-12-25): if he kills the bear he gets its fur, and loses heat half as fast. He is seen taking it (`docs/survival.md`, "Fighting").
- **Three dens, spread over the map, where they make sense, and each fur makes the cold weaker** (user, 2026-12-25). Where they are, and how much each fur helps, are Claude's choices.
- **Dens look like real ones** (user, 2026-12-25): built into walls and hills, not standing about in the wild.
- **The bear is realistic in size, looks and movement** (user, 2026-12-25).
- **The bear has a day of its own** (suggested by Claude, agreed by the user, 2026-12-26): asleep in the den at night with its nose showing, out at dawn, and walks of 40 to 60 m along fixed trails by day. He can meet it away from the den, or sneak past while it sleeps.
- **It moves only where a bear could** (user, 2026-12-26): never off a cliff or up a hill that is too steep, also while it chases him and goes round him.
- **No animal goes through anything** (user, 2026-12-27): not the cabin, the tower, the wreck, rocks or logs. They walk round it, and the bear neither charges nor strikes through a wall.
- **The others have a full set of moves and look good** (user, 2026-12-25).

Everything below was chosen by Claude while building, and is to be changed once the user has played it.

## Rules

- **None near the lake.** Its water is poisoned, and that there are no birds is the clue of Day 2 (`story.md`).
- **Never appearing before his eyes.** Small ones come and go out of his sight. At most five small animals are near him at once, for the frame rate.
- **Not in the way.** Nothing walks into the camp except the fox. No new small animals come during a wolf fight, and the chickadees fall silent when something hunts.
- **Nothing bright red:** only Ines's scarf is (`look.md`).

## Who lives where

| Animal | Where and when | What it does |
|--------|----------------|--------------|
| Red squirrel | By the firs, by day | Eats sitting up. Runs up the far side of a trunk, stays behind it as he walks round, and scolds |
| Chipmunk | Forest floor, by day. Gone from Day 4 (not built yet), because it sleeps through the winter | Stuffs its cheeks, darts into its hole |
| Hare | Woods. On the morning of Day 2, where the tracks are, as a hint for the snare | Freezes, then bolts at 6 m |
| Ermine | Rare. Already white, so it stands out on the brown leaves | Slinks, stands up to look |
| Red fox | Watches from far off. Comes to the camp for scraps once the hare is eaten and he is over 20 m from the fire | Keeps its distance, sniffs about |
| Marmot | Two places on the slopes above the wreck | Whistles and dives under its rock, and comes out again when he is gone |
| Ravens | Over the wreck on Day 1. From Day 2 over something dead in the woods, and over the bear if he has killed it | Circle, peck, fly up |
| Chickadees | Flocks of 4 to 6 on the trunks | Go from tree to tree together |
| Golden eagle | Along the ridges | Glides in wide circles |
| Owl | From dusk | Glides past him without a sound |
| Grouse | Among the plants | Sits until he nearly treads on it, then bursts up |
| Geese | High up, every few minutes by day | An uneven V going south over the ridges, never over the lake |
| Black bear | Three dens, one bear at each, off every path of the story | See below |
| Mountain goats | The cliffs above the wreck, seen from the camp | Stand where he cannot climb |
| Deer | The slope above the wreck, on Day 1 and the morning of Day 2 | Graze, lift their heads together, run together |
| Elk | A bull and eight others on the slopes 200 m beyond the lookouts' camp, on Day 2 | Graze, and the bull calls. Prepares the hunt of Day 3 (`story.md`) |

The deer were meant for the meadow, but its grass is so tall that it hid them.

## The bear

It warns first, and means it. The numbers are in `survival.md`, "The bear".

1. **24 m:** it notices him and stands up on its hind legs to see.
2. **15 m:** it huffs, clacks its teeth and slaps the ground. If he backs away without running, it lets him go.
3. **The bluff:** it charges once and stops 3 m short.
4. **If he runs, comes closer or stays**, it attacks.
5. **34 m from where it noticed him** it gives up, and goes back. So it does after 7 seconds in which it gets no nearer to him, if he stands where it cannot go.

**Its day** (Claude's numbers):

- **By day** it does one to three things in front of its den (eats, digs, sniffs, sits, scratches, yawns), then walks out along one of three trails and back, stopping on the way. The trails are 40 to 55 m long and always the same.
- **When it gets dark** it walks home, goes in head first, turns round inside and sleeps with its nose in the mouth of the den. Its breath shows, and it snores.
- **Asleep** it hears him: crouching from 1 to 2 m, standing still 2 m, walking about 7 m, running about 14 m. First it lifts its head and huffs. If he goes on it wakes and comes out. A cut while it sleeps is a deep one, and it comes out angry.
- **In the morning** it is still in bed. It gets up 8 to 25 seconds after he comes within 70 m, and yawns and shakes itself.

**Where it can go:** up slopes of at most 40 degrees and down 39, slower uphill, never through trunks, rocks or water, and it breaks off a charge at an edge.

**What it looks like:** a big male black bear in autumn, about 1.05 m at the shoulder and 1.9 m long, and 2.2 m when it stands up. Black, with a tan muzzle and a pale mark on the chest. No hump, and the rump is as high as the shoulder. Real ones are 0.6 to 1.05 m at the shoulder and 1.2 to 1.9 m long, so this is as big as they get.

**The old bear** (`docs/exploring.md`, 16; only on Day 5): the same kind of bear, but as big as they have been measured. Grey in the muzzle and along the back, thick in the neck, with old scars, a clouded left eye, a torn right ear and a broken tooth. He sleeps, gnaws at old bones, rubs his back on a dead trunk, and goes from one to the other.

**How it moves:** real bears do not trot, so neither does it. It walks on flat feet, walks faster in the same order of steps, and then canters (Shine and others, 2017, measured on grizzlies). Its shoulders and hips roll, its head hangs low and swings, and its fat follows a moment later. Alone it sniffs the wind, digs for roots, sits, scratches and yawns. Its attacks have its weight behind them. When it dies its front legs give way first.

### The dens

| Den | Where | What holds up its roof |
|-----|-------|------------------------|
| 1 | The slope 210 m south-east of the wreck | The roots of a big fir |
| 2 | The lower slope of the fifth mountain, 440 m west of the wreck | Only the bank it is dug into, with a stump above |
| 3 | The forest 460 m east of the lookouts' camp | A slab of rock |

Real black bears dig into hillsides of 30 to 60 degrees, often at the foot of a big tree, or use hollows under rocks. The mouth is hardly bigger than the bear, a short tunnel leads to a chamber, they carry boughs and leaves in, and up to a ton of earth comes out (National Park Service; a study of 65 dens in Idaho; British Columbia). So each den is cut into a slope of 35 to 40 degrees: a back wall of bare earth, a mouth 0.86 m wide and 0.76 m high, a tunnel that bends out of sight, leaves and sticks in it, torn roots over it, and the earth spread below. That the earth lies as a fan is Claude's guess, because no source describes it. The nearest trunks are clawed. Wren cannot crawl in.

## Open questions

- OPEN: Should Wren or Tomas say something about the animals?
