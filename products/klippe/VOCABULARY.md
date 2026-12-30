# Vocabulary

One word for each thing in the game. The same word is used in conversation, in the code, in the tests and
on the screen.

## Rules

1. One word for each thing, and one thing for each word.
2. A name on a sign is one word of at most 9 letters, in capitals. It names a thing, or says what happens.
3. The Swift name is the sign name in lower case: `AIRJUMP` is `.airjump`.
4. A name must be understood without the picture, by someone who does not have English as their first language.
5. An effect line has at most 40 characters and no full stop. It is true for level 1, 2 and 3.
6. A new thing gets its name here before it gets one in the code.

## The run

| Name         | What it is                                                                                        | Swift name                  |
| ------------ | ------------------------------------------------------------------------------------------------- | --------------------------- |
| run          | All tracks from the first until no parts are left, or until track 8 is finished.                  | `Run`                       |
| endless      | A run that goes on after track 8, until no parts are left.                                        | `isEndless`                 |
| track        | One drive from start to finish. The run is saved between tracks.                                  | `Track`                     |
| track number | The number that makes the same track again.                                                       | `seed`                      |
| code         | Six letters and digits that make the same run again. The hour is still that of whoever drives it. | `Run.code`                  |
| start        | Where a track begins, under a beam with squares.                                                  | `Stage.ready`               |
| finish       | Where a track ends, under the same beam.                                                          | `Track.length`              |
| finished     | The car reached the finish.                                                                       | `Status.finished`           |
| run over     | The last part is lost.                                                                            | `Status.over`, `Stage.over` |
| run finished | Track 8 is finished.                                                                              | `Stage.won`                 |

## Between tracks

The workshop and the tracks are two screens, and there is no way back from the tracks. The workshop has the car at the
top, and its numbers are shown with what is selected before it is paid for. All that is on the car is on cards in a row under
it, two at a time and a part of a third. What is bought goes from its place in the shop to that row, while the part comes to the
car from the side where it belongs. The shop has three places, and what is sold leaves its own empty. A double-click takes a
card off the car. The tracks are a list, each with the track itself behind it. The biome and the nuts are at the top left, right
on the sky, which is made darker or lighter so that they are read. The windsock and the weather are at the bottom left, and all
else is on small cards at the right with a sign and a name. What each does is learned on the way. A touch drives the track.

| Name       | What it is                                                                                                                                                                                                                  | Swift name               |
| ---------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------ |
| nut        | What driving earns and the workshop takes.                                                                                                                                                                                  | `nuts`                   |
| collected  | Nuts from the track so far. They count at the finish.                                                                                                                                                                       | `collected`              |
| pay        | The nuts for one track, one line for each reason.                                                                                                                                                                           | `Pay`                    |
| workshop   | Where nuts are spent before the next track.                                                                                                                                                                                 | `Stage.workshop`         |
| frame      | The dark edges around a part that is selected in the workshop. What is solid is on the car, and an empty frame is where an offer would be.                                                                                  |
| tracks     | Where the next track is chosen.                                                                                                                                                                                             | `Stage.tracks`           |
| burden     | What makes some of the tracks to choose from harder. It comes with the track and is not chosen by itself, and there is always a track without. Legendary offers come more often in the next workshop, 45 of 1000 and not 5. | `Burden`                 |
| preview    | The picture behind each track to choose from: the track itself, seen from above its start.                                                                                                                                  | `Shot.preview`           |
| conditions | What is known about a track before it is driven, each with a sign or a windsock: the road, the biome, the weather, the wind, the time of the day and the burden. A phenomenon is never there, since it is found on the way. | `FactCard`               |
| offer      | One upgrade that can be bought.                                                                                                                                                                                             | `offers`                 |
| new offers | Three others, for nuts. It costs more each time.                                                                                                                                                                            | `newOffers`              |
| mending    | Puts back parts. Only upgrades and finds do it: `GARAGE` after a track, `DYNAMO` on the way, and a part that lies on the road.                                                                                              | `mended`, `found`        |
| slot       | Room for one upgrade. The car has 6, and a loss takes one too.                                                                                                                                                              | `slots`                  |
| place      | Where on the car there is only room for one: the wheels for `STEERING`, `SPLASH` or `TRIPOD`, and the roof for `WINGS`, `SAIL` or `CAMPER`. A new one takes the place of the old one, and the card says which comes off.    | `Place`, `replaced(by:)` |
| car        | What kind of car it is. Now and then the workshop has one to rebuild to, for 22 nuts, or for nothing after an escape.                                                                                                       | `Model`, `rebuild`       |
| remove     | Takes something off the car, for nothing back. Its level is gone too.                                                                                                                                                       | `remove`                 |
| card       | What an upgrade is: its sign, name, level, effect, rarity and place. The same on the car as for sale.                                                                                                                       | `ChangeCard`             |
| trait      | What sets a track apart.                                                                                                                                                                                                    | `Trait`                  |
| difficulty | How hard a track is, from 0 on the first to 1 on the last.                                                                                                                                                                  | `difficulty`             |

