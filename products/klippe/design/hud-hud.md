# The nut and the windsock, built on `klippe/dial`

Way 1, one in each corner. `Hanging` moves it all, `Nut.drawn` and `Nut.times` draw the nuts, `Digits` cuts the numbers, and
`Sock(parts:of:).hung` draws the windsock, also on the pole in the workshop. The words are in `VOCABULARY.md`.

| Measured in the built game |                                                                                                                          |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| Number, contrast           | 9.9 by day, 10.1 at night                                                                                                |
| x, contrast                | 7.1 by day, 11.7 at night                                                                                                |
| Time to change a number    | Read after 0.09 s, still after 0.22 s                                                                                    |
| Triangles                  | About 7,000 of 52,000 to 100,000 in a view. The digits are cut once, when the game starts                                |
| Numbers                    | A track gave at most 12 nuts and x 4.55, and paid at most 96, in 160 simulated tracks. Four digits have room             |
| Pause button               | 280 points down on 402 x 874, below the windsock however it blows                                                        |
| The finish                 | The count begins 0.7 s after the car is over the line, while it rolls out, and is over at 2.75. A touch or a key ends it |

The table of the finish below is from the line, and no longer from when the car stands. What follows is how it was drawn.

## Round 2, as it was drawn

`board-nut-2.png`, `nut-2.mp4` (both ways, 8 seconds), `nut-2-slow.mp4` (the start with wind that turns, a fall and the finish).
Code of the drawings: `nutgame/Sources/World/CutTry.swift` (nut, thread, digits) and `RigTry.swift` (movement and places).
Round 1 (`board-nut.png`) is replaced. The finish is the nut itself, with no board.

- **1, two edges (`way=d`), recommended.** The thread comes down from the top edge at the left, the sock from the top edge at the right. The middle is free.
- **2, one bolt (`way=e`).** The bolt comes in from the left edge, with the nuts along it and the sock at its end.
- Both hang from a steel plate that the edge of the screen cuts through, with two bolts. Nothing is fastened to the car.

**Real sizes**, at the same distance (3 m) and one scale, 175 points to 1.0 on a phone of 402 x 874: thread 0.335, nut 0.51 across its
flats and 0.27 high (0.8 of the thread), x nut 0.47 across and 0.21 high, ring of the sock 0.46, sock 0.95 long. If the thread is 34 mm,
the nut is a 52 mm one and the sock a small one of 1 m seen at the same size as in a workshop window.

**x acts on the nuts.** The black square nut is x, and the brass one with the number rests on it.

- x up: the sign flies up in 0.24 s, the black nut screws itself up a side, and lifts the brass one. Height = `((x - 1) / 3) ^ 0.6` of 0.2.
- x at 1: blank, at the lowest place. x under 1: it hangs loose with a gap, and does not carry.
- A fall: x runs down the thread in 0.34 s, falls off, and the brass one drops after it. A blank one screws on after 0.62 to 1.1 s.
- Nut taken: one side, 60 degrees, a small jump. Never more than two sides behind. Spring 25, rest 0.5. x: 15, rest 0.6.
- Felt of the drive: at most 5 degrees to the side and 9 points down. Nothing moves when nothing happens.

**The cut.** Each digit is a mesh of three parts from one distance field: the brushed top, walls, and a floor with old paint. Drawn for this,
with straight ends and one width of line. A number on its way round gets shallow until it is in front. The nut is one mesh: a cone takes
the corners off, which gives the curved edge. Metal as `Alloy.reflected`, rough 0.34, colour (0.93, 0.48, 0.09). The nut on the road
must be this mesh too.

**Measured.** Number 32 points (30 with three digits, 28 at a choice), x 22. On 375 x 667: 23 and 20, at a choice 20 and 17. Contrast of the
number 7.5 to 11, of x about 7 by day and 5.7 at night, so the black metal must be darker at night when it is built.
**The pause button** must move under the sock in this place: y 184 upright. `Sock.right` and its tests change with it.

