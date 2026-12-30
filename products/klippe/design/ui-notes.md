# Icons on buttons

Every button has an icon to the left of its word, in the same size as the word and in the same colour. One icon has one meaning everywhere. VoiceOver reads the word only.

| Button                 | SF Symbol                     | Why                                                          |
| ---------------------- | ----------------------------- | ------------------------------------------------------------ |
| Drive, Go to track 4/8 | `flag.checkered`              | Both start a track, and `.go` has it in the code already     |
| New run                | `plus`                        | Not an arrow in a ring, since new offers have that           |
| Endless                | `infinity`                    | As in the code today                                         |
| Code                   | `number`                      |                                                              |
| Copy the code          | `doc.on.doc`                  |                                                              |
| Buy Camper 14          | `cart.fill`                   | Before the word. Left out first when the button is too short |
| Remove Wings           | `trash.fill`                  | In red 0xA5101C, and the word in dark                        |
| Done                   | `checkmark`                   |                                                              |
| Drive on (paused)      | `play.fill`                   |                                                              |
| Give up this run       | `xmark`                       |                                                              |
| Settings               | `gearshape.fill`              | Icon alone                                                   |
| Share                  | `square.and.arrow.up`         | Icon alone                                                   |
| New offers             | `arrow.triangle.2.circlepath` | With the words "New offers" and the price                    |
| On from the workshop   | `arrow.right`                 | Icon alone                                                   |

Buttons in a system dialog have no icon. Large text: the icon grows with the word, and is left out when the two do not fit on one line. The names were written from memory, so check them in SF Symbols against the lowest system the app supports.

# Workshop, choice of track, front page and end page

Everything here follows what the repo owner has chosen. `board-workshop-8.png` is approved, with words on the button for new offers and no names in capitals. The boards to build from: `board-workshop-8.png`, `board-levels-2.png` (95 pictures), `board-signs-2.png` (choice of track) and `board-front-end.png` layout A. `board-tools.png` counts only for how the signs stand around the monster truck and the bus. Older boards are history. Paths below are from `ui/metals/klippe/Sources`.

## Metals (settled)

- **Rarity is what the whole sign is made of.** Common is matt green with a white picture. Uncommon is bronze, bright as copper, rare silver and legendary gold, with a dark picture. Bronze has round corners, silver cut corners, and gold cut corners and a groove. In grey only the groove tells silver from gold.
- Colour without the curve of a screen, and how rough: bronze 0.66 0.262 0.14 and 0.5, silver 0.86 0.89 0.94 and 0.25, gold 1 0.68 0.2 and 0.12. They reflect the sky, the horizon and the ground of the place and the hour.
- **The part on the car has the same metal** (`Metal(change, level:)`). Cloth, glass, tyres and the nut in the wheel keep their own colour. Turbo and Lamps are common, so they are never metal.

## Levels (settled)

- **The level is how many there are of one simple thing.** What is tall stands in a row, from left to right. What is wide lies on top of each other, from below and up. `Levels.swift` has all 95. A fourth level turns the sign to gold. "Level 2 of 4" is with the words when chosen.
- **An offer is drawn as what the car gets.** When it is chosen, the one by the car gets the ring and shows its new level.

## Workshop

**Above is for looking, and the bottom is for acting.** A touch on a thing for sale or a sign by the car only chooses it and shows its words. Nothing up there pays or removes, and there is no double tap. At the bottom are two buttons, and each does what it says with one touch.

**From the top on a phone upright, 402 by 874:** the car in the landscape to the edges, with the cog at the top right. The edge of the stone is at about 504. On the stone are the words to the left and the nuts to the right (536 to 640), three things for sale of 80 points (middle at 677) with the price below, and the two buttons (774 to 826). There are no cards, no title and no page colour. On a wide screen the car is to the left and the rest to the right, over a haze, and the buttons are on the stone. The cog is to the left on a phone on its side.

### The two buttons

