# Play test

3000 whole runs by simulated players with the thumb control. **It compares one place in the game with another.** What
people do is not measured, so no number says how it goes for anybody.

| Level    | Falls per 100 jumps | Tracks | Runs won        | Real time, median | A fall in the first 20 s | Nuts a track | Nuts left, median |
| -------- | ------------------- | ------ | --------------- | ----------------- | ------------------------ | ------------ | ----------------- |
| New      | 11.1 (10.8 to 11.4) | 0.9    | 0 % (0 to 0.4)  | 97 s              | 53 % of runs             | 9.1          | 0                 |
| Middling | 3.6 (3.5 to 3.7)    | 5.7    | 32 % (30 to 35) | 480 s             | 16 %                     | 11.2         | 15                |
| Good     | 0.6 (0.6 to 0.6)    | 7.9    | 97 % (96 to 98) | 549 s             | 5 %                      | 12.7         | 53                |

Brackets and ± are 95 %. Jumps: 46 926, 200 803 and 252 332. A jump is each try to get to the next platform.

## Why they fall

Each fall was done again from just before the jump with a perfect flick, a perfect aim, or no wind. What alone would have
saved it is the cause. Falls per 100 jumps:

| Cause                                     | New  | Middling | Good |
| ----------------------------------------- | ---- | -------- | ---- |
| Flick too late                            | 4.11 | 0.83     | 0.11 |
| Flick not recognised (put in, not found)  | 2.68 | 0.96     | 0.27 |
| Missed the side, aim or wind alone enough | 1.55 | 0.63     | 0.02 |
| Landed, then slid off the side            | 1.33 | 0.60     | 0.06 |
| Missed the side, wind                     | 0.49 | 0.14     | 0.02 |
| Missed the side, own aim                  | 0.40 | 0.38     | 0.08 |
| `HARD` that the car cannot reach          | 0.41 | 0        | 0    |
| Too short, or flew past                   | 0.12 | 0.06     | 0.03 |

- **New, tracks 1 to 3:** the late flick, on every track. Then the choice of a way: 16.0 falls per 100 jumps against 9.8
  elsewhere, and 17 % of the falls. With the kindest players that difference is gone.
- **Middling:** narrow platforms in wind, and sliding off after a landing. A jump to a 2.5 m platform fails 7.2 times of
  100 in weak wind (under 2), 12.3 in medium and 29.5 (27 to 32) in strong (from 4, 1894 jumps). On platforms wider than 5.5 m it hardly matters.
- **Good:** nothing in particular. Nearly half of the falls are the flicks put in as not recognised.

## Where it gets harder

Odds of a fall, all else equal (logistic regression). 1 is no difference, and **bold** is outside the 95 %.

| Situation                      | New                     | Middling                | Good                    |
| ------------------------------ | ----------------------- | ----------------------- | ----------------------- |
| Each track further on          | **1.14** (1.10 to 1.19) | **1.11** (1.10 to 1.13) | **1.07** (1.04 to 1.09) |
| `NARROW`, against a plain road | **3.5** (2.9 to 4.3)    | **2.5** (2.3 to 2.8)    | **2.3** (1.8 to 3.1)    |
| `EASY`                         | **0.69** (0.61 to 0.78) | **0.38** (0.34 to 0.43) | **0.53** (0.42 to 0.66) |
| `WINDY` weather                | **1.42** (1.27 to 1.58) | **1.53** (1.42 to 1.65) | 1.18 (1.00 to 1.39)     |
| `PEAKS`, against `CANYON`      | 1.08 (0.95 to 1.23)     | **1.24** (1.14 to 1.34) | 0.95 (0.78 to 1.16)     |
| Choice of a way                | **2.0** (1.8 to 2.1)    | **0.79** (0.72 to 0.87) | **0.70** (0.56 to 0.88) |
| Rain, or snow                  | 1.01 (0.93 to 1.09)     | 0.97 (0.91 to 1.04)     | 1.03 (0.90 to 1.18)     |

There is no single jump from one track to the next: middling goes evenly from 2.7 to 5.1 per 100, good from 0.5 to 0.7.
The highest places for middling are `BLIZZARD` 7.3 (6.2 to 8.5, 2891 jumps) and `DUSTSTORM` 5.8 (4.7 to 6.9, 2650). That dust is
harder was put in, so it says nothing about dust.

## Unfair, too easy and traps

- **No jump is impossible.** A player without mistakes made 242 112 jumps in 1000 runs outside `HARD` and `ESCAPE`, and fell 0 times.
  In 26 of 13 907 falls, all slid off, no better jump was found, so the mistake came earlier.
- **A trap:** a new player who takes a `HARD` that is too high or far fell in 254 of 307 tries. A new car cannot reach
  it. Run seeds 4 and 59, first track. Seed 59 falls there twice.
- **Sliding off feels unfair:** the car lands, and then goes on to where the thumb points beside the platform. Run seeds
  10 (z 274), 27 (z 1808) and 31 (z 184), first track, new.
- **Rules not known yet cost nothing measurable:** no fall was saved only by knowing the rule.
- **Only plain jumps, without a decision:** for middling the longest stretch is 17 s in a median run, and 56 s at most.

## What to buy