**Sound.** A nut: one dry tick of a ratchet, a little higher for each in a row. x: three quick ticks and a dull stop when it is tight.
A fall: ticks that run faster and lower, then nothing until it hits below. The finish: ticks up to the sum, and one deep stop.
**Felt in the hand** (decided): a fall, x screwed tight (0.36 s after the pick-up), a landing at the very edge. Never a nut.

## The finish, for whoever draws the signs beside the nut

Points on 402 x 874, from the top left. `t` is seconds after the car is over the line.

|                        |                                                                                |
| ---------------------- | ------------------------------------------------------------------------------ |
| The nuts               | x 26 to 132, y 0 to 166                                                        |
| The island             | x 138 to 264, y 11 to 48. Keep clear to y 62                                   |
| The windsock           | Drawn up out of the picture before `t` 0.5, so its place is free               |
| **Room for the signs** | **x 146 to 390, y 66 to 218: two rows of three, 72 each, 14 between**          |
| On its side, 874 x 402 | One row of six to the right of the nuts, x 200 to 690, y 24 to 88              |
| Smallest, 375 x 667    | x 116 to 363, y 20 to 160: two rows of three, 64 each                          |
| Mac and iPad           | One row of six, from the right side of the nuts + 24, at the height of the nut |

| `t`          | What happens                                                                                                    |
| ------------ | --------------------------------------------------------------------------------------------------------------- |
| 0.7          | The count starts, with the 5 of the finish. The first sign turns out, and the next ones 0.09 apart, at most six |
| 1.05 to 1.55 | x screws itself up, and the number runs to the sum                                                              |
| 1.55 to 1.8  | Still. The sum is read. The signs are away by 1.8                                                               |
| 1.8 to 2.04  | x runs down the thread and falls off                                                                            |
| 2.12 to 2.54 | The brass one comes off and falls to the nuts of the workshop                                                   |
| 2.35 to 2.75 | The thread is drawn up                                                                                          |

Agreed with the one who builds the signs: a view `Paid(game:run:time:)` that is placed here, with time 0 at `t` 0.7.
A touch ends it all at once, with the sum in the workshop.
Reduce Motion: the signs and the sum are there at `t` 0.5, stand 1 s, and are gone.

# What is on the screen while driving

For whoever builds it. Nothing here is built into the game. The drawings are made in a copy, `game/`, mostly in `Sources/World/Try.swift` (for drawings only, not to be merged).

- `board-hud-today.png`: today, the worst moments and every single thing with a number
- `board-hud-ideas.png`: three directions in the same six moments, and more of the recommended one
- `board-times.png`: four ways to show × in seven places
- `board-hud-motion.png` and `film-car-tells-it.mp4`: a jump, a pick-up and a fall, 9 seconds

## The quiet round, newest. Drawn, not built

The repo owner took the dial back: far fewer things, 3D models for what must be known, no noise. All about the dial and the corner
below is dropped. What still holds from there is the board at the finish and the seven finds.
Pictures: `board-quiet.png`. Films (`quiet-abc.mp4` has them side by side): `quiet-a.mp4`, `quiet-b.mp4`, `quiet-c.mp4`, the same 7.9 seconds of road.
Code for the drawings: `game/Sources/World/Quiet.swift`, chosen with `quiet=a`, `b` or `c` in `Preview`.

**The cut.** Which choice in the next seconds is worse without it?

| Thing                           | What it decides                | Verdict           | Where it is met instead                                   |
| ------------------------------- | ------------------------------ | ----------------- | --------------------------------------------------------- |
| Wind at the next jump           | Which way to steer in the air  | Stays             | A real windsock                                           |
| Parts left                      | The easy way or the hard one   | Stays, on the car | Luggage on the roof, a gap for each lost part             |
| ×                               | Nothing, more is always better | Goes              | It drops onto the roof. The board at the finish counts it |
| Nuts                            | Nothing until the workshop     | Goes              | The board and the workshop                                |
| Speed and ring                  | Nothing, the car has no brake  | Goes              | The engine, and the view that widens in a boost           |
| Light at the edges              | Little                         | Goes              | The same                                                  |
| Choices left and metres (Lamps) | Little                         | Goes              | Nowhere. Lamps needs another effect at each level         |
| Pause                           | Nothing about driving          | Hides             | It comes when no thumb is on the screen                   |

