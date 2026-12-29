# Vocabulary

One word for each thing in the game. The same word is used in conversation, in the code, in the tests and
on the screen.

## Rules

1. One word for each thing, and one thing for each word.
2. A name on a sign is one word of at most 9 letters, in capitals. It names a thing, or says what happens.
3. The Swift name is the sign name in lower case: `AIRJUMP` is `.airjump`.
4. A name must be understood without the picture, by someone who does not have English as their first language.
5. An effect line has at most 40 characters and no full stop. It is true for level 1, 2 and 3.
6. "The storm" is always the sandstorm that chases the car. It is never a kind of weather.
7. A new thing gets its name here before it gets one in the code.

## The run

| Name         | What it is                                                                       | Swift name                  |
| ------------ | -------------------------------------------------------------------------------- | --------------------------- |
| run          | All tracks from the first until no parts are left, or until track 8 is finished. | `Run`                       |
| track        | One drive from start to finish. The run is saved between tracks.                 | `Track`                     |
| track number | The number that makes the same track again.                                      | `seed`                      |
| start        | Where a track begins, under a beam with squares.                                 | `Stage.ready`               |
| finish       | Where a track ends, under the same beam.                                         | `Track.length`              |
| finished     | The car reached the finish.                                                      | `Status.finished`           |
| run over     | The storm took the last part.                                                    | `Status.over`, `Stage.over` |
| run finished | Track 8 is finished.                                                             | `Stage.won`                 |

## Between tracks

The next tracks and the workshop are on one screen, so that what is bought can fit what is ahead. Choosing a
track leaves the workshop.

| Name       | What it is                                                      | Swift name       |
| ---------- | --------------------------------------------------------------- | ---------------- |
| nut        | What driving earns and the workshop takes.                      | `nuts`           |
| collected  | Nuts from the track so far. They count at the finish.           | `collected`      |
| pay        | The nuts for one track, one line for each reason.               | `Pay`            |
| workshop   | Where nuts are spent before the next track.                     | `Stage.workshop` |
| offer      | One change that can be bought.                                  | `offers`         |
| new offers | Three others, for nuts. It costs more each time.                | `newOffers`      |
| repair     | Puts back one part.                                             | `repair`         |
| slot       | Room for one modifier. The car has 6, and a loss takes one too. | `slots`          |
| sell       | Takes a modifier off the car, for half of what its levels cost. | `sell`           |
| trait      | What sets a track apart.                                        | `Trait`          |
| difficulty | How hard a track is, from 0 on the first to 1 on the last.      | `difficulty`     |

| Reason                 | What it is                                             |
| ---------------------- | ------------------------------------------------------ |
| Finish                 | More for a harder track.                               |
| No falls               | The car never missed a platform.                       |
| Bends on the inside    | At least half of a bend was driven on the inside.      |
| Escapes from the storm | The storm was very near and took nothing.              |
| Boosts                 | Boosts with `TOLL` on the car.                         |
| Landings in a row      | Each fifth landing in a row, with `STREAK` at level 3. |
| Treasure               | `TREASURE` on the car.                                 |
| Wager                  | `WAGER` on the car, and no fall after it was taken.    |

| Trait    | Effect line                          | Swift name |
| -------- | ------------------------------------ | ---------- |
| `ROAD`   | A little of everything               | no trait   |
| `EASY`   | Wide platforms and short gaps        | `easy`     |
| `BENDS`  | Bend after bend                      | `bends`    |
| `STEPS`  | Steps up and long drops              | `steps`    |
| `LONG`   | Further than most, with more choices | `long`     |
| `SHORT`  | Over sooner, with fewer choices      | `short`    |
| `RUSH`   | The storm is faster                  | `rush`     |
| `LOADED` | Every way gives something            | `loaded`   |
| `LUCKY`  | Nothing common on the signs          | `lucky`    |

## The road

