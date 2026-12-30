# Small movements in Klippe

A suggestion. Nothing here is built in the game, and nothing is decided. The numbers were tried in a copy
of the game's own code (`game/Sources/World/Motion.swift`, 60 steps a second), or in HTML for signs, numbers
and buttons. Films: `films/`. Frames of all fifteen: `board-motion.png`.

**The idea in one sentence:** the car is a thing with weight, and it is the car, not the glass, that says what
happened. Each movement says one thing the player must know, and takes something else away when it can.

## 1. Today

### What moves

| Where                   | What                                                                                                                                                       |
| ----------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Road, the picture       | The whole picture jolts at a landing (0.12 m) and when a part is lost (0.3 m). It tilts in bends and widens at a boost                                     |
| Road, the car           | Rolls in bends, the nose follows the jump, it leans on the wind                                                                                            |
| Road, the rest          | Every nut on the track swings ±0.3 rad, always. Trees, rings, weather, spray. A block that falls in the water                                              |
| Front page and end page | The car rocks                                                                                                                                              |
| Workshop                | A part comes from 6 m up in 0.6 s. A removed one goes in 0.35 s. A bought sign flies to the car in 0.5 s. The number counts. The camera follows the finger |
| Choice of track         | The chosen picture grows in 0.3 s. The windsocks                                                                                                           |
| Glass                   | The nut turns once in 0.5 s, × grows to 1.3 for 0.2 s                                                                                                      |
| Buttons                 | One style goes to 80 % opacity. The rest answer a touch with nothing                                                                                       |

### What changes without being felt

| What                      | Today                                                                           |
| ------------------------- | ------------------------------------------------------------------------------- |
| A nut or × is taken       | Gone in one frame. Nothing goes from it to the car                              |
| A part is lost            | Gone from the roof in one frame. The sound of it bouncing away has no picture   |
| Down to one part          | Looks as two parts do                                                           |
| A landing                 | The picture shakes. The car, which was what landed, does nothing                |
| Steering                  | The front wheels never turn, and the car slides sideways without pointing there |
| Getting up on a front     | Up in one frame                                                                 |
| A jump in the air is used | Nothing on the car says if one is left                                          |
| Gliding                   | Seen only as a slower fall                                                      |
| New offers                | Three signs become three others in one frame                                    |
| A level                   | One picture becomes the next in one frame                                       |
| A thing that comes off    | Slides away as if it was never fixed                                            |
| Buy with too few nuts     | A sound, and nothing to see                                                     |
| A sign put up at a track  | There in one frame                                                              |
| A track chosen            | The picture grows, the car does not know                                        |
| A thing is touched        | A ring, and the thing itself is silent                                          |

## 2. The fifteen

Numbered by what they give for the work, and the first five are to be built first. "Pace" is the spring's angular speed in rad/s and
"rest" its damping, where 1 does not swing. All springs are stepped by the game's own clock.

### 1. It settles on its springs. _Film 1_

- **Tells:** you are down, and how hard.
- **When:** every landing. Grows with the fall, so an ordinary one is small, and stays small the hundredth time.
- **How:** the body sinks, the wheels stay on the road. Pace 18, rest 0.45. The push is 0.40 × the speed down, counted to 8 m/s at most, and it sinks 0.2 m at most. Down in 70 ms, still after 350. In the air the body is 0.05 m up and the wheels hang 0.13 m. Nose: pace 14, rest 0.55. A boost lifts it 0.075 rad.
- **Takes away:** the jolt of the whole picture at a landing. The road ahead stands still, and it is the road the player reads.
- **Sound:** today's landing. **Haptic:** none.
- **Reduce Motion:** the body is fixed. The shadow and the sound say it.
- **Waits:** no. The wheels and the place of the car are the game's own numbers, only the body moves.

### 2. A part that is lost jumps off, and the last one knocks. _Film 3_

- **Tells:** what the fall cost, how many are left, and that one is left.
- **When:** every fall, right after the car is down again. The knock at every landing with one part left.
- **How:** the car comes down 2.5 m in 0.3 s (the film of the way back owns this). When it lands, the block leaps: 5 m/s up, 2.2 sideways, 2.6 forward, gravity 20, one bounce at 0.42. Out of the picture in about 0.8 s. The others hop once, 0.13 m at most, and **keep their places**, so the gap shows. The last one hops up to 0.34 m at each landing and lies askew.
- **Takes away:** the jolt at a lost part, and any count of parts on the glass.
- **Sound:** the part bouncing away, which there is today, at the moment it leaves. A dry knock for the last one. **Haptic:** none.
- **Reduce Motion:** the block is gone in one frame, and the gap is there. The last one lies askew.
- **Waits:** no. The car can be steered from the first frame.