Each change given from the start, in the same 300 runs (150 for good), and then only repairs. Tracks more than without it:

| Change             | New         | Middling    | Middling, runs won | Good        |
| ------------------ | ----------- | ----------- | ------------------ | ----------- |
| `HOPPER` 1         | +1.35 ±0.18 | +1.24 ±0.30 | +25 ±7             | +0.01 ±0.03 |
| `AIRJUMP` 1        | +1.13 ±0.18 | +0.44 ±0.35 | +15 ±7             | see below   |
| `WINGS` 1          | +0.62 ±0.17 | +0.79 ±0.33 | +10 ±7             | +0.01 ±0.05 |
| `TRIPOD` 1, a loss | +0.08 ±0.15 | +0.62 ±0.34 | +13 ±7             | -0.02 ±0.11 |
| `STEERING` 1       | +0.07 ±0.10 | -0.13 ±0.30 | -4 ±6              | -0.01 ±0.06 |
| `TURBO` 1          | -0.16 ±0.14 | -0.19 ±0.34 | -3 ±6              | +0.01 ±0.09 |
| `SPOILER` 1        | -0.18 ±0.14 | -0.66 ±0.33 | -12 ±6             | -0.20 ±0.16 |
| `PAPER` 1, a loss  | -0.36 ±0.13 | -0.73 ±0.32 | -13 ±6             | -0.07 ±0.15 |

- **`STEERING` does nothing with a thumb**, also at level 3, and `TRIPOD` costs nothing. This is not so if
  people miss more in a car that turns worse (`loose`).
- The rest is small or within the uncertainty. Combinations are not tested.
- **No way of buying wins over repairs first.** Repairs give middling +0.94 ±0.26 tracks. Buying changes too: +0.21 ±0.27.
- `AIRJUMP` cost good players 0.57 ±0.26 tracks, because it made them try `HARD`, where the model times
  the second jump badly. Without `HARD` it costs nothing.

## Nuts and prices

On a track that is finished a new player falls 1.65 times, which is 10 nuts to repair, and earns 9. So there is nothing for
a change. A middling one pays 5 of 11, and a good one 1 of 13 and has nothing to spend the rest on: buying everything offered changed nothing. Going for each `×` gives good +3.5 ±0.4 nuts a track, that are not used, and
costs new 0.22 ±0.10 tracks. Always going for `HARD` and `ESCAPE` costs all three some tracks, and pays only good (+0.6 ±0.4).

## Changes tried

In the same 500 runs (300 for good), one at a time. Best effect for the effort first. None is in the game.

| Change                                                                 | New, tracks | Middling, tracks | Middling won | Good won |
| ---------------------------------------------------------------------- | ----------- | ---------------- | ------------ | -------- |
| As it is                                                               | 0.92        | 5.66             | 31 %         | 99 %     |
| 1. At a landing, the aim is moved in over the platform                 | +0.44 ±0.09 | +0.70 ±0.20      | +16 ±5       | +0 ±1    |
| 2. A flick counts 0.12 s after the edge, not 0.08                      | +0.29 ±0.10 | +0.13 ±0.21      | +3 ±5        | -1 ±2    |
| 3. `STEERING` lets the wind move the car less, by 1.2 to 1.5 (level 1) | +0.23 ±0.12 | +1.11 ±0.29      | +24 ±7       | +2 ±3    |
| 4. Plain road has gaps 1.5 m shorter on track 1, and half of it on 2   | +0.19 ±0.11 | -0.12 ±0.25      | -2 ±5        | -2 ±3    |
| 5. Both ways of a choice 6.5 m wide at first, 5 m from track 5         | +0.11 ±0.06 | 0.00 ±0.08       | 0 ±2         | 0        |
| 6. No narrow stretch by chance in `WINDY`, only where a sign says so   | 0           | +0.22 ±0.09      | +4 ±2        | +0 ±1    |
| 1 and 2 together                                                       | +0.79 ±0.13 | +0.98 ±0.23      | +25 ±5       | -1 ±2    |

3 is given from the start, in the 300 runs of What to buy, against a car without it. Tried without effect: that a lost part costs less of
the turning, and only `HARD` that can be reached on the first track (+0.02 ±0.02), which still removes the trap there.

## How they play, and how much it matters

`Player.swift` adds what `Pilot` leaves out. In brackets: new, middling, good. The wind is seen after 0.30, 0.24 and 0.18 s, and the
thumb is corrected as seldom. The flick comes late (30, 10, 0 ms), is not recognised (3, 1.2, 0.4 %) or slips aside (0.4, 0.25, 0.12 m).
It misses more with two things at once, and has to learn a new rule (3, 1, 0 jumps). All go for a third of the `×`, a quarter of the
hard ways and any track, also with a burden. As kind as `Pilot` (`kind`) the falls per 100 jumps are 5.9, 2.2 and 0.4, and with all this twice as bad (`harsh`) 23.1, 6.9 and 1.6.
How many fall depends on the assumptions. That late flicks, wind and narrow platforms matter does not, and change 1 helps
middling in all three. Not seen: fun, how signs are read, learning from run to run, and how often a real phone misses a flick.

`PLAYTEST=<directory> SET=main SEEDS=1-250` with the test `playTest` writes a line for each jump and run.