| Name       | What it is                                           | Swift name                              |
| ---------- | ---------------------------------------------------- | --------------------------------------- |
| road       | All the car can drive on.                            | none                                    |
| platform   | One piece of the road, with a gap before the next.   | `platform`, `platforms`, `lastPlatform` |
| gap        | The open space between two platforms.                | `gap`                                   |
| edges      | What is shown along the sides of the screen.         | `Edges`                                 |
| shimmer    | Light along the edges on the inside of a bend.       | `shimmer`                               |
| burst      | Light along the edges when a boost comes.            | `burst`                                 |
| edge       | Where a platform ends.                               | `edge`                                  |
| slack      | Metres before the edge where a jump can first begin. | `slack`                                 |
| rest       | A long platform, where nobody has to jump for a bit. | none                                    |
| zigzag     | Platforms from side to side.                         | `isZigzag`                              |
| bend       | A part of the road that turns left or right.         | `Bend`                                  |
| inside     | The third of a bend that gives speed.                | `Third.inside`                          |
| middle     | The third of a bend that changes nothing.            | `Third.middle`                          |
| outside    | The third of a bend that takes speed.                | `Third.outside`                         |
| canyon     | The rock walls around the road.                      | `Rock`                                  |
| checkpoint | The platform where the car is put back after a fall. | `checkpoint`                            |

## Driving

| Name         | What it is                                                                          | Swift name                                   |
| ------------ | ----------------------------------------------------------------------------------- | -------------------------------------------- |
| car          | What the player drives.                                                             | `car`                                        |
| steer        | What the thumb does to go left or right.                                            | `Input.steer`                                |
| turning      | How well the car answers when the player steers.                                    | `turning`, `steeringTurning`, `leastTurning` |
| speed        | How fast the car goes forward.                                                      | `speed`                                      |
| top speed    | The highest speed without help from a bend.                                         | `topSpeed`                                   |
| bend speed   | The speed above top speed that the inside of a bend gives.                          | `bendSpeed`, `bendGain`, `bendLoss`          |
| boost        | A short burst of speed above top speed. A bend on the inside is one too.            | `boost`                                      |
| row          | Landings after each other without a fall. Each fifth one is a boost for every car.  | `row`, `rowSteps`, `rowBoost`                |
| row          | Landings since the last fall.                                                       | `row`                                        |
| acceleration | How fast the speed comes back.                                                      | `acceleration`                               |
| jump         | Leaving a platform upwards.                                                         | `jump`                                       |
| air jump     | One more jump before the car lands.                                                 | `airJumpsLeft`, `airJump`                    |
| helped       | What the car did for the player. It earns nothing.                                  | `isHelped`                                   |
| pace         | How fast time goes in the game.                                                     | `pace`                                       |
| glide        | Falling slowly while jump is held.                                                  | `glideGravity`                               |
| land         | Coming down on a platform.                                                          | `land`                                       |
| fall         | Missing a platform. The car loses speed and is put back, and the storm gets closer. | `fallDepth`, `putBack`                       |
| slide        | Moving sideways, also a little after the thumb is lifted.                           | `slide`                                      |
| lean         | How far the car tips to the side.                                                   | `lean`                                       |
| wind         | The push to one side while the car is in the air. It is there in all weather.       | `wind`, `winds`                              |

## The storm and the parts

| Name     | What it is                                             | Swift name            |
| -------- | ------------------------------------------------------ | --------------------- |
| storm    | The sandstorm behind the car.                          | `storm`, `stormSpeed` |
| distance | Metres from the car back to the storm.                 | `distance`            |
| part     | One piece of the car. A car starts with 4.             | `parts`               |
| tear off | What the storm does to a part when it reaches the car. | `tearOffPart`         |
| reach    | What the storm does when it catches up with the car.   | `stormReachesCar`     |

A car with fewer parts jumps higher and turns worse.

## Choices

| Name       | What it is                                                                                      | Swift name                        |
| ---------- | ----------------------------------------------------------------------------------------------- | --------------------------------- |
| choice     | A place where the player takes one of two ways. A track has one to six.                         | `Choice`, `choices`, `nextChoice` |
| way        | One of the two roads from a choice. They never meet again.                                      | `Way`                             |
| take       | Driving onto a way, and getting what its sign says.                                             | `take`, `taking`                  |
| sign       | The road sign that says what a way is.                                                          | `Signs`                           |
| change     | Anything the car can get: a modifier, a consumable or a loss.                                   | `Change`                          |
| modifier   | A change that lasts the rest of the run. It is only sold in the workshop, never on the road.    | `Kind.modifier`                   |
| consumable | A change that lasts one track. A way can give it, and the workshop sells it. Its level is kept. | `Kind.consumable`                 |
| loss       | A modifier that takes something from the car, and gives something else.                         | `isLoss`                          |
| level      | How strong a change is, from 1 to 3. Taking it again raises it by 1.                            | `level`, `highestLevel`           |
| rarity     | How seldom a change is offered.                                                                 | `Rarity`                          |
| road type  | What the road is like on a way. It has no level and no rarity.                                  | `RoadType`, `roadType`            |