### 3. Buttons go in. _Films 4, 5 and 8_

- **Tells:** the touch was felt, before anything else has happened.
- **When:** every button, every time.
- **How:** the face goes 3 pt down onto its own edge in 60 ms, and up in 120 ms. The edge is a darker tone of the button and is seen also when it is not pressed. Text and icon go with it. The place that takes the touch never moves. Finger off the button: up again, and nothing happens.
- **Sound and haptic:** none of its own.
- **Reduce Motion:** the face is darker while it is held.
- **Waits:** no. What the button does starts when the finger lets go, not when it is up.

### 4. A part is screwed on, and what must go comes loose. _Film 4_

- **Tells:** it is yours, where it sits, and what it cost you. What will come off is already loose when it is chosen.
- **When:** every purchase and removal. The same length each time.
- **How:** chosen: what will come off gives way once at its root (3.2 rad/s, pace 34, rest 0.22, 250 ms). Bought: the new part comes down from 3.4 m in 280 ms (cubic, ends slowly), stops 0.24 m over its place, and two brass nuts turn it down two turns in 180 ms, speeding up. When it is fast, the car sinks 0.06 m and the luggage hops once, 0.02 m. Still after about 300 ms more. The old one lets go after 80 ms, falls on the stone, bounces once and slides out, gone at 620 ms.
- **Sound:** a ratchet of four clicks, then the sound of a purchase when it is fast. **Haptic:** the one for a purchase, moved to when it is fast (460 ms). A removal has the same steps the other way, and no haptic.
- **Reduce Motion:** on and off in one frame, with the haptic at once.
- **Waits:** no. A new touch puts everything in its place at once. The nuts are paid at the touch.

### 5. The nut by the number turns when it pays. _Films 4 and 5_

- **Tells:** money went, or money came, and "not enough" without a word more.
- **When:** every change. Left when paid, right when earned.
- **How:** the number counts in 250 to 400 ms and the nut turns with it, 26° for each nut, half a turn at least and one turn at most. **Too few:** the nut is stuck. It jerks 18° and springs back (pace 48, rest 0.15, 200 ms), and the words "9 nuts too few" give way 4 pt with it.
- **Sound:** today's. **Haptic:** none for too few.
- **Reduce Motion:** the number changes. Too few: the words go to full strength for 0.5 s.
- **Waits:** no. The sum is right in the game at once.

### 6. The car points where it goes. _Film 1_

- **Tells:** the car heard you, and which way it slides. It makes Snow and Rain readable.
- **When:** always while steering.
- **How:** front wheels turn up to 0.45 rad (pace 28, rest 1). The body turns half of the real angle of the slide (pace 16, rest 0.8). The luggage slides 0.09 m the other way at most.
- **Sound and haptic:** none.
- **Reduce Motion:** kept, but without a swing (rest 1). It is steering, not decoration.
- **Waits:** no.

### 7. What is taken goes to the car. _Film 2_

- **Tells:** you got it.
- **When:** every nut and every ×.
- **How:** from where it hung, in an arc 0.55 m over the roof and down into the luggage, 240 ms, from 0.8 to 0.36 of its size. The luggage gives way once. Four at once at most: with the magnet the rest go in without a flight. With many in a row the arc is the same and does not grow.
- **Sound:** today's, at the moment of taking, not at the end. **Haptic:** none.
- **Reduce Motion:** gone in one frame, as today, with the sound.
- **Waits:** no. It counts at once.
- **A × that is lost** gets no movement on the road. That number belongs to the glass, which is being drawn anew.

### 8. New offers turn as signs do. _Film 5_

- **Tells:** these are new, and how rare each one is.
- **When:** every time.
- **How:** each sign turns once about its post, 260 ms, 50 ms after the one to its left. The new one is on the back. It goes 9° too far and settles in 200 ms. Its price changes when the sign is on edge. Uncommon and up is metal: light runs over it once, 290 ms. Common is paint and has none.
- **Sound:** one tin tap for each sign. **Haptic:** a legendary, as today.
- **Reduce Motion:** changed in one frame, without light.
- **Waits:** a touch counts for what is seen when the finger comes down. Before the sign is on edge (130 ms) it is the old one, and the touch does nothing. Signs and prices keep their places.

### 9. The part answers when it is touched. _Film 6_

- **Tells:** which thing on the car this sign is, and what it does.
- **When:** each touch on something on the car, and not again while it is chosen.
- **How:** its own movement, 350 ms at most:

| Part           | Movement                                                                    |
| -------------- | --------------------------------------------------------------------------- |
| Wings          | Beat once (9 rad/s, pace 17, rest 0.42)                                     |
| Lamps          | They light and fade once, 460 ms. Never a blink: the car has no face        |
| Springs        | The car sinks and comes up                                                  |
| Steering       | The front wheels go left and right, 0.5 rad                                 |
| Air jump       | The boxes swing                                                             |
| The car itself | The luggage hops one by one, 80 ms between. That is how many parts are left |
| The rest       | One short push where it is fixed                                            |

- **Sound:** one for each kind of material at most. **Haptic:** none.
- **Reduce Motion:** only the ring.
- **Waits:** no.

### 10. Two lamps for two thumbs. _Board_

- **Tells:** that two thumbs must hold, and which one is missing.
- **When:** every start on the road.
- **How:** while waiting, both tail lamps glow slowly, 0.8 s up and down. A thumb on the glass lights the lamp on its side (60 ms) and the car sinks 0.02 m there. Both: the car drives.
- **Takes away:** the sentence "Hold both thumbs", after the first three starts.
- **Sound:** a small click for each. **Haptic:** none.
- **Reduce Motion:** the lamp is dark or lit, and does not glow up and down.
- **Waits:** no, it is the player who is waited for. Keys and a controller light both.

### 11. The strap shows the wind. _Film 7_

- **Tells:** which way the next jump will push you, and how much.
- **When:** only on tracks with wind.
- **How:** a red and white strap on the luggage, 1.6 m. Hanging back without wind, straight out at full wind. It turns to the wind of the **next** jump when the car lands, and in the air it is the wind there is. 350 ms from side to side.
- **Takes away:** the windsock on the glass while driving. That one is far from the car, and the strap is where the eye is.
- **Sound:** the wind there is. **Haptic:** none.
- **Reduce Motion:** the strap stands still at its angle. The angle says it.
- **Waits:** no.

### 12. A track is chosen, and the car gets ready. _Film 8_

- **Tells:** this is where you go, and Go is all that is left.
- **When:** each choice of track.
- **How:** the car sinks 0.13 m on its springs and the tail lamps light in 60 ms. Still after 300 ms. Go takes over from there with the leap that is already drawn. Another track: the lamps go off for 60 ms, and it sinks again.
- **Sound:** none of its own. **Haptic:** the one for a track chosen, as today.
- **Reduce Motion:** the lamps light. The car stands.
- **Waits:** no. Go can be touched in the first frame.

### 13. A sign is tapped into the ground. _Film 8_

- **Tells:** it stands there now, and it can be pulled up.
- **When:** each sign put up. Seldom.
- **How:** down in 90 ms, then two taps at 90 and 200 ms, 7 pt deeper each. Then it swings 4° and stands still (pace 24, rest 0.22, 400 ms). Taken back: up in 120 ms without taps.
- **Sound:** the two taps. **Haptic:** none.
- **Reduce Motion:** there in one frame, with one tap.
- **Waits:** no.

### 14. A part moves when it works. _Board_

- **Tells:** that a jump in the air is left, and that the wings carry.
- **When:** while it is so.
- **How:** the air jump's boxes swing 0.62 rad down when the last one is used, and up again at the landing. The wings lift 0.24 rad at the root while gliding. Both 120 ms.
- **Takes away:** the need for a symbol for either on the glass.
- **Sound:** today's. **Haptic:** none.
- **Reduce Motion:** the same two positions, changed in one frame.
- **Waits:** no.

### 15. A level slides into place. _Board_

- **Tells:** it is the same thing, one more of it.
- **When:** each level bought or won.
- **How:** the new bar comes from above in 180 ms onto the ones that are there, and the sign gives way 6 % and settles in 150 ms. Where a level is not a bar more, the sign turns as in 8.
- **Sound:** one click, higher for each level. **Haptic:** the purchase.
- **Reduce Motion:** changed in one frame.
- **Waits:** no.

## 3. What they give against the work

Work: 1 is hours, 2 is a day, 3 is more. My own guess.

