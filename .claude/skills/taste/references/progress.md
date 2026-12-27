# Progress

Training and food for iPhone and Apple Watch, in `products/progress`. Everything
here is stated by him unless it says otherwise. It is the only product with these
exceptions, and nothing on this page applies to Media or to the web.

It is a sketch so far. The colours are in `shared/Look.swift` and the icons in
`shared/Icons.swift`, and they move to `packages/tokens` when the app itself is built.

## What it is for

- **The app does the job, and he confirms.** Every page has a ready answer when it
  opens. If he has to type something the app could have known, that is a bug.
- **It changes the plan by itself, and he can undo.** Every change is in a list with
  its reason.
- **An exercise is only swapped when he says yes.** The app suggests it with the
  reason, and everything stays as it was until he answers.
- **He chooses one main goal, and can add flexibility to it.** Flexibility and mobility
  are one goal.
- **One button, "Optimize to goal", makes every change that is needed.** The manual parts
  of planning come second to it.
- **He chooses which muscles come first.** Chest, biceps and triceps do until he does.
- **A muscle is chosen by itself, never as a group.** Biceps and triceps, not arms.
- **A new goal shows its plan first**, and nothing changes until he says yes.
- **He sets how long a session may be.** The app shows what has to change to fit it, and he
  accepts the changes himself.
- **Exercises can be filtered by what he wants from them**, and swaps are chosen by the
  same knowledge. The models are calculated, and built on good published research.
- **It always shows the next step** towards the goal, and avoiding injury is one of
  the goals.
- **A figure is calculated, never guessed by a language model.** A day without a log
  is unknown, never zero.

## Where it differs from the rest of the repo

| Subject       | Here                                                                                   |
| ------------- | -------------------------------------------------------------------------------------- |
| Who wins      | Apple's Human Interface Guidelines, at their newest, over this skill                   |
| Accent        | Green, for what is active, for progress and for muscles that are worked                |
| Other colours | One fixed colour for each area, always with its icon                                   |
| Illustration  | The 3D body, and nothing else. No mascots and no drawings                              |
| Icons         | Everywhere, and as little text as possible. A word stays where an icon is not obvious  |
| Grouping      | By cause: what leads to something stands beside it. The arrow between them is derived  |
| Search        | Never for the whole app. Only where something is chosen, such as a food or an exercise |

| Area     | Colour |
| -------- | ------ |
| Training | Green  |
| Food     | Orange |
| Sleep    | Indigo |
| Heart    | Pink   |
| Weight   | Cyan   |
| Pain     | Red    |

**A colour is never the only thing that says something.** A state has a symbol too: a
check when it is fine and an exclamation mark when it is near the limit.

**The plates on a bar have the colours of competition plates**: red 25, blue 20, yellow
15 and green 10 kg. They are things and not states, so red there does not mean pain.
Offered and not chosen: grey plates.

## Food

- **Food follows the newest research**, as training does.
- **The food library updates itself from an open source.** Matvaretabellen, with Open Food
  Facts for barcodes, which he said yes to.
- **A food change does not ask first.** The app makes it, says so, and it can be undone.
- **Training and food are one plan**, for how to live and not only how to train.
- **A food has an icon and not a picture.** Pictures were tried and looked bad. Foods know their
  other names, and names lead to the right icon.
- **Patterns between training and food are learned** by the app, to guide him.
- **Servings can be edited, foods can be changed after they are logged, and meals can be saved.**
- **A food shows everything known about it**, not only the macros.

Provisional, chosen while he was away and not confirmed by him:

- The food plan is set up the first time it is wanted, never on top of the app at launch.
- A day counts as whole with two meals and half of what is burned. The plan changes at most
  every fourteen days, by at most 250 kcal.
- Training weights never change because of heart rate variability or pulse.
- Three pages: Today, Plan and Progress. Training and Food open from them.
- The icons are Apple's food emoji, in full colour on a neutral disc. Only a scanned product
  shows its pack, when its label is checked.
- The names of foods are in English. A search in Norwegian finds them too.
- A pattern is only told when it is 99 % sure, and it never changes the plan by itself.
- Correcting a food changes earlier meals too, unless he turns that off.
- What is lowest in a week is named from four whole days. Foods to eat more of are never raw meat
  or fish, and never liver.

## The body

- **It is 3D and shows how an exercise is done**, during the workout as well.
- **An exercise is shown from the sides that matter for good technique.** The camera
  moves to the next side after each repetition.
- **Turning it is even.** It follows the finger exactly, keeps its size, and slows
  down by itself when let go.
- **It has no face.** It shows a movement, not a person.
- **It is muscular, so the border of every muscle is seen**, but not so shaded that it
  looks like plastic. The skin is therefore matte and the border a thin line, which is
  derived.
- **It is never cut by the frame it is in.** It stands in a room with one large lamp,
  which is derived.
- **The weight on the bar is the weight that is chosen.**
- **Weights let the exercise be seen when they are in front of it**, and they do it
  gently. They open from the middle and keep their edge and colour, which is derived.
- **It never goes through the equipment or itself, and it holds and rests on it
  exactly.** This is measured, and the build stops when a movement is wrong.
- **More exercises get a movement after the workout itself is finished.**

## Text

- **The font is San Francisco**, the system's own.
- **How to do an exercise is two to four short points**, with a link to the original.
  Offered and not chosen: the whole text.

## The watch

**Two apps, Training and Food**, as Apple does with Clock. Each opens at what it is
for. The crown changes the number, a double tap takes the likely answer, and the watch
taps the wrist when a rest is over. Food probably has to be installed on its own. That
is a reading of Apple's documentation and has not been tried.