| Reason       | What it is                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------------ |
| Finish       | More for a harder track.                                                                         |
| Picked up    | Nuts that were taken on the way.                                                                 |
| Multiplied   | What `×` made of all that the track pays, more or fewer. It is rounded once, to the nearest nut. |
| The hard way | It was driven to its end.                                                                        |
| Hazards      | 2 for each `SLOPE` and 4 for each `NARROW` that was driven to its end.                           |

| Trait    | Effect line                          | Swift name |
| -------- | ------------------------------------ | ---------- |
| `ROAD`   | A little of everything               | no trait   |
| `EASY`   | Wide platforms and short gaps        | `easy`     |
| `BENDS`  | Bend after bend                      | `bends`    |
| `BUMPS`  | Steps up and long drops              | `bumps`    |
| `LONG`   | Further than most, with more choices | `long`     |
| `SHORT`  | Over sooner, with fewer choices      | `short`    |
| `LOADED` | Every way gives something            | `loaded`   |
| `LUCKY`  | Each choice can raise something      | `lucky`    |

## The road

| Name       | What it is                                                    | Swift name                              |
| ---------- | ------------------------------------------------------------- | --------------------------------------- |
| road       | All the car can drive on.                                     | none                                    |
| platform   | One piece of the road, with a gap before the next.            | `platform`, `platforms`, `lastPlatform` |
| gap        | The open space between two platforms.                         | `gap`                                   |
| edges      | What is shown along the sides of the screen.                  | `Edges`                                 |
| shimmer    | Light along the edges on the inside of a bend.                | `shimmer`                               |
| burst      | Light along the edges when a boost comes.                     | `burst`                                 |
| edge       | Where a platform ends.                                        | `edge`                                  |
| slack      | Metres before the edge where a jump can first begin.          | `slack`                                 |
| rest       | A long platform, where nobody has to jump for a bit.          | none                                    |
| zigzag     | Platforms from side to side.                                  | `isZigzag`                              |
| bend       | A part of the road that turns left or right.                  | `Bend`                                  |
| inside     | The third of a bend that gives speed.                         | `Third.inside`                          |
| middle     | The third of a bend that changes nothing.                     | `Third.middle`                          |
| outside    | The third of a bend that takes speed.                         | `Third.outside`                         |
| rock       | The walls around the road, and what carries it.               | `Rock`                                  |
| marker     | A black sign with a white arrow, along the outside of a bend. | `addMarkers`                            |
| checkpoint | The platform where the car is put back after a fall.          | `checkpoint`                            |

## Driving

| Name         | What it is                                                                                          | Swift name                                   |
| ------------ | --------------------------------------------------------------------------------------------------- | -------------------------------------------- |
| car          | What the player drives.                                                                             | `car`                                        |
| two thumbs   | The first thumb down steers, and the other jumps and glides, both anywhere. The flick is there too. | `Hands`, `Controls.twoThumbs`                |
| one thumb    | The thumb that steers also jumps, with a flick, and glides while it is held.                        | `Hands`, `Controls.oneThumb`                 |
| steer        | What the thumb does to go left or right. The car goes as far as the thumb.                          | `Input.moved`, with keys `Input.steer`       |
| flick        | The thumb goes quickly up without leaving the screen, and the car jumps.                            | `Thumb.flick`                                |
| turning      | How well the car answers when the player steers.                                                    | `turning`, `steeringTurning`, `leastTurning` |
| speed        | How fast the car goes forward.                                                                      | `speed`                                      |
| top speed    | The highest speed without help from a bend.                                                         | `topSpeed`                                   |
| bend speed   | The speed above top speed that the inside of a bend gives.                                          | `bendSpeed`, `bendGain`, `bendLoss`          |
| boost        | A short burst of speed above top speed. A bend on the inside is one too.                            | `boost`                                      |
| row          | Landings since the last fall.                                                                       | `row`                                        |
| acceleration | How fast the speed comes back.                                                                      | `acceleration`                               |
| jump         | Leaving a platform upwards.                                                                         | `jump`                                       |
| air jump     | One more jump before the car lands.                                                                 | `airJumpsLeft`, `airJump`                    |
| helped       | What the car did for the player. It earns nothing.                                                  | `isHelped`                                   |
| pace         | How fast time goes in the game.                                                                     | `pace`                                       |
| glide        | Falling slowly while jump is held.                                                                  | `glideGravity`                               |
| land         | Coming down on a platform.                                                                          | `land`                                       |
| fall         | Missing a platform. It takes a part, and the car is put back.                                       | `fall`, `putBack`                            |
| put ahead    | On the platform it missed, at top speed.                                                            | `putAhead`                                   |
| slide        | Moving sideways, also a little after the thumb is lifted.                                           | `slide`                                      |
| lean         | How far the car tips to the side.                                                                   | `lean`                                       |
| wind         | The push to one side while the car is in the air. It is there in all weather.                       | `wind`, `winds`                              |