|                               | Gives | Work       | Always, seldom, smaller          | Touches           |
| ----------------------------- | ----- | ---------- | -------------------------------- | ----------------- |
| 1 Settles on its springs      | 5     | 2          | Always. As large as the fall     | `World`           |
| 2 A part jumps off            | 5     | 2          | Seldom                           | `World`           |
| 3 Buttons go in               | 4     | 1          | Always                           | `Klippe`          |
| 4 Screwed on                  | 5     | 2          | A few a workshop                 | `World`, `Klippe` |
| 5 The nut turns               | 4     | 1          | Always. As long as the sum       | `Klippe`          |
| 6 Points where it goes        | 4     | 1, after 1 | Always                           | `World`           |
| 7 Taken goes to the car       | 4     | 1, after 1 | Always. Four at most             | `World`           |
| 8 Offers turn                 | 4     | 1          | Always                           | `Klippe`          |
| 9 The part answers            | 3     | 2          | Not again while chosen           | `World`           |
| 10 Two lamps                  | 3     | 1          | Always. The words go after three | `World`, `Klippe` |
| 11 The strap                  | 4     | 2          | Only with wind                   | `World`           |
| 12 Gets ready                 | 3     | 1, after 1 | Always                           | `World`           |
| 13 Tapped into the ground     | 2     | 1          | Seldom                           | `Klippe`          |
| 14 A part moves when it works | 3     | 1          | While it is so                   | `World`           |
| 15 A level slides in          | 2     | 2          | Seldom                           | `Klippe`          |

**First: 1 to 5.** 1 makes the thing the rest stand on (a body that can move apart from its wheels),
and at the same time takes away the shaking picture. 2 says what the player must know. 3 and 5 are small and are
felt on every page, and 4 is the moment the workshop is for. **Then** 6 and 7, which are almost free after 1, and 8.

## 4. Rules for all

1. **It says one thing.** If the sentence "this tells that..." cannot be ended, it does not move.
2. **At most three things move for one touch:** the thing touched, what it does something to, and what it cost. On the road the car, one thing that comes or goes, and the strap. The road, trees and weather are not counted, and get nothing new.
3. **At most four loose bodies** in the world at a time. The fifth is not drawn.
4. **Lengths:** an answer to a finger starts in the first frame and is there in 60 ms. Small things 120 to 200 ms. Something that comes or goes 240 to 300. All that arrives is in place within 0.5 s, and what it hit may settle for 0.4 s more.
5. **Curves:** arriving ends slowly (cubic), leaving starts slowly. What has weight is a spring. Three are enough: _body_ 18 and 0.45, _thing_ 26 and 0.4, _exact_ 28 and 1.
6. **Once.** Nothing repeats. The exceptions are the lamps that wait for thumbs, the strap in wind and the car on the front page and the end page.
7. **A new touch wins.** All that is under way goes to its end at once. Nothing is queued.
8. **Nothing that can be touched moves its place.** A face can go in, turn or tilt, and its square stands still.
9. **The game counts first.** Nuts, parts and × are right in the first frame, and the movement is only a picture of it. No movement changes where the car is, how it jumps or what it hits.
10. **The wheels tell the truth.** They stand where the game says the car is. Only the body, the luggage and the parts move.
11. **As large as what happened,** and never larger because it is the first time. That is what makes the hundredth bearable.
12. **Reduce Motion:** the end is there in one frame, and each movement has a still sign of the same thing (a gap, an angle, a lamp, a word).
13. **Haptics are the four there are.** The one for a purchase comes when the part is fast. None for landing: it comes about once a second and would drown the four.

**Always still:** words, the places of prices and buttons, the arrow, signs along the road, the road itself, the picture at a landing, and nuts further than 40 m away.

## 5. Movements to take away

- The jolt of the picture at a landing and at a lost part.
- The swing of nuts further than 40 m away. They are dots there, and dots that shiver are noise.
- × that grows to 1.3 on the glass, if the new screen still has it.
- The sentence "Hold both thumbs" after three starts, if 10 is built.

## 6. What it asks BRAND.md to change

All of "Motion and sound" is marked proposed.

| It says                                                                                                | Asked                                                                                             |
| ------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------- |
| "0.5 seconds at most, once"                                                                            | Arrive within 0.5 s. What was hit may settle for 0.4 s more                                       |
| The windsock is at the top while driving                                                               | The strap on the car instead, while driving. The sock stays at the choice of track                |
| "Nothing in the menus moves by itself except the windsock, and the car on the front page and end page" | No change. All here is an answer to a touch                                                       |
| "Signs are still"                                                                                      | No change on the road. In the menus a sign may move when it is touched, bought, changed or put up |
| Brass is the nut and nothing else                                                                      | No change. The nuts that hold a part are nuts                                                     |

## 7. What it costs

The strap has 6 pieces and 72 triangles. Four loose bodies are fewer than 500. The rest moves what is drawn already. No new texture, light
or shadow. The springs are some twenty numbers in one value beside `World`, without memory being taken each frame.
`Driving` changes only by letting what is there be read: the slide, jumps left in the air, and if it glides.
The bots, records and the day's track are the same.

