# Designs to choose from

**Status:** the sound marks, the goal icon, the map and the menus are picked and in the game; the rest is kept in case the user changes their mind.

Every design drawn so far, in words. To see them, double-click `map/index.html`: it works offline (only the lettering needs the internet), and has buttons to pick and copy. That page was also an artifact on claude.ai until the user asked for it to be deleted and the important parts kept here (2027-01-01). All designs are Claude's ideas. What was decided is in `look.md`.

## Showing sounds

Picked: V1, by kind, off at the start, without small pictures, always. Built finer than it is drawn here (`look.md`, "Showing sounds").

For a setting like "Visualize Sound Effects" in Fortnite. Claude would choose V1. Source: `map/sounds/`. They are also on an artifact of their own, at the user's request (2027-01-01): https://claude.ai/artifact/KGbrcDZWft62qTnEvY5NLd

| Id | Name | What it is | Good and bad |
|----|------|------------|--------------|
| V1 | Soft arc | A short curved line lights up on an invisible ring, and fades in about a second. Wide and faint is far away, short and bright is close. | Quiet, and clear at a glance. Nothing is on the screen when nothing makes a sound. |
| V2 | Full ring | A thin ring is always there, and the marks and small pictures appear on it. The closest to Fortnite. | The easiest to learn, but the ring never goes away. The pictures are part of this one. |
| V3 | Single dots | One round dot for each sound. The closer it is, the bigger the dot. | The smallest and calmest. Easy to miss on the white ice. |
| V4 | Sound spokes | Short lines stand around the middle and jump outwards where a sound comes from, like a music player. | Shows loudness very well. It looks a bit technical for this game. |
| V5 | Ripples | Three curved lines run outwards one after the other, like rings on water. | Lively and easy to understand. More movement on the screen than the others. |
| V6 | Arrowheads | Small arrowheads point outwards. One is far away, two are near, three are very near. | Distance can be read exactly. It feels more like an action game. |
| V7 | Glow at the edge | The edge of the screen glows softly on the side of the sound. Above is ahead, below is behind. | Keeps the middle free, and feels like part of the picture. Not very exact. |
| V8 | Line at the edge | A thin bright line slides along the edge of the screen and stops at the sound. | Exact, and out of the way. You look at the edge of the screen to read it. |
| V9 | On the strip | The mark goes on the strip at the top that is already in the game. A sound behind him shows at the end of the strip with an arrow. | Adds nothing new to the screen, and matches the map you picked. Exactly behind is harder to tell. |
| V10 | Trembling strip | The line of the strip itself starts to tremble where the sound is. | The most unusual, and it fits the game. Small and hard to see in a fight. |
| V11 | Pencil stroke | A rough curved stroke, drawn twice by hand, like the writing on the paper map. | Belongs with the map. It is thin, so it is the hardest to see on the ice. |
| V12 | Pictures only | A paw, a boot, a crack or a stone appears in the direction of the sound. | You know at once what it is. That takes some of the mystery away. |
| V13 | Words around him | A few words appear where the sound is: “Boots in the grass”. | The most exact, and the best for players who cannot hear. It is a lot to read in a fight. |
| V14 | Subtitle with an arrow | The sound is written at the bottom like a line of speech, with an arrow that turns. | Uses the subtitles that are already there. Direction is slower to read. |
| V15 | Frost | Ice crystals grow in from the edge of the screen on that side, and melt again. | Beautiful, but the game already uses frost for the cold, so the two could be confused. |
| V16 | Breath | A soft puff of mist drifts outwards in the direction of the sound. | The softest of all. It almost disappears in the fog, where it is needed most. |
| V17 | Ring on the ground | The ring lies flat on the ground around his feet, as if drawn in the snow. | Ahead and behind are easy to tell apart. It hides part of the ground. |
| V18 | Small dial | A little round dial in the corner. He is in the middle, and each sound is a dot at its distance. | Shows direction and distance together. It is close to a minimap, and you picked the strip instead of one. |
| V19 | Only what he cannot see | The soft arc, but only for sounds outside the picture. What is in front of him he has to find with his own eyes. | Keeps the screen the emptiest. In the fog it is a problem, because men right ahead get no mark. |
| V20 | At the place itself | A faint ring spreads from the spot where the sound is. If it is outside the picture, an arrow shows at the side. | Very natural. In the fog it gives the exact spot away, which makes hiding too easy. |

Also to choose: the colour (pale white, gold, or by kind; no bright red), with or without small pictures, off or on at the start, always or only when danger is near, and which sounds (animals, lookouts, cracking ice, falling stones, Ines and Tomas, birds, wind, his own steps).

How it would be built: every sound in the world already has a place, so `sound.gd` compares it with where Wren is looking, and the mark fades after about a second and moves when he turns.

## The goal icon

Picked: G1 in gold. Source: `map/maps/goal.js`.