| wait | The car stands still until the thumbs it is driven with are on the screen: after a pause, a call, another app or a turn of the phone. | `Hands.wait`, `isWaiting` |

## The parts

| Name     | What it is                                                                  | Swift name          |
| -------- | --------------------------------------------------------------------------- | ------------------- |
| part     | One piece of the car. A car starts with 4, and the run is over without any. | `parts`             |
| tear off | What a fall does to a part.                                                 | `fall`, `tearPause` |

A car with fewer parts jumps higher and turns worse.

## Choices

| Name             | What it is                                                                                                                                                                                                                                                                                                                                  | Swift name                                |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------- |
| choice           | A place where the player takes one of two ways, or now and then of three. A track has one to six.                                                                                                                                                                                                                                           | `Choice`, `choices`, `nextChoice`         |
| way              | One of the roads from a choice. They never meet again.                                                                                                                                                                                                                                                                                      | `Way`                                     |
| hard way         | A third way between the two, on some tracks. Its start is too high, too far away or very narrow, so not every car gets up on it. It gives 8 nuts at its end, and one better offer in the workshop.                                                                                                                                          | `Side.middle`, `RoadType.hard`, `hardEnd` |
| escape           | A secret third way between the two, further ahead and lower. It takes a jump at the last moment, or more speed or height. It goes past one stretch and its choice, so there are fewer nuts, and in the next workshop there is another car for nothing and half of the common offers are better ones.                                        | `RoadType.escape`, `isEscape`             |
| raise            | A way that gives one more level of an upgrade the car has, up to 3. Its sign is that of the upgrade, with the level it gets. A car with nothing to raise gets a notice.                                                                                                                                                                     | `raise`, `raised`                         |
| fourth level     | A rule of its own that only some upgrades have. It is legendary, seldom offered in the workshop, and never given on the way. `PISTON`: the boost never ends. `STREAK`: a fall does not end the row. `SPOILER`: all of a bend counts as the inside. `SCRAP`: the wind pushes as little as with one part left. `TOLL`: each `×` counts twice. | `hasFourthLevel`                          |
| nut              | Hangs over a gap, on the line to the next platform. What is picked up is paid at the finish.                                                                                                                                                                                                                                                | `Pickup.Kind.nut`                         |
| part on the road | Lies beside the line for a car with more than one part lost, one on a track at most. It has to be driven to, and a magnet does not take it.                                                                                                                                                                                                 | `Pickup.Kind.part`                        |
| `×`              | Lies at the very end of a platform or at its side. All that the track pays is multiplied by it. It starts at 1, each of these adds 0.5, and it is never under 0.5 or over 5. A fall takes it back to where it started. Some upgrades start it lower or higher, and some take from it.                                                       | `times`                                   |
| weather ahead    | The weather of a next way, seen over that way before its sign can be read.                                                                                                                                                                                                                                                                  | `weather(over:)`                          |
| beam             | What three signs hang from, over the road.                                                                                                                                                                                                                                                                                                  | `Signs.beam`                              |
| take             | Driving onto a way, and getting what its sign says.                                                                                                                                                                                                                                                                                         | `take`, `taking`                          |
| sign             | The road sign that says what a way is.                                                                                                                                                                                                                                                                                                      | `Signs`                                   |
| upgrade          | What makes the car another one for the rest of the run. It is only sold in the workshop, never on the road.                                                                                                                                                                                                                                 | `Change`                                  |
| item             | A notice or a tool.                                                                                                                                                                                                                                                                                                                         | `Item`                                    |
| notice           | A sign that a way gives, which is put up at one of the tracks to choose from and changes what that track is. There is room for two, and a third stays on the road. It can be moved or taken back, and is only used up by the track that is chosen. `DETOUR` and `FORECAST` show something new, and are used at once.                        | `Kind.notice`, `putUp`, `takeBack`, `use` |
| tool             | What half of the workshops sell one of, and is used on the car when it is bought. It is never kept, and is not for sale when there is nothing to use it on.                                                                                                                                                                                 | `Kind.tool`, `tool`                       |
| loss             | An upgrade that takes something from the car, and gives something else.                                                                                                                                                                                                                                                                     | `isLoss`                                  |
| level            | How strong an upgrade is, from 1 to 3. Taking it again raises it by 1.                                                                                                                                                                                                                                                                      | `level`, `highestLevel`                   |
| rarity           | How seldom an upgrade is offered.                                                                                                                                                                                                                                                                                                           | `Rarity`                                  |
| road type        | What the road is like on a way. It has no level and no rarity.                                                                                                                                                                                                                                                                              | `RoadType`, `roadType`                    |

