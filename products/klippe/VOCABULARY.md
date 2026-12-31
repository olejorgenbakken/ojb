# Vocabulary

One word for each thing in the game. The same word is used in conversation, in the code, in the tests and
on the screen.

## Rules

1. One word for each thing, and one thing for each word.
2. A name on a sign is one word of at most 9 letters. It names a thing, or says what happens. The first letter is a
   capital and no other, on the signs, in the menus, in what VoiceOver says and in what is written about the game.
   `Named` is the only code that decides it.
3. The Swift name is the same in lower case: `Airjump` is `.airjump`. That is also what is saved, and it never changes.
   Eight upgrades got another name on the sign later: `Lowrider`, `Jets`, `Weights`, `Airbag`, `Beacon`, `Chaser`,
   `Autopilot` and `Satnav`. They keep the first one in the code.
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
| start        | Where a track begins, under a crossbar with squares.                                              | `Stage.ready`               |
| finish       | Where a track ends, under the same crossbar.                                                      | `Track.length`              |
| finished     | The car reached the finish.                                                                       | `Status.finished`           |
| run over     | The last part is lost.                                                                            | `Status.over`, `Stage.over` |
| run finished | Track 8 is finished.                                                                              | `Stage.won`                 |

## Between tracks

The workshop and the tracks are two screens, and there is no way back from the tracks. In the workshop the car stands in the
place it has come to, on a stone, and the signs of what is on it stand around it, each with a line to its part. On the side of
the stone are three things for sale. A touch there, or on a sign by the car, only shows what it is. The two buttons at the
bottom do something with one touch: the large one is New offers, Buy or Remove after what is chosen, and the arrow goes on to
the tracks. What is bought goes from the shop to its place by the car, while the part comes to the car from the side where it
belongs. What is sold leaves its place empty. The tracks are pictures of themselves over the car, with the
nuts and the windsock on each. A touch on one makes its place all there is, with its name and its conditions, and then the
large button says "Go to track 4/8". The arrow before it goes back to the pictures, and a touch on the scene does nothing. What each condition does is learned on the way. A sign from the hand and a track are touched in any order, or the
sign is dragged there. It stands ready beside the road with a dashed edge, can be taken back, and is used when the player goes.
`Detour` and `Forecast` show something new, so the button is "Use Detour" first.

| Name       | What it is                                                                                                                                                                                                                                                    | Swift name               |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------ |
| nut        | What driving earns and the workshop takes.                                                                                                                                                                                                                    | `nuts`                   |
| collected  | Nuts from the track so far. They count at the finish.                                                                                                                                                                                                         | `collected`              |
| pay        | The nuts for one track, one line for each reason.                                                                                                                                                                                                             | `Pay`                    |
| workshop   | Where nuts are spent before the next track.                                                                                                                                                                                                                   | `Stage.workshop`         |
| frame      | The dark edges around the part that is chosen in the workshop. What is solid is on the car, and an empty frame is where an offer would be.                                                                                                                    |
| tracks     | Where the next track is chosen.                                                                                                                                                                                                                               | `Stage.tracks`           |
| burden     | What makes some of the tracks to choose from harder. It comes with the track and is not chosen by itself, and there is always a track without. Legendary offers come more often in the next workshop, 45 of 1000 and not 5.                                   | `Burden`                 |
| outlook    | Where the next track is chosen: the places over the car, on boards. The one that is chosen comes to the eye, its road is built towards the car, and the ledge changes block by block. It takes 0.85 seconds, and goes backwards from anywhere.                |
| conditions | What is known about a track before it is driven. The road, the weather, the burden and what stands there each have a sign and a name, the wind is on the windsock, and the hour is in the picture. A phenomenon is never there, since it is found on the way. | `facts`                  |
| crossing   | What is chosen among the tracks, and what the large button does with it.                                                                                                                                                                                      | `Crossing`               |
| hand       | The signs that are held. There is room for two, and each keeps its place until it is used.                                                                                                                                                                    | `Crossing.hand`          |
| offer      | One upgrade that can be bought.                                                                                                                                                                                                                               | `offers`                 |
| new offers | Three others, for nuts. It costs more each time.                                                                                                                                                                                                              | `newOffers`              |
| mending    | Puts back parts. Only upgrades and finds do it: `Garage` after a track, `Dynamo` on the way, and what lies on the road.                                                                                                                                       | `mended`, `found`        |
| slot       | Room for one upgrade. The car has 6, and a loss takes one too.                                                                                                                                                                                                | `slots`                  |
| place      | Where on the car there is only room for one: the wheels for `Steering`, `Splash` or `Lowrider`, and the roof for `Wings`, `Sail` or `Camper`. A new one takes the place of the old one, and the workshop says which comes off.                                | `Place`, `replaced(by:)` |
| car        | What kind of car it is. Now and then the workshop has one to rebuild to, for 22 nuts, or for nothing after an escape.                                                                                                                                         | `Model`, `rebuild`       |
| remove     | Takes something off the car, for nothing back. Its level is gone too.                                                                                                                                                                                         | `remove`                 |
| counter    | What is chosen in the workshop, and what the large button does with it.                                                                                                                                                                                       | `Counter`                |
| trait      | What sets a track apart.                                                                                                                                                                                                                                      | `Trait`                  |
| difficulty | How hard a track is, from 0 on the first to 1 on the last.                                                                                                                                                                                                    | `difficulty`             |