| Id | Name | What it is | Good and bad |
|----|------|------------|--------------|
| **G1** (picked) | Diamond | A solid diamond with a small hole. Nothing else on the strip or the map has corners like it. | Very clear, and it stays clear when it is tiny. |
| G2 | Map pin | The pin everyone knows from maps on a phone. The point touches the exact spot. | Understood at once, but it feels modern for a paper map. |
| G3 | Pointing down | A bold arrow that points down at the place. | Says “here” in the plainest way. On the map it could be mistaken for your own arrow. |
| G4 | Guiding star | A thin star with four points, like one bright star to walk towards. | The prettiest, and it goes with the Carved lettering. It looks a little like a compass. |
| G5 | Pencil circle | A rough circle drawn twice around the spot, the way the lookouts circled the meadow on their map. | Fits the story best. It is close to the ring you have now, but looks drawn by a person. |
| G6 | Bullseye | A ring with a solid dot in the middle. | The smallest change from now, and stronger. It could be taken for a found place. |
| G7 | Boot prints | Two boot prints: go here. | Warm and easy to understand. The shapes are small, so it is harder to see quickly. |
| G8 | Stone pile | Three stacked stones, which walkers build to mark a path. | Belongs in the mountains more than any other. Some players may not know what it is. |
| G9 | Double arrow | Two chevrons that drop down towards the spot. In the game they could move gently. | Easy to see because it can move. It feels more like an action game. |
| G10 | The thing itself | The icon changes with the goal: the medical kit, a branch, the radio, the blanket. | The most helpful, because it tells you what to look for. Some work: every new goal needs its own icon. |

## The map

Each was drawn twice: M is what shows while playing, B the big map. Picked: M4 and B1. Source: `map/maps/maps.js`.

| Id | Name | What it is | Good and bad |
|----|------|------------|--------------|
| M1, **B1** (picked) | Folded paper | Wren’s paper map. The minimap is the bit he has folded to the top; opening it unfolds the whole sheet, with places written in by hand. | Easy to build. Looks the most like something he would really have. |
| M2, B2 | Round window | A small round view of the valley from above, in the game’s own colours. Opening it fills the screen with the whole valley. | Easy to build, and the easiest to read. Also the most like other games. |
| M3, B3 | Only lines | White height lines straight on the picture, with no box around them. Opening it blurs what is on the screen, like your Esc screen, and the lines spread across it. | Easy to build. Matches the blur and the Carved lettering you picked. A little harder to read over bright snow. |
| **M4** (picked), B4 | Directions only | No land at all. A thin strip at the top shows which way things are, and opening it shows how far away they are in minutes of walking. | Easy to build. The prototype had a strip like this. It does not show cliffs or rivers in the way. |
| M5, B5 | Compass and map in hand | A real compass in the corner instead of a minimap. Opening the map means holding the paper up in front of you, while the world goes on behind it. | Some work: the paper should move like a real object. The least help, and the tensest. |
| M6, B6 | Drawn as you walk | The paper starts empty. Land appears in ink only where Wren has been, so the map is the story of your own trip. | Some work: the game has to remember where you walked, and save it. The best reason to explore. |
| M7, B7 | Wiped from the frost | The map sits in a round patch cleared from frosted glass. Opening it frosts the whole screen, with the valley scratched into the ice. | Easy to build, the frost already exists. It must not look like Wren is freezing. |
| M8, B8 | The helicopter’s screen | The navigation screen from the wreck, glowing amber. The minimap is a small round gauge, and opening it shows the cracked screen. | Easy to build. Wren would have to take it from the cockpit first, which could be a small task on Day 1. |
| M9, B9 | Scratched into the wreck | The valley scratched into a piece of the helicopter’s yellow metal. Wren carries a small plate, and the full map is on the side of the wreck. | Easy to build. Dark on yellow is easy to read in any weather, but it is a strong colour to have on screen all the time. |
| M10, B10 | Lights in the dark | The valley at night. The land is nearly black, the thin ice glows blue, and your fire is the warmest thing on it. A strange light blinks where nobody has been yet. | Easy to build. The mood is close to the first night, but it looks the same by day. |
| M11, B11 | Tracks in the snow | A white model of the valley, with your own footprints across it. The forest is still gold in places. | Easy to build. Lovely with Day 4, when everything turns white, but bright at night. |
| M12, B12 | Two halves | On Day 1 Tomas draws you a rough map in pen, with only your side of the lake. On Day 2 you find the lookouts’ printed map and tape it on, with the meadow circled. | Some work, but it follows the story: the map gets better exactly when Wren finds theirs. |

## The menus

Picked: T2, E2, S2 and the Carved lettering. Source: `map/menus/menus.js`.

### Title screen

