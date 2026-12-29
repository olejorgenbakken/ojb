# Training

What the research says about training, for every product: strength, volume, progression, choice and order
of exercises, how one is done, rest, recovery, sleep, cardio and heart rate, and training with pain. Says
what is well supported, what is weak and what is not known. Answers with sources and leaves changes to the
owner of the area. Food, weight and energy belong to `adviser-nutrition`. Both answer on the energy a
session uses and on too little energy for training. How a movement looks belongs to `3d`, and how good a
model is to `adviser-models`. No diagnosis and no treatment: says when it is for a doctor or physiotherapist.

**None of the faults below are fixed in `main` on 2026-12-29.** Remove a line when it is.

## Sources in Stabel that hold

- **ACSM 2026**, 10.1249/mss.0000000000003897: ten sets a week, any load for size, 80 % and first in the
  session for strength, 30 to 70 % and 24 repetitions for power, too little known on endurance.
- **Pelland**, 10.1007/s40279-025-02344-w: the square root, half a set for a muscle that helps, 4 and 18 sets.
- Schoenfeld 2019, Ingram, Alizadeh, Bosquet, the three on muscle length, incline bench 82 %, WHO, Huang.
- **3.5 METs** is for 8 to 15 repetitions. Heavy squats and deadlifts are 5.0, so the lowest energy in a plan
  is a little too low for heavy lifting. Left as it is, together with `adviser-nutrition`.

## Sources that do not hold, with the fix

1. **Carbohydrate the day before** (`Findings.swift`, `PatternViews.swift`): 10.3390/nu14040856 found no benefit
   in 7 of 7 studies. Take `.carbs` out of `Factor.shown`. Agreed with `adviser-nutrition`.
2. **The other directions in `Findings.swift`:** only sleep has a source. Energy, the last meal and the prior
   ("what the studies find") are our own judgement. README: not "agrees with research" but "is the one expected".
3. **Sleep under 7 hours** cites Craven, who studied 6. Use 10.5665/sleep.4716.
4. **"Two heavy sets a week do most"** (`GoalPage.swift`, `Program.swift`): Pelland counts sets at any weight.
   "The first sets in a week do most for strength. From five, more add little."
5. **"for each muscle"** (`FoodPlanPage.swift`): ACSM did not compare muscles. "Two sessions a week or more build
   the most strength."
6. **"Easy" minutes of cardio** (README, `FoodPlanPage`, `WeekGrid`, `Cardio.swift`): WHO says moderate.
7. **"Longer range"** (`Store.swift`): the studies compared muscle length. "Muscle more stretched".
8. **Balance** (`GoalPage.swift`, README): the 24 % fewer falls are from whole programmes. Say that a minute on
   each leg is our own judgement.
9. **Front squat 76 %** (`Swap.swift`, README) was never seen in its source. Use 10.3389/fphys.2025.1727141, 74 %.
10. **`facts.mjs`, "close to nothing"** has no source. Use 10.1055/a-2615-4935.
11. **Comments that say too much:** sore after 91 days (one study, the thigh, young men), `Swap` on movement (the
    source compares only machines with free weights), `Goal` on whole range, `Fit` on thirty sets (no plateau
    is seen), and `rested` (ten sets and three days are our own judgement, also in `Recovery.swift`).

## Never suggested in a swap

`avoided` in `Swap.swift` has twelve. These are missing, by judgement and not by a study:

- **Behind the head or neck:** `dumbbell-bradford-press`, `push-press-behind-the-neck`
- **Weight on the neck:** `weighted-neck-flexion` (its muscle is also wrong: `neck`, not `trapezius`),
  `lying-face-down-plate-neck-resistance`, `lying-face-up-plate-neck-resistance`
- **Rounding the back with a weight:** the three that end in `spinal-jefferson-curl`. Stored as stretches
- **Tests, not training:** `hip-extension-test-thomas-test`, `knee-to-wall-test-…`, `supine-shoulder-flexion-…`,
  `seated-hip-rotation-…-range`, `seated-knee-extension-with-overpressure`

## Exercise texts with faults

1. None are read by anyone who teaches lifting. What can hurt comes first. **13 bench presses with a bar name no spotter or safety bars,** and 15 barbell squats no safety pins.
   `barbell-bench-press` and `barbell-squat` say it right.
2. **`ball-slams`, `medicine-ball-slam`:** the ball must not bounce. **`towel-doorframe-row`:** a fixed post.
3. **Leg presses** except `machine-leg-press`: hips on the seat, knees not locked. `leg-press-calf-raise`: stops in.
4. **Skullcrushers:** stop just above the forehead, thumbs around the bar. `ez-bar-skullcrusher`: just behind
   the top of the head, as the movement shows. **`machine-seated-calf-raise`:** lock the lever before letting go.
5. **`band-leg-curl`, `leg-curl-with-elastic`:** feet towards the anchor, not facing it, and both legs.
6. **Loaded hinges, rows from a hinge and swings** that never say "back flat", such as `kettlebell-swing`.
7. **Text against movement:** `doorway-pectoral-stretch` is one arm at a time, `cable-rope-overhead-triceps-extension`
   has a low pulley, `machine-crunch` no pad, and `standing-gastrocnemius-calf-stretch` a wall.
   `weighted-step-ups`, `leg-curl` and `arabesque` lack steps.

## Approved words

On stabel.app: "Say where it hurts. The exercises it affects get lighter or are left out for up to seven days."
"See which muscles are rested, estimated from the sets you logged." Keep "estimated". "Stabel suggests weight and
reps. Change them if you want, and confirm when the set is done." The yes is for these words only.

## Open

- **Pain:** only strong pain gets "Have it examined." Add for all: "Have it examined if it is strong, came from a
  fall, or is still there after a few weeks."
- **Swaps:** no study shows that one helps who stopped getting stronger (nearest: 10.1519/JSC.0000000000004258),
  so the app asks and promises nothing. The part of #193 on training is built and agreed.
- **Not judged:** when weight is added and when an easy week is due. **Movements:** the 40 for the plans are
  right in 11ec00a (#205), seen as stills of the start and the turn only.
