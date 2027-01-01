# Klippe design

Status: approved by the repo owner on 2026-12-28. The name is Klippe, chosen on
2026-12-29. What it looks like is in `.claude/areas/kart.md`.

Lines marked **Proposed** were suggested by Claude and approved with the rest of the design.

## Changed on 2026-12-28: down a mountain, not a kart

The repo owner changed the game from kart racing to a slalom down a mountain. Where the rest of this
document says something else, this part wins. It is rewritten when the new sketch has been tried.

What the repo owner chose:

- The player rides a homemade contraption, screwed together from parts, such as a kick sled or a
  bathtub on skis. Parts still break and are swapped.
- The way down forks. Each way gives a power-up or takes something away.
- Losing something can be an advantage, in combination with the power-ups chosen between tracks.
- Wind is the first part of nature to try in the sketch.

**Proposed, not approved:**

- The chaser is an avalanche.
- What each way gives or takes is seen before the fork, as a large object above it.
- Wind is seen before it is felt, in the snow and in flags. It is steady over each jump, so a precise
  jump can be learnt. A sail or a light contraption is carried further, and a heavy one holds its line.
- Later: ice in the shade and wet snow in the sun, soft snow that slows but softens a landing, and
  lake ice that cracks behind the player.

What the repo owner said after trying it:

- There was no time to read the ways. What they give or take is shown with icons, not text.
- Wind is fine, but changed too often and felt unnatural. It keeps one direction down a whole track,
  and its strength changes slowly.

**In the sketch now, proposed by Claude and waiting to be tried:** one fork on each track, with two of
these four. What is taken lasts until the run is over.

| Way        | Alone                                      | Together with another         |
| ---------- | ------------------------------------------ | ----------------------------- |
| Feather    | One more jump in the air                   | A stronger one without a ski  |
| Sail       | Floats down while jump is held             | Floats longer without ballast |
| No ski     | Turns worse, jumps higher                  | See the feather               |
| No ballast | More wind, and the speed comes back faster | See the sail                  |

## Changed on 2026-12-29: nothing chases the car, and tracks go through biomes

This wins over what is said about the storm further down.

- **The storm is gone**, both the picture of it and the chase. **A run ends at the finish or when the car has no
  parts left**, and each fall takes a part.
- **A track goes through a biome**, and some of what was weather belongs to one: hot air is in the desert.
- **Weather can be combined** into real phenomena. Driving through one for the first time is an achievement.
- **What the player has says what it does.**
- **As many signs as possible are real road signs**, without belonging to a country.
- **A windsock in 3D at the top left** (moved from the right on 2026-12-30) shows the strength and direction of the wind, and is always there. It
  reaches out over the edge of a round window, and its pole stays inside. There are none along the road.
- **A real speedometer**, larger than the number was, with symbols for what works on the speed.
- **The sound is quieter at the start and more intense towards the end**, and a little different in each biome.
- **Endless** can be chosen when all tracks are finished.
- **Some tracks have a hard third way**, with more nuts and one better offer in the workshop. It is not always possible
  without certain changes. The sign says that it is hard, and not what it needs.
- **The weather of a way is seen before its sign.** Rain, snow, dust and wind are drawn over the way that has them.
- **Weather is seen in the place and on the car.** A wet road reflects the sky, trees bend, the wind takes what is light,
  and snow and dust settle on the car. The road is still the palest thing there is, and its dark edge is never wet.
- **The workshop fills the window**, without the wind and the other numbers of the track.
- **The speedometer and the windsock are small and fine**, and the windsock is in the middle of its window.
- **One set of pictures is used on the signs and for the changes**, and the signs look like those of a real road.

Proposed, not confirmed: 40 % of the tracks have a hard way. It begins high up, far away or very narrow, gives
8 nuts, and the better offer is never a common one. Also proposed: the four biomes and their rules (canyon, desert with longer jumps, forest with half
of the wind, peaks with more), the seven phenomena, that an achievement gives nothing yet, and what the changes that worked on the storm do now. `Catapult` and
`Crane` put the car ahead after a fall, `Shield` takes a fall, `Dynamo` mends the car with boosts, and `Brink`
is faster with one part left. `Escape`, `Anchor` and the trait `Rush` are removed.