**A. The windsock stands at the landing. Recommended.** 3.4 m long on a pole of 4.2 m, half a metre outside the platform, 3 m in from
its edge, on the side the wind comes from. Where the road parts it is 10 m in, so that it is seen beside the signs. Only the one at the
next landing is there. All jumps have wind (1046 of 1046 on 150 tracks), so each landing has one.
**B. One at the top.** Placed from the camera and lit as the world. A band for each part, torn off in a fall. A car with 5 or 6 parts
needs more bands.
**C. On the car.** A rod on a hinge at the back of the roof, out to the side the wind blows to.

**Building it.** The sock is 9 instances of one mesh with 40 triangles, and two or three cylinders: about 1 % of a frame. The direction
of the cloth is the one in `Windsock.swift`. A also needs the place at a landing, and the sock in the track choice stays as it is.
The board at the finish has no plate to open from, so it comes down from the top edge.

**Pause.** A pause when both thumbs lift does not work: a long straight is driven without a touch, and `PhoneApp` keeps the screen awake
for it. So the button is drawn when no thumb has touched for about half a second, and goes when one does. It takes a touch only when it is
drawn. It is always there with VoiceOver, Switch Control or Full Keyboard Access. On a Mac it comes with the pointer, and Escape pauses.

**VoiceOver.** Wind, parts, nuts and × stay as elements that are not drawn, in the same order as today.

**Tried and taken away.** Threads of air over the gap (looked like sticks). A sock on a mast above the roof (hid the luggage and the road).
A flight of the × through the air (hid the landing). A sock behind the last jump.

**Not tried.** On a phone, by a player, or with a sock that changes side in the film: the wind is the same between two choices.
The wind of a hard way or an escape in the middle, and landings on the road below, have no place for the sock yet.

## Chosen by the repo owner

As passed on by the coordinator: everything in one place by the windsock. × is a number, "×2.5". The speed is a ring and no number. The finish pays on a board of some kind. No name is written in capitals. Parts are luggage on the roof, with a gap for each that is lost.

**The first round further down is kept for the inventory and the measurements. Its tins and its counting number plate are turned down.** So are `board-hud-ideas.png`, `board-times.png`, `board-hud-motion.png` and `film-car-tells-it.mp4`.

- `board-corner.png`: four ways to build the one place, and how they do
- `board-corner-dial.png`: the recommended one on its side, on a Mac and an iPad, at night, in dust and snow, with the largest text, without colour, with Reduce Motion, and three ways to pay
- `film-corner.mp4`: the recommended one. A jump, a nut, a ×, a fall that takes it, and then the finish that pays

## The dial

Sizes in points on an upright phone. From the right edge and the lower side of the Dynamic Island.

| Thing              | How                                                                                                                           | When it changes                            |
| ------------------ | ----------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------ |
| Dial               | 100 wide with a rim of deep water and one pale line. Its middle is 112 from the right edge and 70 down                        | Never                                      |
| Windsock           | In a window of evening. Moves in the wind, and stands still when the car has landed, as today                                 |                                            |
| Speed              | The ring in the rim, 0.72 of a circle, with today's colours and the mark at top speed. It says nothing else                   | All the time, but it is a small movement   |
| Parts              | The luggage of the roof, block for block, where the ring is open. A lost one is a dashed place. The last one has a green edge | A lost block goes when the car is put back |
| Nuts of this track | On the plate below, 20 points                                                                                                 | Grows for 0.2 s                            |
| ×                  | On the same plate, 27 points, 12 today                                                                                        | See below                                  |
| Pause              | 44, under the plate at the right edge                                                                                         | Gone after the finish line                 |

The nuts of the whole run are not there. Nothing is chosen with them before the workshop.

**× has three looks**, so that it is known without colour and without reading:

- ×1: no edge. It is quiet.
- More than 1: a pale edge.
- Under 1: pale with dark text, and turned 8 degrees.

**Picked up:** the plate on the road flies to the corner in 0.37 s and takes its place there, with a green edge for a second. **A fall:** the old × lets go and falls out of the corner in 0.9 s, and what is left stands in its place. That is ×1, or what Priority kept. **With Reduce Motion** nothing flies: the green edge comes at once, and the old × stands struck out below for a second.