## Weather

One kind at a time. It is steady, and changes only between tracks or with a way whose sign says so.

| Sign    | What it is                     | Effect line                   | Swift name      |
| ------- | ------------------------------ | ----------------------------- | --------------- |
| `CLEAR` | Weather that changes nothing.  | Dry road and a long view      | `Weather.clear` |
| `RAIN`  | The road is slippery.          | The road is slippery          | `Weather.rain`  |
| `DUST`  | Only the nearest road is seen. | Only the nearest road is seen | `Weather.dust`  |
| `HEAT`  | Hot air lifts the car.         | Jumps are longer              | `Weather.heat`  |
| `WINDY` | The wind is much stronger.     | The wind pushes much harder   | `Weather.windy` |

## Modifiers

They last the rest of the run.

| Sign       | What it is                                                                               | Effect line                             | Rarity    | Swift name |
| ---------- | ---------------------------------------------------------------------------------------- | --------------------------------------- | --------- | ---------- |
| `TURBO`    | A stronger engine.                                                                       | Higher top speed                        | Common    | `turbo`    |
| `STEERING` | Better steering.                                                                         | Turns better                            | Common    | `steering` |
| `SPRINGS`  | Springs under the car.                                                                   | Jumps higher                            | Common    | `springs`  |
| `AIRJUMP`  | A jump without a road under it.                                                          | One more jump in the air for each level | Uncommon  | `airjump`  |
| `WINGS`    | Wings that make the car glide.                                                           | Glides while jump is held               | Uncommon  | `wings`    |
| `SPOILER`  | A spoiler that holds the car down in bends.                                              | Bends give more speed, for longer       | Rare      | `spoiler`  |
| `CATAPULT` | The storm throws the car ahead and tears off no part, once on each track for each level. | The storm throws the car ahead          | Legendary | `catapult` |
| `SPLASH`   | Tyres for rain.                                                                          | No sliding in rain, faster from level 2 | Common    | `splash`   |
| `LAMPS`    | Lamps on the car.                                                                        | Shows more of the road in dust          | Common    | `lamps`    |
| `SAIL`     | A sail that catches the wind from the side.                                              | Turns side wind into speed              | Uncommon  | `sail`     |
| `NOMAD`    | A car made for bad weather.                                                              | More speed in all weather except clear  | Rare      | `nomad`    |

### Modifiers that work on others

| Sign      | What it is                            | Effect line                                              | Rarity    | Swift name |
| --------- | ------------------------------------- | -------------------------------------------------------- | --------- | ---------- |
| `PISTON`  | Pushes the car ahead when it lands.   | Each landing is a boost                                  | Common    | `piston`   |
| `HOARDER` | Nuts that are kept make the car fast. | Faster with unspent nuts, up to 30                       | Common    | `hoarder`  |
| `ROCKET`  | A rocket for jumps in the air.        | Each air jump is a boost                                 | Uncommon  | `rocket`   |
| `SCRAP`   | What is left of lost parts.           | Bigger boosts for each lost part                         | Uncommon  | `scrap`    |
| `TOLL`    | A gate that pays.                     | Boosts earn nuts                                         | Uncommon  | `toll`     |
| `MONSOON` | Brings rain along.                    | Rain on every track, and more nuts                       | Uncommon  | `monsoon`  |
| `STREAK`  | Landings in a row.                    | Bigger boosts for landings in a row, and nuts at level 3 | Rare      | `streak`   |
| `DYNAMO`  | Turns boosts against the storm.       | Each boost pushes the storm back                         | Rare      | `dynamo`   |
| `SURFER`  | Rides in front of the storm.          | Faster near the storm                                    | Rare      | `surfer`   |
| `ECHO`    | Repeats boosts.                       | Each boost comes again                                   | Legendary | `echo`     |
| `TWIN`    | Doubles what others are.              | Raises common modifiers, then rarer ones                 | Legendary | `twin`     |

