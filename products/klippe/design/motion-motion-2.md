# Small movements in Klippe, second round

Suggestions only. Nothing here is built, except that the 14 from the first round are on `klippe/motion`. Films are in `films-2/`, and `board-motion-2.png`
has all sixteen. "Today" in the films is the game with what is already decided: the new car and no light at the edges of the screen. The windsock and the nut at
the top are left out of the films, since nothing here changes them.

Ten **explain** something, and six **give life**. Paces and rests are as in `motion.md`: _body_ 18 and 0.45, _thing_ 26 and 0.4, _exact_ 28 and 1.

## 1. The map: where it is still, or not explained

| Place or moment                           | Moves today or is decided                          | Still, or not explained                                            | Here          |
| ----------------------------------------- | -------------------------------------------------- | ------------------------------------------------------------------ | ------------- |
| First start                               | Two drawn thumbs, then tail lamps                  | Nothing missing. The thumbs are the lesson                         |               |
| Front page                                | The car at the edge, the passage into the track    | The land is still                                                  | 8, 13, 16     |
| Settings                                  | Switches                                           | What a setting does is only in words                               | Next in line  |
| Pause and going on                        | Lamps glow until both thumbs are there             | Nothing missing. Nothing may move here                             |               |
| Choice of track                           | A sign is tapped down, the car leaps in            | **What the sign did.** The picture is changed in one frame         | 6             |
| Workshop, something for sale              | Turned signs, nuts that turn, the part screwed on  | **Whether it fits what the car has.** Two words apart in two texts | 3             |
| Tools: Weld, Swap, Copy                   | A ring, a red line                                 | **What comes out of it**, before it is paid                        | 5             |
| A level in the workshop                   | The sign turns                                     | Nothing missing                                                    |               |
| A level on the road                       | The part is larger, in one frame                   | **Where it came from.** The sign was passed a second before        | 1             |
| Upgrades that work together               | Each part answers, all in one frame                | **Which one began it**, and which only counted along               | 4             |
| Inside of a bend                          | The light at the edges is gone                     | **Where the inside is, and that it works.** Nothing tells it now   | 2             |
| × changes                                 | The thin nut turns                                 | Told, by the nut and by 4                                          |               |
| Nut picked up                             | The nut turns one side                             | Nothing missing                                                    |               |
| A landing                                 | The springs                                        | **How close it was**                                               | 7             |
| A fall                                    | A band torn off, or not                            | **Why no band went**, with Towing or Priority                      | 10            |
| Last fall, end page                       | The passage, the plate falls in                    | Nothing missing                                                    |               |
| New run                                   | The passage                                        | What is kept. The plates are, the car is not                       | Turned down   |
| Finish                                    | The board counts nuts, finish and ×                | **Which upgrade paid**                                             | 9             |
| A find: old car, own part, crate, big one | Decided in `plat/curious.md`                       | Not mine to add to                                                 |               |
| Forced tracks                             | Being drawn in `boss/`                             | Not mine to add to. 8 and 11 must be off in a power cut            |               |
| Wall of plates                            | Leans, turns, bolts                                | Nothing missing                                                    |               |
| Daily run, leaderboard                    | Apple's own page                                   | One try. A word says it better                                     | Turned down   |
| The land while driving                    | Leaves and trees sway a little in one place of six | Bushes, stones, boats, windows and all else stand still            | 8, 11, 13, 14 |
| The land behind the workshop              | Nothing                                            | It is a picture                                                    | 15            |
| Waiting                                   | Nothing, by rule                                   | Right for the car and the page. The land may live                  | 15, 16        |
| Mac and iPad with keys                    | A ring that jumps from sign to sign                | **Where the ring went**                                            | 12            |

## 2. The sixteen, in order

### 1. The sign comes along to the car. Explains. _Film 1_

- **Tells:** this level came from the sign you drove under.
- **When:** a way that raises an upgrade. In 40 tracks: 0.4 a minute, and never for a car with nothing to raise.
- **How:** the sign without its name comes from above, on the side where the part is, 1.15 m wide and 4.6 m over the road. It ends 0.35 m over the part, 0.58 m wide, after
  460 ms. The share of the way is `t² × (2.2 − 1.2t)`: slow off its post, and fast into place. The part shows its new level when it hits, tips 0.3 rad and is still after
  300 ms (pace 26, `e^−9t`), and shines for 300 ms.
