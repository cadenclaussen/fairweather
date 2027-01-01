# World

**Status:** the layout for the full game is agreed and drawn (`map/index.html`), and not built in Godot yet. The prototype has an earlier, simpler valley.

## Decided (user, 2026-12-24)

- Semi-open world, in the wilderness.
- Five mountains.
- Forested, maybe snowy near the top.
- They do not need to be different from each other. This replaces the two contrasting mountains, Harrow and The Widow, of the earlier draft.
- They should be beautiful but actually dangerous.

- The fifth mountain is not part of the story. It is there for a player who decides to explore (user, 2026-12-24).

- Nothing else in the valley is the bright red of Ines's scarf, so the player knows it on sight. The helicopter, red in the prototype, becomes yellow or white (user approved, 2026-12-24).

- The lake cannot be walked around, so the ice is the only way across: cliffs drop into it on one side, and on the other a river too fast to freeze runs through a deep gorge from the fourth mountain. The river is the brightest blue in the valley, because it carries the mine's poison (user agreed, 2026-12-24).
- On Day 5 there is a second way over: the rope bridge across the gorge, once Wren has mended it (user, 2026-12-26, `exploring.md`).
- The lookouts have marked a safe path over the ice with small flags (user agreed, 2026-12-24).

## The season: late autumn (user, 2026-12-24)

The user wanted a beautiful forest, and the frozen lake had pulled everything towards ice and snow. Claude suggested this and the user agreed.

- **The forest:** late autumn, just after the first hard freeze. Golden birches and larches among green pines and firs, with moss, ferns and fallen leaves. Frost in the shade, but no snow on the ground until a light dusting in the night before Day 2 (user, 2026-12-25).
- **The lake:** frozen, because cold air sinks into the valley. In real life most leaves would have dropped before the ice held a person; the game cheats a little.
- **The peaks:** snowy, as before.
- **The cold:** crisp golden days and deadly nights. A golden forest looks safe, which serves "beauty is the warning" better than a snowy one.
- **Days 1 to 3** are golden, with a thin white cover on the morning of Day 2 (user, 2026-12-25). **On Day 4** the storm buries the forest in snow. **On Days 5 and 6** gold leaves show through the fresh snow, which also helps Wren pull the sled on Day 6.

## The border (user agreed, 2026-12-24)

The user asked how to keep the player from running off into the wild. The land itself is the border, never an invisible wall.

