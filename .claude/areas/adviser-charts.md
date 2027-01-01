# Charts and statistics

How numbers, progress and comparisons are shown, and if they are true, for every product: which chart
or plain number answers the question, axes, periods, averages, missing days, small samples, and what may
be claimed from them. Leaves changes to the owner of the area. What calculates a suggestion belongs to
`adviser-models`, what research says to `adviser-training` and `adviser-nutrition`, and the network in
Backrow to `adviser-ui`. A helper reads this file and answers one question.

## Decided

- **By the repo owner:** two series are told apart by pattern, shape or a label, and colour may be used too
  where it makes the chart better. Weight and food are shown without judging. No streaks and no shame.
- **In `taste`:** the order of patterns is in `colour.md`, and the colours of Stabel's areas in `stabel.md`.
- **Swift Charts first,** readable with VoiceOver and in the largest text.

## How to judge a number

Our own judgement, made from the errors that were found:

1. Say the question in one sentence. If a plain number answers it, there is no chart.
2. Read what the code calculates, and not what the label says. Then try it with one point, a gap, an
   outlier, someone who does not change, and someone who changes the wrong way.
3. A change needs all the points and not the first and the last. Under twice its error, say "About the same".
4. A day that is not known is not zero and not missed. Say how many are known: "4 of 5 known days".
5. "7 days" is seven whole calendar days. What ends yesterday says so.
6. A forecast is a period, and there is none when the direction is not sure.
7. What is estimated says so, and never stands where a measured number is expected.

## Stabel

All charts and statistics were read on 2026-12-29:
[the list, worst first](https://github.com/olejorgenbakken/ojb/issues/309), and
[five of them before and after](https://claude.ai/artifact/CvpKVDj7iWewinzCQbpsSB), a private page for the repo owner. Seven say something wrong:
the goal date, strength in 8 weeks, "A week" on the weight page, the 7 day average of steps and pulse,
fibre, bedtime, and the sums in the week grid.

**Strength over time** (the repo owner, 2027-01-01, #695): a line through all the sessions, and "About the same" under
twice its error. Nothing before 5 sessions over 4 weeks, our own judgement.

**Waits for the repo owner:** a period or no date for the
goal, and which weight is the large number. The page shows what was chosen until then.

## Backrow

Nothing is built. [What to show and what is filler](https://github.com/olejorgenbakken/ojb/issues/310).

## How to check

- **The real Swift runs in a cloud session.** Fetch Swift for Ubuntu from `download.swift.org`, copy
  `products/stabel/core` out of the repo, add a test file with invented data and run
  `swift test --filter <name>`. It takes under a minute after the download. Only `core` runs, not the pages.
- **The noise is assumed:** 0.6 kg from day to day on the scale, as in `Diary.slope`, and 3 to 4 % in
  strength. Real noise can hang together over days, so real errors can be larger than those measured.

## Traps

- `now - 7 * 86_400` loses the oldest day when the days are dated at midnight and today is left out.
- `Nutrients.+` counts fibre that is not known as none.
- The trend of the weight is behind by about a week of change.
- **Not checked:** no screen, VoiceOver or largest text was seen or tried. Whether the patterns say a too large effect, since
  only the clearest are shown, was not measured.
