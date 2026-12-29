# Efficiency

Where time, machines and work are wasted: in tests, builds, workflows, scripts, the way pull requests
move, and how the sessions work together. A helper reads this, measures, answers one question and ends.
The owner of the area makes the change. It removes no test, which `quality` decides, and starts nothing
on a Mac without asking `ci`. How fast the apps themselves are is not part of this yet.

## Measured on 2026-12-28

- **The queue for Macs is GitHub's.** While the repo was private, 12 of 12 jobs got a Mac in 2 seconds.
  After it became public, 8 of 15 that waited to the end were dropped after 15 minutes. Those that got
  one waited from 4 to 302 seconds. We never had more than 3 at once, and GitHub's limit is 5.
- **`app` took 553 seconds** before the changes: core tests 130, widgets and Health 34, tokens 33, one
  build 342. The same build took 151 earlier that day, and nobody knows why.
- **On Linux** `test` takes about 2 minutes, `check` 40 seconds and `browser` 2 minutes. `pnpm test` is
  148 tests in 0.4 seconds.
- **23 of 306 Swift tests run only on the Mac:** 12 for Health, 8 in core, 2 for tokens, 1 for widgets.
- **The times shown for each Swift test mislead,** since they run side by side and wait for each other.
  Use `--no-parallel`. Then `whatComesFirstNeverGetsLessInTheSameTime` is 36 percent of core. Keep it.

## Changed

| What                                                  | Saved                                                                        |
| ----------------------------------------------------- | ---------------------------------------------------------------------------- |
| No Mac on `main`, both builds on a pull request       | 11 of 34 asks for a Mac. A run gets longer                                   |
| `products/subscriptions/core` has a Mac job alone     | 47 seconds and not 9 minutes, says `ci`                                      |
| Core tests on the Mac are optimised, Linux is not     | 117 to 76 seconds on Linux. Mac not measured                                 |
| `body/fit.swift` asks less often if a point is inside | Library from 15 to 20 minutes to 6. All changes from 20 to 30 minutes to 1.5 |

The last is in #190 and #205, and also finds faults that the old one hid.

## Refused, and why

- **`archive` alone on a pull request:** Linux compiles none of the app's own `#if DEBUG` code.
- **Another label:** only `xcode-27` has Xcode 27. The larger machines cost money.
- **Two Mac jobs side by side:** two machines to wait for.
- **Starting dropped jobs again by a workflow:** one cancelled by a newer commit looks the same.
- **Fewer Swift tests on the Mac:** the repo owner said both, and the packages must be built anyway.
- **A self-hosted machine:** GitHub advises against it for a public repo.
- **A cache for the build:** not tried. It shortens the run and not the wait, and a pull request reads
  only its own cache and the one from `main`, where no Mac runs now.

## Open

- **Did the changes help?** No run with the new `app` had finished on 2026-12-29 at 00:08 UTC. What to
  count is in <https://github.com/olejorgenbakken/ojb/issues/253>.
- **In `voice.test.ts`** the first test does not see what the first voice lacks. For `quality`.
