# Vocabulary

One word for each thing in the game. The same word is used in conversation, in the code, in the tests and
on the screen.

## Rules

1. One word for each thing, and one thing for each word.
2. A name on a sign is one word of at most 9 letters. It names a thing, or says what happens. The first letter is a
   capital and no other, on the signs, in the menus, in what VoiceOver says and in what is written about the game.
   `Named` is the only code that decides it.
3. The Swift name is the same in lower case: `Turbo` is `.turbo`. That is also what is saved. A run that was saved with an
   old name is read as the new one. `Tune-up`, `No limit`, `Air brake`, `Spare wheel` and `GPS` are written so on the signs.
4. A name must be understood without the picture, by someone who does not have English as their first language.
5. An effect line has no full stop. An upgrade has one for each level, with its number in it.
6. A new thing gets its name here before it gets one in the code.

## The run

| Name         | What it is                                                                                        | Swift name                  |
| ------------ | ------------------------------------------------------------------------------------------------- | --------------------------- |
| run          | All tracks from the first until a fall cannot be paid, or until track 8 is finished.              | `Run`                       |
| endless      | A run that goes on after track 8, until a fall cannot be paid.                                    | `isEndless`                 |
| track        | One drive from start to finish. The run is saved between tracks.                                  | `Track`                     |
| track number | The number that makes the same track again.                                                       | `seed`                      |
| code         | Six letters and digits that make the same run again. The hour is still that of whoever drives it. | `Run.code`                  |
| start        | Where a track begins, under a crossbar with squares.                                              | `Stage.ready`               |
| finish       | Where a track ends, under the same crossbar.                                                      | `Track.length`              |
| finished     | The car reached the finish.                                                                       | `Status.finished`           |
| run over     | A fall with the revs at 1 and no nuts.                                                            | `Status.over`, `Stage.over` |
| run finished | Track 8 is finished.                                                                              | `Stage.won`                 |

## Between tracks

The workshop and the tracks are two screens, and there is no way back from the tracks. In the workshop the car stands in the
place it has come to, on a stone, and the signs of what is on it stand around it, each with a line to its part. On the side of
the stone are three things for sale. A touch there, or on a sign by the car, only shows what it is. The two buttons at the
bottom do something with one touch: the large one is New offers, Buy or Remove after what is chosen, and the arrow goes on to
the tracks. What is bought goes from the shop to its place by the car, while the part comes to the car from the side where it
belongs. What is sold leaves its place empty. The tracks are pictures of themselves over the car, with the
nuts and the windsock on each. A touch on one makes its place all there is, with its name and its conditions, and then the
large button says "Go to track 4/8". The arrow before it goes back to the pictures, and a touch on the scene does nothing. What each condition does is learned on the way.

| Name       | What it is                                                                                                                                                                                                                                     | Swift name             |
| ---------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------- |
| nut        | What driving earns and the workshop takes.                                                                                                                                                                                                     | `nuts`                 |
| collected  | Nuts from the track so far. They count at the finish.                                                                                                                                                                                          | `collected`            |
| pay        | The nuts for one track, one line for each reason.                                                                                                                                                                                              | `Pay`                  |
| workshop   | Where nuts are spent before the next track.                                                                                                                                                                                                    | `Stage.workshop`       |
| frame      | The dark edges around the part that is chosen in the workshop. What is solid is on the car, and an empty frame is where an offer would be.                                                                                                     |
| tracks     | Where the next track is chosen.                                                                                                                                                                                                                | `Stage.tracks`         |
| outlook    | Where the next track is chosen: the places over the car, on boards. The one that is chosen comes to the eye, its road is built towards the car, and the ledge changes block by block. It takes 0.85 seconds, and goes backwards from anywhere. |
| conditions | What is known about a track before it is driven. The road and the weather each have a sign and a name, the wind is on the windsock, and the hour is in the picture. A phenomenon is never there, since it is found on the way.                 | `facts`                |
| offer      | One upgrade that can be bought.                                                                                                                                                                                                                | `offers`               |
| new offers | Other things for sale, for 3 nuts, and 1 more each time in the same workshop.                                                                                                                                                                  | `newOffers`            |
| slot       | Room for one upgrade. A car has 6, and the `Moon buggy` 7. Some cars have more room for one kind, and cannot have another. A full car has one removed by hand.                                                                                 | `slots`, `Model.holds` |
| car        | What kind of car it is. After a track in the place it is from, the workshop has it one time in two, at its price.                                                                                                                              | `Model`, `rebuild`     |
| remove     | Takes something off the car, for nothing back. Its level is gone too.                                                                                                                                                                          | `remove`               |
| counter    | What is chosen in the workshop, and what the large button does with it.                                                                                                                                                                        | `Counter`              |
| trait      | What sets a track apart.                                                                                                                                                                                                                       | `Trait`                |
| difficulty | How hard a track is, from 0 on the first to 1 on the last.                                                                                                                                                                                     | `difficulty`           |