### Weather, time and hazards

Decided by the repo owner on 2026-12-29.

- **Each place has weather it is known for**, and thunder needs luck. How seldom each is stays as it was built, and a
  track with wind pays 2 nuts more, since that is where most cars fall.
- **The sea shines at night, there is fog in the streets in the morning, and northern lights over the peaks at night.** They
  are phenomena like the others, only to look at.
- **Phenomena overlap where they do in nature.** Each says what it needs of the weather, the place and the hour, and has its
  own chance. Mirages, rising dust, ice and the sea of fog need still air. Clouds that give snow hide northern lights, but
  wind does not. Fog in the streets can come with rain, and the sea shines in any weather. No phenomenon got a new place.
  What fits more kinds of weather has less luck, so that each stays as rare as it was.
- **Nothing hums.** The engine is only heard as a note while its pitch moves, and is a soft rumble the rest of the time.
- No haptics for weather, and no bells over the roofs.
- Phenomena such as `Mudrain` and `Rainbow` are never on a sign. They arise when the weather that has gathered on the
  way, the biome and the time of day come together, and some also need luck.
- The game follows the real time where the player is. Some ways have a sign for another time of day.
- New phenomena: a sea of fog, ice in the morning shade, and warm air over some jumps.
- New hazards from real signs: `Slope` and `Narrow`. The other two that were proposed are left out.
- What is on the road is named after real road signs. The pictures follow real signs from a source that may be used,
  and belong to no country.
- The top of the screen shows the speed as a ring around the windsock, and the nuts. The rest is only there when it
  changes.
- The choice of track is a screen of its own.

- Two naive players and an icon expert went through the 56 signs. 19 are clear at once, 30 may be learned by trying, and 7
  were too unclear. Decided for those: `Chains` is `Shoulder` and `Fuel` is `Unlimited`, both with new pictures. `Ferry`,
  `Catapult` and `Shelter` are removed, since a fall should cost something and weather is a natural danger. `Towing` is
  legendary. `Circuit` shows nuts in three layers. `Hard` stays a riddle.
- **`Escape` is a secret way** on some tracks, behind a choice. It is a shortcut with fewer nuts, and makes good offers more
  likely in the next workshop, where there is also another kind of car for nothing.
- **Nuts are picked up on the road, and `×` multiplies them** at the finish. A fall takes the multiplier back to where it
  started. This replaces the pay for no falls, bends and boosts. Proposed: how many there are, and at most 5 times.
- **The tracks to choose from show themselves.** Each has a picture of its own seed behind it.
- **The choice of a track is two or three pictures to the edges of the screen, with no way back to the workshop**
  (2026-12-30). Each has only the nuts and the windsock. A touch makes one larger, with its name and its signs, and the button
  says `Go to track 4/8`. What each does is learned on the way.
- **A held sign and a track are touched in any order, or the sign is dragged there** (2026-12-30). It is used up at Go.
- **The windsock is large, in 3D and moving**, also here. Its window holds the pole and never cuts the sock.
- **The top speed is shown with colours** on the ring around the windsock, from calm to hot.
- **`Insight` and `Focus` are gone.** One stopped the flow, and what works together must not be easy to see.
- **Above in the workshop only shows what things are, and the two buttons at the bottom do something with one touch**
  (2026-12-30). The large one is New offers, Buy or Remove after what is chosen, and the arrow goes on.
- **A burden comes with some tracks** and is not a choice beside them. Proposed: 4 of 10 tracks, and always one without.
- **The road itself goes down on `Slope`**, 10 metres in 100, with a longer view. That helps a car with much speed.
- `Slope` gives 2 nuts and `Narrow` 4. The first track has no phenomenon that needs luck.
- After a burden, legendary offers come more often in the next workshop. Not much, but enough.
- A car that is too fast for the platforms is not held back. It skips over them as a flat stone does on water, and that
  is an achievement.
