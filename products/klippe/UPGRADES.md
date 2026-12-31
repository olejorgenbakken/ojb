# Upgrades and the run

How a run holds together, and what was measured. The names and what each upgrade does are in `VOCABULARY.md`, and the numbers in `Feel`, in
`Sources/Driving/Game.swift`. The first plan for all of this is in the history of this file.

## The run

- A run is 8 tracks with a workshop between them, and begins with 0 nuts and the revs at 1.
- **Revs** start at 1 on each track, and have 4 as the top. A spark plug gives 0.25. Each rev above 1 gives 5 % more speed, and all that the track
  pays is multiplied by the revs.
- **A bad landing**, right at an edge, takes 0.25 in revs.
- **A fall** halves the revs. With the revs at 1 it takes all the nuts, also those from the tracks before. With no nuts it ends the run.
- **Nuts buy upgrades**, so whoever spends all of them starts the next track with nothing to pay for a fall with.
- Platforms are made long enough for the car at the highest revs, and gaps short enough for the revs at 1.

## The upgrades

There are 23. Each lasts for the rest of the run and has three levels, and four of them a fourth: Piston, Streak, Spoiler and Toll. Towing has one.

- **No upgrade changes where the revs start or how high they go**, and none has a drawback but Lowrider and Autopilot, which go in the next package.
- **Those that change the revs:** Toll puts more spark plugs on the road, Magnet pulls them in, Streak gives 0.25 for landings in a row, and Autopilot
  takes some for each jump it makes. It can do nothing with the revs at 1.
- **Towing** makes the first fall cost nothing, once in a run. It is not for sale again after that.
- **Gone on 2026-12-31**, since they did nothing without parts or a start above 1: Garage, Airbag, Beacon, Weights, Dynamo, Hoarder and Camper. A run
  that was saved with one gets back what it cost.
- **The 17 upgrades that replace these**, with slots and cars, are in #584 and #587.

## What was measured

Simulated drivers, 150 runs each, with `PlayTest.swift` and `SET=main/quick SEEDS=1-150`. They compare one version with another, and do not say how
it goes for people. Before is with four parts and ×, and after is with revs and nuts as lives.

| Driver   | Version | Runs won | Tracks finished | Falls in a run | Falls on a track | Length of a run | Over on track 1 | Nuts for a track |
| -------- | ------- | -------- | --------------- | -------------- | ---------------- | --------------- | --------------- | ---------------- |
| new      | before  | 0 %      | 1.7             | 5.9            | 2.19             | 170 s           | 21 %            | 12.6             |
| new      | after   | 0 %      | 0.8             | 3.0            | 1.61             | 88 s            | 56 %            | 10.2             |
| middling | before  | 55 %     | 6.2             | 5.2            | 0.78             | 465 s           | 2 %             | 15.0             |
| middling | after   | 35 %     | 4.7             | 3.5            | 0.66             | 364 s           | 14 %            | 13.2             |
| good     | before  | 97 %     | 7.9             | 1.3            | 0.16             | 540 s           | 1 %             | 15.8             |
| good     | after   | 83 %     | 7.1             | 1.2            | 0.16             | 512 s           | 3 %             | 14.7             |

- The revs were 1.03, 1.10 and 1.15 at the end of a track on average, since few spark plugs lie on the way and each gives half of what × did. So what
  higher revs do to the speed is hardly tried by these drivers.
- The numbers are set after slope, kinds of road and signs are there.