### Modifiers that change how it is played

What the car does for the player earns nothing: a jump or a landing it helped with is no boost, and does not
count in the row.

| Sign      | What it is                                                                                           | Effect line                                 | Rarity    | Swift name |
| --------- | ---------------------------------------------------------------------------------------------------- | ------------------------------------------- | --------- | ---------- |
| `HOPPER`  | Jumps at the edge, 1, 2 or any number of times between two rests.                                    | Jumps by itself when you forget             | Legendary | `hopper`   |
| `HOMING`  | Aims for the next platform in the air.                                                               | Steers to the next platform when you do not | Legendary | `homing`   |
| `FOCUS`   | Time goes slower when it matters.                                                                    | Slows time before jumps and landings        | Rare      | `focus`    |
| `INSIGHT` | A link marks what works together. Level 2 adds the tracks, and level 3 a fourth offer.               | Shows in the workshop what works together   | Rare      | `insight`  |
| `SCOUT`   | Looks ahead. Level 2 adds the metres to the next choice, and level 3 the choices on the next tracks. | Shows how many choices are left             | Uncommon  | `scout`    |

### Losses

| Sign     | What it is                                         | Effect line                            | Rarity   | Swift name |
| -------- | -------------------------------------------------- | -------------------------------------- | -------- | ---------- |
| `PAPER`  | The weight is gone, and the car is light as paper. | Gains speed faster, wind pushes harder | Common   | `paper`    |
| `TRIPOD` | One wheel is gone, and three are left.             | Jumps higher, turns worse              | Uncommon | `tripod`   |

Combinations with a loss:

- `PAPER` and `WINGS`: glides longer.
- `TRIPOD` and `AIRJUMP`: higher jumps in the air.

## Consumables

They last the rest of the track.

| Sign       | What it is                                                         | Effect line                               | Rarity    | Swift name              |
| ---------- | ------------------------------------------------------------------ | ----------------------------------------- | --------- | ----------------------- |
| `CALM`     | The weather and the wind get weaker.                               | Weaker weather and wind, none at level 3  | Common    | `calm`, sign `LULL`     |
| `ESCAPE`   | More distance to the storm.                                        | The storm falls back at once              | Common    | `escape`                |
| `SHIELD`   | One shield for each level. The storm takes a shield before a part. | The storm takes a shield, not a part      | Uncommon  | `shield`, sign `BUMPER` |
| `PARTS`    | Spare parts.                                                       | One more part for each level              | Uncommon  | `parts`                 |
| `CRANE`    | A crane that lifts the car back after a fall.                      | Keeps speed after a fall                  | Rare      | `crane`                 |
| `ANCHOR`   | An anchor on the storm.                                            | Slows the storm, stops it at level 3      | Legendary | `anchor`                |
| `NITRO`    | A bottle of speed.                                                 | One big boost at once                     | Common    | `nitro`                 |
| `FUEL`     | Better fuel.                                                       | Higher top speed for one track            | Common    | `fuel`                  |
| `GLUE`     | Glue on the wheels.                                                | Lands even when it just misses the side   | Common    | `glue`                  |
| `NET`      | A net under the road, once for each level.                         | Throws the car back up after a miss       | Uncommon  | `net`                   |
| `BOUNCE`   | Wheels that bounce.                                                | Jumps higher for one track                | Uncommon  | `bounce`                |
| `TREASURE` | A chest that is opened at the finish.                              | More nuts at the finish                   | Uncommon  | `treasure`              |
| `WAGER`    | A bet on not falling.                                              | Nuts at the finish if the car never falls | Rare      | `wager`                 |

## Road types

| Sign    | What it is                          | Swift name |
| ------- | ----------------------------------- | ---------- |
| `ROAD`  | A road with a little of everything. | `road`     |
| `EASY`  | Wide platforms and short gaps.      | `easy`     |
| `BENDS` | Bend after bend.                    | `bends`    |
| `STEPS` | Steps up, and then a long drop.     | `steps`    |

## Rarities

A sign shows the rarity as bars, not as a word.

| Name      | Bars | Swift name  |
| --------- | ---- | ----------- |
| common    | 1    | `common`    |
| uncommon  | 2    | `uncommon`  |
| rare      | 3    | `rare`      |
| legendary | 4    | `legendary` |