| Reason       | What it is                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------------ |
| Finish       | More for a harder track.                                                                         |
| Picked up    | Nuts that were taken on the way.                                                                 |
| Multiplied   | What `×` made of all that the track pays, more or fewer. It is rounded once, to the nearest nut. |
| The hard way | It was driven to its end. Only in runs that were saved before 31 December 2026.                  |
| Hazards      | 4 for each narrow way and 3 for each `Windy` way that was driven to its end.                     |

| Trait    | Effect line                          | Swift name |
| -------- | ------------------------------------ | ---------- |
| `Road`   | A little of everything               | no trait   |
| `Easy`   | Wide platforms and short gaps        | `easy`     |
| `Bends`  | Bend after bend                      | `bends`    |
| `Bumps`  | Steps up and long drops              | `bumps`    |
| `Long`   | Further than most, with more choices | `long`     |
| `Short`  | Over sooner, with fewer choices      | `short`    |
| `Loaded` | Every way gives something            | `loaded`   |
| `Lucky`  | Each choice can raise something      | `lucky`    |

## The road

| Name       | What it is                                                    | Swift name                              |
| ---------- | ------------------------------------------------------------- | --------------------------------------- |
| road       | All the car can drive on.                                     | none                                    |
| platform   | One piece of the road, with a gap before the next.            | `platform`, `platforms`, `lastPlatform` |
| gap        | The open space between two platforms.                         | `gap`                                   |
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

| wait | The car stands still until the thumbs it is driven with are on the screen: at the first start of a run, after a pause, a call, another app or a turn of the phone. | `Hands.wait`, `isWaiting` |

## The parts

| Name     | What it is                                                                  | Swift name          |
| -------- | --------------------------------------------------------------------------- | ------------------- |
| part     | One piece of the car. A car starts with 4, and the run is over without any. | `parts`             |
| tear off | What a fall does to a part.                                                 | `fall`, `tearPause` |

A car with fewer parts jumps higher and turns worse.

## Choices