| Reason       | What it is                                                                              |
| ------------ | --------------------------------------------------------------------------------------- |
| Finish       | More for a harder track.                                                                |
| Picked up    | Nuts that were taken on the way, and those from `Taximeter`.                            |
| Multiplied   | What the revs added to all that the track pays. It is rounded once, to the nearest nut. |
| The hard way | It was driven to its end. Only in runs that were saved before 31 December 2026.         |
| Hazards      | 4 for each narrow way and 3 for each `Windy` way that was driven to its end.            |

| Trait   | Effect line                          | Swift name |
| ------- | ------------------------------------ | ---------- |
| `Road`  | A little of everything               | no trait   |
| `Easy`  | Wide platforms and short gaps        | `easy`     |
| `Bends` | Bend after bend                      | `bends`    |
| `Bumps` | Steps up and long drops              | `bumps`    |
| `Long`  | Further than most, with more choices | `long`     |
| `Short` | Over sooner, with fewer choices      | `short`    |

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

| Name         | What it is                                                                                                                                                    | Swift name                                   |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------- |
| car          | What the player drives.                                                                                                                                       | `car`                                        |
| two thumbs   | The first thumb down steers, and the other jumps and glides, both anywhere. The flick is there too.                                                           | `Hands`, `Controls.twoThumbs`                |
| one thumb    | The thumb that steers also jumps, with a flick, and glides while it is held.                                                                                  | `Hands`, `Controls.oneThumb`                 |
| steer        | What the thumb does to go left or right. The car goes as far as the thumb.                                                                                    | `Input.moved`, with keys `Input.steer`       |
| flick        | The thumb goes quickly up without leaving the screen, and the car jumps.                                                                                      | `Thumb.flick`                                |
| turning      | How well the car answers when the player steers.                                                                                                              | `turning`, `steeringTurning`, `leastTurning` |
| speed        | How fast the car goes forward.                                                                                                                                | `speed`                                      |
| top speed    | The highest speed without help from a bend.                                                                                                                   | `topSpeed`                                   |
| bend speed   | The speed above top speed that the inside of a bend gives.                                                                                                    | `bendSpeed`, `bendGain`, `bendLoss`          |
| boost        | A short burst of speed above top speed. A bend on the inside is one too.                                                                                      | `boost`                                      |
| row          | Landings since the last fall.                                                                                                                                 | `row`                                        |
| acceleration | How fast the speed comes back.                                                                                                                                | `acceleration`                               |
| jump         | Leaving a platform upwards.                                                                                                                                   | `jump`                                       |
| air jump     | One more jump before the car lands.                                                                                                                           | `airJumpsLeft`, `airJump`                    |
| helped       | What the car did for the player. It earns nothing.                                                                                                            | `isHelped`                                   |
| pace         | How fast time goes in the game.                                                                                                                               | `pace`                                       |
| glide        | Falling slowly while jump is held.                                                                                                                            | `glideGravity`                               |
| land         | Coming down on a platform.                                                                                                                                    | `land`                                       |
| fall         | Missing a platform. It halves the revs, takes all the nuts when they are at 1, and ends the run when there are none. The car is put back, and looks the same. | `fall`, `putBack`                            |
| put ahead    | On the platform it missed, at top speed.                                                                                                                      | `putAhead`                                   |
| slide        | Moving sideways, also a little after the thumb is lifted.                                                                                                     | `slide`                                      |
| lean         | How far the car tips to the side.                                                                                                                             | `lean`                                       |
| wind         | The push to one side while the car is in the air. It is there in all weather.                                                                                 | `wind`, `winds`                              |

| wait | The car stands still until the thumbs it is driven with are on the screen: at the first start of a run, after a pause, a call, another app or a turn of the phone. | `Hands.wait`, `isWaiting` |