## Biomes

Where a track goes. It lasts all the way, and has a rule that no change can take away.

| Name     | What it is                                                          | Effect line                          | Swift name |
| -------- | ------------------------------------------------------------------- | ------------------------------------ | ---------- |
| `CANYON` | High rock and a long crack.                                         | Rock on both sides                   | `canyon`   |
| `DESERT` | Dunes, and the ribs of something very large. Hot air lifts the car. | Hot air makes jumps longer           | `desert`   |
| `FOREST` | Between trunks as high as houses.                                   | The trees take half of the wind      | `forest`   |
| `PEAKS`  | From one snowy top to the next, above the clouds.                   | The wind is stronger                 | `peaks`    |
| `SEA`    | Piles and boats at anchor over open sea, with a lighthouse.         | A fast car bounces once on the water | `sea`      |
| `ROOFS`  | Over the roofs of a town, with a church tower.                      | Rain never makes the road slippery   | `roofs`    |

## Weather

A sign has one kind, and it comes on top of what is there. Two kinds are the most, and `CLEAR` takes all away. A track
begins with one kind or none.

| Sign                                      | Effect line                                          | Swift name      |
| ----------------------------------------- | ---------------------------------------------------- | --------------- |
| `CLEAR`                                   | none                                                 | `Weather.clear` |
| `RAIN`, or `SNOW` in the peaks            | The road is slippery, but not in `ROOFS`             | `Weather.rain`  |
| `DUST`, only in the canyon and the desert | Only the nearest road is seen                        | `Weather.dust`  |
| `WINDY`                                   | The wind pushes much harder. As a way it is a hazard | `Weather.windy` |

What it looks like comes and goes over a second or two. The rules change at once.

| Kind  | What is seen                                                                                                                   | On the car                            |
| ----- | ------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------- |
| rain  | Grey clouds, drops that come towards a fast car, and a wet road with the sky and small rings in it                             | Water from the wheels                 |
| snow  | Grey clouds and flakes                                                                                                         | Snow on the roof, and from the wheels |
| dust  | Haze and flat grains. Neither the sun nor a star is seen through it                                                            | It turns dusty, and rain washes it    |
| windy | Clouds that drift, trees that lean, and what the place has that is light, `Setting.carried`: dust, sand, leaves, snow or spray | It leans against the wind in the air  |

### Time of day

The real time where the player is, until a way leads into another: `NIGHT`, `MORNING`, `MIDDAY` or `EVENING`, `Daytime`.

### Phenomena

They arise by themselves when the weather, the biome and the time of day come together, and no sign leads to one. Those
marked with luck are there on some of such tracks, each by its own chance, `Phenomenon.luck`. The first time the car has driven in one for
five seconds, it is written among the weather that has been seen.

Those that can meet in nature can meet here, and then both count: `FOGSEA` and `AURORA`, `RAINBOW` and `THUNDER`,
`SEAGLOW` and `THUNDER`. There is no list of pairs, only what each needs, `Phenomenon.fits`.

| Name        | Weather                       | Biome          | Time                    | What it does                                      | Swift name  |
| ----------- | ----------------------------- | -------------- | ----------------------- | ------------------------------------------------- | ----------- |
| `MUDRAIN`   | rain and dust                 | any            | any                     | both                                              | `mudrain`   |
| `DUSTSTORM` | dust and windy                | any            | any                     | both                                              | `duststorm` |
| `THUNDER`   | rain and windy, with luck     | not peaks      | any                     | both                                              | `thunder`   |
| `BLIZZARD`  | snow and windy                | peaks          | any                     | both                                              | `blizzard`  |
| `RAINBOW`   | rain, windy or not, with luck | forest         | morning, evening        | a rainbow                                         | `rainbow`   |
| `MIRAGE`    | clear, with luck              | desert         | midday                  | a road that looks wet                             | `mirage`    |
| `DUSTDEVIL` | clear, with luck              | canyon         | midday                  | jumps through rising dust are longer              | `dustdevil` |
| `FOGSEA`    | clear, with luck              | peaks          | evening, night, morning | one way is down in the fog, without wind and view | `fogsea`    |
| `ICE`       | clear, with luck              | canyon, forest | morning                 | the left side of wide platforms is slippery       | `ice`       |
| `SEAGLOW`   | any, with luck                | sea            | night                   | the water shines where it moves                   | `seaglow`   |
| `STREETFOG` | not windy, with luck          | roofs          | morning                 | fog in the streets, below the road                | `streetfog` |
| `AURORA`    | not snow, with luck           | peaks          | night                   | northern lights                                   | `aurora`    |

### How often

How many tickets each kind has when a track begins in a place. The first track of a run is always clear.
A way brings what the place has by the same tickets, `Biome.weathers`. A track with wind
pays 2 nuts more at the finish, and one with rain, snow or dust 1.