| Name           | What it is                                                                                                                                                                                                                                                                                                                                                 | Swift name                                |
| -------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------- |
| choice         | A place where the player takes one of two ways, or now and then a secret third. Each of the two turns off as much and as sharply as the seed says. A track has one to five.                                                                                                                                                                                | `Choice`, `choices`, `nextChoice`         |
| way            | One of the roads from a choice. They never meet again.                                                                                                                                                                                                                                                                                                     | `Way`                                     |
| kind           | What makes a way hard. A way has none, one, two or three of them, and the two at a choice never have the same.                                                                                                                                                                                                                                             | `Kind`, `kinds`                           |
| easy way       | A way without a kind.                                                                                                                                                                                                                                                                                                                                      | `kinds` is empty                          |
| slope          | How much the land goes up or down, from 10 metres up to 25 metres down in 100, in steps of 5. The seed gives each stretch one. The car is a little faster downwards and slower upwards. It has no sign and pays nothing.                                                                                                                                   | `Slope`, `steepness`                      |
| steepest climb | 10 metres up in 100.                                                                                                                                                                                                                                                                                                                                       | `Slope.all[0]`                            |
| escape         | A secret third way between the two, further ahead and lower. A kicker in the middle of the road before the choice throws the car there. 3 of 10 ways with `kicker` lead to one. It goes past one stretch and its choice, so there are fewer nuts, and in the next workshop there is another car for nothing and half of the common offers are better ones. | `RoadType.escape`, `isEscape`             |
| raise          | A way that gives one more level of an upgrade the car has, up to 3. Its sign is that of the upgrade, with the level it gets. A car with nothing to raise gets a notice.                                                                                                                                                                                    | `raise`, `raised`                         |
| fourth level   | A rule of its own that only some upgrades have. It is legendary, seldom offered in the workshop, and never given on the way. `Piston`: the boost never ends. `Streak`: a fall does not end the row. `Spoiler`: all of a bend counts as the inside. `Weights`: the wind pushes as little as with one part left. `Toll`: each `×` counts twice.              | `hasFourthLevel`                          |
| nut            | Hangs over a gap, on the line to the next platform. What is picked up is paid at the finish.                                                                                                                                                                                                                                                               | `Pickup.Kind.nut`                         |
| phrase         | A few platforms that belong together, such as `hops` or `islands`. A stretch is written of them, and never the same twice in a row.                                                                                                                                                                                                                        | `Phrase`                                  |
| tunnel         | One of the two ways at the first choice, on one track in about one run of three. It turns inside, and comes out in another place while no mouth is in sight.                                                                                                                                                                                               | `Tunnel`, `Game.place`                    |
| spot           | The outer of two islands beside the road, near the end of a track. The seed puts it there, whether an old car stands on it or not.                                                                                                                                                                                                                         | `Track.spot`                              |
| find           | A band of the windsock that the car lacks. It hangs on a post beside the line, further on after the fall that took it, or on an old car. It has to be driven to, and a magnet does not take it.                                                                                                                                                            | `Pickup.Kind.part`, `.oldCar`             |
| glint          | Light that a thing sends back to a car with `Lamps`, from 0 to 1. A secret needs level 2, and is never told in words.                                                                                                                                                                                                                                      | `glint(at:from:)`                         |
| beam           | The light of the car on the road at night: where it comes from, which way it goes and how far it reaches.                                                                                                                                                                                                                                                  | `Frame.beam`, `lampReach`                 |
| `×`            | Lies at the very end of a platform or at its side. All that the track pays is multiplied by it. It starts at 1, each of these adds 0.5, and it is never under 0.5 or over 5. A fall takes it back to where it started. Some upgrades start it lower or higher, and some take from it.                                                                      | `times`                                   |
| weather ahead  | The weather of a next way, seen over that way before its sign can be read.                                                                                                                                                                                                                                                                                 | `weather(over:)`                          |
| take           | Driving onto a way, and getting what its sign says.                                                                                                                                                                                                                                                                                                        | `take`, `taking`                          |
| sign           | The road sign that says what a way gives, its weather or its hour. A kind of road and a tunnel have none.                                                                                                                                                                                                                                                  | `Signs`                                   |
| upgrade        | What makes the car another one for the rest of the run. It is only sold in the workshop, never on the road.                                                                                                                                                                                                                                                | `Change`                                  |
| item           | A notice or a tool.                                                                                                                                                                                                                                                                                                                                        | `Item`                                    |
| notice         | A sign that a way gives, which is put up at one of the tracks to choose from and changes what that track is. There is room for two, and a third stays on the road. It can be moved or taken back, and is only used up by the track that is chosen. `Detour` and `Forecast` show something new, and are used at once.                                       | `Kind.notice`, `putUp`, `takeBack`, `use` |
| tool           | What half of the workshops sell one of, and is used on the car when it is bought. It is never kept, and is not for sale when there is nothing to use it on.                                                                                                                                                                                                | `Kind.tool`, `tool`                       |
| loss           | An upgrade that takes something from the car, and gives something else.                                                                                                                                                                                                                                                                                    | `isLoss`                                  |
| level          | How strong an upgrade is, from 1 to 3. Taking it again raises it by 1.                                                                                                                                                                                                                                                                                     | `level`, `highestLevel`                   |
| rarity         | How seldom an upgrade is offered.                                                                                                                                                                                                                                                                                                                          | `Rarity`                                  |
| road type      | Where a way leads, and what a whole track can be like. It has no level and no rarity.                                                                                                                                                                                                                                                                      | `RoadType`, `roadType`                    |

## Biomes

Where a track goes. It lasts all the way, and has a rule that no change can take away.

| Name     | What it is                                                          | Effect line                          | Swift name |
| -------- | ------------------------------------------------------------------- | ------------------------------------ | ---------- |
| `Canyon` | High rock and a long crack.                                         | Rock on both sides                   | `canyon`   |
| `Desert` | Dunes, and the ribs of something very large. Hot air lifts the car. | Hot air makes jumps longer           | `desert`   |
| `Forest` | Between trunks as high as houses.                                   | The trees take half of the wind      | `forest`   |
| `Peaks`  | From one snowy top to the next, above the clouds.                   | The wind is stronger                 | `peaks`    |
| `Sea`    | Piles and boats at anchor over open sea, with a lighthouse.         | A fast car bounces once on the water | `sea`      |
| `Roofs`  | Over the roofs of a town, with a church tower.                      | Rain never makes the road slippery   | `roofs`    |

## Weather

A sign has one kind, and it comes on top of what is there. Two kinds are the most, and `Clear` takes all away. A track
begins with one kind or none.

| Sign                                      | Effect line                                          | Swift name      |
| ----------------------------------------- | ---------------------------------------------------- | --------------- |
| `Clear`                                   | none                                                 | `Weather.clear` |
| `Rain`, or `Snow` in the peaks            | The road is slippery, but not in `Roofs`             | `Weather.rain`  |
| `Dust`, only in the canyon and the desert | Only the nearest road is seen                        | `Weather.dust`  |
| `Windy`                                   | The wind pushes much harder. As a way it is a hazard | `Weather.windy` |

What it looks like comes and goes over a second or two. The rules change at once.

| Kind  | What is seen                                                                                                                   | On the car                            |
| ----- | ------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------- |
| rain  | Grey clouds, drops that come towards a fast car, and a wet road with the sky and small rings in it                             | Water from the wheels                 |
| snow  | Grey clouds and flakes                                                                                                         | Snow on the roof, and from the wheels |
| dust  | Haze and flat grains. Neither the sun nor a star is seen through it                                                            | It turns dusty, and rain washes it    |
| windy | Clouds that drift, trees that lean, and what the place has that is light, `Setting.carried`: dust, sand, leaves, snow or spray | It leans against the wind in the air  |