| Chosen                                 | The large button                                                     | Green     |
| -------------------------------------- | -------------------------------------------------------------------- | --------- |
| Nothing, or the car itself             | Two arrows, "New offers" and the price. At once                      | The arrow |
| For sale, and can be bought            | Buy Camper, with the price                                           | Buy       |
| For sale, and too few nuts or no room  | "Buy Camper" and the price as text **without a plate**. Not a button | The arrow |
| A tool, and the choice is not complete | "Buy Weld" and the price without a plate. Not a button               | The arrow |
| A tool, and the choice is complete     | Buy Weld, with the price                                             | Buy       |
| A sign by the car                      | Remove Wings, with a red bin. Never green                            | The arrow |

- **The arrow goes on.** It is 64 points wide to the right, never moves and never changes. It works also when something is chosen, and nothing is bought then.
- **A touch elsewhere brings new offers back:** on the background, or on the chosen thing again. A touch on another thing chooses that one.
- **New offers with too few nuts** is also without a plate.
- **A car that is free** after an escape says "Take Buggy", without a price.

**The meaning changes under the thumb, so three things guard it:**

1. **A touch counts only for what the button said when the finger came down.** If that has changed when the finger is lifted, nothing happens. The same goes for the thing it was about.
2. **After Buy, Remove and new offers the place rests for half a second**, counted from the last touch on it. So quick touches in a row do one thing only, however many they are. After Buy and Remove the place is empty meanwhile, and new offers fade in. After new offers the plate stays and the price changes when the new things have landed.
3. **After something is chosen the button also rests, for 0.3 seconds.** The finger has to come down from the thing in any case, so it is not noticed.

The three looks are different too: green with a cart, pale with arrows, pale with a red bin and a word. The guard cannot stop somebody who waits and then presses without looking. That costs 3 nuts for new offers, and nothing more, since Buy and Remove always need a choice first. The times are proposed, and must be tried on a phone.

**Is one touch enough for Remove?** Yes. It takes two touches at two places, the sign and then the button, and the button has the name. The words say "Level 3 of 3. No nuts back" before it. So no question and no undo.

**Names that are too long.** The button is 298 points on an upright phone, 271 on a small one and 276 on its side. Junction is the longest name. With cart and a price of two digits it needs 266 and some air, so on a small phone the cart goes first (238). Remove Junction with the bin needs 247 and always fits. With large text, or when it still does not fit, it is two lines, "Buy 14" and "Junction", and the button grows upward. Both buttons then have the same height. The text never shrinks. `ViewThatFits` does this in that order.

### What the words and the car show

- **Nothing moves.** The place for the words is kept empty when nothing is chosen, and a thing that is bought leaves its place empty.
- **Words, three short lines:** name and rarity, what it does, and the level with what comes off. For a common one the rarity is not written.
- **It replaces:** a red stripe over the old one where it stands, and a dark frame on the car where the new one goes. The frame is behind the signs. **It raises:** a ring, and the sign by the car shows the new level. No sign moves before the buy.
- **No room:** "The car is full. Remove one first". The player touches one by the car, then Remove, and then the thing for sale again.
- **Too few nuts:** the price is pale on a dark plate, for all that cost too much and before anything is chosen. The words end with "8 nuts too few".
- **Parts left (proposed):** the luggage on the roof is one piece for each part that is left, and the game does this already. A touch on the car itself says "Rally, 3 of 4 parts left", and the large button stays new offers. The roof has no mark for the piece that is gone. Let the pieces keep their places, so that there is a gap, instead of moving together as now. Sail and Camper stand on top of the luggage, so the gap must be looked at with them.
- **Never more than three things for sale.** A tool or another car takes the place of an upgrade. Another car is a picture of it, "Buggy, another car", what is different, and which signs come off. If none: "All that is on the car comes along".
- **Signs for a track are not shown here.** They are at the choice of track. A third one on the road stays where it lies, since there is room for two. The workshop says nothing about it.

### Buying a tool

A tool is a blue sign among what is for sale, and is used when it is bought.