| Place    | Clear | Rain or snow | Dust | Windy |
| -------- | ----- | ------------ | ---- | ----- |
| `CANYON` | 3     | 1            | 1    | 2     |
| `DESERT` | 3     | 1            | 3    | 1     |
| `FOREST` | 3     | 3            |      | 1     |
| `PEAKS`  | 2     | 2            |      | 2     |
| `SEA`    | 3     | 1            |      | 2     |
| `ROOFS`  | 2     | 3            |      | 1     |

### Achievements

Kept from run to run, the first time, and shown as a brown sign on the end page of that run. All of them are in the settings. Each phenomenon is one, and `SKIPSTONE`: the car flies over a whole platform at
108 km/h or more, and **skips** on over the next five as a flat stone does on water, with a boost each time.
`Achievement`, `Game.skip`.

### Burdens

| Name        | Effect line            | Swift name  |
| ----------- | ---------------------- | ----------- |
| `TRAILER`   | Turns slower           | `trailer`   |
| `FRAGILE`   | A fall takes two parts | `fragile`   |
| `CROSSWIND` | The wind pushes harder | `crosswind` |

## Upgrades

They last the rest of the run. What they work on is speed, height, boosts, nuts, `×`, parts and weather.

| Sign       | What it is                                                                                                                                                               | Effect line                                      | Rarity   | Swift name |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------ | -------- | ---------- |
| `TURBO`    | A stronger engine.                                                                                                                                                       | Higher top speed                                 | Common   | `turbo`    |
| `STEERING` | Better steering. The wind pushes less too, and × stops at 2. On the wheels.                                                                                              | Turns better, × starts 0.25 lower and stops at 2 | Common   | `steering` |
| `SPRINGS`  | Springs under the car.                                                                                                                                                   | Jumps higher                                     | Common   | `springs`  |
| `AIRJUMP`  | A jump without a road under it.                                                                                                                                          | One more jump in the air for each level          | Uncommon | `airjump`  |
| `WINGS`    | Wings that make the car glide. On the roof.                                                                                                                              | Glides while jump is held                        | Uncommon | `wings`    |
| `SPOILER`  | A spoiler that holds the car down in bends.                                                                                                                              | Bends give more speed, for longer                | Rare     | `spoiler`  |
| `SPLASH`   | Tyres for bad weather, which never slide. 1, 2 or 3 nuts for each kind of weather. On the wheels.                                                                        | Speed and nuts in all weather except clear       | Common   | `splash`   |
| `LAMPS`    | Lamps on the car. Dust hides less. Level 2 adds the metres to the next choice, and level 3 the choices on the next tracks.                                               | Shows how many choices are left                  | Common   | `lamps`    |
| `RUMBLE`   | Strips on the road before each edge, closer and closer: 0.3, 0.45 and 0.6 seconds before it at top speed. They shine when the car reaches them, and the hand feels them. | The edge is felt just before it comes            | Common   | `rumble`   |
| `SAIL`     | A sail that catches the wind from the side. On the roof.                                                                                                                 | Side wind gives speed, a strong one pushes less  | Uncommon | `sail`     |
| `CAMPER`   | A tent on the roof: 0.25 more for each fourth, third or second new place.                                                                                                | Higher × after new places                        | Uncommon | `camper`   |

### Upgrades that work on others

| Sign       | What it is                                                                                                                     | Effect line                             | Rarity   | Swift name |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------- | -------- | ---------- |
| `PISTON`   | Pushes the car ahead when it lands: each fifth landing in a row, each third, and then all. Level 4 is a boost that never ends. | Each 5th landing is a boost             | Common   | `piston`   |
| `ROCKET`   | A rocket for jumps in the air.                                                                                                 | Each air jump is a boost                | Uncommon | `rocket`   |
| `SCRAP`    | What is left when parts are lost, with less for the wind to catch.                                                             | Wind pushes less for each lost part     | Uncommon | `scrap`    |
| `STREAK`   | Landings in a row. 0.25 more for each 16, 12 or 8 of them.                                                                     | Landings in a row raise ×               | Rare     | `streak`   |
| `DYNAMO`   | Mends the car with boosts: a part for 15, 11 or 8 of them, and at most two on a track.                                         | Boosts put a part back, twice a track   | Rare     | `dynamo`   |
| `ECHO`     | Each boost counts as two, three or four, for `DYNAMO` and `RADAR`. It is no bigger.                                            | Each boost counts more than once        | Rare     | `echo`     |
| `RADAR`    | A camera that pays: a nut for each 12th, 10th or 8th boost that takes the car past 108 km/h.                                   | Nuts for boosts at high speed           | Uncommon | `radar`    |
| `TOLL`     | A gate that pays.                                                                                                              | More × on the way                       | Uncommon | `toll`     |
| `MAGNET`   | A magnet for what lies on the way.                                                                                             | Pulls nuts and × to the car             | Common   | `magnet`   |
| `PRIORITY` | The right of way, also for ×: a third, a half or most of what is above the start is kept.                                      | Keeps some × after a fall               | Rare     | `priority` |
| `JUNCTION` | Always three tracks. Level 2 and 3 pay 2 and 4 nuts more at the finish.                                                        | Always three tracks to choose from      | Uncommon | `junction` |
| `HOARDER`  | Nuts that are kept: 0.15, 0.25 or 0.35 more for each ten.                                                                      | Higher × for unspent nuts, up to 30     | Common   | `hoarder`  |
| `BRINK`    | Best when there is most to lose: 0.2, 0.3 or 0.4 more for each part.                                                           | Higher × for each lost part             | Rare     | `brink`    |
| `MONSOON`  | Brings rain and wind along.                                                                                                    | Rain and wind on every track, more nuts | Uncommon | `monsoon`  |