## Revs

| Name        | What it is                                                                                                                                                                                                            | Swift name                               |
| ----------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------- |
| spark plug  | What gives revs. It lies at the very end of a platform or at its side, and each one adds 0.25, or more with `Tune-up`. In the sentences of the menus its picture stands for the word revs, and VoiceOver says "revs". | `Pickup.Kind.times`, `Plug`, `PlugShape` |
| bad landing | One within 0.3 metres of an edge, or up by the front of a platform. It takes 0.25 in revs, or less with `Hydraulics`, and never makes them less than 1.                                                               | `badLanding`                             |
| misfire     | What is seen and heard after a fall that cost something: the engine coughs, and the plug is sooty for two seconds. It is no rule.                                                                                     | `Cue.misfires`, `Hanging.soot`           |

## Choices

| Name           | What it is                                                                                                                                                                                                                                                                                                                       | Swift name                        |
| -------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------- |
| choice         | A place where the player takes one of two ways, or now and then a secret third. Each of the two turns off as much and as sharply as the seed says. A track has one to five.                                                                                                                                                      | `Choice`, `choices`, `nextChoice` |
| way            | One of the roads from a choice. They never meet again.                                                                                                                                                                                                                                                                           | `Way`                             |
| kind           | What makes a way hard. A way has none, one, two or three of them, and the two at a choice never have the same.                                                                                                                                                                                                                   | `Kind`, `kinds`                   |
| easy way       | A way without a kind.                                                                                                                                                                                                                                                                                                            | `kinds` is empty                  |
| slope          | How much the land goes up or down, from 10 metres up to 25 metres down in 100, in steps of 5. The seed gives each stretch one. The first stretch is level, and the first one after the first choice climbs or falls at most 10 in 100. The car is a little faster downwards and slower upwards. It has no sign and pays nothing. | `Slope`, `steepness`              |
| steepest climb | 10 metres up in 100.                                                                                                                                                                                                                                                                                                             | `Slope.all[0]`                    |
| escape         | A secret third way between the two, further ahead and lower. A kicker in the middle of the road before the choice throws the car there. 3 of 10 ways with `kicker` lead to one. It goes past one stretch and its choice, so there are fewer nuts, and in the next workshop half of the common offers are better ones.            | `RoadType.escape`, `isEscape`     |
| nut            | Hangs over a gap, on the line to the next platform. What is picked up is paid at the finish.                                                                                                                                                                                                                                     | `Pickup.Kind.nut`                 |
| phrase         | A few platforms that belong together, such as `hops` or `islands`. A stretch is written of them, and never the same twice in a row.                                                                                                                                                                                              | `Phrase`                          |
| tunnel         | One of the two ways at the first choice, on one track in about one run of three. It turns inside, and comes out in another place while no mouth is in sight.                                                                                                                                                                     | `Tunnel`, `Game.place`            |
| glint          | Light that a thing sends back to a car with `Headlights`, from 0 to 1. A secret needs level 2, and is never told in words.                                                                                                                                                                                                       | `glint(at:from:)`                 |
| beam           | The light of the car on the road at night: where it comes from, which way it goes and how far it reaches.                                                                                                                                                                                                                        | `Frame.beam`, `lampReach`         |
| revs           | What makes the car faster and what all that the track pays is multiplied by. They start at 1 on each track, are never under 1 and never over 4, or more with `No limit`. Each one above 1 gives 5 % more speed, or more with `Turbo`. A fall halves them, to the nearest quarter, and a bad landing takes 0.25.                  | `times`                           |
| weather ahead  | The weather of a next way, seen over that way before its sign can be read.                                                                                                                                                                                                                                                       | `weather(over:)`                  |
| take           | Driving onto a way, and getting what its sign says.                                                                                                                                                                                                                                                                              | `take`                            |
| sign           | The road sign that says the weather or the hour of a way. A kind of road and a tunnel have none.                                                                                                                                                                                                                                 | `Signs`                           |
| upgrade        | What makes the car another one for the rest of the run. It is only sold in the workshop, never on the road.                                                                                                                                                                                                                      | `Upgrade`                         |
| level          | How strong an upgrade is, from 1 to 3. Taking it again raises it by 1. `Spare wheel` has one level.                                                                                                                                                                                                                              | `level`, `highestLevel`           |
| rarity         | How seldom an upgrade or a car is.                                                                                                                                                                                                                                                                                               | `Rarity`                          |
| road type      | Where a way leads, and what a whole track can be like. It has no level and no rarity.                                                                                                                                                                                                                                            | `RoadType`, `roadType`            |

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