| Step            | Words                                                                   | By the car                                                      | The large button       |
| --------------- | ----------------------------------------------------------------------- | --------------------------------------------------------------- | ---------------------- |
| Weld is touched | One is lost, and another rises two levels. **Touch the one that rises** | Dashed ring on those that can rise. The others are pale         | Buy Weld, no plate     |
| The first       | Piston goes to level 3. **Touch the one that is lost**                  | Ring, and the new level is shown. Dashed ring on all the others | Buy Weld, no plate     |
| The second      | Piston goes to level 3. **Lamps is lost**                               | Red stripe                                                      | **Buy Weld**, green    |
| Buy             | None                                                                    | The lost one falls off, the other gets its new level            | Rests, then new offers |

- **While a tool is chosen, a touch on a sign by the car is part of that choice**, and never gives Remove. Pale ones do nothing. A touch on one that is chosen takes that choice back.
- **Copy and Swap need one sign.** Copy: "One rises a level", "Touch the one that rises", then "Piston goes to level 3". Swap: "One becomes another, one rarity higher", "Touch the one to swap", then "Lamps becomes an uncommon one". It cannot say which, since that is drawn when it is bought.
- **Copy costs more for a rarer sign** in the code. Its plate and the button show the lowest price with a plus, "12+", until a sign is touched. Those that cost too much are pale. Not drawn.
- **Leaving costs nothing:** the tool again, something else for sale, the background, or the arrow on.
- **Only offered when it can be used.** With too few nuts no choice starts, and the words say how many are missing.
- A turn of the car works all the time, and the choice is kept.

### VoiceOver and keys

- **The order:** nuts, what is for sale, words, signs over the car from the left, those under it, the car with its parts, the large button, the arrow. Each sign is read with name, rarity and level, since those are only pictures. A chosen one has the trait for selected.
- **The large button is one element that changes its label.** When something is chosen the words are read out, and then the new label. Focus stays on the thing. Without a plate it is read as dimmed, with the reason: "Buy Camper, 14 nuts, dimmed. 8 nuts too few". New offers is read "New offers, 3 nuts".
- **After Buy or Remove focus goes to the nuts**, and "Camper is on the car. 10 nuts" is read out. So a second double tap does not get new offers.
- **For a tool,** focus goes to the first sign that can be chosen, with the hint "Rises to level 3" or "Is lost". After the last one it goes to the button. The gesture for escape takes back.
- **Keys:** left and right in a row, up and down between the rows, and the thing that has focus is the chosen one. Return does what the large button says, Buy or Remove. With nothing chosen Return does nothing, and N gets new offers, so that a Return held from the road pays for nothing. For a tool Return takes the sign that has focus, and buys when the choice is complete. Escape takes back one step, and then chooses nothing. Tab goes to the arrow, and Return there goes on. After an act nothing is chosen, and Return must be let go before it works again. Delete removes the one that is chosen by the car.
- **Reduce Motion:** nothing flies. Signs and buttons are cut in and out, with the same rests.

### Where the signs stand

`World/Around.swift` places them, for any car, set, turn and screen. It takes the camera, the blocks of the car, and the room that is free. The app calls it when the car stands still.

1. The corners of all blocks are put on the screen, and give the outline of the car over and under, column by column.
2. **The end of each line** is the point nearest the middle of the part that is not behind anything. Wings ends far out on the nearest wing. Springs and Tripod end at fixed spots. A part that is behind gets a line to the outline, without a dot.
3. **Every way to share the signs between over and under is tried**, at most 64, each with and without the outer ones lower, beside the car. The shortest lines win. A sign over the car, a crossing, two that are too close or a line behind another sign cost 1000 points each. A sign on the wrong side costs 200: Steering, Springs, Splash and Tripod belong under, Wings, Sail, Camper and Lamps over. So four or more over the car is allowed, and rarely needed.
4. In a row the signs keep the order of their parts, 12 points apart and 9 from the outline, and 28 more over the roof when there is room. What is as tall as a sail has signs at its two sides.

Signs are 48 points on a phone upright, 44 on a small phone and on its side, and 64 on a Mac. Lines are 1.4 points with a paler edge.