- Pictures that no real sign shows are as simple as an emoji.

**Proposed:** 45 of 1000 offers are legendary after a burden, and 5 of 1000 without. The achievement is `Skipstone`. The burdens are `Trailer`, `Fragile` and `Crosswind`, one for each track.

## Intent

A roguelike kart racer with platforming, for short waits such as a bus ride. The kart is damaged,
repaired and rebuilt during a run, and that is what sets the game apart.

## Goals

- Runs on iOS, macOS and tvOS, on the newest Metal.
- Played in portrait on the phone.
- Saves automatically between tracks.
- Everything on the kart can be upgraded.
- The challenge is precise jumps, not things in the way. Skills bought later, such as a double jump,
  make them easier.
- No two tracks are the same.
- The scene follows the time of day and where the sun is.
- The state of the kart, such as its speed, is shown at the top.
- The feeling of Balatro in some of it, without being a copy.
- Takes from Jak and Daxter, Sly Cooper, and Ratchet & Clank, which the repo owner loves.

## Not goals

- Other karts to race against. The opponent is the track and something that chases.
- **Proposed:** multiplayer, an open world, and a track editor.
- **Proposed:** cards, poker terms or an old-screen effect, which would read as a Balatro copy.

## A run

**Proposed**, except that damage carries over and a chaser is the threat.

1. Pick a route on a map of 8 to 10 tracks.
2. Drive a track of 45 to 60 seconds, with jumps, ledges, gaps and shortcuts.
3. In the workshop, repair a part, swap it, or build on the damage.
4. Repeat. The chaser is faster on each track. A whole run takes about 10 minutes.

When the chaser catches the kart, it tears off a part and the kart gets a short lead. The run ends
when there is nothing left to tear off.

## The kart

**Proposed.** Wheels, engine, springs, frame, horn and driver each have a level and may have one
trait. Every part is visible on the kart. Losing one has a cost and a benefit: without a wheel the
kart turns worse, but is lighter and jumps higher.

Traits break rules and strengthen each other. Two examples:

- **Loose nut:** each part lost gives speed for the rest of the track.
- **Three-wheeler:** with exactly three wheels, every jump counts double.

**Proposed:** no skill is needed to finish a track. It gives more room for error and new shortcuts.
The top shows speed, steering, jump height, parts left and metres to the chaser.

## Track and light

**Proposed.** Each track is made from a number, so the same number always gives the same track. That
is also how a run is saved. A test drives many of them, to know that all can be finished.

The sun is worked out from the clock and the city of the device's time zone, so the game does not ask
for the player's position. The light, the sky and the shadows follow it. The track runs south, so the
sun is ahead at midday in the north. In the dark the kart and the chaser shine by themselves.

## Bends

The track bends gently and the camera follows. The repo owner chose what a bend does:

- The inside gives extra speed for a short while, and so a lead on the chaser. It also makes the next
  jump longer.
- The outside no longer costs speed. The kart cannot fall off in a bend.

**Proposed:** bends are on the long floors only, with a straight part before the next jump. The floor
after a bend is long enough for the longer jump.

## Nuts

Nuts are what is spent in the workshop, and are given for how the kart is driven. What gives them is
**not decided**, and what the sketch uses is under "Between tracks". Suggested so far: a landing in the middle of a floor, a jump from the very edge, clean
landings in a row that multiply the sum, a whole bend on the inside, a narrow escape from the chaser,
and finishing with few parts left.

## World

The repo owner chose on 2026-12-29:

- **A small rally car** in **a desert canyon**, chased by **a sandstorm**. It is easier to draw well than a
  person in a bathtub. This replaces the contraption, the mountain and the avalanche above.
- **Grey blocks first.** The next version is only for finding out whether the driving is fun. Detailed
  models, scenes, the look, screens and Game Center wait until then.
- **The name is open.** Eiderdown was chosen for the hotel.