**On the road** × is the same plate: a pale × on deep water with a pale edge. Brass is only the nut. The plate is 1.7 m wide, as today, and stands still.

**Sizes:** 1.35 at the largest text, 1.3 on a Mac and 1.4 on an iPad. On its side it ends 236 points down, above where a thumb rests.

**Contrast:** pale stone on deep water is 12 to 1, in all weather, since nothing of it lies on the sky. In the ring the darkest colours are near 3 to 1, and the pale mark tells where top speed is.

**VoiceOver:** one element, "6 nuts, times 1.5, 3 of 4 parts", as the hidden words today. The ring is not read.

**A weak spot:** in the last half second before a choice the plate still lies over the upper part of the right sign on an upright phone. The signs can be read long before that.

### The other three

- **The post** has the easiest ×, but is tall: too tall for the largest text on its side, and near the right thumb.
- **The plate** is the easiest to build, but covers both signs.
- **× in the middle** puts the number inside the thing that moves, and the windsock among the signs.

## Also in the pictures

- No symbols for boost, bends or upgrades, no "is now level N", and "New achievement" waits for the end page.
- Light at the edges is half as wide: 0.065 of the width in a bend and 0.135 in a boost.
- Two drawn thumbs in place of "Hold both thumbs on the screen to drive on". The sentence stays for VoiceOver. `transitions/` still shows the sentence.
- Piston has five lamps at the back of the car. One lights for each landing, and all go out after the boost. In the pictures each car has them. In the game only a car with Piston does.

## The finish

Recommended: **the plate opens.** Times are from the line, and fit the swing in `transitions/transitions.md`.

| Time         | What                                                                                                |
| ------------ | --------------------------------------------------------------------------------------------------- |
| 0 to 0.2 s   | The plate grows down to a board, 206 wide. The nuts of the track are on it. Parts and pause go away |
| 0.2 s        | The flag and what the finish gives. Other pay gets a line of its own                                |
| 0.4 s        | × and what it adds, or takes when it is under 1                                                     |
| 0.6 to 0.9 s | The sum counts up                                                                                   |
| 1.3 s        | The board goes, and the sum falls to where the workshop counts nuts                                 |
| 1.75 s       | It lands there, and that number counts up                                                           |

- `transitions` keeps its words for 1.1 s. This needs 1.3 s. The swing itself is not longer.
- A new touch goes to the end. Thumbs that were down already do not count, as they have it.
- With Reduce Motion the whole board is there at once for 1.3 s, and then the workshop.
- After the last track the same board leads to the end page.

The other two: **a board by the road** is large and part of the place, but the camera turns away from it after a second. **One line** is the fastest, but does not say what the finish gave.

## The seven finds

They need no words in the corner:

- **Old car and own part:** a block comes back in the dashed place, on the roof and in the dial at the same time.
- **The crate** stands on the back of the car. It must leave Piston's lamps free. A fall that takes it is seen on the car.
- **The road below:** a car that lands there has not fallen, so × stays. Nothing may drop out of the corner before it is sure.
- **The tunnel:** no wind inside, so the windsock hangs. The dark rim keeps the dial clear.
- **Horizon, and the big one:** nothing. The left half of the sky is free for them now.

## Not checked in this round

- No person has tried it, and nothing was seen on a phone. No tests were run.
- The corner is laid over pictures from the game, not built in SwiftUI.
- The signs in the pictures still have capitals, since the game's sign letters are only made in capitals. Small letters must be made.
- Only one type of car was drawn. Five and six parts are drawn in the dial, at 0.8 of the size, but not on the roof.
- × and nuts with one thumb, and the keys on a Mac, are as today.

---

# The first round

## How it was measured

Simulated drivers, 60 runs each, not people. The numbers below are for the middling driver who goes for ×: 334 tracks of 68 seconds, with the rules of `klippe/weather`. `Count.swift` repeats the timing in `Top.swift`. All results are in `count-now.txt`, and with the new upgrade rules in `count-new.txt`.

