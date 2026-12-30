# Platforms and the seed

The owner has said yes to all eight, built after the new upgrades. Nothing is in the game yet. The prototype is on the branch `klippe/platforms`, which is not pushed.
Pictures: `board-platforms.png` (eight rhythms) and `board-track.png` (one seed, today and with rhythms), and
`board-theme.png` (how the choice of track shows it).

The owner has also decided: the same mix from track 1, the theme of a track is a surprise (no sign, and the camera as today), and the stretches without
jumps are shortened later, as a change of its own.

## What is there

The seed draws, in this order: wind, weather, the first platform (80 m), how many ways to choose (1 to 5), a
character for the track, and then for each stretch a choice and a number of jumps. Each jump is drawn alone.

| Property       | How it is drawn                                                | Range seen, 5 to 95 % |
| -------------- | -------------------------------------------------------------- | --------------------- |
| Gap            | How far a jump reaches, less 9 m (easy) to 1.9 m (hard)        | 7 to 15 m             |
| Length         | 24 m, less 10 m when hard, ±2, and never too short for the car | 14.5 to 30 m          |
| Width          | 6 m, less 3 m when hard. `NARROW` is 2.5 m                     | 2.5 to 7 m            |
| Height         | -1 to 0.8 m, or steps of 1.2 m                                 | -2 to 1.2 m           |
| Side           | ±2 m, or from side to side. At most 3.5 m                      | 0.2 to 3.5 m          |
| Slope and bend | Only on `SLOPE`, on long rests and at choices                  |                       |
| Nuts and ×     | 25 % of gaps have a nut. 6 % of platforms have ×               |                       |

- Track number and hard ways change gap, length and width, all by the same number.
- The place changes wind, weather and looks. **It does not change the platforms.**
- The track's character changes how often there are steps, zigzag and bends, and how many jumps are in a stretch.

## What is dull

800 tracks, 100 of each number.

- **There is one beat.** 84 % of the jumps come 1.0 to 1.5 seconds after the last, and none under 0.95.
  In 93 % the next beat is within 0.15 s of the one before.
- **It does not change through the run.** Gaps grow and platforms shrink, and they cancel out: a jump every
  1.3 s on track 1 and every 1.2 s on track 8.
- **No platform knows about the one before.** There is no burst, no run-up and nothing that comes back.
- **61 % of the metres have no jumps.** They are rests, the way up to a choice, and the end.

## The proposal: phrases

The road is put together from phrases, each two to six platforms that belong together.

| Phrase     | What it is                                       | What it does                                            |
| ---------- | ------------------------------------------------ | ------------------------------------------------------- |
| HOPS       | 3 to 6 short ones, then a normal one             | A jump every 0.9 s. Most boosts for PISTON              |
| LONG SHORT | 34 m, short, 34 m, short                         | Rest and then react                                     |
| LEAP       | 42 m run-up, 2.4 m down, a wide landing          | Longest in the air. WINGS takes away two of three falls |
| WEAVE      | Side to side                                     | Work for the thumb. STEERING helps most here            |
| CLIMB      | Three steps up, then far down                    | Short jumps, and then a long one                        |
| DROPS      | Three steps down, leaning to one side            | Easy to fly too far                                     |
| TAPER      | Each narrower than the last                      | The aim must be better each time                        |
| ISLANDS    | Two small ones with nuts, beside a long safe one | A small choice without a sign. A quarter more nuts      |

The phrases have names only in the code. The player sees none of them.

### How the seed makes them

1. A track gets a **theme** and an **answer**. The place loads the dice: canyon LEAP and LONG SHORT, desert LEAP
   and DROPS, forest WEAVE and TAPER, peaks CLIMB and DROPS, sea HOPS and ISLANDS, roofs HOPS and CLIMB.
2. The theme opens the track. When it returns it is longer and the other way around. It returned on 52 % of the
   tracks; the others are too short. A track has 4.7 phrases on average.