A mountain that puts the rider to bed and a hotel down a mountain were turned down.

## Choices on the way

The repo owner chose on 2026-12-29:

- **Several choices on each track.** Each is two clear ways that never meet again.
- **A way gives a notice, or is only another kind of track**, such as an easier one. An upgrade is bought in the
  workshop.
- **All of them have the same rarities.**
- **Signs that stand on the terrain** show them, and nothing hovers in the view. They stand there all the time
  and never rise out of the ground.
- **Every platform is connected to the ground.**
- **No track tells what the next is like.** How long it is, how the terrain is made, and how many and how good
  notices it gives are random.
- **Everything has a name and a level**, shown on the sign and after the track.
- **The signs look like ordinary road signs**, with good shapes and colours, but not like those of a certain
  country.
- **Weather changes how the car drives**, and changes can answer it.
- **One vocabulary**, `products/klippe/VOCABULARY.md` on the sketch branch, for conversation, code and
  screen.

Proposed, not confirmed: one to five choices on a track, a sixth of the choices without
any notice, one track in five that is generous, the rarities are 70, 24, 5.5 and 0.5 percent, three levels, the names of all upgrades and items, the five
kinds of weather, and the colours of the signs: green for an upgrade, brown for a notice, blue for a tool, white and red
for a loss, purple for a road or weather.

## Between tracks

The repo owner asked on 2026-12-29 for a start and an end of each track, a choice between two and sometimes
three next tracks that each have something of their own, and upgrades between tracks. Also chosen:

- **The workshop and the next tracks are on one screen**, so that a choice is made knowing what is ahead.
- **Changes work on each other** and can make great combinations, with Balatro as inspiration.
- **Choosing a track is free.**
- **The game does not say what works well together.** The player finds that out, or finds the seldom upgrade
  that shows it.
- **Some of the best upgrades change how the game is played**, such as jumping by itself, landing well by
  itself, or showing what works together. The very good ones are very seldom, and they balance the difficulty.
- **The car has room for 6 upgrades.** To get another, one must be taken off.

Proposed, not confirmed, and in the sketch:

- **A run is 8 tracks.** Parts that are lost stay lost until something puts them back, and the storm is a little
  faster on each track.
- **About every third time there are three tracks.**
- **The boost is what ties changes together.** Some changes give boosts, some make them bigger or more, and
  some turn them into nuts or push the storm back. Others raise other changes, or change the tracks ahead.
- **A track has a trait, weather and pay.** What is harder pays more.
- **Nuts are earned** for finishing, and picked up on the road, where `×` multiplies them all.
- **The workshop** has three offers, and new offers that cost more each time. A common
  upgrade costs 8 nuts, an uncommon 14, a rare 22 and a legendary 32. A loss is free.
- **What the car does for the player earns nothing.** A helped jump or landing gives no boost and does not
  count in the row, so playing precisely stays worth it. They are `Hopper` and `Homing`.
- **A loss takes a slot too**, and an item does not.
- **Platforms are longer for a car that jumps further**, or good changes would make it jump past them.
- **The run is saved** at the finish, after each choice and before the start. A track that is left before its
  end starts again.

## The upgrades as a whole

The repo owner saw the whole system as a board on 2026-12-29 and decided:

- **`×` starts at 1 and multiplies all that a track pays.** It was 0.5 of only some of it, which was seldom felt.
- **What keeps the car safe may take from `×`, but never below 0.5.**
- **There is one place on the wheels and one on the roof.** A new upgrade there takes the place of the old one, and the card
  says so before it is bought. This is what shuts a door, and not a limit nobody sees.
- **The upgrades are cleared.** Those that did the same as another are gone. `Nomad` is part of `Splash`, `Scout` is part of
  `Lamps`, and `Garage` and `Towing` are upgrades. `Radar` pays for boosts, so that speed is worth something.
- **What lasted one track is gone.** The ways give notices instead: signs that are kept, two at the most, until they are put
  up at one of the tracks to choose from.
