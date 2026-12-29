# Upgrades and the run

What a run is made of, exact enough to build from. `LOOK.md` says how things move and read, `STYLE.md` how they look, and both win over this on looks. Metres and seconds, as in `Feel`. Names in `code` are for the code. **[M]** is measured with a copy of the driving code and a test driver that makes mistakes, as described under [What was measured](#what-was-measured). Every other number is a place to start.

## The whole system

She has a bath full of hooks. What she hangs on them changes how she drives, how she drives earns nuts, nuts buy what she hangs up next, and what the mountain takes leaves a hook free.

```
 1. IN THE TRACK                          2. BETWEEN TRACKS
 8 events ──> upgrades wake, grow, break     nuts ──> workshop: 3 offers, 1 repair
    │  └────> nuts ───────────────────────>    │
    │         lost parts ──> free hooks ──>    ├──> 2 ways on: harder pays more
    │  <──── upgrades, parts, the next track ──┘
    │
    │ the same 8 events                      run ends, won or lost
    v                                          v
 4. ACHIEVEMENTS ──> new upgrades ──────> 3. BETWEEN RUNS
    count the events, never the time         things found, contraptions, places
    ^                                          │
    └──────────── a wider pool, never a stronger start ──> 1
```

- **One thing is watched, many things answer.** Eight events and four states are all that upgrades, tricks, nuts, sound and achievements may use. An upgrade that needs a ninth is changed or dropped.
- **Nine hooks.** Four hold the parts the mountain can take. Five are free. A lost part leaves its hook free, so a sled in ruins has fewer lives and room for more. That is one rule, and it makes losing worth something without any upgrade.
- **Tap and hold.** A tap is always the same plain jump. All that is gained, by upgrades and by losses, comes while jump is held. A track asks only for taps.
- **A run** is 8 tracks and 7 workshops, about 10 minutes, and is won at the foot of the bed. After it she is never stronger. There is more to find.

## What changes in the driving

These come before any upgrade, and all of it is in the test of 300 seeds.

| Today                                             | New                                                                                                                                                            | Why                                                                                       |
| ------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| Lost parts and `noSki` make every jump higher     | They count only while jump is held: from 0.12 s after the touch, spread over 0.1 s                                                                             | A worn sled jumped past short floors                                                      |
| `leastSteering` 0.6                               | 0.75                                                                                                                                                           | With 0.6, three lost parts and no ballast failed 29 of 300 tracks, with 0.75 none **[M]** |
| Each track starts with four parts                 | Parts follow the run                                                                                                                                           | Else a loss means nothing                                                                 |
| The hands go 23                                   | By track: 19.5, 21, 22, 22.4, 22.7, 23, 23.2, 23.4. Never above 23.8, since the sled goes 24                                                                   | Harder each time, and a clean drive always gets away                                      |
| A fall nearly always costs a part                 | If the edge she fell from was more than 20 ahead of the hands, they are put 26 behind the place she comes back to. If not, as today                            | A fall becomes a narrow escape. Before, there were 0.1 escapes in a track **[M]**         |
| One track, harder towards the end                 | `hard` goes from `0.65 × level` to `0.35 + 0.65 × level`, and the wind is at most `2 + 1.5 × level`, where `level` is 0 on the first track and 1 on the eighth | The hardest place in a run is as hard as the end of a track today, and never harder       |
| A press in the air does nothing without a feather | It is used in this order: a jump in the air, then a somersault. With neither left, a press less than 0.12 s before landing is a jump from the floor, as today  | One thumb, and nothing to choose from                                                     |

## The eight events and the four states

`Game` gives the events of each step as a list. Upgrades, nuts, sound, snow and achievements read the same list. Growth lasts to the end of the track, and then starts again from nothing.

| Event    | When exactly                                                                                                         | What everybody sees and hears                                                            |
| -------- | -------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| `clean`  | Landed within 2.5 of the hollow along the track, and in the middle half of the floor across                          | The hollow puffs up in one round ring. A note on enamel, a step higher for each in a row |
| `bend`   | One second on end on the inside third of a bend. Once for each bend                                                  | Clean, thin spray, and the washboard joins the music                                     |
| `late`   | Jumped in the last 1.5 before the edge, or after it while that still counts                                          | The hem at the edge flicks up behind her                                                 |
| `long`   | Landed after 0.9 or more in the air. A plain jump takes 0.7, so it needs help or something lost                      | A deeper thud, and the tub sinks to the brass feet                                       |
| `trick`  | **No hands:** steering within 0.1 of still from take-off to a clean landing. Free to all. **Somersault:** see `rail` | Both gloves in the air, then a slap on the lip of the tub                                |
| `escape` | The hands were nearer than 8 and are more than 12 behind again, with no part lost in between                         | A hand pats the snow where she was. She looks back, offended                             |
| `loss`   | A part was taken by the hands, or a part, a ski or the plug at a fork                                                | 0.08 of stillness, the part is folded into the sheet, the hook swings                    |
| `fall`   | Came 10 below the floor                                                                                              | As today                                                                                 |

| State     | What it is                                                                    | Where it is seen                                                                        |
| --------- | ----------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| `row`     | Clean landings in a row. A landing that is not clean, or a fall, sets it to 0 | Left tap lit at 3, right tap at 6, spout at 9. They face the player and go out together |
| `missing` | Lost parts, 1 for `noSki` and 1 for `noBallast`. From 0 to 5                  | The outline                                                                             |
| `lead`    | Metres to the hands                                                           | As in `LOOK.md`                                                                         |
| `wind`    | How hard it blows. Steady                                                     | The bed socks                                                                           |

**The hollow** is where a head would lie: a soft dip in shade, 5 long and half the floor wide, on every floor with a gap before it. Its middle is where a tap 2.5 before the edge at 24 lands. She must jump earlier with more speed, and that is what there is to learn. It is never yellow or indigo, since those mean something else. **Order at a landing:** `clean` and `row` first, then what upgrades answer, then nuts. **When the hands catch her:** `basket`, then `cake`, then a part.

## The upgrades

Nine common, eight uncommon, four rare, two legendary. **Alone** is how many of 100 runs the good test driver wins with this and nothing else, against 13 with nothing **[M]**. Luck moves these by up to 7. It tells how strong something is in simple hands, not how good it is in a run. A dash means the test driver cannot use it.

### Common: small, and nothing to pay for it

| Name                    | Does                                                                                                                                                                                                            | Answers | What is seen                                                                                                                     | SF Symbol                   | Alone |
| ----------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------- | -------------------------------------------------------------------------------------------------------------------------------- | --------------------------- | ----- |
| Floor wax `wax`         | Top speed +0.5, and +0.25 for each `bend`, at most +1.5                                                                                                                                                         | `bend`  | A round tin on the lip. The skis leave a shining stripe that gets wider                                                          | `sparkles`                  | 41    |
| Soap `soap`             | Extra speed goes away at 2.25 instead of 4.5 a second, so it lasts past one more jump                                                                                                                           | `bend`  | A coral bar on a rope between the skis. One line of cream foam along the lip while the extra speed lasts                         | `bubbles.and.sparkles.fill` | 18    |
| Washboards `washboards` | A landing is helped in from 0.6 beside the floor instead of 0.3. Hitting the front of a floor keeps 18 instead of 8                                                                                             | Landing | One washboard flat along each ski. The tracks in the snow are twice as wide and ribbed                                           | `arrow.left.and.right`      | 27    |
| Bath mat `mat`          | The hollow counts 3.5 each way instead of 2.5                                                                                                                                                                   | `clean` | **Scene:** the mountain has put a turquoise and cream striped mat with a fringe in every hollow                                  | `target`                    | 13    |
| Slippers `slippers`     | A jump counts until 0.16 after the edge instead of 0.08. `late` gives +2 extra speed                                                                                                                            | `late`  | Two pink slippers stick out in front. The toes curl round the edge and flick                                                     | `shoe.2.fill`               | 24    |
| Kindling `kindling`     | Top speed +0.25 for each in the `row`, at most +2.5. A landing that is not clean puts it out                                                                                                                    | `row`   | The door of the boiler goes from dark to yellow, and the hat on the pipe lifts higher. Out: one violet puff                      | `flame.fill`                | 34    |
| Grab rail `rail`        | A press in the air turns the tub once around in 0.5. Landed: a `trick`, and +2 extra speed. More than 40 degrees from upright: the speed falls to 16. A turn begun less than 0.12 before landing does not count | `trick` | A brass rail over the lip. She holds on with one glove, and the towel, the chain and one thick tongue of water go round with her | `arrow.counterclockwise`    | –     |
| Shaving mirror `mirror` | Top speed +3 while `lead` is under 12                                                                                                                                                                           | `lead`  | A round mirror on a folding arm, full of one huge hand. It swings out by itself at 12                                            | `mirror.side.left`          | 19    |
| Carpet beater `beater`  | A `long` landing sets the hands 3 back                                                                                                                                                                          | `long`  | **Scene:** all trees within 40 drop their nightcaps at once and stand up straight. The beater slaps the back of the tub          | `tree.fill`                 | –     |

### Uncommon: stronger, with a condition or a price

| Name                    | Does                                                                                                  | Price                                                                                              | What is seen                                                                                                                          | SF Symbol                | Alone |
| ----------------------- | ----------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- | ------------------------ | ----- |
| Pillow `feather`        | One more jump in the air, 12 upwards, or 15 without a ski                                             | None. It must be timed                                                                             | A pillow under her. It bursts into 12 large feathers and is whole again at the next landing                                           | `chevron.up.2`           | –     |
| Shower curtain `sail`   | Hold on the way down to float: 0.6 of the gravity, 0.4 without ballast                                | None. It is easy to float past the hollow                                                          | The curtain opens on its rail                                                                                                         | `sailboat.fill`          | –     |
| One ski lost `noSki`    | A held jump is 2 stronger. Counts as `missing`                                                        | Steers at 0.75, the least there is                                                                 | One claw foot runs with its toes. Only at a fork                                                                                      | `figure.skiing.downhill` | 17    |
| Plug pulled `noBallast` | Speed comes back twice as fast. Counts as `missing`                                                   | The wind pushes twice as hard, at most 5                                                           | No water, no steam, the taps rattle. Only at a fork                                                                                   | `drop.fill`              | 28    |
| Cowbell `cowbell`       | Every landing fills the next gap with 3 of snow. No gap gets under 4                                  | The hands go 0.3 faster                                                                            | **Scene:** snow slides off both sides into the gap and is patted flat before the edge is 0.8 s away. A brass bell under the tub       | `bell.fill`              | 23    |
| Ironing board `board`   | Extra speed in a bend comes twice as fast, and to +7 instead of +5. A lost ski no longer steers worse | Slides on half as far again after the thumb is lifted: `grip` 8                                    | The tub stands on a board with a burnt mark from an iron. In bends it cuts one deep, clean line. With a lost ski: one end is sawn off | `surfboard.fill`         | 27    |
| Musical box `lullaby`   | The hands go 1.5 slower: she sings the mountain to sleep instead                                      | A `long` landing or a `fall` wakes it. Then it goes 1.5 faster than usual for 3 s                  | **Scene:** the trees sway in step and the hands feel their way, half shut. Awake: they snap open. The lid of the box claps            | `music.note`             | 22    |
| Bed spring `spring`     | What answers a landing answers twice: `row` counts 2, `kindling`, `cowbell` 6, `beater` 6             | None, and nothing at all by itself. Offered only to someone with `kindling`, `cowbell` or `beater` | A fat spring under the tub. Every landing is a thud and a smaller one 0.1 later, with two rings of snow                               | `repeat`                 | 13    |

### Rare: simply wonderful

| Name                    | Does                                                                                                                                                                 | What is seen                                                                                                                        | SF Symbol             | Alone |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- | --------------------- | ----- |
| Weathercock `vane`      | The wind always blows from behind. It pushes the tub forwards in the air, as hard as it would have pushed sideways                                                   | **Scene:** every bed sock, nightcap and snowflake points straight down the mountain from the first second. A brass cock on the pipe | `location.north.fill` | 97    |
| Slice of cake `cake`    | Once in each track, when the hands catch her, they take the cake. No part is lost, one lost part is put back on if a hook is free, and they are 60 behind            | A slice with a cherry on a plate on the lip. A hand takes it with two fingers, gives the tub a push and forgets her for a while     | `birthday.cake.fill`  | 75    |
| Mending basket `basket` | When the hands catch her, they mend the price of one of her upgrades instead of taking a part. It is gone for the rest of the run. Offered only with a price to mend | A hand puts a patch with cream stitches on the thing that was mended, and pats it                                                   | `basket.fill`         | 13    |
| Empty tub `empty`       | One more jump in the air for each `missing`, 12 upwards. At most five, each with a press of its own. Offered only when something is missing                          | The lighter she is, the more the tub bobs. Every jump leaves a round hollow in the air that shrinks                                 | `bathtub`             | –     |

### Legendary: a rule is gone, and the mountain is another

| Name                     | The rule                     | Does                                                                                                                                       | What is seen                                                                                                                                                                                               | SF Symbol        | Alone |
| ------------------------ | ---------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------- | ----- |
| Hole in the sheet `hole` | A fall sends her back        | Whoever falls into a gap comes out of the sky: 12 above the floor that was missed, 8 before it, at 16. `row` is lost, nothing else         | **Scene:** the bottom of every gap is sky, lit by the true sun, with slow clouds and a hem around it. The camera cuts to above, and does not fly there                                                     | `cloud.sun.fill` | 99    |
| Eiderdown `float`        | Things weigh what they weigh | While jump is held, from 0.12 after the touch, everything weighs half. A held jump is about twice as long, and whole floors can be skipped | **Scene:** the mountain shakes its quilt. Huts, trees and pillows hover and turn slowly over their places, with roots and cellar stairs under them. Floors never move. With Reduce Motion they do not turn | `balloon.fill`   | –     |

**What the basket mends** is the whole column Price, one row at a time. A mended loss still counts as `missing` and keeps its gain. **No upgrade is always right.** Wax wants bends, kindling clean landings, washboards narrow floors, the mirror hands that are near, the musical box hands that are far, the beater long jumps and the musical box short ones. The way on is chosen after the workshop, so what is bought and where it is used can be made to fit.

## Combinations

None has a rule of its own. They follow from the tables, and a player finds them because the parts touch the same thing on the screen. Good is the good test driver, some the middling one, runs won of 100 with only these **[M]**.

| Together                                                       | Why it runs away                                                                                                       | Levels                 | Good | Some |
| -------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- | ---------------------- | ---- | ---- |
| **The stove:** kindling, mat, washboards                       | The mat keeps the row alive, the row keeps the fire alive, the washboards save the landing that would have put it out  | Common only            | 57   | 1    |
| **Never slows down:** soap, board, wax                         | +7 in each bend, fading half as fast, on a top speed that every bend lifts. With slippers instead of wax: 63 and 2     | Common, uncommon       | 72   | 7    |
| **Bridge builder:** cowbell, spring, washboards                | Every gap is down to 4 or 5, so only the sides are left to miss                                                        | Common, uncommon       | 54   | 2    |
| **Beating the quilt:** sail, plug pulled, beater               | A held jump with the curtain takes 0.94 without ballast. Every landing is `long`, and the hands lose 3 each time       | Common, uncommon       | –    | –    |
| **Tailwind:** weathercock, plug pulled                         | The price of the plug, twice the wind, now pushes the right way. With the curtain she flies over floors                | Rare and a loss        | 100  | 93   |
| **All is forgiven:** basket, cowbell, musical box, plug pulled | Three prices are three lives, and after them there is nothing bad left. She starts to pick the worst things on purpose | Rare, uncommon, loss   | 96   | 25   |
| **Teatime:** cake, mirror, musical box                         | Being caught once a track is a repair, so she stays close, where the mirror is fast                                    | Rare, common, uncommon | 91   | 11   |
| **The empty tub:** empty, both losses, two parts taken         | Four jumps in the air and seven free hooks. Add the grab rail and turn all the way                                     | Rare, losses           | –    | –    |
| **Falling on purpose:** hole, sail, rail                       | Twelve metres up, with a curtain, is time for two or three somersaults and a look at where to land                     | Legendary, two others  | –    | –    |

In the workshop, what she owns and an offer that answers the same event **lean towards each other**. That is the only hint.

## The run

1. **Track 1** has the easiest floors and hands at 19.5. The fork comes after a third, as today.
2. **After each of the first seven:** nuts are counted, the workshop, two ways on. The run is saved at the finish, after each purchase and after the way is chosen.
3. **Track 8** ends between the brass posts at the foot of the bed. She turns round, takes hold of the hem and tucks the mountain in. The hands let go one by one, and the lamp goes out. That is the end.
4. **Up a little longer:** after a win the player may drive on. Every track is as hard as the eighth, the hands go 0.1 faster each time up to 23.8, and the win is already counted. It is there for builds that run wild.
5. **Lost** when the last part is taken. She is tucked in, the lamp goes out, and what was found is hung up. A new run is one tap away.

Leaving in the middle of a track starts that track again from its start, the same track with the same sled.

### The fork, once in each track

**One way gives and one way takes and pays.** Both are equally hard to drive. The button and the patch in `STYLE.md` carry the symbol.

- **Gives:** half the time an upgrade, 3 of 4 common and the rest uncommon. A quarter of the time a part back. A quarter of the time 6 nuts. With no part missing or no free hook, the part is 6 nuts too.
- **Takes, and pays 8 nuts:** `noSki` or `noBallast`. When both are gone, one part, but never the last one. When she has only one part left, both ways give. On track 8 nothing is given as nuts.
- **With no free hook** what was given waits in the workshop, on the shelf, and costs nothing. Something must go first, or it is left behind.

### The workshop

| What            | How                                                                                                                                                                                          |
| --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Three offers    | Each one: 70% common, 24% uncommon, 5.5% rare, 0.5% legendary. If a level has nothing left, the next lower one. Never what is owned, never a loss, never what would do nothing for this sled |
| Prices          | 6, 10, 16, 24 nuts                                                                                                                                                                           |
| One repair      | 8 nuts for one lost part, on a free hook                                                                                                                                                     |
| New offers      | 2 nuts, and 1 more each time in the same workshop                                                                                                                                            |
| Taking down     | What hangs on a hook can be sold for half, rounded down. Losses are not sold                                                                                                                 |
| What is written | The symbol, the name and one sentence of at most nine words. Here there is time to read, and in the track never                                                                              |
| First run       | The first workshop has `kindling`, `soap` and `washboards`: one for each of the first three things there are to learn                                                                        |

Of 100 runs, 50 to 64 are offered a rare one and about 10 a legendary **[M]**. A certain rare one comes in about 25, a certain legendary in 5, before any new offers are bought.

### Two ways on

Two signs, each with what the next track is like and what it pays when it is done. Half the time one of them is Quiet. Else they are two different others, with two different payments. Before track 8 there is no choice, since there is no workshop after it to use the payment in.

| Way    | The next track                                            | SF Symbol                                           | Good with               |
| ------ | --------------------------------------------------------- | --------------------------------------------------- | ----------------------- |
| Quiet  | As usual                                                  | `bed.double.fill`                                   | A sled on its last part |
| Narrow | Half the stretches are narrow floors, from the start      | `arrow.right.and.line.vertical.and.arrow.left`      | Washboards, bath mat    |
| Stairs | Half the stretches climb                                  | `stairs`                                            | Pillow, curtain, beater |
| Bends  | Every long floor bends                                    | `point.topleft.down.to.point.bottomright.curvepath` | Wax, soap, board        |
| Windy  | The wind is as hard as it gets on this level, all the way | `wind`                                              | Weathercock, no hands   |

**Payments:** 8 nuts, one part back, or a better shelf: one of the next three offers is uncommon or better. A part back that has no hook is 8 nuts. All five ways can be finished at every level with nothing owned **[M]**.

## What earns nuts

The only place this is decided. `Pay` in the code is this table and nothing else.

| For                          | Nuts | At most in a track |
| ---------------------------- | ---- | ------------------ |
| Finishing a track            | 4    | 4                  |
| Every third `clean` in a row | 1    |                    |
| `bend`                       | 1    |                    |
| `trick`                      | 1    | 5                  |
| `escape`                     | 2    | 6                  |
| No `fall` in the whole track | 3    | 3                  |
| The way that takes           | 8    | 8                  |

That gives about 10 a track to a new player, 16 to a middling and 18 to a good one, without tricks **[M]**: one common thing and some of a repair, or an uncommon one every other track. Nuts never grow by being saved, and they end with the run.

**What they look like:** a wing nut, round with two rounded ears, like a bow. They hold a homemade bath together. Never a hexagon, a bolt, a thread or a glow. They never lie in the track or fly to her: one jumps up out of the soap dish on the lip when it is earned, and the dish is fuller at the finish.

## Between runs

Nothing kept makes a run easier. A new player with luck and an old one with habits win with the same rules.

- **Things found.** 14 of the 23 are in the pool from the first run: all common but the beater, then `feather`, `sail`, `noSki`, `noBallast`, `cowbell` and `cake`.
- **Every run gives one, won or lost,** until these are out: `beater`, `lullaby`, `board`, `spring`, in that order. Four runs, and nothing to count.
- **Five wait for achievements:** `vane`, `basket`, `empty`, `hole`, `float`.
- **The washing line** on the start screen shows all 23. What is not found hangs there as an outline, with the achievement that gives it.
- **Four contraptions.** The **bath**: four parts, five free hooks. The **hip bath**, found by reaching track 5: two parts and no more, so seven free hooks, and the other two are not `missing`. The **wreck**, found by losing both the ski and the plug in one run: starts without them, with 10 nuts. The **pram**, found by winning: starts with one uncommon thing, and has two offers in each workshop.
- **Places.** Two more can take the seat of one of the three in a track, and change what is seen and not how it is driven: **Under the Bed**, dusk violet with lost slippers as large as huts, after the first win, and **The Linen Cupboard**, towers of folded colour, after a win with another contraption.
- **One more blanket,** for those who win. Chosen before a run, each one on top of those before it: 1 the hands go 0.2 faster, 2 a repair costs 12, 3 two offers instead of three, 4 the hands start 20 behind, 5 the wind is as hard as it gets on every track. They give a stitched mark for each contraption, and nothing else.

## Hooks for achievements

Another agent makes them last. They may count the eight events and read the four states, and: the track number, the nuts, what is owned, how the run ended, the contraption and the blankets. Never days in a row, hours played or money. They are decided on the phone, so everything can be found without Game Center, which only shows them. Each of the five must be possible in one track or one run.

- For someone who struggles: `hole`, fall three times in one track and finish it. `empty`, finish a track with one part left.
- For someone who tries things: `basket`, own three things with a price.
- For someone precise: `vane`, five no hands in one track with wind above 2. `float`, three `long` landings in a row that are also `clean`.

For lists between friends: longest `row`, most nuts earned in a run, tracks driven after a win, fastest run. A row and a track are both short enough for a challenge.

## What was measured

Whole runs of 8 tracks with a test driver that aims for the hollow and the inside, and misses like a person: 0.07, 0.045 and 0.025 s in time and 0.9, 0.6 and 0.35 across for new, some and good, more in wind, and a slip in 4 of 100 jumps. **What people really do is not known**, so compare the numbers with each other and not with players.

With nothing bought, new, some and good reach track 2.1, 3.7 and 6.4, and good wins 10 of 100 runs. Buying at random they reach 3.2, 6.2 and 7.8, and win 3, 26 and 81 of 100. 600 runs of each.

A driver without mistakes finishes all of 300 seeds, on five ways at three levels, with the hands at 23.8, without a fall or a lost part: with nothing, with three parts and both losses gone, and with three sets of upgrades. All with taps only.

Not measured: `rail`, `feather`, `sail`, `empty`, `float` and the longer edge of the slippers, held jumps, tricks, selling, ways on in a whole run, contraptions, blankets, and whether any of it is fun.

**Tests that must stay green:** each upgrade alone, and each combination above, over 300 seeds with taps only. A tap is as long with everything as with nothing. An offer is never owned, a loss or useless. The same run seed gives the same offers.

## Left out

- **Geese, a kettle that puffs, a rubber duck.** The hollow shows everybody where to land, `STYLE.md` bans the duck, and kindling does what it did.
- **Loose screws, a flea market.** Free hooks and the way that takes already pay for losing.
- **Night lantern, full moon, egg timer.** The light comes from the real sun, and a jump lasts one beat of the music. Half pace breaks that.
- **Mountain goat.** Walls to jump from are rare on these tracks. The washboards take the front of a floor.
- **The avalanche goes first, tables turned.** Both need the hands seen from behind, and another danger. She turns the tables once, at the end.
- **Full bath, snowball, her sister, grandfather clock.** Good, and large. The clock is first in line for a third legendary.
- **Interest on nuts, a prestige level, daily runs, a mission list.** Chores.

## Choices made on the owner's behalf

1. Nine hooks shared by parts and upgrades. This is the largest one. What nuts reward, and all prices, are the next.
2. A run is 8 tracks, won at the foot of the bed, and she tucks the mountain in.
3. Gains only while jump is held. No hands is free to all, the somersault is not, so that a slip of the thumb costs nobody a landing.
4. A fall costs distance first and a part only when the hands were already near.
5. One way in the fork always takes, and always pays.
6. Mountain goat and night lantern are out, though they were shown as examples. Avalanche friend became the cake, and the umbrella the shower curtain.
7. Four things come from simply playing and five from achievements. No strength is ever kept.
8. Nuts are brass wing nuts. `STYLE.md` keeps brass for other things, so its owner must agree, and the symbol must be drawn.
9. The weathercock is rare although the idea was uncommon: it won 90 of 100 runs alone even with faster hands.

## Sources

Read as search summaries. The pages were not opened, so none is quoted. Odds of 70, 25 and 5 for ordinary offers in Balatro, and new offers that cost one more each time, are from [an analysis by a player](https://saschb2b.github.io/game-mechanics/games/balatro/shop-economy), not from its maker. He has said that nearly all balance is [changing one number](https://rogueliker.com/balatro-interview/). So each upgrade here has one or two. Keeping variety and not strength is how the same analyst [describes Slay the Spire](https://saschb2b.github.io/game-mechanics/concepts/meta-as-variety-not-power), and why the last things there should not take 50 hours. That a path is [risk against reward](https://www.gamedeveloper.com/disciplines/road-to-the-igf-mega-crit-games-i-slay-the-spire-i-) is from its makers. Few things that each touch several rules give more than many with one use: [on orthogonal items](https://gamedeveloper.com/design/roguelike-item-orthogonality).