## Upgrades

They last the rest of the run, and none has a drawback: those belong to the cars. There are 17, in four kinds. The effect lines
are for level 1, 2 and 3. `withWings` adds another line for `Air brake`.

### Speed

| Sign         | What it is                                            | Effect line                                                                                                | Rarity   | Swift name   |
| ------------ | ----------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- | -------- | ------------ |
| `Turbo`      | Each rev gives more speed.                            | Each rev gives 6 % more speed<br>Each rev gives 7 % more speed<br>Each rev gives 8 % more speed            | Common   | `turbo`      |
| `Nitro`      | The speed comes back faster.                          | Speeds up 30 % faster<br>Speeds up 60 % faster<br>Speeds up twice as fast                                  | Uncommon | `nitro`      |
| `Gearbox`    | Less speed is lost uphill.                            | Loses only half as much speed uphill<br>Loses only a quarter as much speed uphill<br>Loses no speed uphill | Rare     | `gearbox`    |
| `Tune-up`    | Each spark plug gives more revs.                      | Each spark plug gives 0.3 revs<br>Each spark plug gives 0.4 revs<br>Each spark plug gives 0.5 revs         | Common   | `tuneUp`     |
| `Hydraulics` | A bad landing costs less.                             | A bad landing costs only 0.15 revs<br>A bad landing costs only 0.1 revs<br>A bad landing costs no revs     | Uncommon | `hydraulics` |
| `No limit`   | The revs can go higher. The plug shows them as usual. | revs can go up to 5<br>revs can go up to 6<br>revs can go up to 7                                          | Rare     | `noLimit`    |

### Air

| Sign        | What it is                                                             | Effect line                                                                                                                                                                                                                                                             | Rarity   | Swift name |
| ----------- | ---------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------- | ---------- |
| `Jets`      | The car jumps higher.                                                  | Jumps 18 % higher<br>Jumps 31 % higher<br>Jumps 44 % higher                                                                                                                                                                                                             | Common   | `jets`     |
| `Wings`     | The first hold in a jump glides.                                       | Hold to glide and fall 40 % slower<br>Hold to glide and fall half as fast<br>Hold to glide and fall 58 % slower                                                                                                                                                         | Uncommon | `wings`    |
| `Air brake` | A hold brings the car down fast. With `Wings` it is the hold after it. | Hold in the air to come down fast<br>Hold in the air to come down faster<br>Hold in the air to come down fastest<br>With `Wings`:<br>Let go and hold again to come down fast<br>Let go and hold again to come down faster<br>Let go and hold again to come down fastest | Uncommon | `airBrake` |

### Safety

| Sign          | What it is                                                              | Effect line                                                                                                                                                    | Rarity    | Swift name   |
| ------------- | ----------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------- | ------------ |
| `Chains`      | The car turns better in rain, snow and dust.                            | Turns 30 % better in rain, snow and dust<br>Turns 45 % better in rain, snow and dust<br>Turns 60 % better in rain, snow and dust                               | Common    | `chains`     |
| `Headlights`  | More of the road is seen in dust and fog, and what is hard to see.      | Lights up what is hard to see, 48 metres ahead<br>Lights up what is hard to see, 62 metres ahead<br>Lights up what is hard to see, 80 metres ahead             | Common    | `headlights` |
| `Spoiler`     | The wind pushes less.                                                   | The wind pushes 30 % less<br>The wind pushes 50 % less<br>The wind pushes 70 % less                                                                            | Uncommon  | `spoiler`    |
| `GPS`         | Always three tracks to choose from.                                     | Always three tracks to choose from<br>Three tracks to choose from, and 2 more nuts at the finish<br>Three tracks to choose from, and 4 more nuts at the finish | Uncommon  | `gps`        |
| `Spare wheel` | The first fall it can save costs nothing. Once in a run, and one level. | One fall in a run costs nothing                                                                                                                                | Legendary | `spareWheel` |

### Nuts