- **A notice can be moved or taken back until the track is chosen.** `Detour` and `Forecast` show something new, and are used
  at once by a button of their own.
- **A tool is used the moment it is bought** in the workshop, and is never kept. No way gives one.
- **Another kind of car is bought in the workshop during a run.** Each opens one door and shuts another. An escape gives one.
- **`Lamps` lights up what is hard to see** (the repo owner, 2026-12-30), and shows no numbers. Level 1 reaches further in the dark, dust
  and fog, and finds glint. Level 2 lights the way in to a secret way: the end of the line that leads there, and its sign. With level 3 a sign at a choice is read earlier. Proposed:
  48, 62 and 80 metres of light, glints from 120, 170 and 220, and signs that are 1.4 times as large from 70 metres away.
- **A repair cannot be bought, and the workshop gives no part back.** Parts come only through upgrades and finds.
- **A third notice stays on the road**, and none that is held is lost.
- **There are never more than three things for sale.** A tool or a car takes the place of an upgrade.
- **Taking an upgrade off is one press** on "Remove" and its name.
- **`Rumble` tells that an edge is near**, in the hand and in strips on the road that shine at the same moment.

Proposed, with numbers that come from simulated drivers and not from people:

- **What a fall took lies further on along the same track**, at least 60 m ahead, beside the line. Each fall puts out one, and
  none is carried to the next track, so a lost part is still felt. From the third track on, one in four also has an old car
  with a part that still fits, on islands beside the road. In simulated runs, middling drivers win 58 % with these and 23 %
  with nothing, and new ones come 1.8 tracks and not 1.3.
- **Upgrades that go together make what another uses.** `Piston` and `Echo` make boosts for `Dynamo` and `Radar`, and `Turbo`
  makes them fast enough. `Monsoon` brings the rain and wind that `Splash` and `Sail` use. `Brink` and `Scrap` use lost parts.
  `Toll` and `Magnet` find the nuts that `Camper`, `Hoarder` and `Streak` multiply.

- **How the least of 0.5 is kept.** `Steering` and `Homing` start `×` 0.25 lower each, and together they are exactly at 0.5.
  `Hopper` and `Towing` take from it each time they work, and do nothing when there is nothing left to take. `Hopper` also
  ends the row, and `Steering` stops `×` at 2. `Garage` takes nothing, but mends away the lost parts that `Brink` and
  `Scrap` use.
- **`×` is rounded once**, on the sum of what the track pays, to the nearest nut.
- **`Camper`, `Hoarder`, `Brink` and `Soapbox` start `×` higher**, `Streak` raises it for landings in a row, and
  `Priority` keeps a part of what is above the start after a fall.
- **A boost is as large as the sum of what makes it**, and nothing is multiplied. `Echo` makes each boost count more than once
  for `Dynamo` and `Radar`, and not larger. A boost from a bend counts as the others.
- **A notice that is up at a track that is not chosen is kept.** The names
  "notice", "tool" and "item" are proposed too.
- **Half of the workshops have one tool.** `Weld` and `Swap` cost 14 nuts. `Copy` raises any upgrade on the car a level, for
  4 nuts more than one of that rarity costs. New offers bring another tool, or none.
- **`Roadwork` puts a hazard at each choice and pays them twice.** `Nightfall` pays 3 nuts. `Market` has one rare offer.
- **`Weld`, `Swap` and `Copy` give at most level 3**, and what `Swap` gives is random.
- **The six cars and what each does**, a quarter of the workshops with one, and 22 nuts for it. The start is always `Rally`.
  What the new car has no place for comes off, and the highest level stays.
- **`Rumble` is common**, and warns 0.3, 0.45 or 0.6 seconds before the edge.

### The front page and the end page

Decided by the repo owner on 2026-12-29, from drawings.

- **The front page:** the car stands on an edge, in the place and at the hour of the run. One touch goes on. A new run is
  asked about once, on the page. A code is written there too: what is wrong is said while it is written, and a right one
  shows where its run begins, which is the canyon in every run.