- At least one thing pops up on the glass in 59 % of the time, two or more in 33 %. The most at once is five.
- 46 times a track something pops up or goes away. The speed changes 9 times a second.
- Half of the jumps come within 1.3 s of the last one.
- Signs at a choice can be read in 9.5 % of the time. In 12 % of that something pops up beside them, and 17 % with the new rules.
- × ended at 2 or less on 94 % of the tracks with the new rules.

## Inventory

The numbers are those on the board.

| Nr  | What                                  | When and how long                                  | Decision it helps, and is there time               | Said elsewhere                    | Verdict                                                |
| --- | ------------------------------------- | -------------------------------------------------- | -------------------------------------------------- | --------------------------------- | ------------------------------------------------------ |
| 1   | Windsock                              | Always, still when landed                          | Which way to steer in the next jump. Yes           | Dust and rain drift, less clearly | Keep                                                   |
| 2   | Speed ring                            | Always                                             | None                                               | Road, engine, camera              | Remove                                                 |
| 3   | Speed in km/h                         | Always, larger 31 % of the time                    | None                                               | As above                          | Remove                                                 |
| 4   | Nuts of the run                       | Always, does not change in a track                 | None, used in the workshop                         | Workshop                          | Remove                                                 |
| 5   | Nuts on this track                    | 72 % of the time, large for 2 s, 4.6 times a track | Small: what is at stake                            | Sound                             | Move to the number plate                               |
| 6   | ×                                     | With 5. Up 1.1 times a track, lost 0.3             | Take a risk or not. Too small to read in the drive | Sound                             | Move to the car, as tins                               |
| 7   | Symbols for boost, bends and upgrades | 15.8 a track, 2 s each, 32 % of the time           | None, it has happened                              | Light, sound, camera              | Remove                                                 |
| 8   | Parts                                 | 3 s after a change, always with the last. 7 %      | Take care                                          | The roof                          | Remove. The last part gets lamps                       |
| 9   | Choices left and metres               | Always with SCOUT, later LAMPS                     | Little: 1 or 2 more ways                           | Nothing                           | Move to posts by the road                              |
| 10  | "X is now level N"                    | 3 s, 0.28 a track                                  | None                                               | The sign just passed              | Remove. Show it on the car                             |
| 11  | "New achievement"                     | 6 s, once for each                                 | None, and it covers the road                       | End page                          | Wait for the end page                                  |
| 12  | "Hold both thumbs"                    | After a pause or a call                            | How to go on. Yes                                  | Nothing                           | Two marks for the thumbs. VoiceOver keeps the sentence |
| 13  | Pause                                 | Always                                             | Yes                                                | Nothing                           | Keep                                                   |
| 14  | Light at the edges in a bend          | 14.5 % of the time                                 | Where in the bend it pays to be. Yes               | Tone                              | Keep, half as wide                                     |
| 15  | Light at the edges in a boost         | 8.5 a track, under 1 s                             | None, but it is joy                                | Sound, camera                     | Keep, half as wide                                     |
| 16  | Signs at a choice                     | 2.9 a track, about 2 s                             | The largest choice there is. Just enough time      | Road shape                        | Keep, and leave them alone                             |
| 17  | Bars for rarity on signs              | With 16                                            | Hard to read in time                               | Metals in the new rules           | Goes with the new upgrades                             |
| 18  | Weather over the ways ahead           | Before the signs                                   | Which way. Yes                                     | The sign                          | Keep                                                   |
| 19  | Arrows in bends                       | Each bend                                          | Steer. Yes                                         | The road                          | Keep                                                   |
| 20  | Dark edge, posts, the landing         | 30 a track                                         | When to jump. Yes                                  | RUMBLE                            | Keep                                                   |
| 21  | Shadow of the car                     | Each jump                                          | Where it lands. Yes                                | Nothing                           | Keep                                                   |
| 22  | Nut over a gap                        | About 5 a track                                    | Where to aim. Yes                                  | Nothing                           | Keep                                                   |
| 23  | × in brass                            | 1 or 2 a track                                     | Where to aim. Yes                                  | Nothing                           | Change to a tin                                        |
| 24  | Parts on the roof                     | Always                                             | Take care. Yes                                     | 8                                 | Keep                                                   |
| 25  | PISTON and others at the front        | Always                                             | None, never seen from behind                       | Nothing                           | A row of lamps at the back for PISTON                  |
| 26  | What falls, rings in the water        | About 1 a track                                    | None, but it says what it cost                     | 8                                 | Keep, and give × the same                              |
| 27  | Camera, engine, tones                 | Always                                             | Speed and landing. Yes                             | Nothing                           | Keep                                                   |