## On the screen

| Name                  | What it is                                                | Swift name              |
| --------------------- | --------------------------------------------------------- | ----------------------- |
| menu                  | The box at the bottom when the player is not driving.     | `Menu`                  |
| dashboard             | The row of numbers at the top.                            | `Dashboard`             |
| Speed                 | Kilometres an hour.                                       | "Speed"                 |
| Turning               | 100% is a whole car without changes.                      | "Turning"               |
| Jump height           | Metres.                                                   | "Jump height"           |
| Parts left            | How many parts the car has.                               | "Parts left"            |
| Distance to the storm | Metres.                                                   | "Distance to the storm" |
| Wind                  | Metres a second, with an arrow the way it pushes.         | "Wind"                  |
| badge                 | A small sign with its level, for each change the car has. | `Badge`                 |
| On the car            | Every change with its name and level, in the menu.        | `owned`                 |

A sign and a badge have the same shape and colours: a modifier is a green square, a consumable a yellow
circle, and a loss a white square with red lines. On the road there are only consumables, and purple
hexagons for a road type or weather.

The menu says "Track 3 finished", "Run over" or "Run finished".

## Sound

What is heard, and when, is the same in every style.

| Name   | What it is                                                                               | Swift name         |
| ------ | ---------------------------------------------------------------------------------------- | ------------------ |
| cue    | What the sound knows about the run.                                                      | `Cue`              |
| style  | The character of the sound. One of the three below.                                      | `Style`            |
| gravel | A worn rally car, with dry drums and struck metal.                                       | `Style.gravel`     |
| toybox | A small car of wood, warm and round.                                                     | `Style.toybox`     |
| pulse  | A lean machine, where the engine is the bass.                                            | `Style.pulse`      |
| ring   | The note of a landing or a boost. It is higher the longer the row and the chain are.     | `ring`, `Cue.rung` |
| chain  | Boosts right after each other.                                                           | `Cue.chain`        |
| clean  | How far a landing was from missing. A poor one has no ring, only stones and loose parts. | `Cue.clean`        |
| heart  | The beat of the storm. It is faster the nearer the storm is.                             | `Mixer.beat`       |

## Keys

| Key          | What it does                      | Swift name               |
| ------------ | --------------------------------- | ------------------------ |
| Left, Right  | Steer                             | `Key.left`, `Key.right`  |
| Space        | Jump. Hold to glide with `WINGS`. | `Key.space`              |
| Up, Down     | Move in the menu                  | `menu.move`              |
| Space, Enter | Choose in the menu                | `menu.chooseSelected`    |
| R            | A new run                         | `Key.r`, `restart()`     |
| T            | Move the clock one hour ahead     | `Key.t`, `hoursAhead`    |
| M            | Sound on or off                   | `Key.m`, `toggleSound()` |

`--sound toybox` or `--sound pulse` on the command line tries another style.

## Words not to use

| Not this                       | Use                                                                  |
| ------------------------------ | -------------------------------------------------------------------- |
| sled, kart, vehicle            | car                                                                  |
| avalanche, sandstorm, tornado  | storm                                                                |
| floor, box, block              | platform                                                             |
| fork, junction, crossing       | choice                                                               |
| route, lane, path              | way for one of the two, road type for what it is like                |
| course, stage, map             | track                                                                |
| level, for a track             | track                                                                |
| game, for all tracks together  | run                                                                  |
| upgrade, perk, item, power-up  | change, or modifier or consumable                                    |
| curse, debuff, penalty         | loss                                                                 |
| tier, rank                     | level for strength, rarity for how seldom                            |
| life, heart, health, damage    | part                                                                 |
| hit, catch, for the storm      | reach                                                                |
| crash, die, death              | fall when the car misses a platform, run over when no parts are left |
| turn, corner, for the road     | bend                                                                 |
| grip, steering, for the number | turning                                                              |
| lead, for the storm            | distance                                                             |
| drift                          | slide                                                                |
| double jump, second jump       | air jump                                                             |
| gale                           | windy for the weather, wind for the push                             |
| fog, haze, for the weather     | dust                                                                 |
| lap, descent, way down         | track                                                                |
| ski, snow, ballast             | wheel, road, weight                                                  |
