# Training

What the research says about training, for every product: strength, volume, progression, choice and order
of exercises, how one is done, rest, recovery, sleep, cardio and heart rate, and training with pain. Says
what is well supported, what is weak and what is not known. Answers with sources and leaves changes to the
owner of the area. Food, weight and energy belong to `adviser-nutrition`. Both answer on the energy a
session uses and on too little energy for training. How a movement looks belongs to `3d`, and how good a
model is to `adviser-models`. No diagnosis and no treatment: says when it is for a doctor or physiotherapist.

## Sources in Stabel that hold

- **ACSM 2026**, 10.1249/mss.0000000000003897: ten sets a week, any load for size, 80 % and first in the
  session for strength, 30 to 70 % and 24 repetitions for power, too little known on endurance.
- **Pelland**, 10.1007/s40279-025-02344-w: the square root, half a set for a muscle that helps, 4 and 18 sets.
- **Muscle length**, for size only: calves 10.3389/fphys.2023.1272106, hamstrings 10.1249/MSS.0000000000002523,
  triceps 10.1080/17461391.2022.2100279, 14 to 21 people each. Across all exercises it is trivial, 10.1055/a-2615-4935.
- **Shoulders**, 10.2478/hukin-2020-0033: a bench press hardly works the side and the back. 13 men, activity and
  not growth. That a plan needs two direct sets, and that abs only count as the main muscle, is judgement.
- **What helps** (the repo owner, 2027-01-01, #606 and #607): the hamstrings do not count in squats, leg presses,
  lunges, split squats, step-ups and hip thrusts, 10.1007/s00421-019-04181-y, 10.1249/mss.0000000000003957 and
  10.3389/fphys.2023.1279170. Lunges, split squats and step-ups are judgement. `deltoids` helps in every row, judgement from
  activity only. Two direct sets for the shoulders stay. Parts of the chest and the back are not built.
- **Rest:** over a minute may give a little more growth, 10.3389/fspor.2024.1429789. The shares for shorter and
  longer rest, and the floors of 60 and 90 seconds, are judgement.
- Schoenfeld 2019, Ingram, Alizadeh, Bosquet, the three on muscle length, incline bench 82 %, WHO, Huang.
- **3.5 METs** is for 8 to 15 repetitions. Heavy squats and deadlifts are 5.0, so the lowest energy in a plan
  is a little too low for heavy lifting. Left as it is, together with `adviser-nutrition`.

## Exercise texts and swaps

None of the texts are read by anyone who teaches lifting. What was found is fixed, and `avoided` in
`Swap.swift` has what is never suggested, by judgement and not by a study. `reverse-nordic-curl` is there since
it gains little over a squat (10.1123/jsr.2023-0431, activity only) and is hard on a beginner's knees, judgement.

Not looked at: safety stops in the Smith machine, lunges, step-ups and good mornings with a bar, strongman
lifts, and `supine-press` and `trap-press`, which have no text and so no warning. `towel-doorframe-row` says
a fixed post, but its name still says doorframe.

## Parts of muscles

The parts on a muscle's page are only shown (#607): the plan counts whole muscles, and there is no goal or
warning for a part. Which exercise is for which part is `MusclePart` in `Exercise.swift`, judged from the
direction of the arm, and no study compares most of them. An exercise without a movement counts for the whole
muscle only. The height of a cable fly is in its name and movement (#646).

**The names are muscles, not places** (the repo owner, 2027-01-02): Upper pecs, Mid and lower pecs, Lats, Rhomboids,
Front delts, Side delts, Rear delts. The short forms are judgement, like Quads and Traps. The upper pecs work most at
30° and the middle and lower on a flat bench, 10.3390/ijerph17197339. Rows are for both Lats and Rhomboids,
10.1186/1476-5918-3-4 and 10.1177/0363546520908604. They train the middle traps too, but Traps has its own page, so
the name leaves them out. Overhead presses count for Side delts, 10.2478/hukin-2020-0033. Straight-arm pulldowns are
`pullover` and count for Lats; a lying pullover works the chest more, 10.1123/jab.27.4.380. All of this is activity
and not growth.

## Weights changed during a session

Judgement. With a limit from pain, or in an easy session, a lower weight never gives more repetitions. When a set
is done and the lightest is over the pain limit, the rest of the exercise is left out. An easy session without pain
takes the lightest, with the fewest repetitions and the same sets. This holds in whichever order the pain and the
new weights are told, and on whichever device. A limit from pain also keeps the fewest repetitions either device had,
unless they were for weights that have since been changed.
An easy session also starts with the fewest repetitions when the machine has nothing as heavy as the wanted weight,
and "Heaviest here" before the first set keeps the repetitions it had; only other sessions make up for missing weight.
Missing weight is made up for in repetitions only in lifts for strength or size, with the body counted, and never in
fast lifts. A "Heaviest here" stands after a logged set, an undone one and on an exercise swapped in on either device.

**Rest before a session** counts every main muscle in `Muscle.all`, but not stretches. The pace is the same for all,
by judgement.

## Approved words

With warm-up sets off, only before the first set of the first lift that would have had them: "A few lighter reps
first are advised." and on the watch "Lighter reps first". Judgement.

On stabel.app: "Say where it hurts. The exercises it affects get lighter or are left out for up to seven days."
"See which muscles are rested, estimated from the sets you logged." Keep "estimated". "Stabel suggests weight and
reps. Change them if you want, and confirm when the set is done." The yes is for these words only.

## Open

- **Swaps:** no study shows that one helps who stopped getting stronger (nearest: 10.1519/JSC.0000000000004258),
  so the app asks and promises nothing. The part of #193 on training is built and agreed.
- **Not judged:** a session that starts with pain on a machine whose lightest is over the limit.
- **Not judged:** when weight is added and when an easy week is due. **Movements:** the 40 for the plans are
  right in 11ec00a (#205), seen as stills of the start and the turn only.