- **The bowl:** steep ridges join the five mountains. They start walkable, then become rock and ice too steep to climb, and the player slides back down. The two rivers leave through gorges nobody can walk through.
- **Warnings first:** towards the edge the trees stop, the wind gets louder, snow blows across, frost closes in quickly, and Wren says something like "There's no way over. Not without gear."
- **It looks endless:** more mountains fade into the haze beyond the ridges, and cannot be reached.
- **A reason to stay:** Tomas cannot walk and Ines is somewhere in the valley. The only way in or out is by air, so the helicopter is the only escape.
- **As built in Godot** (`godot/scripts/border.gd`, the numbers are Claude's): the wind, blowing snow and biting cold begin at 80% of the way from the middle of the valley to the ridge, and are full at 95%. In the full wind he freezes in under 2 minutes. Checked by script over the whole map: on foot the only ways out were the two river beds, because the rivers have no ice. There he says "It's too fast. It never froze." and turns back to the bank.
- **On Day 1** there is a second, much smaller limit round the camp, so that the player does not get lost (user, 2026-12-25, who left the way it works to Claude). Tomas calls after Wren 42 m from the fire. At 54 m Wren stops, looks back, says he cannot leave Tomas, and the screen goes dark while he walks back. It ends when Day 2 begins. In Godot: `HOME`, `CALL` and `TURN` in `day_one.gd`.
- **Rule:** anything that looks climbable is climbable, so the border must look impossible from far away.

## Layout for the full game (agreed by the user, 2026-12-24)

Drawn as an interactive map in `docs/map/index.html`, proposed by Claude and agreed after the user had the meadow moved to the left. Its `height(x, y)` is the shape of the land: 1 map unit is 2 m, the lake's ice is at 0, and the whole map is 2.4 by 2.1 km. Checked by script: every day's route can be walked, and nothing across the lake can be reached from the wreck without the ice, and there is no way out of the valley on foot.

- The player cannot go inside the mine. It is only seen from a distance.
- The fifth mountain has the best view in the game at the top, the most dangerous climb, and nothing else.
- The valley stays 2.4 by 2.1 km.
- A second river, the outlet, runs out behind the eastern cliffs. It closes that side, and carries the poison out of the valley.
- The river is plain grey above the mine and bright blue below it.

| Place | Where | What it needs |
|-------|-------|---------------|
| The wreck | First mountain, lower slope | Just above the meadow |
| The meadow | Lakeshore, below the wreck | Flat, with a cliff edge nearby and fog that rolls in from the lake |
| The lookouts' camp | Second mountain, across the lake | Ines's cave above it |
| The station | Third mountain | Far enough away to fill Day 3 |
| The mine | Fourth mountain | Where the brightest blue water comes from |

### Why the valley has this shape

- **The ice is the only way over.** The cliffs and the outlet river close the east, and the gorge closes the west.
- **The water gives the mine away.** Plain grey above the mine, brilliant blue below it: anyone who looks closely can solve the mystery early.
- **Home is always in sight.** The wreck faces the camp and the ledge outside the cave over open ice, so the light, the binoculars and the smoke of Wren's fire all work.
- **The fog has one path.** Sunrise strikes the lake and fog spills south on to the meadow, between the cliff edge and the ice.

### Every place on the layout

From the map page, in its units (1 is 2 m, x to the east, y to the south). It was written for the first plan of five days, so its days do not match `story.md`, which is right about what happens when.

| Place | x, y | What it is | When it matters | What it needs |
|-------|------|------------|-----------------|---------------|
| The wreck | 600, 820 | Home for all five days. It sits on the slope just above the meadow, facing the lake. | Every day. The fire, Tomas, the radio and the cut fuel line. | A shelter inside the hull for the storm; Room for a fire beside Tomas; A clear view to the camp and the cave |
| The tail | 622, 872 | Torn off uphill, with the medical kit inside. | Day 1. The first full view of the valley, at sunset. | A gap in the trees facing the lake |
| The meadow | 535, 757 | The flat bench above the shore. It is the circle on the lookouts’ map: the place Tomas was meant to land. | Day 3, hunting the elk in fog. Day 5, the trap. | Flat ground about 120 m across; An easy way down to the ice, and up to the wreck; Trees at the edge to hide Ines |
| Cliff edge | 622, 728 | Where the meadow side ends and the ground falls to the ice. | Day 3 teaches the player to hear it. Day 5 lets them use it. | A sound of its own: wind and echo; Loose stones to throw |
| Flagged path | 714, 520 | The lookouts’ safe way over, marked with small yellow flags. | Found on the map on Day 2, used on Days 3 and 4, moved on to thin ice on Day 5. | Flags the player can pick up on Day 5; Cloudy, thick ice underneath |
| Thin blue ice | 575, 552 | The clearest, most beautiful and thinnest ice, over the deep middle and where the river runs in. | Day 2, the race back at sunset. | Cloudy and clear ice that can be told apart on sight; No fish below and no birds above |
| Lookouts’ camp | 770, 395 | Two beds, a map and binoculars, straight across the lake from the wreck. | Day 2. Ines’s scarf is under a crate. | Line of sight to the wreck for the binoculars; A way past it that keeps out of view, for Day 3 |
| Ines’s cave | 905, 335 | Her shelter, high above the camp. The light on the first night came from here. | Day 4. Wren finds her. | A ledge outside, where her light can be seen from the wreck; Hidden from the camp below |
| Avalanche slope | 838, 340 | Perfect, untouched snow between the cave and the way down. | Day 4. A gunshot brings it down. | Open ground with no trees; A path across it that is close to silent |
| Weather station | 480, 185 | Where Ines worked. Wrecked, with snow blowing in. | Day 3. Her notes, the company radio, and the view of the lake at sunset, with the blue spreading from the river’s mouth. | A ledge with a view over the lake to where the river runs in; A climb that feels long but has no dead ends |
| The mine | 225, 440 | Dug into the fourth mountain. The river turns blue as it passes. | Seen from a distance. The player never goes inside. | An entrance that is clearly closed off; A spot on the gorge rim where the change from grey water to blue can be seen |
| The gorge | 330, 548 | Too deep to climb and too fast to freeze. It closes the western shore. | All days. Tomas warns about it on Day 2. | Walls too steep to climb; A viewpoint where the player can see it is hopeless |
| The cliffs | 782, 570 | They drop straight into the lake, and the outlet river cuts behind them. | All days. They close the eastern shore. | No ledge that looks climbable |
| Fifth mountain | 170, 800 | Not part of the story. On Wren’s side of the lake, so it can be climbed from Day 1. | Any day, if the player chooses to explore. | The best view in the game at the top, and nothing else; The harshest cold and steepest slopes |

## Layout, as built (Claude's choices, free to change)

- Five peaks in a ring around a valley, with a frozen lake in the middle. The player can walk anywhere within 860 m of the centre.
- The crash site is on the lower slope of one mountain. The watchers' camp is on another, across the lake.
- The straight line between them crosses the ice, so the short way is the dangerous one. Walking round the shore is safer and longer, which the decisions above replace.
- A gap in the trees at both ends keeps the camp's light visible from the wreck.
- Trees stop near the summits. Snow begins at about 122 m.
- Nothing is on the other three mountains yet except forest, branches, berries and rocks.

## How places are made

| Part | Where in `game.js` | Notes |
|------|--------------------|-------|
| Mountains | `PEAKS`, `rawHeight()` | Position, height and width of each peak |
| Flat ground for a place | `CRASH`, `CAMP`, `shaped()` | Add a new place to the lists that level the ground, and to `clearing()` to keep trees off it |
| Trees, rocks, grass | `scatter()` | Drawn in chunks, so what is off screen is skipped |
| Props | `put()` | Built from simple coloured shapes |

- After moving a place, check the slope on the way to it. The camp first stood higher up, and the way there was so steep that the player slid off.

## Look

- **Trees do not stand in an even pattern** (user, 2026-12-24). Some places, like the meadow, have no trees, and some are packed more densely.
- Fully realistic (user, 2026-12-24, `look.md`), with long shadows and light haze. The HTML prototype is still low-poly. Late autumn: gold birches and larches among dark pines, no snow on the forest floor until Day 4, white peaks.
- The sun, sky, haze and stars follow the hour. The game starts at 16:30, so the first thing the player sees is the best light of the day.

## Beautiful things that can kill you

| What | Danger | Built |
|------|--------|-------|
| The frozen lake | Breaks if you run. Thinner from Day 2 | Yes |
| Golden sunsets | Only minutes left to find warmth | Yes |
| Clear, starry nights | The deadliest cold | Yes |
| The slopes | You lose your footing and slide | Yes |
| Wildlife | Wolves at night, and a black bear at its den (`wildlife.md`). The elk hunt is not built | In part |
| Fresh snow | Hides crevices, can avalanche | No |
| Morning fog | Hides cliff edges | No |

## Open questions

- OPEN: Do the mountains have names?