### Upgrades that keep the car safe

What the car does for the player earns nothing: a jump or a landing it helped with is no boost, and does not
count in the row. Most of these take from `×`, and those that take when they work do nothing when it is down at 0.5.

| Sign     | What it is                                                                                         | Effect line                                 | Rarity    | Swift name |
| -------- | -------------------------------------------------------------------------------------------------- | ------------------------------------------- | --------- | ---------- |
| `HOPPER` | Jumps at the edge, for 0.5, 0.5 or 0.25 each time. The row of landings ends.                       | Jumps when you forget, costs × and your row | Legendary | `hopper`   |
| `HOMING` | Aims for the next platform in the air.                                                             | Steers in the air, × starts 0.25 lower      | Legendary | `homing`   |
| `TOWING` | A tow truck. It takes all of × down to 0.5 and leaves the parts, when × is at least 2.5, 2 or 1.5. | A fall takes × in place of a part           | Legendary | `towing`   |
| `GARAGE` | A garage that puts parts back: one after each second track, one after each, or two.                | Puts a part back after a track              | Uncommon  | `garage`   |

### Losses

| Sign     | What it is                                            | Effect line               | Rarity   | Swift name |
| -------- | ----------------------------------------------------- | ------------------------- | -------- | ---------- |
| `TRIPOD` | One wheel is gone, and three are left. On the wheels. | Jumps higher, turns worse | Uncommon | `tripod`   |

`TRIPOD` and `AIRJUMP` together give higher jumps in the air.

## Items

| Sign        | What it is                                                                          | Effect line                               | Swift name  |
| ----------- | ----------------------------------------------------------------------------------- | ----------------------------------------- | ----------- |
| `ROADWORK`  | Notice. Each choice has a hazard.                                                   | More hazards, and they pay twice          | `roadwork`  |
| `QUARRY`    | Notice.                                                                             | Each nut counts twice                     | `quarry`    |
| `VIEWPOINT` | Notice.                                                                             | Each × counts twice                       | `viewpoint` |
| `MARKET`    | Notice. It holds when the track is finished.                                        | Something rare in the next workshop       | `market`    |
| `DETOUR`    | Notice. In a place that no other track to choose from is in.                        | Another track in place of this one        | `detour`    |
| `SHORTCUT`  | Notice. The way is an escape.                                                       | A secret way for sure                     | `shortcut`  |
| `FORECAST`  | Notice. Only weather that there can be in that place.                               | Other weather                             | `forecast`  |
| `NIGHTFALL` | Notice.                                                                             | Night, and 3 nuts more at the finish      | `nightfall` |
| `WELD`      | Tool, 14 nuts. Up to level 3.                                                       | One is lost, and another rises two levels | `weld`      |
| `SWAP`      | Tool, 14 nuts. The new one has the same level, and is not chosen.                   | One becomes another, one rarity higher    | `swap`      |
| `COPY`      | Tool. Any upgrade on the car, up to level 3, for 4 nuts more than its rarity costs. | One rises a level                         | `copy`      |

## Cars

Upgrades stay when the car is rebuilt, but what the new car has no place for comes off. The run starts with `RALLY`.

| Name      | What it is                                                                    | Effect line                                 | Swift name |
| --------- | ----------------------------------------------------------------------------- | ------------------------------------------- | ---------- |
| `RALLY`   | The small car every run starts with.                                          | The car every run starts with               | `rally`    |
| `MONSTER` | A monster truck. It lands 0.6 metres past the side.                           | Lands past the side, no place on the wheels | `monster`  |
| `SOAPBOX` | A soapbox.                                                                    | × starts 0.5 higher, no place on the roof   | `soapbox`  |
| `TRIKE`   | A car with three wheels.                                                      | Two on the wheels, one slot less            | `trike`    |
| `BUGGY`   | A buggy, with one part less.                                                  | One more jump in the air, one part less     | `buggy`    |
| `BUS`     | A bus.                                                                        | Two on the roof, turns worse                | `bus`      |
| `PAPER`   | A car of paper. It glides as with `WINGS`, and speeds up three times as fast. | Glides and speeds up fast, more wind        | `paper`    |

