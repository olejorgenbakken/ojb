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

## The models in Copilot, read on 2027-01-01

Why each row in `.github/copilot-instructions.md` is as it is. Costs are in dollars for each task in the index of
[Artificial Analysis](https://artificialanalysis.ai/leaderboards/models), so they compare models and do not say what a
task costs here. Votes are blind, from [Intelligence.ai](https://intelligence.ai/leaderboard), once Design Arena.

- **Search:** GPT-6.1 Terra on low scores 25 for 0.08. Haiku 5.5 scores 17 for 0.18 on low, and 22 for 0.46 on medium.
- **Code in the apps:** Sonnet 5.6 on medium costs 0.74, and GPT-6.2 Sol 0.47. They are even on Terminal-Bench (0.52 and
  0.54), and Sonnet leads on FrontierCode (0.48 and 0.41).
- **`coordination`:** most of what it costs is reading its own conversation again, which is half the price on Sonnet of
  what it is on Opus (0.10 and 0.20 for a million tokens). GPT-6.2 Sol is as cheap, but makes up more when it does not know.
- **Hard faults:** Opus 5.6 on low costs the same as Sonnet on high (1.44 and 1.42), and scores 59 against 54.
- **UI:** GPT-6.3 Astra is first on [websites](https://intelligence.ai/leaderboard/code/website),
  [web apps](https://intelligence.ai/leaderboard/code/webapps) and
  [mobile apps](https://intelligence.ai/leaderboard/code/mobileapps).
- **3D:** it is first on [models in Blender](https://intelligence.ai/leaderboard/code/blender), where it won 89 % of its
  votes and Opus 5.6 won 70 %, on [3D in the browser](https://intelligence.ai/leaderboard/code/3d-design) and on
  [AA-3D](https://artificialanalysis.ai/evaluations/aa-3d). GPT-6.2 Sol is second on AA-3D, and much cheaper.
- **Security:** GPT-6.2 Astra on medium finds most in [DeepsecBench](https://artificialanalysis.ai/evaluations/deepsecbench-aa),
  0.56. Opus 5.5 got 0.27. Opus 5.6 and GPT-6.3 Astra are not in the list.
- **Health:** Opus and Sonnet 5.6 get 0.73 to 0.74 on HealthBench Professional, and GPT-6.2 and 6.3 from 0.62 to 0.65.
- **Law:** all are weak. GPT-6.3 Astra on max is best with 0.18, but makes up more when it does not know. So it stays
  with Opus, and each answer needs its source.
- **Icons:** GPT-6.2 Astra is best on [SVG](https://intelligence.ai/leaderboard/code/svgs) of those offered here.
- **Games:** GPT-6.3 Astra is first on [games in the browser](https://intelligence.ai/leaderboard/code/game-dev) and on
  [Godot](https://intelligence.ai/leaderboard/code/godot-game-dev), before Opus 5.6 on both.
- **Data and PDFs:** GPT-6.2 Sol on max gets 0.45 on [GDP.pdf](https://artificialanalysis.ai/evaluations/gdp-pdf), and the
  whole test cost 15. GPT-6.3 Astra got 0.48 for 80, and Opus 5.6 0.42 for 143.
- **Scripts and builds:** on [Terminal-Bench 4.1](https://artificialanalysis.ai/evaluations/terminalbench-4-1) Sol on max gets
  0.60 for 85, and Sonnet 5.6 0.63 for 477. Opus 5.6 is best with 0.74, for 682.
- **Research:** on [AA-Omniscience](https://artificialanalysis.ai/evaluations/omniscience) Opus 5.6 gets 69 for 149 and Sonnet
  5.6 62 for 49. GPT-6.3 Astra gets 43, and makes up an answer in 64 % of what it does not know. Sonnet does it in 35 %.
- **A method:** Opus 5.6 is close to GPT-6.3 Astra on [science](https://artificialanalysis.ai/evaluations/terminal-bench-science)
  (0.80 and 0.83) and on [training models](https://artificialanalysis.ai/evaluations/tinkerbench-aa) (29 and 31), where it
  cost a third.
- **Another vendor reads what Claude wrote** is our own judgement, and not measured.

**What this does not show:** nobody measures SwiftUI. Mobile apps are React Native there, and 3D is Blender and three.js.
GPT-6.3 Astra won its votes on max, which costs 9.33. We use medium for 1.20 and high for 2.40, which the votes do not
cover. Look at it again when a new model comes or a row disappoints, and change the row and this text together.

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