| Id | Name | What it is | Good and bad |
|----|------|------------|--------------|
| T1 | Golden valley | The view from the tail in warm light, with the title low on the left. The closest to what the prototype has now. | Easy to build. |
| **T2** (picked) | The camp at dusk | The wreck and the fire, already burning. Choosing Continue could move straight into the game with no cut. | Easy to build. The move into the game is some work. |
| T3 | Behind the mountain | The title stands in the sky and the peak cuts in front of it, so the mountain is bigger than the name. | Some work: the letters have to sit inside the 3D world. |
| T4 | By the fire | Close to the flames, with the menu in the dark beside them. It feels safe, which the rest of the game does not. | Easy to build. The fire already moves. |
| T5 | A light across the lake | Night, a small title, and every few seconds a light blinks on the far shore. Nobody explains it. On the first night the player finds out it is real. | Easy to build. |
| T6 | Frost creeps in | The screen freezes over while you wait. In the game, moving the mouse would clear it. It teaches the cold before the game starts. | Easy to build. The frost already exists. |
| T7 | The sun goes down | The longer you stay on the menu, the later it gets: gold, then pink, then dark. The prettiest moment is just before the cold. | Easy to build. The sun already moves. |
| T8 | The flight sheet | Tomas’s paperwork on a clipboard, with the menu as boxes to tick. It says there are no passengers, because Wren was never on the list. | Easy to build. New players will not get the clue, which is the point. |
| T9 | The valley map | The real valley as a paper map. The title is printed on it like a place name. | Easy to build. It shows the shape of the valley before the player has seen it. |
| T10 | Five days | Five tall windows, one for each day. A day gets its picture when you reach it, and you can go back and replay it. | Some work: needs saving, and a picture of each day. |
| T11 | One strip of light | Black, with one thin slice of the valley and the name. No menu until you press a key. | Easiest of all. |
| T12 | The forecast | A weather report, because of the name. Days you have not reached are unknown, and the nicest weather is the worst news. | Easy to build. Continue is simply today. |

### Esc screen

| Id | Name | What it is | Good and bad |
|----|------|------------|--------------|
| E1 | Quiet list | The game dims on one side and four words appear. Nothing else. | Easiest, and never in the way. |
| **E2** (picked) | Out of focus | The view blurs, like eyes losing focus, with the menu in the middle. | Easy to build. Common in other games. |
| E3 | Frosted window | The whole view frosts over and the menu sits in a patch that has been wiped clear. | Easy to build. The frost already exists. It must not look like Wren is freezing. |
| E4 | Film bars | The black bars from the cutscenes slide in and the menu sits in the lower one. The view stays completely clear. | Easy to build. The bars already exist. |
| E5 | Wren’s notebook | He opens a notebook: what he is doing on the left, the menu on the right, and the photo of Ines tucked in as something to look at. | Some work: someone has to write the notes. |
| E6 | Look at the map | Esc unfolds the paper map with the wreck marked and the menu beside it. | Some work, and it makes finding your way easier. That may be more help than you want to give. |
| E7 | The colour drains | The picture turns grey and stops. When you resume, the colour comes back first. | Easy to build. It says “stopped” with no effects or boxes. |
| E8 | Scratched into the wreck | Yellow metal with one scratch for every day survived. The menu is painted on like a warning label. | Easy to build. A nice small reward each day. |
| E9 | Small corner | A few words just above the health bar. The rest of the screen is untouched. | Easy to build. Good for screenshots, but easy to miss. |
| E10 | One line | A single line of text. Everything is one key press. | Easiest of all. The mouse is not used. |
| E11 | The day and the goal | The day in large letters, with what you were doing under it. Helpful when you come back after a week. | Easy to build. The goals are already written. |
| E12 | Look into the fire | If you pause beside a lit fire, the view settles on the flames. Anywhere else you get a plain pause. | Some work, and it needs a second screen from this list for everywhere else. |

### Settings screen

| Id | Name | What it is | Good and bad |
|----|------|------------|--------------|
| S1 | One plain page | Everything in one list. No tabs, because there is not enough to need them. | Easiest to build and use. |
| **S2** (picked) | Three tabs | Picture, Sound and Controls across the top. | Easy to build. Better if the list grows. |
| S3 | List on the side | The Esc menu stays where it is, and the settings open next to it. You never lose your place. | Easy to build. Goes well with E1. |
| S4 | See it as you change it | Half the screen stays the game, so you see what each change does. Try the brightness slider: it works here. | Some work, but the most useful one for a game with nights this dark. |
| S5 | Pilot’s checklist | Settings as a checklist on Tomas’s clipboard, with dotted lines from each name to its value. | Easy to build. Made to go with T8. |
| S6 | Helicopter dials | Each setting is a gauge from the cockpit. You would drag to turn the needle. | More work, and slower to use than a slider. The most fun to look at. |
| S7 | One at a time | One setting fills the screen. Left and right change it, up and down move to the next. | Easy to build, and works with a controller. Slow if you want to change several. |
| S8 | Three choices | Pick how it should look and get on with it. The sliders are behind “More”. | Easy to build. Useful because the full picture runs at 45 to 50 frames a second on your laptop. |