- **Takes away:** the line "Piston is now level 2" over the road.
- **Never:** in front of the landing. It stays outside 1.5 m from the middle of the road, and beside the car. Two at once cannot happen.
- **Rules:** the level counts from the first frame, as today. Only the drawing waits, 460 ms.
- **Sound:** the one for a level, when it hits. **Haptic:** one firm knock when it hits.
- **Reduce Motion:** the part has its level at once, and its lines shine for 1 s.
- **Cost:** one sign that was already drawn. **Work:** medium. `World` keeps the way that was taken, and the level that is shown.

### 2. The inside of a bend shines. Explains. _Film 2_

- **Tells:** here is the speed, and now you have it.
- **When:** each bend, always. It is the only thing that says it, now that the light at the edges of the screen is gone.
- **How:** painted stones, 2.9 m long, pale and dark by turns, lie along the inside of the bend. They are the sign for where to go. When the car is in the inner third, those from 1 m
  behind it to 24 m ahead shine in warm yellow, less with distance. On in 50 ms and off in 140. A boost at the end of the bend puts out all of them at once.
- **Takes away:** nothing more. It takes the place of the light that is already gone.
- **Sound:** the one for the bend, as today. **Haptic:** none. A bend lasts two seconds, and a hand that hums for two seconds feels nothing else.
- **Reduce Motion:** the same. It is light, and does not move. **Without colour:** the stones are there and are brighter.
- **Cost:** 12 triangles for each stone, at most 40 in view, 480. **Work:** small.
- **For the forced tracks:** in the power cut the stones shine only when the car is there, which makes them a lamp.

### 3. What goes with it, and what works against it. Explains. _Film 3_

- **Tells:** Echo is good for you because of Piston and Dynamo. Hopper ruins Piston and Streak.
- **When:** a touch on something for sale, if there is something to tell. Otherwise nothing moves.
- **How:** _goes with_: those signs by the car get a ring and grow to 1.1, one after the other in the order the thing goes through them, 180 ms apart, in 100 ms each, and their parts
  on the car do what they do once. _Works against_: those signs tip 17° on the nut in their upper corner (pace 15, `e^−7t`), 50 ms apart, and hang there for as long as it is chosen.
  At most two of each. The third is only in words.
- **In words, always:** "Goes with Piston and Dynamo", "Works against Piston and Streak". It takes the line that says "Level 1 of 3" for something new.
- **Needs:** one table in `Driving`, which is what the model in `upgrade-system.md` already says. A test checks each pair against the rules by driving both ways.
  First table, _goes with_: Piston, Rocket and Spoiler with Echo, Dynamo and Radar. Piston with Streak. Airjump with Rocket. Toll with Magnet, Priority, Towing. Scrap with Brink.
  Monsoon with Splash and Sail. _Works against_: Hopper and Homing against Piston and Streak. Dynamo and Garage against Scrap and Brink. Tripod against Homing is not one: say nothing in doubt.
- **Sound:** none more than the touch. **Haptic:** none. It is seen while looking.
- **Reduce Motion:** ring and angle are there at once. **VoiceOver:** the words. **Work:** medium, most of it the table.

### 4. What did it goes first. Explains. _Film 4_

- **Tells:** Piston gave the boost, Echo counted it again, and Radar paid.
- **When:** every boost, with more than one part that takes part.
- **How:** the new car lets all parts answer in the same frame. Instead: the one that began it at 0 ms, Echo and Streak at 90, those that pay or put back (Radar, Dynamo) at 180.
  Each shines once for 280 ms and gives way 0.14 rad on its nuts. Then the nut at the top turns, at 270, when there is something to turn it.
- **Grows smaller:** with a boost sooner than 0.6 s after the last one, only the first shines. A car with all of it has 80 boosts a minute.
- **Takes away:** all parts at once, which is the same as none.
- **Haptic:** none, 80 a minute. **Sound:** as today. **Reduce Motion:** the lights in the same order, and nothing gives way. **Cost:** none. **Work:** small: one number for each part in `Car.Doing`.

### 5. A tool shows what comes, before it is paid. Explains. _Film 5_

- **Tells:** this is what you get, and this is what it takes.
- **How:** _what rises_ turns as a new offer does, in 240 ms, and shows the picture it will have, pale (42 %) with a dashed edge. _What is lost_ tips 17° on its nut, as in 3, in
  place of the red line. Paid: the lost one lets go and goes into the other in 300 ms (`t²`, 46 pt up on the way), which is solid from then on and hits with _thing_, 1.2 at most.