| Sign        | What it is                                         | Effect line                                                                                                                                                                     | Rarity   | Swift name  |
| ----------- | -------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------- | ----------- |
| `Magnet`    | Nuts and spark plugs come to the car from further. | Pulls in nuts and spark plugs from 1 metre further away<br>Pulls in nuts and spark plugs from 2 metres further away<br>Pulls in nuts and spark plugs from 3 metres further away | Common   | `magnet`    |
| `Taximeter` | A nut for each stretch that is driven.             | A nut every 300 metres<br>A nut every 220 metres<br>A nut every 150 metres                                                                                                      | Uncommon | `taximeter` |
| `Satnav`    | Places that are not common come more often.        | Rare places show up more often                                                                                                                                                  | Rare     | `satnav`    |

## Cars

Upgrades stay when the car is rebuilt, but what the new car has no room for comes off, the lowest levels first. Every car has room
for 6 upgrades of any kind, and some more of one kind. The run starts with the `Commuter`. A car is for sale only after a track in
the place it is from. Only the `Monster` has a place now, the canyon.

| Name          | Slots and kinds       | Effect line                                                                                                | Rarity    | Price    | Swift name |
| ------------- | --------------------- | ---------------------------------------------------------------------------------------------------------- | --------- | -------- | ---------- |
| `Commuter`    | 6                     | Turns faster. Room for 6 upgrades                                                                          | Common    | not sold | `commuter` |
| `Mine cart`   | 6, +1 air, no speed   | Fast downhill, no sliding on tilted road. Slow uphill. Room for 1 more air upgrade. No speed upgrades      | Rare      | 16       | `cart`     |
| `Monster`     | 6, +1 nuts, no safety | Lands even if it just misses the side. Jumps 10 % shorter. Room for 1 more nut upgrade. No safety upgrades | Common    | 22       | `monster`  |
| `Paper plane` | 6, +1 speed, no air   | Glides, but not in rain. Wind and hills move it more. Room for 1 more speed upgrade. No air upgrades       | Rare      | 28       | `paper`    |
| `Bus`         | 6, +2 safety, no nuts | Long, and rolls over steps. Turns worse. Room for 2 more safety upgrades. No nut upgrades                  | Uncommon  | 28       | `bus`      |
| `Moon buggy`  | 7                     | Jumps again in the air. Room for 1 more upgrade                                                            | Legendary | 36       | `buggy`    |

## Road types

| Sign    | What it is                          | Swift name |
| ------- | ----------------------------------- | ---------- |
| `Road`  | A road with a little of everything. | `road`     |
| `Easy`  | Wide platforms and short gaps.      | `easy`     |
| `Bends` | Bend after bend.                    | `bends`    |
| `Bumps` | Steps up, and then a long drop.     | `bumps`    |

A way can also lead into a `tunnel`, which comes out in another place, or to an `escape`. Neither has a level.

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
| tilted | The platforms lean, and the car slides down that way. A `Mine cart` does not.                                    | `tilted`   |

## Rarities

The frame of an upgrade's sign and of a car's board shows the rarity by what it is made of, and so does the part on the car.

| Name      | Made of     | Of 1000 offers | Price of an upgrade | Swift name           |
| --------- | ----------- | -------------- | ------------------- | -------------------- |
| common    | Green paint | 700            | 8                   | `common`             |
| uncommon  | Bronze      | 240            | 14                  | `uncommon`, `bronze` |
| rare      | Silver      | 55             | 22                  | `rare`, `silver`     |
| legendary | Gold        | 5              | 32                  | `legendary`, `gold`  |

## On the screen

