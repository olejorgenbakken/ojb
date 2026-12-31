# Stabel

Training and food for iPhone and Apple Watch, in `products/stabel`. Everything
here is stated by him unless it says otherwise. `stabel-website.md` applies only
to `products/stabel/web`; all other files apply to the app. It is the only
product with these exceptions, and nothing here applies to Media.

The colours and the logo are in `products/stabel/brand`, which says what each one means. The icons are in `shared/Icons.swift`.

## Which file to read

| About                                                                       | File                    |
| --------------------------------------------------------------------------- | ----------------------- |
| The brand, the name, the logo, the font and the words                       | `products/stabel/brand` |
| Plan, the card of the next session and less time                            | `stabel-plan.md`        |
| The session: sets, weights, repetitions left, rest, pain and what is undone | `stabel-session.md`     |
| Places, equipment, machines and swaps                                       | `stabel-places.md`      |
| The watch, and how it and the phone agree                                   | `stabel-watch.md`       |
| Food, water and weight                                                      | `stabel-food.md`        |
| The 3D body, its room and the plates                                        | `stabel-body.md`        |
| The first launch, and what can be turned off                                | `stabel-settings.md`    |
| Sharing a session, widgets, Siri and the Lock Screen                        | `stabel-outside.md`     |
| Apple's rules, signing, the price and what a plan rests on                  | `stabel-store.md`       |
| The website                                                                 | `stabel-website.md`     |

A new decision goes into the file it is about, and not here.

## What it is for

- **He sees what changes on a screen before it is merged or uploaded.** A drawing from the code is enough when there is no
  screenshot, and it says that it is one. "kan jeg få se visuelle endringer før du sender dem videre ut", on 2026-12-30.
- **The app does the job, and he confirms.** Every page has a ready answer when it
  opens. If he has to type something the app could have known, that is a bug.
- **It changes the plan by itself, and he can undo.** Every change is in a list with
  its reason.
- **Food changes the same way.** The app makes the change, tells him, and he can undo it.
  It never asks first.
- **An exercise is only swapped when he says yes.** The app suggests it with the
  reason, and everything stays as it was until he answers.
- **He chooses one main goal, and can add flexibility to it.** Flexibility and mobility
  are one goal.
- **Training and food are one plan, "Your plan".** Stated on 2026-12-30, with the drawing approved: one goal,
  a weight and a date if wanted, and a page each for what the training and the food are made of. The app says when a
  date is too soon and never answers with less food. What is left out of the training is named by the
  exercise, never by what the body can do. Provisional: the words, the limits for own figures, and which
  exercises can be left out.
- **One button, now "Follow this plan", makes every change that is needed.** The manual parts
  of planning come second to it.
- **He chooses which muscles come first.** Chest, biceps and triceps do until he does.
- **A muscle is chosen by itself, never as a group.** Biceps and triceps, not arms.
- **A new goal shows its plan first**, and nothing changes until he says yes.
- **He sets how long a session may be.** The app shows what has to change to fit it, and he
  accepts the changes himself.
- **Exercises can be filtered by what he wants from them**, and swaps are chosen by the
  same knowledge. The models are calculated, and built on good published research.
- **A source is cited only for what it says itself.** A figure we chose is called our own judgement, in
  the code and wherever the app gives the reason. Decided by `coordination` on 2026-12-28, not stated by
  him.
- **It always shows the next step** towards the goal, and avoiding injury is one of
  the goals.
- **A figure is calculated, never guessed by a language model.** A day without a log
  is unknown, never zero.

## Where it differs from the rest of the repo

| Subject       | Here                                                                                  |
| ------------- | ------------------------------------------------------------------------------------- |
| Who wins      | Apple's Human Interface Guidelines, at their newest, over this skill                  |
| Accent        | Yellow, for what is active, for progress and for muscles that are worked              |
| Other colours | One fixed colour for each area, always with its icon                                  |
| Illustration  | The 3D body, and nothing else. No mascots and no drawings                             |
| Icons         | Everywhere, and as little text as possible. A word stays where an icon is not obvious |
| Grouping      | By cause: what leads to something stands beside it. The arrow between them is derived |
| Search        | One tab for exercises, and for food when it is on. Never for anything else            |

**Search has suggestions before anything is typed**: food that is often eaten at this time, exercises of the
next session, and the muscles. Decided on 2026-12-29. Provisional:
two foods and three exercises, four exercises before "All 23 exercises", exercises before food, and that a
barcode is looked up when it is typed there.

**The field and Scan are always at the top of Search**, as "Log food" and Scan are on Food. The first tap on the tab
opens the page, and a tap on it while Search is open opens the field with the keyboard. The × and the search key close
the keyboard, and Search stays. Decided on 2026-12-30, for Backrow too, which has no Scan. Decided from the drawing the same day: the row stays
while the page is scrolled, the × takes the place of Scan, the title is gone while somebody writes, and a tap on the
tab from a page inside Search goes back and opens the field at once.

| Area     | Colour |
| -------- | ------ |
| Training | Yellow |
| Food     | Green  |
| Sleep    | Violet |
| Heart    | Rose   |
| Weight   | Blue   |
| Pain     | Red    |

Protein, carbohydrate and fat have a colour each, in the ring and the bars on Food: green, orange and magenta. Decided
on 2026-12-30: "gi makroene hver sin farge". Provisional: the hues, which are told apart also with the common kinds of
colour blindness. They are never text, and the name stands beside each.

**A colour is never the only thing that says something.** A state has a symbol too: a
check when it is fine and an exclamation mark when it is near the limit.