- **Copy** has only the first half. **Swap** turns to a dashed sign with the metal it will have and a question mark, since what it is, is drawn when it is paid.
- **Take back:** the same way, 120 ms. **Waits:** never. A new touch ends it.
- **Haptic:** a soft one when it lets go, and the one for a purchase when it is in. **Reduce Motion:** pale, dashed and tipped at once. **Work:** medium.

### 6. The picture does what the sign says. Explains. _Film 6_

- **Tells:** this sign made it night, there.
- **When:** a sign that changes what is seen: Nightfall, Forecast, Detour. The others change nothing that can be seen, and only tap down.
- **How:** begins 420 ms after the sign was let go, when it is tapped down. Nightfall: the sun goes down and the windows light up, 0.8 s, slow at both ends. Forecast: rain, dust or wind comes in 0.8 s.
  Detour: the road goes down in the haze and another comes up, 0.4 and 0.4 s. "Go" works all the time.
- **Taken back:** the same way in half the time.
- **Haptic:** the two taps of the sign, and none for the sky. **Reduce Motion:** the picture is changed at once, and the sign on the post tells why.
- **Cost:** the picture is drawn 30 times a second for 0.8 s and not once. Only that one. **Work:** medium for Nightfall and Forecast, large for Detour, which can wait.

### 7. Stones say how close it was. Explains. _Film 7_

- **Tells:** that was nearly a fall. The nearer the edge, the more stones.
- **When:** the wheels come down less than 5.5 m after the edge, or leave it less than 2 m before. A good jump lands 8 m in, and lets nothing go.
- **How:** 3 to 12 stones of 0.17 to 0.36 m, in the colours of the rock. _Landing:_ the edge is already out of the picture, so the stones are thrown out from under the wheels: along with the car at 15 to 22 m/s, 2.4 to 6 out to
  each side and 2 to 5 up, and over the sides of the road. They are seen for 0.4 s, low in both corners. _Leaving:_ they fall from the edge, slowly at first. No dust, and none ahead of the car.
- **Haptic:** only under 1.5 m: two dull knocks, 60 ms apart. **Sound:** small stones, quiet, and lower the more there are.
- **Reduce Motion:** no stones, but the sound and the haptic. **Cost:** 12 stones, 144 triangles. **Work:** small.
- In Roofs they are tiles, in Forest bark, in Peaks snow, and over the sea they make rings, which are there already.

### 8. The wind goes through the place. Gives life, and explains the wind. _Film 8_

- **Tells:** which way the next jump pushes, for those who look at the road and not at the sock.
- **When:** a gust each 6 to 9 seconds, and always one when the wind changes side.
- **How:** it goes along the road at 62 m/s, from the car and ahead. Each tree bends from its root and not from its crown, 0.085 m for each metre up, in 220 ms, and swings back past the middle twice, `e^−1.5t`, in 2 s.
  Bushes 0.3. 22 leaves, or sand, or snow go with it, over 1.8 m, so that they never hide a landing.
- **In all six places:** canyon and desert: bushes, sand. Forest, peaks: trees, snow. Roofs: washing on lines, smoke. Sea: the water gets darker where the gust is.
- **Takes away:** the even sway of leaves in Forest, which says nothing.
- **Haptic:** none. **Reduce Motion:** all lean as much as the wind blows, and stand still. **Cost:** 22 instances, 264 triangles. The rest is there. **Work:** medium.

### 9. The board says who paid. Explains. _Board_

- **Tells:** Radar gave you four of these.
- **When:** the finish, when an upgrade earned nuts or ×.
- **How:** the board counts nuts, finish and × as decided. In the same time, the signs of the upgrades that paid come out from behind its edge at the line they belong to, 28 pt, 90 ms apart, and hang there. At most three.
  The line for × has Streak, Toll or Camper by it when they raised it.
- **Takes no time:** it is inside the 1.3 s the board has. **Haptic:** none. **Reduce Motion:** there from the start. **Needs:** `Pay` counts who paid, which it does not today. **Work:** medium.

### 10. What took the fall. Explains. _Board_

- **Tells:** why no band was torn off.
- **When:** each fall that did not take a part, or did not take all of ×: Towing, Priority, and Streak at its fourth level.
- **How:** when the car is put back, the one that helped goes first, as in 4. Towing: the chain is tight upwards, the car comes down in it and the hook lets go when the wheels are on the road, 180 ms, and × turns back. Priority: the gems shine 280 ms while × stops above 1.
- **Haptic:** the same as a fall, but half as strong. **Reduce Motion:** the hook or the gems shine 1 s. **Cost:** none. **Work:** small, after 4.

