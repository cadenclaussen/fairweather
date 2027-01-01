# Survival

**Status:** a first version is built. Every rule and number here is Claude's choice, set by reasoning and a scripted playthrough, not by a person playing.

## Decided (user, 2026-12-24)

- The player has to survive until rescue on the sixth day.
- The mountains must be actually dangerous.

## Time: the story moves the sun (user, 2026-12-24)

The user asked how every plot point can fit into the days when a player may be slow or fast. Claude suggested this and the user agreed.

- Each day is split into parts. The next part cannot start until its plot point has happened.
- **Too slow:** the sun moves naturally within a part, then almost stops at the end of it and waits. The cold keeps getting worse and Tomas weaker, so waiting far too long loses the day and restarts it.
- **Too fast:** the player has free time to gather wood, hunt or explore. Sitting by the fire skips ahead to the next part.
- **Between days:** the player can only sleep once that day's story is finished, and sleeping always starts the next day.
  The player can only sleep once the fire has been fuelled to a certain amount (user, 2026-12-25). As built for Day 1 (the numbers are Claude's): the blanket appears by the fire after the light across the lake, and the fire needs 5 branches. Until then the blanket says how many are missing. In the morning the fire is nearly out, he is a little cold, and his health is as it was.
- **Saving:** the game saves by itself, and Continue goes on from the same moment after it has been closed (user, 2026-12-25). Dying goes back to the start of the day, except on Day 2 after he has left for the lake: then it goes back to when he left (user, 2026-12-24).
- The exact time is not shown, only the day. The player judges the time by the sky.
- On Day 6 the helicopter's landing triggers the fog.

As built in Godot (`godot/scripts/evening.gd`): the sun takes 12 minutes from early afternoon to full night. Claude chose the speed, and the user played it and found it all right (2026-12-24). Day 1 starts later than that, with the sun already low (0.30 of the way), because the user usually finished the story well before night, and sleeping then made no sense (user, 2026-12-25; the exact hour is Claude's). Once the ration bar is shared, resting by the fire makes it get dark 5 times faster, following the "too fast" rule above. It waits at golden light until Tomas is treated, at sunset until the fire is lit, and at dusk until the radio call is over. After that it runs on to full night.

As built in the prototype, which does not follow this yet:

- One hour in the game is 60 seconds. The game starts at 16:30 on Day 1, and dawn on Day 2 is 06:30.
- Sleeping passes an hour every second.

## The body

- The health bar stays on screen, because it is useful to track (user, 2026-12-24).
- Only eating gives health back. Sitting by the fire does not (user, 2026-12-25). The only food in the Godot game so far is the ration bar on Day 1. The HTML prototype still heals him while he is warm and fed.
- Warmth, food and stamina have no bars. Signs replace them (suggested by Claude, agreed by the user, 2026-12-24):

| | Starting | Getting bad | Critical |
|---|---|---|---|
| Warmth | Breath shows | Frost grows in from the edges of the screen, hands shake | Frost closes in, colours fade to pale blue, steps slow, health drops |
| Stamina | Faster breathing | Heavy breathing, a heartbeat, the view sways | He cannot run until he catches his breath |
| Food | Stomach growls | Tires quickly, gets cold faster | He stumbles, vision dims, health drops |

- Wren needs one proper meal a day. Without it he starts the next day weaker, colder and slower.
- When the story waits for him at the fire on Day 1 (three times), the game says so: the heading is "Stay by the fire with Tomas", the strip points there, and Tomas calls him back after 12 seconds away (asked for by the user, 2026-12-25; the words and number are Claude's).
- A heading only appears once the talking that explains it is over (user, 2026-12-25).
- Something in the story must tell the player to get food, such as Tomas saying to go and gather some (user).
- Suggested by Claude, not discussed: a small icon beside the health bar shows why it is dropping, Wren speaks once at each stage, every sign has both a picture and a sound, and a setting brings the bars back.

As built in Godot (`godot/scripts/cold.gd`), warmth and health only. The numbers are Claude's:

- The air cools as the sun sinks. From warm to frozen takes 7 minutes at sunset and 4.5 at night. In the early afternoon nothing is lost.
- A full fire warms him from frozen to warm in 20 seconds within 3.5 m (40 was a little too long: user, 2026-12-25), and less and less out to 7 m.
- When things happen, from fully warm, standing in the open and dry:

  | Sign (warmth left) | Sunset | Night | Night, 1 fur | Night, 3 furs |
  |---|---|---|---|---|
  | Frost at the edge of the screen (72%) | 1:58 | 1:16 | 2:31 | 5:02 |
  | "Getting cold." (62%) | 2:40 | 1:43 | 3:25 | 6:50 |
  | Shivering, slower knife (50%) | 3:30 | 2:15 | 4:30 | 9:00 |
  | "I can't feel my hands." (32%) | 4:46 | 3:04 | 6:07 | 12:14 |
  | Slower steps (20%) | 5:36 | 3:36 | 7:12 | 14:24 |
  | "Have to... get warm." (8%) | 6:26 | 4:08 | 8:17 | 16:34 |
  | Frozen: health begins to fall (0%) | 7:00 | 4:30 | 9:00 | 18:00 |
  | Dead | 8:30 | 6:00 | 10:30 | 19:30 |
- Frost starts below 72% warmth, shivering below 50%, and pale colours and slow steps below about 20%. At nothing, health runs out in 90 seconds.
- Wren speaks once at each stage. The cold waits during cutscenes.
- Standing in the flames burns away all his health in 4 seconds in a full fire, slower in a small one, and Tomas shouts at him. Rolling through burns him for a moment too (asked for by the user, 2026-12-25; the numbers are Claude's).
- When health runs out the screen goes dark and Day 1 starts again (`story.md`).
- **Stamina** (`_breathe()` in `scripts/player.gd`): he runs for about 28 seconds before he must stop. From half of that on, his breath comes faster and the view heaves a little ("Less head movement" calms it). Worn out he says so and can only walk, until he has 40% back: about 4 seconds standing still, longer walking. Sliding and rolling cost nothing. Running for his life on Day 2 he lasts more than twice as long, so that the wolves can always be outrun. No heartbeat or breathing is heard: nobody breathes aloud in this game yet (`sound.md`).
- **Hunger**: on the morning of Day 2, until the hare is eaten, he gets cold 25% faster and tires 40% faster. There is no sign of its own for it yet.

As built in the prototype:

| Bar | Falls | Comes back |
|-----|-------|------------|
| Health | Injuries, or warmth or food at zero | Slowly, while warm and fed |
| Warmth | Faster at night, higher up and when wet. The wool blanket slows it, and bear furs slow it (one halves it) | Beside a lit fire |
| Food | 4 an hour | Berries, 9 each |
| Stamina | Running and jumping | Walking or resting |

## Fire

- 5 branches build one (B), anywhere flat enough and off the ice. It starts with 3 hours of fuel.
- Each branch adds 1.25 hours, up to 10. The player carries at most 14.
- You can only sleep (R) at night, beside a lit fire, after using the radio. You wake if it goes out.
- A fire filled to the top at nightfall still dies before dawn.

As built in Godot: five branches light the fire in the ring of stones by Tomas, and Wren carries no more than those five. The cold and feeding the fire were proposed by Claude and agreed by the user (2026-12-25). The numbers are Claude's:

- One branch burns for 75 seconds, so five last about 6 minutes. The ring holds ten.
- Under about three branches the fire shrinks, and gives less warmth and light. Tomas calls out when it is low and when it is out.
- E puts wood on while it burns or glows. Once it is out, any number of branches lights it again.
- Burnt branches turn up again under other trees, where the player is not looking, so the wood never runs out.

## Food

Proposed by Claude and agreed by the user (2026-12-25), who questioned berries: if hunting is coming, food from a bush takes away the reason to hunt.

- There are no berries in the Godot game. They were only in the HTML prototype.
- **Day 1, the ration bar:** Wren finds the last one in the wreck and shares it with Tomas by the fire. It gives back some health, once. There is nothing else to eat that night, so losing health matters.
- **Day 2 onwards, snares:** he looks for hare tracks, sets a snare and comes back later. The hare is cooked on the fire. The first snare always catches something, so that a hurt player is never left with no way to heal. After that, where it is set decides.
- **Day 3, the elk:** one big hunt, not repeated. He tracks it through the fog by its footprints (added by the user) and its blood. It could feed them through Day 4. As built (2027-01-01): eating it gives him all his health back, as the hare does on Day 2. OPEN: does it still feed them on Day 4?
- Hunger is about one real meal a day. It is not a bar to keep topping up.

As built in Godot: the ration bar and the first snare. The numbers are Claude's: Tomas thinks of food after 12 seconds together by the lit fire, once the radio call is over, and half a bar gives back 40% health. The hare gives back all of it, once. It needs three branches in the fire and strong flames, and wood in his hands does not count (the user found that it could be cooked on a dying fire, 2026-12-25). The first snare always catches a hare, after an hour that is skipped. Setting more snares, and where they are set deciding, is not built yet.

## Dangers

- **Ice:** strain builds over the deep middle, quickly when running. It groans, then cracks, then breaks. Going through costs health, soaks you and leaves almost no warmth.
  In Godot (suggested by Claude, agreed by the user, 2026-12-24; built in `scripts/lake.gd` and `scripts/crossing.gd`): he survives the first fall, drags himself out soaked and freezing, and has to turn back or hurry on. A second fall kills him. White ice always holds. On the clearest ice he has about 19 seconds standing still, 7 walking and 2 running. Soaked, he has about 3 minutes unless he gets to Tomas's fire or the warm ashes in the camp (Claude's numbers).
- **Sliding:** on white ice he slides while R is held (user, 2026-12-24). In Godot (`scripts/player.gd`, Claude's numbers): up to 9 m a second, where running is 4.2. He goes the way he looks, turns slowly, and glides on a little when R is let go. Back brakes harder. He stops by himself before the shore. He slides over dark cracks up to 11 m wide if there is white ice behind them, and brakes by himself before wider ones, because being stopped by every small patch was annoying (user, 2026-12-25). The key stays on screen from his first step on the ice until he has slid (user, 2026-12-25).
- **Carrying branches he cannot roll** (user, 2026-12-25).
- **Slopes:** past a slope of 1.25 (about 51 degrees) you slip, and a fast slide hurts when it ends.
- **Falls:** landing hard hurts.
- **Wolves:** two, at night, once Tomas is treated. They keep away from fire, stop while you look at them and close in when you look away. A bite costs 15 health, then that wolf backs off for 9 seconds. In Godot they can be fought with the knife, and run off when he reaches the fire (user, 2026-12-24). Built for Day 2 in `scripts/race.gd`: a bite costs 10% health. The user found them far too hard: they tracked him down, outran him and could not be killed (2026-12-24). So now every cut that lands counts and stops the attack, three kill a wolf, and the other one then runs off. They are slower than he is when he runs, and give up when he has left them behind (Claude's numbers). Their eyes do not glow: that was too creepy (user, 2026-12-24).
- **The knife:** left click slashes. Fighting should be interesting without being the whole focus of the game (user, 2026-12-24). See "Fighting".

## Fighting (proposed by Claude, agreed by the user, 2026-12-24)

The knife is built, and can be tried in a practice scene against a wolf. In the story he has it from the moment the hare is dead, and left click uses it from then on (user, 2026-12-24). The game says once which button it is. If he is carrying the hare, he hangs it on his belt first. The wolves at the end of Day 2 are the first fight.

One good cut beats five wild ones. Fights are rare and short, and are won by watching.

- **Slash (left click):** a quick cut, always from his right to his left. It used to alternate sides, but the user did not like the swing back (2026-12-24). After a miss he is open for a moment.
- **Timing:** a wolf drops low and growls before it lunges. A cut that reaches it stops it, before, during or after the lunge. Too early, from too far away, misses, and it bites.
- **Dodge:** the roll. Rolling past a lunge leaves its side open for a deeper cut.
- **Tiredness:** wild swinging makes each cut slower and weaker, heard in his breathing.
- **Cold:** shivering slows his hands.
- **Two wolves:** they hold back while he looks at them, so one keeps his eyes while the other circles behind.
- **Full hands:** slashing drops the branches he carries.
- **No health bars for enemies:** a hurt wolf limps, bleeds and backs off, and the third cut kills it.
- **The blood is shown** (user, 2026-12-25: "make the wolf fight look a lot more real"). Each cut opens a wound where the knife hit, and blood runs down the coat, flies off the knife, drips behind the wolf and gathers under it when it is dead. It stays dark red (`look.md`).
- **The lookouts in the fog (Day 3, Claude's choice):** standing still he is noticed within about 8.5 m, walking 11 m, crouched and still 3.4 m, crouched and moving 6 m, and about half of that behind their backs. Running, sliding and rolling are heard at 26 m. There are about two seconds between the warning and the shot. He does not use the knife on them.
- **Later:** the same moves against one wolf in the whiteout of Day 4, and quiet attacks from behind in the fog of Day 6.

As built (Claude's numbers, to be changed once the user has tried it):

- It growls for 0.8 seconds, and the lunge takes half a second. A click works from about 0.1 seconds before it leaps to 0.2 after: a moment of 0.32 seconds.
- Three good cuts and it has had enough. A deep cut counts as two, a graze that comes too early as a quarter.
- After a hit he is ready again in about 0.6 seconds, after a miss in 0.9. Worn out and frozen, everything takes nearly twice as long.
- After it is rolled past, its side is open for 1.9 seconds, long enough to roll, turn and run at it.
- His tiredness shows in his hand, which sinks and heaves. It is not heard yet, because there are no voices or breathing so far (`sound.md`).

## The bear

It can kill him, is hard, and can be killed (user, 2026-12-25). When it warns and when it attacks is in `wildlife.md`. As built (Claude's numbers):

| Attack | Its sign | Costs | What to do |
|--------|----------|-------|------------|
| Paws, one to three blows | A paw goes up, 0.4 seconds | 20% health each | Step back, or roll |
| Bite | The head goes low, 0.3 seconds | 16% | Step back |
| Charge | It gathers itself, 0.9 seconds | 30% | Roll out of its way. Then it is open |
| Rearing up and slamming down | It stands up, 0.95 seconds | 36% | Get away or roll. Then it is open |

- **Tough:** fourteen ordinary cuts. A deep one, while it is open, counts as two. Only a deep cut stops it.
- **Its fur** (user, 2026-12-25): if he kills it he gets warm fur, and loses heat half as fast. As built: he takes it with E from the dead bear, in a scene of about half a minute (user, 2026-12-26: "go ahead and build that scene"). He kneels, cuts the hide along the belly, pulls it back, and swings it over his shoulders, with E for each of the three. Most of the work passes in the dark. If the bear lies in its den, on a steep place or against a tree, the screen goes dark first and he has dragged it to where he can kneel. It halves every loss of warmth: the air, wet clothes and the wind at the edge of the valley. It does not help Tomas. It is seen on his sleeves.
- **More furs** (user, 2026-12-25: each fur he picks up makes the cold weaker). There are three bears. With one he loses heat at 1/2 the speed, with two at 1/3, with three at 1/4, and with the old bear's as the fourth none at all (the last two are Claude's numbers).
- **The knife:** he can draw it near the bear from the morning of Day 2, before the hare is caught.
- **Saving:** the game is not saved while it is angry. A dead bear stays dead.
- In the checks a careful player wins 8 times of 8 in about 20 seconds, but hurt, and one who only hacks away wins 0 of 8. The user has not tried it yet.

## The old bear

The hardest fight in the game (user, 2026-12-26). The numbers and his two attacks are Claude's (2026-12-28) and are in `old_bear.gd`.

- **He is bigger:** 1.21 m at the shoulder, and he takes 24 points of wounds. His left eye is blind.
- **Throwing snow:** he scrapes the snow twice, reaches far back and sweeps it into Wren's face. Wren sees nothing for a moment, and he comes at once. Answer: look away, roll or step aside. Then he stands open. He does it a bit more often than at first, about four times in a fight with Wren's own knife (user, 2026-12-28: "a bit more, not too much though").
- **Wheeling round:** once he has lost a third of his strength, he backs off to take a run. If the charge misses, he slides round in the snow and charges a second time. Answer: do not run up to him after the first roll. After the second he is out of breath, and open for two seconds.
- **The blind side:** on his left he notices less, turns more slowly and needs about a second longer to strike.
- **Asleep:** crouched, Wren can come close enough for one deep cut. Walking or running wakes him.
- **How hard:** in the check, a player who watches him wins at least 5 of 8 fights with either knife, in about 40 s with his own and 20 s with the trapper's. One who only clicks loses every time.
- **His fur** is taken in the same scene as the others. With four furs Wren loses no heat at all, wet or not, and warms up by himself in about three minutes.

## Tomas

As built in Godot (`_look_after()` in `scripts/cold.gd`, the numbers are Claude's): from gathering the first wood until the meal on Day 2, he loses strength while the fire is out, faster the colder it is. In full night he lasts about 6 and a half minutes. He says so three times, at 65%, 38% and 15%, and is seen to shake, sink forward and close his eyes, and his breath gets thinner. A good fire gives him everything back in 75 seconds. If he dies the screen says "Tomas froze", and the day starts again. On the way to the lake and back it does not count: there the story looks after the fire.

- He weakens until treated, and at night without a lit fire near him. He recovers slowly beside one. If he dies the player loses, and starts again at the beginning of that day (user, 2026-12-24). The prototype still lets the story go on.

## Open questions

- OPEN: Is it too hard, too easy or too slow? Needs a person to play it (`playtest.md`).
- OPEN: Should there be difficulty settings?
- OPEN: Does Wren dying also restart the current day, as Tomas dying does? Claude assumes yes. In the prototype it restarts Day 1.