### Time of day

The real time where the player is, until a way leads into another: `Night`, `Morning`, `Midday` or `Evening`, `Daytime`.

### Phenomena

They arise by themselves when the weather, the biome and the time of day come together, and no sign leads to one. Those
marked with luck are there on some of such tracks, each by its own chance, `Phenomenon.luck`. The first time the car has driven in one for
five seconds, it is written among the weather that has been seen.

Those that can meet in nature can meet here, and then both count: `Fogsea` and `Aurora`, `Rainbow` and `Thunder`,
`Seaglow` and `Thunder`. There is no list of pairs, only what each needs, `Phenomenon.fits`.

| Name        | Weather                       | Biome          | Time                    | What it does                                      | Swift name  |
| ----------- | ----------------------------- | -------------- | ----------------------- | ------------------------------------------------- | ----------- |
| `Mudrain`   | rain and dust                 | any            | any                     | both                                              | `mudrain`   |
| `Duststorm` | dust and windy                | any            | any                     | both                                              | `duststorm` |
| `Thunder`   | rain and windy, with luck     | not peaks      | any                     | both                                              | `thunder`   |
| `Blizzard`  | snow and windy                | peaks          | any                     | both                                              | `blizzard`  |
| `Rainbow`   | rain, windy or not, with luck | forest         | morning, evening        | a rainbow                                         | `rainbow`   |
| `Mirage`    | clear, with luck              | desert         | midday                  | a road that looks wet                             | `mirage`    |
| `Dustdevil` | clear, with luck              | canyon         | midday                  | jumps through rising dust are longer              | `dustdevil` |
| `Fogsea`    | clear, with luck              | peaks          | evening, night, morning | one way is down in the fog, without wind and view | `fogsea`    |
| `Ice`       | clear, with luck              | canyon, forest | morning                 | the left side of wide platforms is slippery       | `ice`       |
| `Seaglow`   | any, with luck                | sea            | night                   | the water shines where it moves                   | `seaglow`   |
| `Streetfog` | not windy, with luck          | roofs          | morning                 | fog in the streets, below the road                | `streetfog` |
| `Aurora`    | not snow, with luck           | peaks          | night                   | northern lights                                   | `aurora`    |

### How often

How many tickets each kind has when a track begins in a place. The first track of a run is always clear.
A way brings what the place has by the same tickets, `Biome.weathers`. A track with wind
pays 2 nuts more at the finish, and one with rain, snow or dust 1.

| Place    | Clear | Rain or snow | Dust | Windy |
| -------- | ----- | ------------ | ---- | ----- |
| `Canyon` | 3     | 1            | 1    | 2     |
| `Desert` | 3     | 1            | 3    | 1     |
| `Forest` | 3     | 3            |      | 1     |
| `Peaks`  | 2     | 2            |      | 2     |
| `Sea`    | 3     | 1            |      | 2     |
| `Roofs`  | 2     | 3            |      | 1     |

### Achievements

There are 79, and each is a **number plate** that is kept from run to run. Their names, their sentences, how rare each is and what is said
before are in `Achievement.fact`, and nowhere else. What one asks of a track is in `Deeds`, of a run in `Story` and of all runs in `Wall`.

| Word            | What it is                                                                                                                    | Swift name                |
| --------------- | ----------------------------------------------------------------------------------------------------------------------------- | ------------------------- |
| `Number plates` | The page with all of them on a garage door, from the front page and the settings. Its title is how many are found, as `14/79` | `WallView`                |
| find            | What is saved the first time: the place, the day, the track, the code of the run and whether it rained                        | `Wall.Find`               |
| open            | Its name and its sentence are seen before it is found                                                                         | `Achievement.Before.open` |
| hint            | Its name is seen, and something that leads to it                                                                              | `.hint`                   |
| hidden          | Only how rare it is, by the metal of the edge. The words are `Not found yet`                                                  | `.hidden`                 |
| the back        | Turned around it has a sticker from the place, with the month punched out, and a ticket with the track, the day and the run   | `PlatePress.sticker`      |
| `Start run … ?` | The code on the ticket is a button. It asks first, when a run would be lost                                                   | `Menu.askToStart`         |

`Skipstone`: the car flies over a whole platform at 108 km/h or more, and **skips** on over the next five as a flat stone does on water, with a
boost each time. `Game.skip`.

### Burdens

| Name        | Effect line            | Swift name  |
| ----------- | ---------------------- | ----------- |
| `Trailer`   | Turns slower           | `trailer`   |
| `Fragile`   | A fall takes two parts | `fragile`   |
| `Crosswind` | The wind pushes harder | `crosswind` |

## Upgrades

They last the rest of the run. What they work on is speed, height, boosts, nuts, `×`, parts and weather.