**Tried:** 40 random sets of the most a car can hold, with random levels and lost parts, in 16 turns, for all seven bodies on four screens. That is 640 placings for each car, screen and size. Wrong means that a sign covers the car, is too close to another, or has a line that crosses another or goes behind a sign.

| Car                                 | 402 by 874, 100 % | 85 % | 375 by 667, 100 % | 85 %  | 75 % |
| ----------------------------------- | ----------------- | ---- | ----------------- | ----- | ---- |
| Rally, soapbox, trike, buggy, paper | 0                 | 0    | 0                 | 0     | 0    |
| Monster truck                       | 18.8 %            | 0    | 0.5 %             | 0     | 0    |
| Bus                                 | 0.5 %             | 0    | 12.5 %            | 0.8 % | 0    |

On its side and on a Mac nothing went wrong at any size. In a longer run, 100 sets, the rally car had 0.1 % on the small phone. The first two columns are tried again with the car as it stands on `board-workshop-8.png`.

**So the size is fixed for each car, and not for each set:** the monster truck and the bus at 85 % upright and at 75 % on a small phone, all others at 100 %. **When it still does not fit**, the placing with the fewest faults is used, and the car never jumps in size. A sign may then lie over a bit of the car. The rule tries never to lay one over another.

**The car is turned:** signs and lines go at once, and come back when it stands still. **The tilt and the pinch go back to where they were when the finger lifts, and only the turn stays.** The camera stands at 11 degrees. Kept at 35 degrees, up to 31 % went wrong for the rally car on a small phone and all of them for the monster truck.

### Large text

- **Up to the largest ordinary size:** the words need more room, so the edge of the stone moves up and the car is drawn smaller. This is set when the page opens and does not depend on what is chosen. Nuts stand above the name, and the buttons get two lines.
- **On a small phone with that text there is not room for all signs.** With the car at 75 % a sign still lay over a bit of the car in 36 % of the tries for the bus, 68 % for the monster truck, 11 % for the buggy and about 1 % or less for the others. It can be read and touched all the same.
- **The accessibility sizes:** the words take the place of the car while something is chosen, and scroll. Nuts are at the top. A choice for a tool needs the car, so then the words are only the last line, "Touch the one that rises", over the stone. That one is not drawn. A thing on the car that is chosen shows its words the same way, and a touch on the thing for sale or the arrows of VoiceOver leaves it.
- Prices grow to 27 points, and signs keep their size.

## Held signs at the choice of track (settled)

**There is room for two.** With two held the page says "Room for two" beside them, in small text, and nothing with fewer. It is the only place that says it. Not drawn.

**Sign then track, track then sign, or dragged.** The sign then stands ready by the road with a dashed edge, and is used when Go is pressed. Before that a touch takes it back, and dragging moves it. A sign at a track that is not driven goes back to the hand.

Nightfall, Roadwork, Quarry, Viewpoint, Shortcut and Market are known beforehand, so the picture and the nuts show them at once. **Detour and Forecast show something new.** The green button is then "Use Detour" with `signpost.right`, nothing changes before it is pressed, and Go comes after. In the code the ready sign is only kept in the menu, and `putUp` is called right before the track is chosen.

With two tracks and only one free of that sign, only one post rises. An item that can go nowhere stays pale.

## Choice of track (settled)

Nuts and sock on each (chosen). Name, signs and "Go to track 4/8" when one is chosen. The sock is 34 points on the dimmed ones and 56 on the others. Windy and Night have no sign of their own, since the sock and the picture show them.

## Front page and end page: A, the edge (chosen)

- **Front:** the car stands on the edge, in the place and at the hour of the next track. "Go to track 4/8" goes to where the run was. The first time there is only "Drive", and two marks for steering and jumping.
- **All eight done:** the car is in the air, and New run is the green button. **Last part lost:** the same car falls, seen from above. "Run over" is only said by VoiceOver.
- Both show how far, nuts, the longest jump, the highest × and the signs on the car. These signs have the same materials and marks as in the workshop, not the ones on the front and end board.
- The code stands at the top left. **Share** makes a picture on the phone with the car, how far, the signs, the logo and the code. No server.
- The page with all achievements is a wall of signs, C on the board, filled from Game Center. Achievements and a daily run there are chosen since, and the page is not drawn again after that.