### 11. Birds fly up where the car is going. Gives life. _Film 7_

- **Tells:** nothing the player must know. It is the one thing here that is only alive, and it is caused by the car.
- **When:** at most one flock on a track, on about two of three, on a platform where the car lands. Never at a choice, a narrow road or in a bend.
- **How:** six birds. They sit where the car will land, go up when it is 40 m away, which is 1.7 s, one after the other within 0.3 s, and fly ahead and to the side the wind blows. They are beside the road before the car jumps, and out of the picture when it lands.
- **By night** they are not there. **Haptic:** none. **Sound:** wings, once, quiet. **Reduce Motion:** no birds. **Cost:** six birds of 36 triangles, 216. **Work:** small.

### 12. The ring goes to where the keys are. Explains. _Board_

- **Tells:** where the choice went when you pressed down.
- **When:** keys on a Mac or an iPad, in the workshop, at the tracks and on the wall of plates. Never by touch, where the finger is the answer.
- **How:** one ring, that goes from sign to sign and takes its size, 120 ms, _exact_. A key that is held moves it 60 ms at a time. The pointer on a Mac: a thing under it comes 1 pt up, in 60 ms.
- **Haptic:** none by keys. **Reduce Motion:** it is there at once, as today. **Work:** small.

### 13. Windows, one at a time, and a clock that is right. Gives life. _Board_

- **Tells:** somebody lives there, and the hour in the game is your own.
- **How:** in Roofs, two of five windows are lit. Each 5 to 9 s, one goes on or off, in one frame, as lamps do. The clock on the church shows the hour of the phone, or of the track when a sign has changed it.
- **Haptic:** none. **Reduce Motion:** the clock only. **Cost:** none. **Work:** small. This is the cheapest of all.

### 14. What floats goes up and down. Gives life. _Board_

- **Tells:** that is water, and it is far down.
- **How:** boats and what floats in Sea go 0.25 m up and down in 3.1 s and roll 3°, each at its own time. By day, a fish jumps where it is seen from a jump, at most once in 20 s, and makes the ring that is there already.
- **Haptic:** none. **Reduce Motion:** still. **Cost:** a fish of 60 triangles. **Work:** small.

### 15. The place goes on behind the workshop. Gives life. _Board_

- **Tells:** this is the place you came to, and not a picture of it.
- **How:** 8, 13 and 14 go on behind the car, with a gust each 12 s and nothing nearer than the end of the stone. When the car is turned by hand, nothing starts.
- **Haptic:** none. **Reduce Motion:** still. **Work:** small, after 8. See "Battery".

### 16. A bird sits down where nobody has touched. Gives life. _Board_

- **Tells:** you have been away for a while. That is a small thing to smile at, and it is seldom.
- **When:** 20 s without a touch in the workshop, by day, at most once in a run.
- **How:** it lands on the roof of the car, or on the highest part, folds its wings and turns its head now and then. The first touch does what it always does, and the bird goes up in the same frame.
- **Haptic:** none. **Reduce Motion:** no bird. **Cost:** 50 triangles. **Work:** small. It is an animal, and may have eyes.

## 3. The order to build

|       | What                                | Value                                                                                   | Work            |
| ----- | ----------------------------------- | --------------------------------------------------------------------------------------- | --------------- |
| First | 2 bend, 1 sign, 4 order, 7 stones   | A bend says nothing now. The others answer what players ask: where from, who, how close | Small to medium |
| Then  | 3 goes with, 5 tools, 6 the picture | These three help to choose. 3 is the largest of all in value, and waits for its table   | Medium          |
| Then  | 8 wind, 11 birds, 13 windows        | The place lives                                                                         | Small to medium |
| Last  | 10, 9, 12, 14, 15, 16               |                                                                                         | Small           |

## 4. Rules, in addition to those in `motion.md`