| Sign       | What it is                                                                                                                                                                                                                                                                               | Effect line                                      | Rarity   | Swift name |
| ---------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------ | -------- | ---------- |
| `Turbo`    | A stronger engine.                                                                                                                                                                                                                                                                       | Higher top speed                                 | Common   | `turbo`    |
| `Steering` | Better steering. The wind pushes less too, and × stops at 2. On the wheels.                                                                                                                                                                                                              | Turns better, × starts 0.25 lower and stops at 2 | Common   | `steering` |
| `Springs`  | Springs under the car.                                                                                                                                                                                                                                                                   | Jumps higher                                     | Common   | `springs`  |
| `Airjump`  | Bottles of air at the back, one for each level, for a jump without a road under it.                                                                                                                                                                                                      | One more jump in the air for each level          | Uncommon | `airjump`  |
| `Wings`    | Wings that make the car glide. On the roof.                                                                                                                                                                                                                                              | Glides while jump is held                        | Uncommon | `wings`    |
| `Spoiler`  | A spoiler that holds the car down in bends.                                                                                                                                                                                                                                              | More speed out of bends                          | Rare     | `spoiler`  |
| `Splash`   | Tyres for bad weather, which never slide. 1, 2 or 3 nuts for each kind of weather. On the wheels.                                                                                                                                                                                        | Speed and nuts in all weather except clear       | Common   | `splash`   |
| `Lamps`    | Lamps on the car. The road is lit in the dark, dust and fog hide less, and finds beside the road glint from afar. All of it reaches further at each level. Level 2 lights the way in to something secret, and with level 3 the signs at a choice are larger far away. No track needs it. | Lights up what is hard to see                    | Common   | `lamps`    |
| `Rumble`   | Strips on the road before each edge, closer and closer: 0.3, 0.45 and 0.6 seconds before it at top speed. They shine when the car reaches them, and the hand feels them.                                                                                                                 | Warns just before an edge                        | Common   | `rumble`   |
| `Sail`     | A sail that catches the wind from the side. On the roof.                                                                                                                                                                                                                                 | Side wind gives speed, a strong one pushes less  | Uncommon | `sail`     |
| `Camper`   | A tent on the roof: 0.25 more for each fourth, third or second new place.                                                                                                                                                                                                                | Higher × after new places                        | Uncommon | `camper`   |

### Upgrades that work on others

| Sign       | What it is                                                                                                                     | Effect line                             | Rarity   | Swift name |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------- | -------- | ---------- |
| `Piston`   | Pushes the car ahead when it lands: each fifth landing in a row, each third, and then all. Level 4 is a boost that never ends. | Each 5th landing is a boost             | Common   | `piston`   |
| `Jets`     | Jets under the car, one for each level. They are dark, and burn for a moment at a jump in the air.                             | Each air jump is a boost                | Uncommon | `rocket`   |
| `Weights`  | Weights of iron in the bed, which hold the car down when parts are lost.                                                       | Wind pushes less for each lost part     | Uncommon | `scrap`    |
| `Streak`   | Landings in a row. 0.25 more for each 16, 12 or 8 of them.                                                                     | Landings in a row raise ×               | Rare     | `streak`   |
| `Dynamo`   | Mends the car with boosts: a part for 15, 11 or 8 of them, and at most two on a track.                                         | Boosts put a part back, twice a track   | Rare     | `dynamo`   |
| `Echo`     | Each boost counts as two, three or four, for `Dynamo` and `Radar`. It is no bigger.                                            | Each boost counts more than once        | Rare     | `echo`     |
| `Radar`    | A camera that pays: a nut for each 12th, 10th or 8th boost that takes the car past 108 km/h.                                   | Nuts for boosts at high speed           | Uncommon | `radar`    |
| `Toll`     | A gate that pays.                                                                                                              | More × on the way                       | Uncommon | `toll`     |
| `Magnet`   | A magnet for what lies on the way.                                                                                             | Pulls nuts and × to the car             | Common   | `magnet`   |
| `Airbag`   | Bags of air that fill at a fall: a third, a half or most of the × above the start is kept.                                     | Keeps some × after a fall               | Rare     | `priority` |
| `Junction` | Always three tracks. Level 2 and 3 pay 2 and 4 nuts more at the finish.                                                        | Always three tracks to choose from      | Uncommon | `junction` |
| `Hoarder`  | Nuts that are kept: 0.15, 0.25 or 0.35 more for each ten.                                                                      | Higher × for unspent nuts, up to 30     | Common   | `hoarder`  |
| `Beacon`   | An orange lamp that goes around when parts are lost: 0.2, 0.3 or 0.4 more for each part.                                       | Higher × for each lost part             | Rare     | `brink`    |
| `Chaser`   | What those who drive after storms have on the roof: cups that the wind turns. It brings rain and wind.                         | Rain and wind on every track, more nuts | Uncommon | `monsoon`  |

### Upgrades that keep the car safe

What the car does for the player earns nothing: a jump or a landing it helped with is no boost, and does not
count in the row. Most of these take from `×`, and those that take when they work do nothing when it is down at 0.5.

