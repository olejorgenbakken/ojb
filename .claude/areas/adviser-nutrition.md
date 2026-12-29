# Food, body weight and energy

What the research says about food, protein, fibre, water, steps, body weight and energy, and whether a
formula, a limit or a statistic about them holds, for every product. A helper reads this file, answers
one question with sources and ends. It leaves changes to the owner of the area. Training, recovery and
sleep belong to `adviser-training`. Energy used in a session, and too little energy for training, are
answered together. It gives no diagnosis and no treatment, and says when a doctor is needed.

## How to answer

- Open the source. Say whether it was read in full, as an abstract or as an excerpt, and who it studied.
- Check that the source gives the very figure, and that it is not corrected or withdrawn.
- Keep apart: lean mass and muscle, a link and a cause, most studies and most people.
- The sources in use are in `products/stabel/README.md`, "The food", and in `phone/FoodPlanPage.swift`.

## Checked 2026-12-28, and holds

Mostly read as abstracts. Bedtime, sleep, cardio and strength were not part of it.

- The equations for energy (National Academies, all eight, and Mifflin) match the published ones.
- Protein 1.6 g, and 2.0 g when losing. The 2.0 is 1.9 rounded up from an exploratory study of young
  people who lift, and a judgement for all others.
- Water, fat, fibre ("at least" 25 and 35 g), BMI 23 from 65 years, alcohol, creatine, carbohydrate and
  muscle growth, faster weight gain, weight through the week, and errors in energy formulas.
- Goals for steps that follow what is done: right, but the study had 20 people.

## Limits that protect people, do not loosen

In `Dietitian.swift`, `FoodPlan.swift` and `Diary.swift`. Most of the exact figures are judgements.

- No food plan without a known age of 18 or more. No advice to someone known to be under 18; an unknown
  age counts as 18 there.
- With a yes about pregnancy, breastfeeding or eating disorders: no plan for losing weight, calories
  hidden, no water target and no advice to move more. The answer stays out of the backup.
- No plan aims under a BMI of 18.5, or under 23 for losing from 65 years.
- Losing is half a percent a week and at most 500 kcal under a day, never under rest and training.
- When far too little food is written down, the app asks for all of it and does not lower the plan.
- No tip asks for more food than the plan.

## Refused

- **More carbohydrate the day before a session.** None of 7 studies over 2 to 7 days found a benefit
  (https://doi.org/10.3390/nu14040856). `adviser-training` agrees.
- **Steps as advice about energy**, or 8 500 steps as a cause of weight loss.
- **Belfield as a source for 2.0 g protein.** It compared about 0.8 with 1.25 g.

## Found, sent to `stabel`, not in `main` on 2026-12-29

Approved new words are in quotes. Another meaning needs a new answer.

1. **8 500 steps** (https://doi.org/10.3390/ijerph23040522, preliminary). `WeekGrid.swift`: "[goal] a day
   goes with keeping lost weight off". Same in the comment in `Dietitian.swift`. The README and the
   list in the app lack the source: "In weight loss programmes, about 8 500 steps a day went with
   keeping the weight off."
2. **7 000 steps** (Ding). The gain goes on in a straight line for cancer, type 2 diabetes, death from
   heart disease and depressive symptoms. List: "For early death and several illnesses, most of the
   gain comes by 7 000 steps a day." `WeekGrid.swift`: "[goal] a day goes with a much lower risk of early
   death".
3. **500 kcal** (Murphy and Koehler) measured lean mass, not muscle: "At about 500 kcal too little a day,
   training no longer added lean mass. The advice is not to go over."
4. **Food written down** (Burrows): "In most studies, people wrote down less food than they ate."
5. **Half a litre of water an hour** is our judgement. ACSM gives 0.4 to 0.8 L, for marathon runners.
6. **`Findings.swift`**: take `.carbs` out of what is shown. Call the direction for energy the week
   before our own judgement, as no source covers ordinary variation.
7. **7 700 kcal for each kilo** is too high for lean people, by its own source
   (https://doi.org/10.1038/sj.ijo.0803720). Keep it, and say so in the comment.

## Open

- **3.5 METs for lifting** is for 8 to 15 repetitions; heavy squats and deadlifts are 5.0
  (https://pacompendium.com/conditioning-exercise/). It sets the lowest energy when losing weight, so the
  limit is a little too low for heavy lifting: about 50 kcal a day at 80 kg and three hours a week, by
  own estimate. No change was suggested, together with `adviser-training`.
- Ding was corrected in September 2025 (https://doi.org/10.1016/S2468-2667(25)00199-9), and the IOC
  statement in February 2024 (https://doi.org/10.1136/bjsports-2023-106994corr1). What was corrected is
  not known here.
- Not looked at: whether the protein target or losing weight needs more than today's words, "With
  illness or medicine, ask one first", for kidney disease or diabetes medicine.
