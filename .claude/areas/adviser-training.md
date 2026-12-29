# Training

What the research says about training, for every product: strength, volume, progression, choice and order
of exercises, how one is done, rest, recovery, sleep, cardio and heart rate, and training with pain. Says
what is well supported, what is weak and what is not known. Answers with sources and leaves changes to the
owner of the area. Food, weight and energy belong to `adviser-nutrition`. Both answer on the energy a
session uses and on too little energy for training. How a movement looks belongs to `3d`, and how good a
model is to `adviser-models`. No diagnosis and no treatment: says when it is for a doctor or physiotherapist.

**The faults below are not fixed in `main` on 2026-12-29.** Remove a line when its fault is.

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

## Exercise texts and swaps

None of the texts are read by anyone who teaches lifting. What was found is fixed, and `avoided` in
`Swap.swift` has what is never suggested, by judgement and not by a study.

Not looked at: safety stops in the Smith machine, lunges, step-ups and good mornings with a bar, strongman
lifts, and `supine-press` and `trap-press`, which have no text and so no warning. `towel-doorframe-row` says
a fixed post, but its name still says doorframe.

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