## Road types

| Sign     | What it is                                                                                    | Swift name |
| -------- | --------------------------------------------------------------------------------------------- | ---------- |
| `ROAD`   | A road with a little of everything.                                                           | `road`     |
| `EASY`   | Wide platforms and short gaps.                                                                | `easy`     |
| `BENDS`  | Bend after bend.                                                                              | `bends`    |
| `BUMPS`  | Steps up, and then a long drop.                                                               | `bumps`    |
| `SLOPE`  | The road goes down 10 metres in 100. The car is faster, and the view is long. It is a hazard. | `slope`    |
| `NARROW` | Platforms of 2.5 metres. It is a hazard.                                                      | `narrow`   |
| `HARD`   | Harder than anything else, with nuts at its end.                                              | `hard`     |

## Rarities

A sign shows the rarity as bars, not as a word. In the workshop the word stands beside them.

| Name      | Bars | Swift name  |
| --------- | ---- | ----------- |
| common    | 1    | `common`    |
| uncommon  | 2    | `uncommon`  |
| rare      | 3    | `rare`      |
| legendary | 4    | `legendary` |

## On the screen

| Name           | What it is                                                                                                                     | Swift name         |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------ | ------------------ |
| menu           | All that is shown when the player is not driving.                                                                              | `Menu`             |
| front page     | The car on an edge, in the place and at the hour of the run. "Go to track 4/8", and "New run" when there is something to lose. | `FrontView`        |
| end page       | The car in the air when all tracks are done, and the same car falling when the last part is lost.                              | `EndView`          |
| shot           | From where the world is seen: driving, the workshop, a track to choose, and the three pages, `edge`, `leap` and `fall`.        | `Shot`, `Pose`     |
| record         | The best of a run: the longest jump, the highest `×` and all nuts that were earned.                                            | `Run.Record`       |
| shared picture | The car, how far it came, the record, the signs, the logo and the code. Made on the device.                                    | `SharedPicture`    |
| veil           | What makes the sky lighter or darker under the words on the front page and the end page.                                       | `Veil`             |
| pause          | A box over a track that stands still. On a wide screen it is at the left, beside the car.                                      | `Menu.isPaused`    |
| settings       | Two thumbs or one, the volume, haptics, and dark edges. They are the same in all runs.                                         | `PlayerSettings`   |
| dark edges     | Around nuts and `×`, which only their colour sets apart from the road and the sky.                                             | `isEdged`          |
| haptic         | A tap in the hand at once for a chosen track, a bought part and something legendary for sale, the last one heaviest.           | `Haptic`           |
| silence        | The game is silent when the phone is, until the volume is changed while it is open. It lasts until the game is left.           | `Silence`          |
| fit            | Whether the screen is wide, and how much larger all is on it. It asks how large the screen is, and never what it is.           | `Fit`              |
| plate          | Deep water behind words over the road, since the world is both dark and light.                                                 | `Plate`            |
| top            | What is shown while driving: nuts, the speed, and what is new.                                                                 | `Top`              |
| speed ring     | The ring around the windsock. Its colours go from calm to hot at the top speed, which has a mark, and all past it is a boost.  | `SpeedRing`        |
| speed effect   | A symbol for each thing that works on the speed right now.                                                                     | `SpeedEffect`      |
| Turning        | 100% is a whole car without upgrades.                                                                                          | "Turning"          |
| Jump height    | Metres.                                                                                                                        | "Jump height"      |
| Parts left     | How many parts the car has.                                                                                                    | "Parts left"       |
| windsock       | Shows the wind in the next jump. A round window at the top right holds its pole, and the sock is much larger than the window.  | `Windsock`         |
| ink            | Light or dark words on the sky of a preview, whichever changes the sky the least.                                              | `Ink`              |
| brand          | The colours of the menus, the icon and the store. `BRAND.md` has the rules.                                                    | `Brand`            |
| ring           | A line in lichen around the card that is selected.                                                                             | `Ring`             |
| small sign     | A sign at the top or in the workshop, as it is on the road.                                                                    | `SignView`         |
| On the car     | Every upgrade with its level: with its name in the pause, and as a sign on the end page.                                       | `owned`, `CarSign` |

Signs have the shapes and colours of real road signs, and belong to no country.

The picture is the same on the road, at the top and in the workshop. A white plate under it has the name, the
level and the bars.

| Sign                         | What it is for                                                               | Swift name   |
| ---------------------------- | ---------------------------------------------------------------------------- | ------------ |
| blue square                  | A tool.                                                                      | `service`    |
| brown square                 | A notice.                                                                    | `attraction` |
| triangle with a red border   | What asks for care: weather, `BENDS`, `BUMPS`, `SLOPE`, `NARROW` and `HARD`. | `warning`    |
| wide green sign              | A plain way: `ROAD`, `EASY`, `CLEAR` and the times of day.                   | `guide`      |
| green square                 | An upgrade. Only in the workshop, at the top and where one is raised.        | `upgrade`    |
| white square with a red line | A loss, or a burden on the picture of a track.                               | `loss`       |

