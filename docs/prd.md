# Fairweather — PRD

## Overview
A first-person, story-driven survival game in a semi-open wilderness. Your helicopter crashes among five mountains, rescue is six days away, and you have to stay alive until it comes.

The name comes from the main idea: good weather is what you learn to fear.

## The heart of the game (user, 2026-12-24)
**Beauty is the warning.** The more beautiful the world looks, the closer you are to dying. The user wanted something that sets the game apart, and chose this from Claude's suggestion: "that's the heart of it". Every system should serve it.

Suggested by Claude alongside it, not decided:
- The land replaces the screen: no danger icons, only signs to learn. Partly decided: the health bar stays, and signs replace the other three (`survival.md`)
- The player gets better, not the character: no levels or skill trees
- On Day 6 the player uses the mountain's dangers against the false rescuers
- What saves you also exposes you: fire, smoke, footprints and radio calls show the watchers where you are
- Tomas gives advice you need but cannot fully trust
- Every beautiful danger has a clue the player could have noticed, so deaths feel fair

## Core Asks (user, 2026-12-24)
- **Setting:** mountains, in the wilderness
- **Semi-open world**
- **Six days:** the game takes place over six days, from the crash to the rescue (user, 2026-12-25; it was five). Day 5 is only for exploring, because the player had few chances to
- **Survival:** you are stranded on a wild mountain and have to last until then
- **Story:** a storyline and plot
- **Five mountains,** all forested, "maybe snowy near the top"
- **Beautiful but actually dangerous.** The mountains do not need to differ from each other: "that isn't the main idea of the story"
- **First person**
- **Built in Godot** (user, 2026-12-24). This replaces "HTML for now", which the Day 1 prototype was made in

## Story (Basic Premise)
The crash, the days of waiting and the promised rescue are the user's. The user also chose the conspiracy (2026-12-24), first suggested by Claude: the crash was sabotage, and the people coming to "rescue" you are the ones who caused it. The full plot was agreed the same day. See `docs/story.md`.

## Gameplay (Basic)
Claude's suggestions, built in the prototype and free to change:
- **Read the land:** when it looks most beautiful, be careful. There are few warnings on screen.
- **Survive:** keep warm, eat, and be under cover or beside a fire at night. See `docs/survival.md`.
- **Explore:** the story crosses two or three mountains. The others hold optional shelters, supplies and secrets. See `docs/world.md`.
- **One story:** the plot has a single path. Losing the injured pilot restarts the day.

## Scope
- **Start with a small playable prototype** (user, 2026-12-24). It covers Day 1 and the first lead of Day 2, and is built (`task.md` 1).
- Days 2 to 5 are sketched in `docs/story.md` and not built.

## How the idea took shape (2026-12-24)

The conversation the game came from, in order.

1. **The first question.** The user asked for ideas for a semi-open world game on a mountain or a couple of mountains in the wilderness. Claude offered five:
   - *Last Light:* a fire lookout solving a mystery from a tower
   - *Whiteout:* search and rescue against the weather. Claude's pick, with the lookout tower as home base
   - *Two Peaks:* two mountains where a change on one affects the other
   - *The Long Way Down:* a climb in reverse, starting at the summit after a plane crash
   - *Old Growth:* one intelligent animal that learns your habits
2. **The user's own idea.** None of the five was picked. The user proposed a game over five days, stranded after a helicopter crash, with rescue coming at the end, and asked for a plot. Claude wrote one called *Five Days*, with two contrasting mountains, Harrow (forest) and The Widow (ice and rock).
3. **Both forested.** The user wanted both mountains forested and maybe snowy near the top. Claude gave each its own kind of forest and moved the danger into the snowline.
4. **Five mountains, not different.** The user changed it to five and did not want them to be different, only beautiful and actually dangerous. This replaced Harrow and The Widow, their names and their themes. They became one continuous wilderness around a valley with a lake.
5. **The name.** Claude offered *Five Days* and *Fairweather*. The user picked **Fairweather**.
6. **The prototype.** The user asked for a small playable prototype, in HTML for now, first person, in its own folder in `src`.
7. **These docs.** The user asked for docs in the style of Windborne, holding the context of this conversation.
8. **The heart.** The user wanted to plan the game very well before building the world, and asked what could make it special. They chose "beauty is the warning".
9. **The plot.** Offered the conspiracy, something supernatural, or only you against nature, the user picked the conspiracy, and asked what the illegal mine is.
10. **The full plot.** Worked out together. The user brought the truth by Day 3 and the trap, the fog finale, the escape in the enemy helicopter, the knife and Tomas's change of heart, tried Wren as a soldier and dropped it, and agreed to the missing sister, the bribe and the hand-off.
11. **Time.** The user saw that a slow or fast player could break the plot. They agreed that the story moves the sun, not a clock (`survival.md`).

## Open Questions
- OPEN: Which of the undecided suggestions under "The heart of the game" are in?
- OPEN: Who is it for, and on which platforms?
- OPEN: How long should a full playthrough be?