- **Before the first track ever** there is only "Drive", and two marks for steering and jumping.
- **The end page:** the car is in the air when all eight tracks are done, and falls when the last part is lost. It shows how
  far, the nuts, the longest jump, the highest `×` and what is on the car. A touch says what each is.
- **Both have the weather of the place**, and it stands still with Reduce Motion. Northern lights are higher there than on
  the road, or the rock would hide them.
- **"New run" is the main button on both**, and "Endless" is beside it after eight tracks.
- **What is shared is a picture** that is made on the device, with the code as text. No server.
- **All achievements have a page of their own**, a garage door with 79 number plates, from the front page and the settings (#487). Game Center comes later.

**Proposed:** the car moves slowly on these pages. A jump is counted from the last touch of a platform to the first of the
next, and the record begins at nothing for a run that was saved before it was counted.

## Sound

The repo owner chose **`toybox`** on 2026-12-29, out of three directions they listened to: a small wooden car,
warm and round, with a swinging tune. The others were a worn rally car and a lean electronic machine.

After driving with it, the repo owner decided on 2026-12-29:

- The sound before an edge is only a hint. On a phone, haptics give the hint too, with an upgrade.
- The inside of a bend makes no sound. A shimmer along the edges of the screen shows it.
- The storm is soft and deep, never sharp or choppy, and is clearly felt when it comes closer.
- The car is quiet and runs evenly, never choppy, and its sound follows the state of the car.
- The wind sounds the same on the road and in a jump.
- **Weather never hisses and never hides a landing or a miss.** Rain was white noise, with nearly all of it above 5 kHz.
- Boosts are bigger, and the reward is seen.
- **A boost for landing is bought, and no car has it from the start.** `Piston` gives it for each fifth landing in a row,
  each third, and then all. Some upgrades have a fourth level that is seldom offered. For `Piston` it is a boost that
  never ends. Proposed: it is legendary, and in one of eight workshops for a car that has level 3.
- **Each `×` adds 0.5**, up to 5. `Toll` puts more of them on the way
  and no longer pays for boosts.
- **There is one nut.** The same 3D nut is on the road, at the top, in the prices and on the tracks. What is gained and what
  it is multiplied by lie over its edge as filled circles, like the marks on the muscles in Stabel.
- **The car in the workshop is turned by hand:** drag or swipe, pinch for closer, and a double click for how it was. The turn
  stays, and the tilt and the distance go back. A dark frame shows the place of a selected part.
- **Nothing is sold back.** What is on the car is touched and then removed with the large button, for no nuts.
- **All that is on the car is signs around it**, each with a line to its part, like the marks on the muscles in Stabel (2026-12-30).
  What is bought goes from the shop to its place there, and the part itself comes to the car from the side where it belongs.
- **There are never more than three things in the shop**, and it keeps its height when something is sold.
- `Dynamo` puts back two parts on a track at most, and `Streak` gives no nuts.
- **`Streak`, `Spoiler`, `Scrap` and `Toll` have a fourth level too**: a fall does not end the row, all of a bend counts as
  the inside, the wind pushes as little as with one part left. Proposed for `Toll`: each `×` counts twice.
- **Upgrades are only bought, and never given on the way.** Some ways give one more level of one the car has. Proposed:
  the sign shows which one, and a third of the choices have such a way.
- The nuts the player has, and those collected on this track, are shown while driving.

Proposed, not confirmed: the storm darkens the corners of the screen, notes rise with the row and with boosts,
and what the car did by itself sounds plainer.

The repo owner chose what is felt in the hand on 2026-12-29, and nothing else is: a part that is bought, when it sits on
the car, a track that is chosen, and something legendary that comes for sale. The heading of the shop then says "Legendary
for sale". The edge will be felt with an upgrade that is bought. A switch in the settings turns all of it off, and is
only there on a device that can do it.

Proposed: light for a track, medium for a part and heavy for something legendary, so that what is rarest is strongest.

## Look

The repo owner chose:

- **Shaped like toys:** simple, round and a little exaggerated, with clear silhouettes.
- **PlayStation 2 as the reference,** as one remembers it: clear shapes, hand-painted textures and
  coloured light, but sharp and smooth on today's screens.
- **A full, strong palette.** Each place has its own, and shadows are coloured. This replaced greyscale
  on 2026-12-29, because the first scene looked far too generic.

**Chosen on the repo owner's behalf, and free to change:** the rider is a round old lady with a
saucepan as a helmet, the avalanche has hands of snow, wind socks show the wind, and the music is an
original tune at 86 beats a minute. A jump is a little forgiving: a touch just after the edge or just
before landing counts. The guides are `STYLE.md` and `LOOK.md` in
`products/klippe` on the branch `claude/kart-sketch`.

## Upgrades

The repo owner decided:

- Upgrades have advantages and drawbacks, and some combinations are very good but rare.
- Not all have a drawback. Some are simply amazing, but rare.
- Some are funny, some are tricks, and some change the scene.

**Proposed:** four levels, common, uncommon, rare and legendary. The two highest have no drawback. A
great run comes from a lucky find or from common parts that fit together. No track demands an upgrade.

## Controls

The kart accelerates by itself. The phone was chosen by the repo owner on 2026-12-29, after the first build on an
iPhone. The rest is **proposed**.

- **The car goes as far to a side as the thumb does, and stays there.** The thumb stays on the screen all the way,
  also in the air, and can be lifted without anything happening.
- **A flick upwards jumps.** Held in the air, the car glides. A new flick is a jump in the air.
- **The wind pushes as before, and the player corrects it.** A way with a sign for wind is a hazard and pays 3 nuts.
  The number is **proposed**.
- **Lifting to jump was tried first and taken away.** The car lost its steering just when the wind took it. In
  simulated runs, 16 of 100 good players got past the first track without steering in the air, and 99 with it.

| Device   | Steer                  | Jump                            |
| -------- | ---------------------- | ------------------------------- |
| Phone    | Drag with one thumb    | Tap with the other, or flick up |
| Mac      | Arrow keys, or A and D | Space, Up or W                  |
| Apple TV | Swipe on the remote    | Click                           |
| Gamepad  | Left stick             | The bottom button               |

Mac and TV show the same track in landscape, with the kart and its parts beside it.

## What to take from the games

**Proposed.** Feeling, never characters, names or looks.

- **Ratchet & Clank:** screws burst out of what is smashed and are pulled into the kart. Parts
  improve with use.
- **Jak and Daxter:** movement without stops, and a world with personality.
- **Sly Cooper:** the rhythm of landing jumps cleanly, and a chaser with a villain's charm.
- **All three:** clear silhouettes, exaggerated movement, and humour in the workshop.

## Saving

Saved between tracks. **Proposed:** also saved in the middle of a track when the app is left, and
resumed after a short countdown. iCloud carries a run to another device.

## Approaches

1. **A small engine of our own in Swift and Metal 4. Chosen by the repo owner.** Full control of feel
   and style, and exact saving. More work before it looks good, and we make our own tools.
2. **RealityKit with Metal effects.** Models, light and particles from Apple. Harder to give its own
   style.
3. **Godot or Unity.** The best tools for tracks, but no longer a Metal project.

**Proposed** structure: rules and driving are plain Swift with a fixed time step and a seed, apart
from the graphics. That makes exact saving possible, and tests can run without a Mac. Metal 4 needs
roughly an M1, an iPhone 12 or an Apple TV 4K from 2022.

## First step

**Proposed.** A throwaway on the Mac: grey boxes, one track, steering, jumping and a chaser. A
double jump can be turned on, to feel the difference. It answers one question: is driving fun for five minutes with no upgrades? If not, the driving is
changed before anything else is built.

## Open

- What nuts reward.
- The `taste` skill has no exception for a 3D game that moves. The look chosen above needs one,
  through `coordination`, before the game leaves its sketch.
- What is kept between runs, if anything.
- Price, and how it is sold.