| Sign        | What it is                                                                                                  | Effect line                                 | Rarity    | Swift name |
| ----------- | ----------------------------------------------------------------------------------------------------------- | ------------------------------------------- | --------- | ---------- |
| `Autopilot` | Drums that look at the road, and jump at the edge for 0.5, 0.5 or 0.25 each time. The row of landings ends. | Jumps when you forget, costs × and your row | Legendary | `hopper`   |
| `Satnav`    | Dishes that find the way to the next platform in the air.                                                   | Steers in the air, × starts 0.25 lower      | Legendary | `homing`   |
| `Towing`    | A tow truck. It takes all of × down to 0.5 and leaves the parts, when × is at least 2.5, 2 or 1.5.          | A fall takes × in place of a part           | Legendary | `towing`   |
| `Garage`    | A garage that puts parts back: one after each second track, one after each, or two.                         | Puts a part back after a track              | Uncommon  | `garage`   |

### Losses

| Sign       | What it is                                                               | Effect line               | Rarity   | Swift name |
| ---------- | ------------------------------------------------------------------------ | ------------------------- | -------- | ---------- |
| `Lowrider` | Rams at the wheels that hold the car low and throw it up. On the wheels. | Jumps higher, turns worse | Uncommon | `tripod`   |

`Lowrider` and `Airjump` together give higher jumps in the air.

## Items

| Sign        | What it is                                                                          | Effect line                                   | Swift name  |
| ----------- | ----------------------------------------------------------------------------------- | --------------------------------------------- | ----------- |
| `Roadwork`  | Notice. Each choice has a hazard.                                                   | More hazards, and they pay twice              | `roadwork`  |
| `Quarry`    | Notice.                                                                             | Each nut counts twice                         | `quarry`    |
| `Viewpoint` | Notice.                                                                             | Each × counts twice                           | `viewpoint` |
| `Market`    | Notice. It holds when the track is finished.                                        | Something rare in the next workshop           | `market`    |
| `Detour`    | Notice. In a place that no other track to choose from is in.                        | Swaps a track for another                     | `detour`    |
| `Shortcut`  | Notice. The way is an escape.                                                       | Adds a secret way to a track                  | `shortcut`  |
| `Forecast`  | Notice. Only weather that there can be in that place.                               | Changes the weather on a track                | `forecast`  |
| `Nightfall` | Notice.                                                                             | Night, and 3 nuts more at the finish          | `nightfall` |
| `Weld`      | Tool, 14 nuts. Up to level 3.                                                       | Give up one upgrade, raise another two levels | `weld`      |
| `Swap`      | Tool, 14 nuts. The new one has the same level, and is not chosen.                   | One becomes another, one rarity higher        | `swap`      |
| `Copy`      | Tool. Any upgrade on the car, up to level 3, for 4 nuts more than its rarity costs. | One rises a level                             | `copy`      |

## Cars

Upgrades stay when the car is rebuilt, but what the new car has no place for comes off. The run starts with `Rally`.

| Name      | What it is                                                                    | Effect line                                  | Swift name |
| --------- | ----------------------------------------------------------------------------- | -------------------------------------------- | ---------- |
| `Rally`   | The small car every run starts with.                                          | The car every run starts with                | `rally`    |
| `Monster` | A monster truck. It lands 0.6 metres past the side.                           | Lands a bit past the side. No wheel upgrades | `monster`  |
| `Soapbox` | A soapbox.                                                                    | × starts 0.5 higher, no place on the roof    | `soapbox`  |
| `Trike`   | A car with three wheels.                                                      | Two wheel upgrades, but one slot less        | `trike`    |
| `Buggy`   | A buggy, with one part less.                                                  | One more jump in the air, one part less      | `buggy`    |
| `Bus`     | A bus.                                                                        | Two roof upgrades, turns worse               | `bus`      |
| `Paper`   | A car of paper. It glides as with `Wings`, and speeds up three times as fast. | Glides and speeds up fast, more wind         | `paper`    |

## Road types

| Sign    | What it is                          | Swift name |
| ------- | ----------------------------------- | ---------- |
| `Road`  | A road with a little of everything. | `road`     |
| `Easy`  | Wide platforms and short gaps.      | `easy`     |
| `Bends` | Bend after bend.                    | `bends`    |
| `Bumps` | Steps up, and then a long drop.     | `bumps`    |

## Kinds of road

They have no signs, and none of these words is shown. The first platforms of a way show its kinds. All can be together: one at a time on
tracks 1 and 2, up to two on tracks 3 to 5, and up to three from track 6.

| Kind   | What it is                                                                                                       | Swift name |
| ------ | ---------------------------------------------------------------------------------------------------------------- | ---------- |
| bends  | Bend after bend. The way also turns off more sharply.                                                            | `bends`    |
| bumps  | Two steps up, and then a long drop.                                                                              | `bumps`    |
| narrow | Platforms of 2.5 metres. It is a hazard.                                                                         | `narrow`   |
| kicker | Every other platform bends up at its end, with dark and pale stripes, and throws the car far. No jump is needed. | `kicker`   |
| moving | The platforms slide slowly from side to side on beams, and take the car along.                                   | `moving`   |
| tilted | The platforms lean, and the car slides down that way.                                                            | `tilted`   |