1. **The land may move by itself. The car and the page may not.** What moves it is wind, water, an animal, or somebody who lives there. Rock, road, signs and clouds with a mood never do.
2. **At most two such things in view at a time**, and none in the last 0.6 s before a landing that matters: a choice, a narrow road, the last part.
3. **Nothing alive or blown is between the eye and the next landing,** and nothing of it is brighter than the road.
4. **While driving, a cause goes before its effect:** 90 ms between two, never more than three in a row.
5. **While driving, nothing is put on the glass.** All here is on the car, on the road or beside it.
6. **A sign that hangs askew is on its way off,** or in danger. It is never used for anything else.
7. **Pale and dashed is what will be.** Solid is what is.
8. **An animal is an animal.** It flies from the car and is never hurt by it, and never does as a human does.

**Battery.** While driving the picture is drawn all the time, so the land costs only its triangles: all of it together at most 1,100, about one in a hundred. In the workshop the
windsock already moves, so the picture is drawn there too. If the workshop is one day drawn only when something happens, 15 must be drawn 30 times a second, or be left out. Nothing here was measured on a phone.

## 5. Haptics

**All with Apple's own knocks (`UIImpactFeedbackGenerator`), and none with an engine of our own.** They have five kinds (light, medium, heavy, soft, rigid) and a strength from 0 to 1, and two or three in a row
make a pattern. Then the iPhone's own setting for haptics counts as it does today, silent mode changes nothing, and no engine is awake while driving. `CHHapticEngine` can do more: a knock that fades. Only the fall
would be better with it, and not by enough.

**The whole, while driving:** four things, about 1 to 6 a minute. With Rumble, only Rumble and the fall, since Rumble comes at each edge, about 25 times a minute.

| What                                 | Moment, from what is touched or hits                  | Kind                                                 | Now                    | Why                                                                                         |
| ------------------------------------ | ----------------------------------------------------- | ---------------------------------------------------- | ---------------------- | ------------------------------------------------------------------------------------------- |
| **A fall, a part is lost**           | The car is on the road again and the band is torn     | Heavy 1.0, soft 0.7 after 70 ms, soft 0.35 after 150 | New                    | **The strongest of all.** It is the thing that ends a run                                   |
| A fall that something took (10)      | The hook lets go                                      | Soft 0.5                                             | New                    | The same thing, and you got off                                                             |
| × screwed tight                      | The thin nut hits the thick one, 240 ms after         | Rigid 0.5                                            | New                    | The eyes are on the road, and it is what the whole pay is multiplied by. At most 3 a minute |
| × lost                               |                                                       | None                                                 |                        | The fall is felt already                                                                    |
| A sign lands on the car (1)          | 460 ms after                                          | Rigid 0.7                                            | New                    | 0.4 a minute, and it changes how the car drives                                             |
| Landing within 1.5 m of the edge (7) | The wheels hit                                        | Soft 0.6, soft 0.35 after 60 ms                      | New                    | It is about the body: nearly. Never when it was good                                        |
| Rumble                               | As it is described in its upgrade                     | As it is                                             | Has                    | It is bought for that                                                                       |
| A thumb is seen while the car waits  | Its lamp lights                                       | Light 0.5                                            | New                    | The thumb hides the place it touches, and the eyes are on the road                          |
| A purchase                           | The nuts take hold and are tight: 280, 370 and 460 ms | Light 0.4, light 0.4, medium 1.0                     | Has, one medium at 460 | Two small ones make it a screw                                                              |
| Weld (5)                             | It lets go, and is in after 300 ms                    | Soft 0.5, medium 1.0                                 | New                    | In place of the purchase, and not in addition                                               |
| Too few nuts                         | The button stops: 0 and 70 ms                         | Rigid 0.35, rigid 0.35                               | New                    | Told without a red colour, and never a punishment                                           |
| New offers with a legendary          | It is turned half way and seen, 144 ms                | Heavy 1.0                                            | Has                    | One in twenty offers                                                                        |
| A track chosen                       | The car sinks                                         | Light 1.0                                            | Has                    |                                                                                             |
| A sign tapped down                   | The two taps, 90 and 230 ms                           | Rigid 0.4, rigid 0.7                                 | New                    | It is the only thing in the menus that is really hammered                                   |
| A new plate on the end page          | It lands                                              | Medium 0.8                                           | New                    | Seldom                                                                                      |
| Haptics turned on in the settings    | At once                                               | Medium 1.0                                           | New                    | It shows what it is                                                                         |

**From the first 14, without:** steering, a landing on the springs (25 a minute), a button going in (each touch, and the screen is what the finger is on), the nut at the top turning one side (3 to 4 a minute, and it
would hide ×), new offers, a part that answers, a part at work, a level (it is a purchase).
**From the sixteen, without:** 2, 3, 4, 6, 8, 9 and 11 to 16. What is only alive is never felt.