**Hard to see for a builder:** wheels that roll look as if they stand or go backwards at 24 m/s, so rolling is not
worth building. What sits on the bonnet cannot be seen from the driving camera. What must be known has to be at the back or on the roof.

## 8. All the ideas

Chosen ones are the fifteen above, made of these: **1** settles on springs, **2** wheels hang in the air, **3** nose up at a boost, **4** front wheels turn,
**5** the body turns with the slide, **6** luggage lags, **7** luggage hops, **8** lost part jumps off, **9** last part knocks, **10** nut flies in, **11** × flies in, **12** strap in the wind,
**13** lamps for thumbs, **14** air jump boxes swing, **15** wings lift, **16** buttons go in, **17** screwed on with nuts, **18** old part falls off, **19** what will go is loose,
**20** nut turns when it pays, **21** nut is stuck, **22** offers turn, **23** light over metal, **24** part answers, **25** luggage counts parts, **26** level slides in, **27** crouch at a chosen track, **28** sign tapped down.

Turned down or left for later:

| Idea                                                                    | Why not                                                                                                    |
| ----------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| 29 Just made it: the rear dips and stones fall                          | Drawn. The edge has left the picture within three frames, and nothing is seen. A sound would say it better |
| 30 Signs that swing on their posts along the road                       | They must be read at 24 m/s, and BRAND.md says still                                                       |
| 31 An aerial                                                            | One more part on a car with few, and it says nothing the strap does not                                    |
| 32 A door that opens                                                    | The car has none                                                                                           |
| 33 Dust at a landing                                                    | Hides the road just when it is read. The springs say it                                                    |
| 34 Tyre marks                                                           | The road is the palest there is, and must stay so                                                          |
| 35 Smoke from the exhaust                                               | By itself, and says nothing                                                                                |
| 36 Rolling wheels                                                       | Look wrong at speed                                                                                        |
| 37 Brake lights in bends                                                | The car does not brake. It would be a lie                                                                  |
| 38 Wipers in rain                                                       | The driver's view is not seen                                                                              |
| 39 Haptic at a landing                                                  | Once a second                                                                                              |
| 40 The picture shakes at a near fall                                    | Makes the next jump harder                                                                                 |
| 41 Slow motion at the last part                                         | Changes the game                                                                                           |
| 42 The price sign shakes                                                | Moves what is about to be touched. The nut does it                                                         |
| 43 Prices count up when offers change                                   | A price that is not true yet                                                                               |
| 44 Letters that drop into the code                                      | Slower to read, and only once worth seeing                                                                 |
| 45 The car looks at the finger                                          | By itself, and sweet once                                                                                  |
| 46 Something moves when nothing is touched for a while                  | The game asks for nothing                                                                                  |
| 47 Nuts that rain at the finish                                         | The board there owns it, and it is a party for nothing                                                     |
| 48 The car hops at a new record                                         | The board says it                                                                                          |
| 49 Weather on the workshop's stone                                      | Behind words                                                                                               |
| 50 Later: an achievement is screwed on with four nuts                   | Good and seldom. Wait for its page                                                                         |
| 51 Later: "Copy" becomes a tick                                         | Small and right. Take it with 3                                                                            |
| 52 Later: a dragged sign tilts after the finger                         | After 13                                                                                                   |
| 53 Later: nose up and rear down when getting up on a front, over 100 ms | Free with 1, but look at it on a phone first                                                               |

## 9. Not checked

- Nothing has been felt on a phone: no finger, no haptic, no sound. Lengths under 100 ms must be judged there.
- The films are from the software renderer, not from Metal. Frame time on a phone is not measured.
- The game's tests were not run. My copy does not have them.
- In film 7 the wind is set by hand to go from none to left to right. On real tracks it changes less between jumps.
- Film 3 has the short cloud of the way back laid over the suggested half. It is drawn in `transitions/`, and is not mine.
- In film 2 one × and in film 3 the falls are placed for the film.
- Film 8 is put together from the film of the leap, with the car's body moved in the picture. The renderer's own crouch is on the board. The leap at the end is that film's, and not mine, and the sign goes away when it starts, because it is only drawn on top.
- The signs, numbers and buttons in the workshop films are HTML over the renderer's picture, after `ui/board-workshop-8.png`. The numbers for × in the texts are not checked against the rules.
- iPad, Mac, a phone on its side and other cars than Rally are not drawn.
- The strap over wings and a camper is not drawn. It may need another place.

Rebuild: `b.sh` builds, `render.sh` draws the frames, `ui/layers.cjs` the signs and numbers, `film.py` the films, `board.py` the board.