## What the builder takes over

The experiment is a copy of the package from before the newest changes, so **move the parts by hand and do not copy whole files over newer ones**. `metals/b.sh` builds it on Linux.

| File                                                                                   | What                                                                                      |
| -------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| `World/Metal.swift`, `Plate.swift`, `Levels.swift`                                     | Take over. Metals, the shape of a sign, and the 95 pictures                               |
| `World/Around.swift`                                                                   | Take over. Where signs stand, with `blocks(from:to:)` and `point` on `Transform`          |
| `Shapes/Mesh.swift`: `cut`                                                             | Take over. A box with cut edges                                                           |
| `World/Orbit.swift`: `Stand`; `Camera.swift`: `stand`                                  | Take over. Where the car stands on the page                                               |
| `World/Blocks.swift`: metal for each piece, `hasOwnColour`, `stood`                    | Take over without the lines with `Shown`. `stood` must give the blocks to the app instead |
| `World/Frame.swift`: `earth`, `Instance(_:metal:)`; `metal` in `Klippe/Renderer.swift` | Take over. The shader has never been compiled                                             |
| `Preview/Painter.swift`: `metal`                                                       | Take over, so that pictures on Linux are right                                            |
| `Preview/Tries.swift`                                                                  | Worth making a test of: 0 wrong for each car at its size                                  |
| `World/Shown.swift`, `Shown.kind` and the other cars in `Blocks.swift`                 | Only for drawing. Where upgrades sit on the six other cars is guessed in `Shown.mount`    |
| `Preview/Export.swift`, `marks` in `Painter.swift`, all `.py`, `lv/`, `proposal/`      | Only for drawing                                                                          |

**Must change in the app:**

- `SignView` draws flat today. It needs the sign as a small 3D view as `NutView`, or drawn once to a picture for each hour.
- The car turns and the eye stands still, or the stone is not behind the words. Today the eye moves.
- **Where parts sit on the other six cars must be set**, and `Tries` run again after it.
- `Menu.swift`: `WorkshopView` has no cards, `KindView`, `BarsView`, title or page colour. `ItemsView`, the button for repair and the one for another car go away, and so does the menu `choices(for:)`. One value in the page says what is chosen: nothing, one for sale, one on the car, the car, or a tool with its signs. The large button is worked out from it alone, and `Run` hears of it when it is pressed.
- `Run`: `shelf` holds three things of three kinds: an upgrade, a tool or another car. Today a tool and a car come in addition. `.repair` leaves `options`, and `price` loses it. Buggy paid double for repair, so that drawback is gone.
- `Run.finish`: `suffix(held)` drops the oldest sign for a track. The third one must stay on the road instead, in `Game`.
- `Blocks`: the luggage keeps its places.
- `Run`: the longest jump, the highest × and all nuts of the run must be counted for the end page.
- `TracksView` has a chosen track, Go, a drag and the posts. `facts` shows both Night and Nightfall, and one is enough.
- `BRAND.md` says the car in the workshop is always in daylight, and that signs have one look. Both change. The row for brass: "The nut, and nothing else. It is matt and orange, has six sides and a hole, and carries no picture. Bronze, silver and gold are polished, and are only the sign of an upgrade and its part on the car. A metal sign always has a dark picture. Never a price, a times sign or a button."

## Measured, and not

**Contrast:** words on the stone 9.0 to 1, Buy 8.9 with a plate and 9.0 without, Remove and new offers 12.0, prices 12.0 on both plates. The dark picture on bronze is 4.7 at the worst spot, on gold and silver above 6, and white on green 5.5. These are pictures and not text. All that is touched is 44 points or more.

**Not checked:** nothing has been seen on a phone, in motion or with VoiceOver. The shader has not been compiled. A placing took about 6 ms on the machine here, and was not measured on a phone. The icon names are from memory. The drag at the choice of track starts 42 points above the lower edge, where iOS has its own swipe, so try that first.