| Name           | What it is                                                                                                                                                                 | Swift name                          |
| -------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------- |
| menu           | All that is shown when the player is not driving.                                                                                                                          | `Menu`                              |
| front page     | The car on an edge, in the place and at the hour of the run. "Go to track 4/8", and "New run" when there is something to lose.                                             | `FrontView`                         |
| end page       | The car in the air when all tracks are done, and the same car falling after a fall that cannot be paid.                                                                    | `EndView`                           |
| shot           | From where the world is seen: driving, the workshop, a track to choose, and the three pages, `edge`, `leap` and `fall`.                                                    | `Shot`, `Pose`                      |
| ledge          | What the car stands on after the finish and where a track is chosen. It is made of what the place is made of.                                                              | `Ledge`                             |
| cloud          | What the car falls through to another track, when a run begins or a code shows its own.                                                                                    | `Cloud`                             |
| away           | What is on a page and has not come to its place, or has left it. It moves over the edge, and fades only with Reduce Motion.                                                | `isAway`, `Away`                    |
| record         | The best of a run: the longest jump, the highest revs and all nuts that were earned.                                                                                       | `Run.Record`                        |
| shared picture | The car, how far it came, the record, the signs, the logo and the code. Made on the device.                                                                                | `SharedPicture`                     |
| veil           | What makes the sky lighter or darker under the words on the front page and the end page.                                                                                   | `Veil`                              |
| pause          | A box over a track that stands still. On a wide screen it is at the left, beside the car.                                                                                  | `Menu.isPaused`                     |
| settings       | Two thumbs or one, the volume, haptics, dark edges and `Warn before an edge`. They are the same in all runs.                                                               | `PlayerSettings`                    |
| warning        | `Warn before an edge`: strips on the road and a knock right before an edge. It is off from the start.                                                                      | `warnsAtEdge`, `strips(on:)`        |
| dark edges     | Around nuts, which only their colour sets apart from the road and the sky. A spark plug is both pale and dark for everybody.                                               | `isEdged`                           |
| haptic         | One thing that is felt in the hand. It is one knock or a pattern of two or three, and only for what means something.                                                       | `Haptic`                            |
| palm           | All that is felt, one thing at a time. It reads the game, and chooses the strongest when two come together.                                                                | `Palm`                              |
| silence        | The game is silent when the phone is, until the volume is changed while it is open. It lasts until the game is left.                                                       | `Silence`                           |
| fit            | Whether the screen is wide, and how much larger all is on it. It asks how large the screen is, and never what it is.                                                       | `Fit`                               |
| plate          | Deep water behind words over the road, since the world is both dark and light.                                                                                             | `Plate`                             |
| top            | What is said while driving, the thumbs that are missing on the first three starts, and the signs of what paid at the finish.                                               | `Top`                               |
| hanging        | What hangs from the upper edge of the screen at the right while driving: the thread with the nut and the spark plug. It makes room for the signs of a choice.              | `Hanging`                           |
| thread         | What the nut and the spark plug are on. The plug has the revs, and is at the lower end. The brass nut has the nuts of this track, and is as far up as that is of the most. | `Hanging`, `Nut.drawn`, `Nut.times` |
| the most       | The most nuts the car can get on the way, before the revs, whichever ways it takes. It is worked out when the track begins and is the same all the way.                    | `mostNuts`                          |
| cut            | Of a number: carved into metal, with walls and a floor.                                                                                                                    | `Digits`                            |
| counted        | At the finish: from what the track gave to what the revs make of it, on the nut itself. A touch does not wait for it.                                                      | `World.paid`, `World.paying`        |
| windsock       | Shows the wind in the next jump. It stands at some of the jumps where the wind is felt, and hangs from the picture of a track where one is chosen.                         | `Sock.hung`, `Sock.platforms`       |
| tells          | What hangs from a picture where a track is chosen, and says what it pays and how it blows: a nut on a thread, and the windsock.                                            | `Tells`                             |
| told           | What VoiceOver says while driving: the wind before a jump when it is new, and after a fall "Revs 2", "No nuts left" or "The run is over".                                  | `Told`                              |
| resting        | No thumb is on the screen for half a second. Then the pause button is there, and always with VoiceOver, Switch Control or a keyboard.                                      | `areResting`                        |
| missing        | The thumbs the car waits for, which are drawn where they go.                                                                                                               | `Missing`, `missing(in:)`           |
| stance         | How the car stands on its springs, and where each of its parts is on the way on or off. It does not know its shape.                                                        | `Stance`                            |
| painted stones | Pale and dark by turns along the inside of a bend. Those ahead shine while the car is where they give speed.                                                               | `Trail.light`                       |
| loose stones   | What comes off an edge when the wheels were near it. In the forest it is bark, on snow snow, and on the roofs tiles.                                                       | `Trail.Hit`                         |
| land           | What moves by itself beside the road: gusts, birds, a fish, windows, buoys and the hands of a clock.                                                                       | `Land`, `Life`                      |
| gust           | Wind that goes along the road from the car and ahead, bends what grows, and carries leaves, sand or snow with it.                                                          | `Land.Gust`                         |
| share          | What an upgrade paid of a track, in nuts or in revs. Its sign is shown with it beside the nut that counts.                                                                 | `Game.Share`                        |
| fast           | What a part is when it is screwed on, 0.46 seconds after it is bought.                                                                                                     | `Motion.fast`                       |
| face           | What goes in when a button is touched. The car has none.                                                                                                                   | `Face`                              |
| ink            | Light or dark words on the sky of a picture, whichever changes the sky the least.                                                                                          | `Ink`                               |
| brand          | The colours of the menus, the icon and the store. `brand/BRAND.md` leads to the rules.                                                                                     | `Brand`                             |
| ring           | A line in lichen around the card that is selected.                                                                                                                         | `Ring`                              |
| alloy          | What an uncommon, a rare or a legendary upgrade is made of. It reflects the place and the hour.                                                                            | `Alloy`, `Shine`                    |
| small sign     | The sign of an upgrade, or the board of a car, in the workshop, the pause and at the finish.                                                                               | `SignView`, `Badge`                 |
| stand          | Where the car stands on the page of the workshop, and how much room there is for the signs.                                                                                | `Stand`                             |
| around         | Where the signs by the car stand, and where the line from each ends.                                                                                                       | `Around`                            |
| On the car     | Every upgrade with its level: with its name in the pause, and as a sign on the end page.                                                                                   | `owned`                             |