VoiceOver says "Run over" or "Run finished" on the end page, where all others see the car.

## Sound

What is heard, and when, is the same in every style.

| Name      | What it is                                                                               | Swift name         |
| --------- | ---------------------------------------------------------------------------------------- | ------------------ |
| cue       | What the sound knows about the run.                                                      | `Cue`              |
| style     | The character of the sound. One of the three below.                                      | `Style`            |
| gravel    | A worn rally car, with dry drums and struck metal.                                       | `Style.gravel`     |
| toybox    | A small car of wood, warm and round.                                                     | `Style.toybox`     |
| pulse     | A lean machine, where the engine is the bass.                                            | `Style.pulse`      |
| intensity | How much the music and the engine do. Low at the start of a run, and highest at its end. | `Cue.intensity`    |
| ring      | The note of a landing or a boost. It is higher the longer the row and the chain are.     | `ring`, `Cue.rung` |
| chain     | Boosts right after each other.                                                           | `Cue.chain`        |
| clean     | How far a landing was from missing. A poor one has no ring, only stones and loose parts. | `Cue.clean`        |

The engine is a soft rumble, and is a note only while its pitch moves. A note that stands still for a whole track is a hum,
and `nothingHums` listens for one in all weather.

What weather and places sound like, in every style:

| What    | What is heard                                                                              |
| ------- | ------------------------------------------------------------------------------------------ |
| rain    | A soft patter that is duller on leaves and sand than on tiles, and single drops on the car |
| snow    | Nearly nothing, and it takes some of what is high from all the rest                        |
| dust    | Grains against the car, and all that does not help the player is muffled                   |
| windy   | Gusts, and what the wind takes with it. How loud the wind is still says how hard it pushes |
| thunder | A low roll from far away, long after the flash                                             |
| `SEA`   | Water against the piles, and a knock from each joint in the planks                         |
| `ROOFS` | Loose tiles that tip under the wheels                                                      |

## Keys

| Key                   | What it does                                                                                      | Swift name            |
| --------------------- | ------------------------------------------------------------------------------------------------- | --------------------- |
| Left, Right, or A, D  | Steer                                                                                             | `Input(held)`         |
| Space, Up or W        | Jump. Hold to glide with `WINGS`.                                                                 | `Input(held)`         |
| Esc                   | Pause, and one step back in the menu                                                              | `menu.goBack`         |
| Up, Down              | Move in the menu                                                                                  | `menu.press`          |
| Left, Right           | Move in the menu too. In the workshop, move among what is on the car. In the settings, the volume | `menu.press`          |
| A, D                  | Turn the car in the workshop                                                                      | `menu.press`          |
| Space, Enter          | Choose in the menu, and go on from the front page                                                 | `menu.chooseSelected` |
| Backspace             | Take what is selected off the car                                                                 | `menu.removeSelected` |
| R, Command-N          | A new run. It asks once, when there is something to lose                                          | `menu.askForNewRun`   |
| M                     | Sound on or off                                                                                   | `menu.toggleSound`    |
| Command-comma         | Settings                                                                                          | `menu.showSettings`   |
| T, only from the code | Move the clock one hour ahead                                                                     | `hoursAhead`          |

They are the same on a Mac and on a keyboard with an iPad.

`--sound toybox` or `--sound pulse` on the command line tries another style.

## Words not to use

| Not this                         | Use                                                                  |
| -------------------------------- | -------------------------------------------------------------------- |
| sled, kart, vehicle              | car                                                                  |
| floor, box, block                | platform                                                             |
| fork, junction, crossing         | choice                                                               |
| route, lane, path                | way for one of the two, road type for what it is like                |
| course, stage, map               | track                                                                |
| level, for a track               | track                                                                |
| game, for all tracks together    | run                                                                  |
| change, modifier, perk, power-up | upgrade                                                              |
| consumable                       | item, notice or tool                                                 |
| curse, debuff, penalty           | loss                                                                 |
| tier, rank                       | level for strength, rarity for how seldom                            |
| life, heart, health, damage      | part                                                                 |
| crash, die, death                | fall when the car misses a platform, run over when no parts are left |
| turn, corner, for the road       | bend                                                                 |
| grip, steering, for the number   | turning                                                              |
| drift                            | slide                                                                |
| double jump, second jump         | air jump                                                             |
| gale                             | windy for the weather, wind for the push                             |
| haze, sandstorm, for the weather | dust                                                                 |
| area, world, zone, region        | biome                                                                |
| lap, descent, way down           | track                                                                |
| ski, ballast                     | wheel, weight                                                        |