## Rarities

A sign shows the rarity as what it is made of, and so does the part on the car.

| Name      | Made of     | Swift name           |
| --------- | ----------- | -------------------- |
| common    | Green paint | `common`             |
| uncommon  | Bronze      | `uncommon`, `bronze` |
| rare      | Silver      | `rare`, `silver`     |
| legendary | Gold        | `legendary`, `gold`  |

## On the screen

| Name           | What it is                                                                                                                                                                           | Swift name                          |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------- |
| menu           | All that is shown when the player is not driving.                                                                                                                                    | `Menu`                              |
| front page     | The car on an edge, in the place and at the hour of the run. "Go to track 4/8", and "New run" when there is something to lose.                                                       | `FrontView`                         |
| end page       | The car in the air when all tracks are done, and the same car falling when the last part is lost.                                                                                    | `EndView`                           |
| shot           | From where the world is seen: driving, the workshop, a track to choose, and the three pages, `edge`, `leap` and `fall`.                                                              | `Shot`, `Pose`                      |
| ledge          | What the car stands on after the finish and where a track is chosen. It is made of what the place is made of.                                                                        | `Ledge`                             |
| cloud          | What the car falls through to another track, when a run begins or a code shows its own.                                                                                              | `Cloud`                             |
| away           | What is on a page and has not come to its place, or has left it. It moves over the edge, and fades only with Reduce Motion.                                                          | `isAway`, `Away`                    |
| record         | The best of a run: the longest jump, the highest `×` and all nuts that were earned.                                                                                                  | `Run.Record`                        |
| shared picture | The car, how far it came, the record, the signs, the logo and the code. Made on the device.                                                                                          | `SharedPicture`                     |
| veil           | What makes the sky lighter or darker under the words on the front page and the end page.                                                                                             | `Veil`                              |
| pause          | A box over a track that stands still. On a wide screen it is at the left, beside the car.                                                                                            | `Menu.isPaused`                     |
| settings       | Two thumbs or one, the volume, haptics, and dark edges. They are the same in all runs.                                                                                               | `PlayerSettings`                    |
| dark edges     | Around nuts, which only their colour sets apart from the road and the sky. `×` is pale on dark for everybody.                                                                        | `isEdged`                           |
| haptic         | One thing that is felt in the hand. It is one knock or a pattern of two or three, and only for what means something.                                                                 | `Haptic`                            |
| palm           | All that is felt, one thing at a time. It reads the game, and chooses the strongest when two come together.                                                                          | `Palm`                              |
| silence        | The game is silent when the phone is, until the volume is changed while it is open. It lasts until the game is left.                                                                 | `Silence`                           |
| fit            | Whether the screen is wide, and how much larger all is on it. It asks how large the screen is, and never what it is.                                                                 | `Fit`                               |
| plate          | Deep water behind words over the road, since the world is both dark and light. The `×` on the road is on one too.                                                                    | `Plate`, `times`                    |
| top            | What is said while driving, the thumbs that are missing on the first three starts, and the signs of what paid at the finish.                                                         | `Top`                               |
| hanging        | What hangs from the upper edge of the screen while driving: the windsock at the left, and the thread with the nuts at the right. It makes room for the signs of a choice.            | `Hanging`                           |
| thread         | What the two nuts are on. The black one has `×`, and is at the lower end. Under 1 it hangs loose. The brass one has the nuts of this track, and is as far up as that is of the most. | `Hanging`, `Nut.drawn`, `Nut.times` |
| the most       | The most nuts the car can get on the way, before `×`, whichever ways it takes. It is worked out when the track begins and is the same all the way.                                   | `mostNuts`                          |
| cut            | Of a number: carved into metal, with walls and a floor.                                                                                                                              | `Digits`                            |
| counted        | At the finish: from what the track gave to what `×` makes of it, on the nut itself. A touch does not wait for it.                                                                    | `World.paid`, `World.paying`        |
| parts left     | "3 of 4 parts left", when the car in the workshop is touched. While driving it is the bands of the windsock.                                                                         | `Counter.words`, `Told`             |
| windsock       | Shows the wind in the next jump, and has a band for each part that is left. Wherever it is a thing in the world it is this one.                                                      | `Sock.hung`                         |
| tells          | What hangs from a picture where a track is chosen, and says what it pays and how it blows: a nut on a thread, and the windsock.                                                      | `Tells`                             |
| rag            | The torn end of the windsock, and the band that flies off in a fall.                                                                                                                 | `rags`, `tearing`                   |
| told           | What VoiceOver says while driving: the wind before a jump when it is new, and the parts that are left when they change.                                                              | `Told`                              |
| resting        | No thumb is on the screen for half a second. Then the pause button is there, and always with VoiceOver, Switch Control or a keyboard.                                                | `areResting`                        |
| missing        | The thumbs the car waits for, which are drawn where they go.                                                                                                                         | `Missing`, `missing(in:)`           |
| stance         | How the car stands on its springs, and where each of its parts is on the way on or off. It does not know its shape.                                                                  | `Stance`                            |
| painted stones | Pale and dark by turns along the inside of a bend. Those ahead shine while the car is where they give speed.                                                                         | `Trail.light`                       |
| loose stones   | What comes off an edge when the wheels were near it. In the forest it is bark, on snow snow, and on the roofs tiles.                                                                 | `Trail.Hit`                         |
| land           | What moves by itself beside the road: gusts, birds, a fish, windows, buoys and the hands of a clock.                                                                                 | `Land`, `Life`                      |
| gust           | Wind that goes along the road from the car and ahead, bends what grows, and carries leaves, sand or snow with it.                                                                    | `Land.Gust`                         |
| share          | What an upgrade paid of a track, in nuts or in `×`. Its sign is shown with it beside the nut that counts.                                                                            | `Game.Share`                        |
| fast           | What a part is when it is screwed on, 0.46 seconds after it is bought.                                                                                                               | `Motion.fast`                       |
| face           | What goes in when a button is touched. The car has none.                                                                                                                             | `Face`                              |
| ink            | Light or dark words on the sky of a picture, whichever changes the sky the least.                                                                                                    | `Ink`                               |
| brand          | The colours of the menus, the icon and the store. `brand/BRAND.md` leads to the rules.                                                                                               | `Brand`                             |
| ring           | A line in lichen around the card that is selected.                                                                                                                                   | `Ring`                              |
| alloy          | What an uncommon, a rare or a legendary upgrade is made of. It reflects the place and the hour.                                                                                      | `Alloy`, `Shine`                    |
| small sign     | A sign at the top or in the workshop, as it is on the road.                                                                                                                          | `SignView`                          |
| stand          | Where the car stands on the page of the workshop, and how much room there is for the signs.                                                                                          | `Stand`                             |
| around         | Where the signs by the car stand, and where the line from each ends.                                                                                                                 | `Around`                            |
| On the car     | Every upgrade with its level: with its name in the pause, and as a sign on the end page.                                                                                             | `owned`                             |