3. Never the same phrase twice in a row, and never two of the most tense in a row.
4. Each stretch has as many metres as today, so no track gets longer.
5. **The guard.** A short platform is never shorter than this car needs at its fastest, and no gap is so short that a
   car gets over it without a jump. Only lengths look at the car. The order comes from the seed alone.

## Numbers

Simulated players, 400 whole runs each, the same seeds. ± is the 95 % interval. Without `UNLIMITED`, `RAMP` and
`HIGHWAY` in both, since they go.

|                                 | Today | Phrases | Difference      |
| ------------------------------- | ----- | ------- | --------------- |
| Good: runs won                  | 98 %  | 98 %    | 0 ±2            |
| Middling: runs won              | 80 %  | 81 %    | +1 ±5           |
| New: runs won                   | 2 %   | 2 %     | 0 ±2            |
| New: tracks finished            | 2.59  | 2.23    | **-0.36 ±0.26** |
| Falls per 100 jumps, new        | 7.5   | 8.0     |                 |
| Same, middling                  | 2.17  | 2.14    |                 |
| Same, good                      | 0.43  | 0.42    |                 |
| Seconds per track, middling     | 72.7  | 72.4    |                 |
| Nuts earned per track, middling | 14.6  | 14.9    |                 |
| Boosts per track, middling      | 6.3   | 6.3     |                 |

**The cost is for new players.** They get a little less far, and that is more than chance. Falls per 100 jumps for them:

| HOPS | LONG SHORT | LEAP | WEAVE | TAPER | CLIMB | DROPS | Small islands | `NARROW` |
| ---- | ---------- | ---- | ----- | ----- | ----- | ----- | ------------- | -------- |
| 5.1  | 5.7        | 6.5  | 6.6   | 7.2   | 7.8   | 8.9   | 12.6          | 23.1     |

LEAP and DROPS are lower than in the first version. LEAP went from 8.6 to 6.5 falls and DROPS from 9.6 to 8.9. For the
whole run the change is within chance (-0.45 before, -0.36 now).

Variation, 800 tracks:

|                                     | Today | Phrases |
| ----------------------------------- | ----- | ------- |
| Jumps 1.0 to 1.5 s after the last   | 84 %  | 54 %    |
| Under 0.95 s                        | 0 %   | 16 %    |
| Next beat almost like the last      | 93 %  | 64 %    |
| Kinds of four jumps in a row        | 15    | 65      |
| Pairs of tracks that are much alike | 14 %  | 3 %     |
| Metres per track                    | 1684  | 1671    |
| Metres without jumps                | 61 %  | 61 %    |

The typical difference between two tracks grew only from 0.70 to 0.75 (0 to 1). What is new is inside a track.

### Which car likes which road

Middling players on roads with one phrase only, 150 runs in each cell, so ±7 to 8 points on runs won. Measured on an
earlier version, before LEAP and DROPS got lower.

| Road    | No extra | +WINGS 3 | +STEERING 3 | +PISTON 3, STREAK 3 | Boosts with PISTON |
| ------- | -------- | -------- | ----------- | ------------------- | ------------------ |
| HOPS    | 66 %     | 78 %     | 85 %        | 73 %                | 45                 |
| LEAP    | 74 %     | 89 %     | 95 %        | 73 %                | 32                 |
| TAPER   | 65 %     | 81 %     | 90 %        | 73 %                | 41                 |
| WEAVE   | 61 %     | 66 %     | 90 %        | 60 %                | 41                 |
| ISLANDS | 67 %     | 79 %     | 85 %        | 74 %                | 41                 |
| CLIMB   | 69 %     | 71 %     | 87 %        | 68 %                | 41                 |

- PISTON gets 40 % more boosts on HOPS than on LEAP. Clear.
- WINGS gains about 15 points on LEAP and TAPER, and little on CLIMB and WEAVE. Likely, not certain.
- STEERING helps on all.
- Islands gave 19 nuts a track, the others 14 to 16. The small ones cost a middling player about twice as many falls.
- On the normal mix, with eight cars and 200 runs each, no car got clearly worse in runs won. SPOILER got better
  (+16 ±8), which has not been explained.

SPLASH was not measured, since it is not in this branch.