Haptics while driving are only RUMBLE. Nothing here changes that.

**Missing today:** what the next fall would take, what × did at the finish, how near PISTON is to its boost, and that holding glides, the first time (the card before the first track shows steering and jumping only).

## The worst moments

- **A. Five at once.** Boost, large speed, new nuts, the last part and what SCOUT says, 11 m before a jump. The light covers a third of the road on each side. Such a moment is rare, 0.01 % of the time, but three or more at once is 6 %.
- **B. A sentence at 86 km/h.** A new achievement covers one of two signs. Six seconds is four or five jumps.
- **C. The finish.** × multiplies the nuts, and nobody sees it.
- **D. On its side.** Plates lie where the left thumb is, and × is 12 points high.

## Three directions

|               | 1. The car tells it                                                                       | 2. One place                                    | 3. The road tells it                                          |
| ------------- | ----------------------------------------------------------------------------------------- | ----------------------------------------------- | ------------------------------------------------------------- |
| On the glass  | Windsock, pause                                                                           | Windsock with parts as a ring, one plate, pause | Pause                                                         |
| Lost          | Speed as a number, the nuts of the run                                                    | Speed, what PISTON counts                       | Knowing it at any time, wind well ahead                       |
| To build      | Medium. Plate, tins, lamps and board in the world, and the rear of each car               | Small. `Top.swift` only, and the board          | Large. Boards in the making of tracks, and socks at the edges |
| To draw       | 1 more batch and 7 more shapes with half a tin, of 2,373. The glass draws less than today | Less than today                                 | 3 to 4 more batches while a board is seen                     |
| Colour blind  | Count and shape, no colour                                                                | Count and shape                                 | Numbers and count                                             |
| Does not hear | All is seen                                                                               | All is seen                                     | All is seen, but late                                         |
| Reduce Motion | Tins hang still, lamps stay lit                                                           | No change                                       | No change                                                     |
| VoiceOver     | The same words as today, from one hidden element                                          | As today                                        | Must be made                                                  |
| On its side   | Good. The plate is about 25 points wide, and its number about 12 high                     | Good                                            | Boards are small                                              |
| Mac           | Good                                                                                      | The corner is far from the car                  | Good                                                          |

**Recommended: 1, with the board at the finish from 3.** The eyes are on the car and the next edge already. 2 is the fallback if the car cannot carry it, and it can be built first, as the tins and the board are the same.

### How the first one works

- **Number plate**: nuts on this track, as they were collected. Three digits must fit.
- **Tins**: see × below.
- **Roof**: one block for each part, as today. With one part left both rear lamps blink slowly, about once a second, and stay lit with Reduce Motion.
- **Lamps**: only with PISTON. One lights for each landing, and all go out at the boost.
- **Finish**: a board. One line for the car, one for each tin, and the sum. Lines come one at a time, and all at once with Reduce Motion. A touch goes on at once.
- **Waiting**: two thumbs drawn as in the card before the first track.
- **LAMPS**: three posts before a choice, with three, two and one stripe. The choices left are a small plate under the signs.
- **Contrast** on the plate: 6.6 by day, 7.8 at night, 6.2 in rain, 6.5 in snow and 3.3 in a dust storm. The number is large on an upright phone, where 4.5 is enough. The plate and the tins must take less dust, and be brighter on a phone on its side.

## × on every screen

One idea everywhere: **a tin on a string behind the car.** Homemade, it can be counted, it rattles, and it falls off.

- No tin is ×1. A whole tin is the pay once more. Half a tin is 0.5, and the length goes in quarters.
- One flat tin, across the car, is under 1. It is another shape, so it is not told by colour.
- At most four tins, which is ×5.