Signs have the shapes and colours of real road signs, and belong to no country.

The picture is the same on the road, at the top and in the workshop, and shows the level as how many there are. A white plate under it has the name.

| Sign                         | What it is for                                                                  | Swift name   |
| ---------------------------- | ------------------------------------------------------------------------------- | ------------ |
| blue square                  | A tool.                                                                         | `service`    |
| brown square                 | A notice.                                                                       | `attraction` |
| triangle with a red border   | What asks for care: weather, and `Bends` and `Bumps` on the picture of a track. | `warning`    |
| wide green sign              | A plain way: `Road`, `Easy`, `Clear` and the times of day.                      | `guide`      |
| green square                 | An upgrade. Only in the workshop, at the top and where one is raised.           | `upgrade`    |
| white square with a red line | A loss, or a burden on the picture of a track.                                  | `loss`       |

VoiceOver says "The car has started" when a track that was chosen in a run under way starts by itself.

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
| `Sea`   | Water against the piles, and a knock from each joint in the planks                         |
| `Roofs` | Loose tiles that tip under the wheels                                                      |

## Keys

| Key                   | What it does                                                                                                             | Swift name          |
| --------------------- | ------------------------------------------------------------------------------------------------------------------------ | ------------------- |
| Left, Right, or A, D  | Steer                                                                                                                    | `Input(held)`       |
| Space, Up or W        | Jump. Hold to glide with `Wings`.                                                                                        | `Input(held)`       |
| Esc                   | Pause, and one step back in the menu                                                                                     | `menu.goBack`       |
| Up, Down              | Move in the menu. In the workshop, between the signs over the car, those under it and what is for sale                   | `menu.press`        |
| Left, Right           | Move in the menu too. In the workshop, along a row, or among what a tool can be used on. In the settings, the volume     | `menu.press`        |
| A, D                  | Turn the car in the workshop                                                                                             | `menu.press`        |
| Space, Enter          | Choose in the menu, and go on from the front page. In the workshop, what the large button says, when something is chosen | `menu.press`        |
| Backspace             | Take what is chosen off the car                                                                                          | `menu.press`        |
| N                     | New offers in the workshop                                                                                               | `menu.press`        |
| Tab                   | To the arrow in the workshop, where Enter goes on, and back. At the tracks, to the next sign in the hand                 | `menu.press`        |
| R, Command-N          | A new run. It asks once, when there is something to lose                                                                 | `menu.askForNewRun` |
| M                     | Sound on or off                                                                                                          | `menu.toggleSound`  |
| Command-comma         | Settings                                                                                                                 | `menu.showSettings` |
| T, only from the code | Move the clock one hour ahead                                                                                            | `hoursAhead`        |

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