### Is all reachable?

- 0 falls in 72 pairs of phrase and car, 48 seeds each, for both a perfect player and the one that drives the previews.
- All 165 tests pass in one run, with phrases and without.
- When a way makes the car faster, the road after it is now fitted to the new speed. Without that, `UNLIMITED` or a
  raised level could carry a car past a short platform.

**The fault on the sea is found and fixed.** The water is 7 m under the lowest road near the car, and 10 m under the last
road counts as a fall. Where the road ahead is 3 m or more lower, the car bounced and fell in the same step. It is a fault in
the game of today too, though rare: it needs a long way down, such as on `BUMPS`. A new test, `aBounceIsNoFallWhereTheRoadGoesDown`,
fails without the fix and passes with it. The two older sea tests no longer catch it, since DROPS is lower now.

The three tests that were changed:

| Test                                         | Before                                                  | Now                                                                         |
| -------------------------------------------- | ------------------------------------------------------- | --------------------------------------------------------------------------- |
| `everyTrackCanBeFinishedWithTheBestTogether` | Three strong cars and a plain one, last track, one part | The same. With phrases, the track is told what the car can do, as in a run. |
| `aRaisedCarStillFinishes`                    | A car that gets a level on the way, all to the finish   | The same. With phrases, the track is told what the car can do.              |
| `aFastCarBouncesOnceOnTheSea`                | A fast car off the edge bounces once, and does not fall | Put back exactly as it was.                                                 |

The helper of the first is used by the other tests that finish a track, so they are told too. Without phrases nothing changed.

## Can it be read in time?

From still pictures, at 24 m/s:

- HOPS, LONG SHORT, WEAVE, CLIMB, TAPER and DROPS show the next two or three platforms before the jump.
- ISLANDS show both ways from the platform before, about 0.8 s ahead.
- LEAP shows its landing from the start of the run-up, 1.6 s before the edge. Seen by day, at night, in a blizzard, at night
  in rain, and in the fog of the peaks. In a storm of dust it is faint at first and clear about 0.7 s before the edge.

## What the choice of track shows

The first stretch is the theme, and the picture shows the first stretch. `board-theme.png` has it in the size of a phone.

**It is not enough.** Only LEAP can be told from the others, by its long run-up. HOPS can, barely, by its small squares.
WEAVE, TAPER, CLIMB and DROPS look alike. A steeper camera shows more platforms, but does not tell them apart: 1.5 m to the
side is a few points on a phone. It also loses the sky and the shape of the place, and the darkening under the words
hides the road at night. **Keep the camera of today**, and let the theme be something that is noticed on the road.

## What it touches

- New: `Phrase.swift`, about 210 lines, with the grammar and each phrase.
- `Track.init` writes phrases where it now draws one jump at a time. The old draws are still made, so the choices and
  offers of a seed stay the same.
- `Track.Reach` must know how fast and how far the car goes. The new upgrades change that, so it must be read from them.
- `Game` has no checkpoint beside islands, and `Pilot` keeps off them.
- The branches `system`, `wide` and `weather` also change `Track.swift`. Phrases should come after them.
- **Codes:** the same code gives the same run within one version. A new road gives old codes another run, once.
- With × that multiplies all, a fall costs more, and HOPS with PISTON pays more. That must be measured again there.

## More to do later

- **The 61 % without jumps** is the largest dull thing left. A shorter way up to the choice, or a phrase after it,
  would do more than an extra phrase.
- One platform that gets narrower along its own length. It needs a new shape.
- A hard way that is the track's theme, only harder.

## Ideas that break something settled, or need a new rule

- A drop where landing fast gives a boost: a new rule for the driving.
- Gaps that grow with the speed of the car: the same code would then not give the same road.
- A name for each phrase on the screen: it would say what fits the car.
- Longer tracks, so that the theme always returns: short runs matter more.

## What was not checked

Whether it is fun, and whether a person reads the road at speed: a simulated player sees numbers and is never
surprised. Also real phones, driving with one thumb, sound, and all of it together with the new upgrades.