| Where                    | What it must say                         | How                                                                |
| ------------------------ | ---------------------------------------- | ------------------------------------------------------------------ |
| On the road              | Here is more pay                         | A tin at the edge                                                  |
| Driving                  | How high now, and what a fall would take | The tins on the car                                                |
| Picked up                | It changed                               | A tin swings in from the edge, and there is one more rattle        |
| A fall                   | It is gone                               | They tumble down with the part                                     |
| PRIORITY                 | What is kept                             | The kept tins sit in a holder                                      |
| TOWING                   | × paid for the fall                      | The tins go, the part stays                                        |
| TOLL, VIEWPOINT          | More of it                               | Two tins side by side on the road                                  |
| STEERING, HOMING         | A lower start                            | In the workshop a tin is flattened when it is bought               |
| SOAPBOX                  | A higher start                           | Half a tin hangs there from the first                              |
| Workshop                 | What the next track starts with          | The car has it on                                                  |
| Text on a sign or card   | The rule                                 | "Keeps some tins after a fall", "The track starts with a flat tin" |
| Choice of track          | Nothing                                  | × belongs to the drive                                             |
| The finish               | What it was worth                        | A line for each tin. **Exact**                                     |
| End page, shared picture | The best of the run                      | The car drags its best tins. A touch says "×3.5". **Exact**        |
| Achievements             | A high ×                                 | A sign with tins, on the end page                                  |
| Pause, VoiceOver         | Now                                      | "×2.5" in words. **Exact**                                         |

Exact numbers are only where the player stands still: to check the pay, and to compare a record.

Not chosen: **as today** (exact but small, no feeling of loss, and brass is to mean nuts only), **one big nut that grows** (2 and 2.5 look the same, and it hides the car), **× on the number plate** (exact and cheap, but one more number to read, and it takes the place of the nuts). If the tins are turned down, the number plate is the best of these.

A weak spot: 0.75 and 0.5 are both one flat tin, and hard to tell apart in the drive. The finish says which.

## Meeting the work of the others

| Work            | Fits                                                                             | Collides                                                                  | Should be done differently                                           |
| --------------- | -------------------------------------------------------------------------------- | ------------------------------------------------------------------------- | -------------------------------------------------------------------- |
| Upgrades        | Start at 1 means no tins. MAGNET pulls tins. BRINK gives tins with the last part | HOPPER at level 3 takes 0.1, which cannot be drawn                        | Keep every × in quarters. Say "tins" in texts if the tins are chosen |
| New cars        | The rear is what is seen in the drive                                            | Each needs a plate, hooks for four tins, five lamps and a roof with parts | Leave that room in all six                                           |
| Workshop        | Metals for rarity, brass only for nuts                                           | Today's brass × breaks that rule                                          | Hang the tins on the car there                                       |
| Road in phrases | The car can be read in the tightest phrase                                       | Direction 3 needs the calm road that is to be cut                         | Keep about 2 s of calm road before the signs                         |
| Weather         | The car holds in rain, snow and at night                                         | Dust hides the plate                                                      | Less dust on the car itself                                          |
| End page        | It already has the car and the highest ×                                         | It must tell more: achievements, and tins in place of a number            | Draw the car with its best tins                                      |
| Game Center     | A daily run wants no interruptions                                               | Its own banner may come in the drive                                      | Send achievements when the run ends                                  |

## Not checked

- No person has tried it, and nothing was seen on a real phone. No tests were run.
- Time for each frame was not measured on a phone, only the number of shapes.
- Tins on SOAPBOX, TRAILER and the new cars, and with a spoiler, are not drawn.
- The rattle is not made. It must not hide the tone at the edge.
- The thumbs, the blinking lamps, the finish text and the workshop and end pages are laid over the picture, not drawn by the game. The end page is only an idea of it.
- iPad is not drawn. Posts for LAMPS are not drawn.

## The camera in a fall

16 falls in each of the six places, upright and on its side, with the real camera at `3e331500` (`rock/Sources/Preview/Inside.swift`). The eye is inside
something for at most 0.07 s: desert (0.23 s in all), roofs (0.10) and forest (0.07), only upright. Never in canyon, peaks or sea, or on its side.
