# Progress

Training and food for iPhone and Apple Watch.

Training works: the app plans the session, chooses the weights, and keeps what is
logged in a file on the device. Phone and watch each have their own until they are
joined through Supabase. Reps for an exercise done with one arm or one leg are per side,
and the weaker side counts.

Food and weight work too, on the phone and in the food app on the watch. Apple Health
and the barcode scanner are written but **turned off**: see [Apple Health](#apple-health).

## Run it

Boot an iPhone or an Apple Watch simulator, then run this. `watch` is both watch
apps, and `training` or `food` is one of them:

```sh
products/progress/run.sh phone
products/progress/run.sh watch
```

`-example YES` shows eight weeks of made-up training and food that is never saved. Use it with
the rest, since `-session` and `-sets` write to the real file without it. `-sets 4`
logs four sets, and `-quiet YES` asks for no permission.

Pages open directly: `-tab plan|training|food|body`, `-session`, `-pain`,
`-changes`, `-icons`, `-add`, `-tab training -library all` and
`-tab training -exercise barbell-squat` on the phone, `-show session` and `-top 1` in
Training on the watch, and `-show amount` in Food. `-tab training -goal strength` opens
the goal, `-minutes 45` sets its length, and `-filter YES` with the library opens its filters. `-aim power` and
`-flexible YES` set the goal of the made-up training.

Food has `-tab food -show today|week|iron|days|day|plate`, and
`-tab food -add YES -search salmon -show amount|servings|nutrients|nutrient|correct|picker`,
or `-show dish` for a saved meal.

## The pages

- **Today**: the next session, what has been eaten and what comes next
- **Plan**: one goal, and what it takes in training, food, sleep and steps
- **Progress**: the body, weight, strength and patterns

Training and Food open from the first two, and have no tab of their own.

## What is where

- `core/`: how training is decided, without any page. `xcrun swift test` there
- `phone/`: the app for iPhone, with everything in it
- `watch/training/` and `watch/food/`: two apps, so each opens where it is used
- `shared/`: the 3D body, how it moves, the icons and the colours
- `library/`: the exercises, and how they are merged
- `body/`: what the body is made from. `body/bake.sh` rebuilds it and takes the
  pictures in `stills/`. `shared/Theatre.swift` is the room it stands in, for the
  apps and the pictures alike

## How training is decided

Nothing is guessed by a language model. All of it is in `core/`, and the numbers there
are chosen by us from common practice, not measured on anyone:

- The weight goes up when every set reaches the top of its range with reps left
- The first weight of an exercise is a careful guess, and the first session corrects it
- After three weeks without progress the app asks whether to swap an exercise, one at a
  time. Nothing is swapped without a yes, and after a no it waits six weeks
- A week is made easier when most exercises get weaker
- Pain lowers the weight, or leaves the exercise out, for seven days

Except for the swap and what "Optimize to goal" does, the app does this by itself. It always says why, and
every change can be undone.

### The goal

One main goal, size, strength or power, and flexibility as an addition to any of them.
A new goal starts with the next session. One button, "Optimize to goal", makes every change
the goal, the priorities and the length need. What changes can be read before it is pressed,
and all of it can be undone at once.

| Goal        | What the plan does                                              | From                                                                                                    |
| ----------- | --------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| Size        | About ten sets or more a week for a muscle, light or heavy      | [ACSM 2026](https://doi.org/10.1249/mss.0000000000003897)                                               |
| Strength    | 3 to 5 heavy repetitions, first in the session, two days a week | ACSM 2026 and [Pelland 2025](https://doi.org/10.1007/s40279-025-02344-w)                                |
| Power       | 3 fast repetitions, far below the heaviest weight               | ACSM 2026                                                                                               |
| Flexibility | Holds of 60 seconds after the session                           | [Ingram 2024](https://doi.org/10.1007/s40279-024-02143-9), about half of the most that is known to help |

A muscle that helps counts as half a set, as in Pelland. There is no goal for endurance,
because ACSM found too few comparisons to build one on.

### The muscles that come first

Any of ten muscles can come before the others: chest, shoulders, biceps, triceps, back, abs,
quads, hamstrings, glutes and calves. Chest, biceps and triceps do until something else is
chosen. These ten are the ones the plans train directly. The library can also be opened for
forearms, traps, lower back, obliques and inner thighs.

- `Fit.swift` tries other sessions for the muscles that were chosen, and moves sets to them
  within a session. Heavy sets, fast sets and stretches are never moved
- What comes first never gets fewer sets than the usual week gives it in the same time
- A muscle that already gets about what helps changes little, as chest and arms do for size

### The length of a session

The wanted length is chosen with the goal, from 30 to 90 minutes and 60 to begin with.
`Fit.swift` finds what to change, the page shows it, and nothing changes before it is
accepted. What was accepted is stored, so a plan never changes by itself later.

- Growth follows the square root of the sets in a week (Pelland 2025), so what is lost for
  each minute saved can be calculated. The least costly change is made first
- No muscle goes below four sets a week, or gets more than 18 because there is time left
- The first exercise in a session, all fast sets and three heavy sets always stay. When that
  takes longer than wanted, the page says how short it gets

That what comes first counts three times, that a lost set for another muscle has a small price
of its own, and that a stretch weighs the same as a set, are our own judgement and are not
measured. How long a session takes is an estimate too.

### Which exercise can stand in for another

`Swap.swift` compares what is known of two exercises: muscles, movement, equipment,
joints, load on the back, length of the muscle and level. The method is
[Gower's similarity](https://doi.org/10.2307/2528823), where an unknown is left out and
not counted as different. How much each trait counts is our own judgement and is not
measured.

## The exercises

`library/exercises.json` is three open sources merged to one library, where an
exercise is there once with its other names. `node library/build.mjs` rebuilds
it and says how many there are. It fails on a word it does not know, so
`library/words.mjs` is where a new muscle, equipment or spelling is added.

- [MoveKit](https://movekit.com): names, muscles and equipment. CC BY 4.0
- [free-exercise-db](https://github.com/yuhonas/free-exercise-db): instructions.
  Public domain
- [wger](https://wger.de): more exercises and instructions. Mostly CC BY-SA, so a
  text is never mixed with another, and its page names who wrote it

The instructions are two to four points, shortened from the source by a language
model and checked against it for length and figures, not by anyone who teaches
lifting. They are in `library/short.json`, by the source's own id. One made from
wger has the licence of the text it came from. `null` is a text that says nothing
of use. `UNSAFE` holds back texts that ask for a loaded bar against the neck, and
`TRAINS` corrects a source that names the wrong muscle.

Exercises are the same when their names are, when a source says so, or when
`JOINED` does. Different resistance is always another exercise. One where no
source names a muscle is left out. `MOVES` ties an exercise to its movement.
Every exercise in the five sessions has one.

`library/facts.mjs` adds what the sources do not say: the movement, the joints that
bend, how much is asked of the back, how well the body is supported, and whether the
muscle works long or short. These are rules written by hand from the name and the
equipment, not measured. Filters and swaps are built on them. An exercise with an
unknown trait is never said to be easy on anything.

## The food

The plan starts at resting energy from weight, height, age and sex
([Mifflin and others](https://doi.org/10.1093/ajcn/51.2.241)) and activity. Such a formula
[misses by a lot for one person](https://doi.org/10.1038/s41598-024-66767-7), so once there
are enough whole days of food and enough weighings, the app works out what is really burned
and moves the plan towards it. It changes the plan by itself, says why under Changes, and
each change can be undone.

| What          | Rule                                                | From                                                                                                                       |
| ------------- | --------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| Losing weight | Half a percent a week, at most 500 kcal under a day | The 500 from [Murphy and Koehler](https://doi.org/10.1111/sms.14075)                                                       |
| Protein       | 1.6 g for each kilo a day, 2.0 when losing          | [Morton](https://doi.org/10.1136/bjsports-2017-097608), [a review from 2026](https://doi.org/10.1016/j.ajcnut.2026.101542) |
| Fibre         | 25 to 35 g a day                                    | [Nordic recommendations 2023](https://doi.org/10.6027/nord2023-003)                                                        |
| Steps         | Advice under 7 000 a day                            | [Ding and others](<https://doi.org/10.1016/s2468-2667(25)00164-1>)                                                         |
| Sleep         | Advice under 7 hours                                | [Craven and others](https://doi.org/10.1007/s40279-022-01706-y)                                                            |

The plan never goes under resting energy, never aims under a BMI of 18.5, and is for adults
only. How many days are enough, how much may change at once and the exact limits are our own
judgement. All of it is in `core/Sources/Training/Dietitian.swift`, `FoodPlan.swift` and
`Diary.swift`, and is not medical advice.

- [Matvaretabellen](https://www.matvaretabellen.no), Norwegian Food Safety Authority:
  2 118 foods in `library/foods.json`. CC BY 4.0, shortened. The phone asks for a newer
  table once a month, on Wi-Fi, and downloads it only when it has changed.
  `library/foods/main.swift` makes the copy in the app.
- [Open Food Facts](https://world.openfoodfacts.org): products by barcode, shown for
  correction before they are used. Open Database License. Not tried against the live service.

What is logged keeps its own figures, so a newer table never changes an old day. Everything
logged can be changed afterwards: the food, the amount, the time and the figures. A correction
changes earlier meals too, unless that is turned off.

- **Servings**: each food can have its own, such as a bowl. Its amount is then counted in it.
- **Saved meals**: found under Add food, logged with one tap, and opened to change what is in
  them or how much to log. They are on the phone only, not on the watch.
- **Nutrients**: 29 besides energy and macros, for a food, a meal, a day or a week, against the
  [Norwegian reference values](https://www.helsedirektoratet.no/rapporter/referanseverdier-for-energi-og-naeringsstoffer).
  A sum says "at least" when a food says nothing about it. What there was least of is
  only named from four whole days, with 90 % of the food known and under 90 % of the
  recommended. Those limits are our own judgement.
- **Much of it**: foods with most of a nutrient in one helping. Never raw meat or fish, and never
  liver, which has more vitamin A in a helping than is safe in a day.
- **Icons and names**: `library/kinds.json` gives each food a kind, with other names for it and
  an icon. Search uses it, in English and Norwegian.

## Patterns

`core/Sources/Training/Patterns.swift` learns, on the phone, how sleep, carbohydrate the day
before, energy the week before and hours since the last meal go together with how strong a
session was. It is a Bayesian regression that starts at no effect. It speaks from 20 sessions,
when it is 99 % sure, when the direction agrees with research, and when it predicted later
sessions better than no model. It shows what goes together, not what causes it, and never
changes the plan.

## Apple Health

The code is in `shared/Health.swift`. It reads weight, height, birth date, sex, steps,
sleep, pulse and heart rate variability, and writes food and weight. The phone and the
watch share food and plan through it. It is off until the Xcode project gives the
phone and food apps:

- the entitlement `com.apple.developer.healthkit`
- `NSHealthShareUsageDescription` and `NSHealthUpdateUsageDescription` in `Info.plist`
- `NSCameraUsageDescription`, on the phone, for the barcode scanner

Without them the buttons are hidden. None of it has been tried with real health data.

## The body

The mesh, skeleton and weights in `body/source/` come from
[MakeHuman](https://github.com/makehumancommunity/makehuman) and are CC0.
`bake.mjs` makes every muscle larger than in the source. The
muscle map and the movements are made here. The
head has no face on purpose: the body shows a movement, not a person. The bar is
loaded with the plates the chosen weight needs, and a machine lifts that much of its
stack. Free weights are in `shared/Moves.swift`, machines and cables in
`shared/MachineMoves.swift`, built from the parts in `shared/Machine.swift`. Each movement
names the sides that show good technique, and the camera moves to the next one while
the body rests between two repetitions.

`bash body/fit.sh` measures every point of the skin against every piece of equipment, all
the way through each movement. It fails when something goes through the body, when a hand
misses or slides along what it holds, or when a pad, a foot or a carried bar does not
touch. It also fails when a hand or a forearm goes into the trunk, a leg or the other
arm, when one leg goes into the other, when what is held meets the machine, and when a
carried bar rolls along the body. `run.sh` and `bake.sh` stop when it fails. Skin may
give way by a few millimetres, and by more under a pad or a heavy bar; the limits are at
the top of `body/fit.swift`. It does not measure an upper arm against the trunk, or
parts that fold against each other, such as a thigh and the belly. Fingers close around `Grip.radius`, so everything held has that
thickness.

Plates and dumbbell heads that are in the way of the camera open from the middle until
only the edge is left, on both sides, and close again when the camera moves on.

The movements have not been checked
by anyone who teaches lifting, so do not learn technique from them yet.