Road signs have the shapes and colours of real road signs, and belong to no country. A white plate under one has the name.

| Sign                       | What it is for                                                                  | Swift name |
| -------------------------- | ------------------------------------------------------------------------------- | ---------- |
| blue square                | Where a way leads somewhere else.                                               | `service`  |
| triangle with a red border | What asks for care: weather, and `Bends` and `Bumps` on the picture of a track. | `warning`  |
| wide green sign            | A plain way: `Road`, `Easy`, `Clear` and the times of day.                      | `guide`    |

The sign of an upgrade is not a road sign. Its shape and colour tell its kind, its frame how rare it is, its picture which one it
is, and the bolts in the frame its level (`Badge`).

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
| clean     | How far a landing was from missing. A poor one has no ring, only stones.                 | `Cue.clean`        |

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
| Left, Right           | Move in the menu too. In the workshop, along a row. In the settings, the volume                                          | `menu.press`        |
| A, D                  | Turn the car in the workshop                                                                                             | `menu.press`        |
| Space, Enter          | Choose in the menu, and go on from the front page. In the workshop, what the large button says, when something is chosen | `menu.press`        |
| Backspace             | Take what is chosen off the car                                                                                          | `menu.press`        |
| N                     | New offers in the workshop                                                                                               | `menu.press`        |
| Tab                   | To the arrow in the workshop, where Enter goes on, and back                                                              | `menu.press`        |
| R, Command-N          | A new run. It asks once, when there is something to lose                                                                 | `menu.askForNewRun` |
| M                     | Sound on or off                                                                                                          | `menu.toggleSound`  |
| Command-comma         | Settings                                                                                                                 | `menu.showSettings` |
| T, only from the code | Move the clock one hour ahead                                                                                            | `hoursAhead`        |

They are the same on a Mac and on a keyboard with an iPad.

`--sound toybox` or `--sound pulse` on the command line tries another style.

## Words not to use

| Not this                         | Use                                                                      |
| -------------------------------- | ------------------------------------------------------------------------ |
| sled, kart, vehicle              | car                                                                      |
| floor, box, block                | platform                                                                 |
| fork, junction, crossing         | choice                                                                   |
| route, lane, path                | way for one of the two, road type for what it is like                    |
| course, stage, map               | track                                                                    |
| level, for a track               | track                                                                    |
| game, for all tracks together    | run                                                                      |
| change, modifier, perk, power-up | upgrade                                                                  |
| item, consumable, notice, tool   | nothing, since there are none                                            |
| tier, rank                       | level for strength, rarity for how seldom                                |
| life, heart, health, damage      | revs and nuts, which a fall takes                                        |
| crash, die, death                | fall when the car misses a platform, run over when a fall cannot be paid |
| turn, corner, for the road       | bend                                                                     |
| grip, steering, for the number   | turning                                                                  |
| drift                            | slide                                                                    |
| double jump, second jump         | air jump                                                                 |
| gale                             | windy for the weather, wind for the push                                 |
| haze, sandstorm, for the weather | dust                                                                     |
| area, world, zone, region        | biome                                                                    |
| lap, descent, way down           | track                                                                    |
| ski, ballast                     | wheel, weight                                                            |