- **One at a time.** Two within 100 ms: only the stronger one. After a fall nothing is felt for 400 ms.
- **Nothing is told by haptics alone.** All of them have a picture, and most a sound.
- **One switch,** "Haptics", as now. It is not shown where there is none.
- **iPad** has no haptics in itself ([Apple](https://developer.apple.com/documentation/corehaptics/preparing-your-app-to-play-haptics)). Pencil and keyboard have some, for drawing. Left out.
- **Mac** has them in the trackpad, felt only while a finger lies on it (`NSHapticFeedbackManager`). Three in the menus: a purchase, a sign tapped down, a track chosen. None while driving, which is done with keys.
- **Battery:** at most some seconds of a small motor in an hour of play. `prepare()` only when a thing is on its way, and never all the time. Not measured.

Counted by the test driver on 40 tracks, 40 minutes for each car: 25 landings a minute, 3 to 4 nuts, 3 ways and 0.4 signs that raise something. × 0.1 with a plain car, 2.9 with Streak. Boosts from 0 to 80. It never falls and does
not go for ×, so a real player has more of both.

## 6. Turned down

- **A slow start after a pause,** so that the hand finds its way back. It helps, but it changes the drive, and in a daily run a pause would be an advantage.
- **What is kept, at a new run:** the old parts fall off the car. It is a second goodbye right after the first, and new run should be quick.
- **A line from each sign to those it goes with.** The workshop is full of lines already.
- **What is left after a purchase, shown before it.** The player can subtract, and the nut would turn twice.
- **The price of new offers that grows where it is seen.** True, but the number is right there.
- **A flag where the car is put back after a fall.** One more thing on the road for something the player cannot use.
- **The seconds until the next daily run.** A clock that counts down is a push to come back.
- **The place on the leaderboard that climbs.** That page is Apple's.
- **An arrow or a line in the air that shows where the car will land.** The shadow does it, and more is help that Homing sells.
- **An engine that shakes the car while it waits,** and a hatch that opens by itself. The car moves only for a reason, and it would look alive.
- **Clouds that hurry, a sun that comes out when it goes well, a flower that turns to the car.** Moods.
- **Lamps along the road that light up ahead of the car.** They take the eye from the inside of the bend.
- **Fireflies, moths and butterflies.** Too small to be seen at 24 m/s, and they look like nuts.
- **Animals on the road that must be missed.** No.
- **Smoke, dust and sparks at every landing.** 25 a minute.
- **Settings that show what they do:** a small road where a drawn thumb moves the car once when Two thumbs or One thumb is chosen. Good, and next in line after these.
- **A haptic for each nut, each landing, each boost and each turn of the car.** They would hide the ones that count.

## 7. What it asks `BRAND.md` to change

| It says                                                                                                               | Asked                                                                                       |
| --------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| "Nothing in the menus moves by itself except the windsock, and the car on the front page and the end page" (proposed) | "... and the place behind them, by wind, water, animals and light in windows"               |
| "A movement tells one thing, once. It answers a touch or something that happened"                                     | "What gives the place life is the exception: the car and the page never move by themselves" |
| The marks on the road                                                                                                 | Painted stones along the inside of a bend                                                   |

## 8. No faces

Round things in pairs read as eyes from behind the car. Two do so today in the model of the new car: the two speakers of Echo at level 2, with yellow rings around them when it answers, and the two nozzles of Rocket just as the flame
goes out. Film 4 has Echo at level 1 for that reason. Suggested: one speaker over the other, and nozzles that go dark all at once. That is for the one who makes the car.

## 9. Not checked

- On a phone, by a player, by a finger, by ear, or for battery and time for each picture.
- In other places than Canyon, Forest and Roofs. At night only 6.
- 9, 10 and 12 to 16 are drawn or described, and not filmed.
- The clock in 13, the boats and the fish in 14, and the sounds are only described. In 8 only trees and leaves are drawn, and in 7 only Canyon.
- 4 is a small difference on film, 90 ms, and must be judged at full speed on a phone.
- Whether the pairs in 3 are right for the final numbers. They are from the model, and must be tested by driving.
- How often a real player lands within 1.5 m. The test driver never does.
- Whether a Core Haptics engine follows the iPhone's own setting. It does not matter if none is used.
- The films show the car from `car/`, with the first round's springs and steering only as far as that car has them.
