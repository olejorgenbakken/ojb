# Stabel: food

Part of `stabel.md`, which says who stated it and has the list of the other files.

## Food

- **Food follows the newest research**, as training does.
- **The food library updates itself from an open source.** Matvaretabellen, with Open Food
  Facts for barcodes, which he said yes to.
- **A food change does not ask first.** The app makes it, says so, and it can be undone.
- **Training and food are one plan**, for how to live and not only how to train.
- **A food has an icon and not a picture.** Pictures were tried and looked bad. Foods know their
  other names, and names lead to the right icon.
- **Patterns between training and food are learned** by the app, to guide him.
- **Targets are connected to the main training goal, and change with what the app learns.**
  Water, macros and all other targets that make sense: "vannmål, makromål, og alle andre mål som
  gir mening å ha er koblet til hovedmålet man setter for trening, og endrer seg dynamisk".
- **Food that is eaten again is one list, called Again**, in place of Favourites and Eat next on Food and
  Saved meals and Usual now in Add food. Favourites are pinned at the top, saved meals are in it, and
  nothing a person has saved is lost. Decided on 2026-12-29. Provisional: what is usual at this hour comes
  after the favourites, Food shows five until all are asked for, and a
  favourite no longer asks for a serving, as the row shows the amount that was eaten last.
- **A saved meal can make several portions**, "Makes 6 portions", and one is logged. Nothing changes until it is
  used. Decided on 2026-12-29. Provisional: the foods are for all of it, 2 to 50 equal portions, and under it stands
  "Equal portions. Choose raw food for raw weight, and cooked for cooked."
- **Several foods are logged in a row**: Log goes back to the search, with "Logged" on top. Decided on
  2026-12-29. Provisional: the search is empty then, and it is the same for a saved meal and
  for a day that has been.
- **Food is about today**: what is left, Log food, water, what was eaten in the order it came, and Again. The week and
  the food plan are on Plan. Decided on 2026-12-30 from a drawing, after he found the card on top messy and the card for the
  food plan not needed. What is left is a ring and three bars. The ring has a part for the energy from each macro.
  Provisional: energy from something else is grey, over the target the ring is full, and a tap opens all nutrients with
  the way to the targets. Before the first food, "Set up food" is on top and there are no zeros. Decided on 2026-12-30 from an earlier
  drawing. Again has a plus on each row there, and the swipe is kept. Provisional: the plus is
  on Again in Add food and Search too when nothing is reviewed first, "Logged" stands under the row that was
  logged, and the meals of an earlier day come in the same order.
- **Log food is the main button of the Food page**, right under the numbers, and not in the bar. Decided on
  2026-12-30. Provisional: Scan stands beside it, and an earlier day has Log food as a row.
- **Water is two rows**: how much of the target, with a plus. The row opens
  the history, where the amount per tap is chosen. Decided on 2026-12-29.
- **A whole meal is moved by a tap on its time**. Decided on 2026-12-29. Provisional: the time is a
  row on the page of the meal, and what was eaten a little later stays that much later.
- **An earlier weighing can be corrected or removed**, in a list under the chart. The food plan
  is worked out again, and weight from other apps is corrected there. Decided on 2026-12-29. Provisional: the
  list has the days the chart shows, only the figure can be corrected, a figure that is over 5 % from
  the nearest one says so, and the limits for the plan are in the README.
- **Servings can be edited, foods can be changed after they are logged, and meals can be saved.**
- **A food shows everything known about it**, not only the macros.

He was asked about these and approved them:

- The food plan is set up the first time it is wanted. It changes at most every fourteen days, by
  at most 250 kcal.
- Three tabs and Search: Plan, Training and Food, or Plan and Training with food off. Training and
  Recovery are one page, since rest and strength belong together. Decided on 2026-12-29.
- Food is logged from Search and Food. Plan has no plus. Decided on 2026-12-29.
- Correcting a food changes earlier meals too, unless he turns that off.
- Foods to eat more of are never raw meat, fish or beans, and never liver. What is lowest in a week
  is named from four whole days.
- A pattern is only told when it is 99 % sure, and it never changes the plan or the weights.
- **A food has one of Apple's symbols, in the colour of the food itself.** Kinds that are alike share a symbol, so the
  colour tells grapes from salad. It is in `library/kinds.json`, so the same food is always the same colour. Decided on
  2026-12-30 from a drawing. It is an exception to one colour for each area: green stays for the figures and the charts
  of food. Provisional: the 20 symbols and which kinds share one, the hues, which began as the main colour of the food's
  emoji, white food in grey, and `fork.knife` where Apple has nothing that fits. Own drawings may come later.
- Names are in English, and a search in Norwegian finds them too.
- **A label per 100 ml is read, and weighed by what the food is.** The page says what 100 mL is counted as. A serving is chosen from buttons with the usual sizes, and none is filled in: "så vi ikke gjetter feil, og brukeren manuelt må endre dette". The models on the phone may find what a food is, and the food table gives the figures. Decided on 2026-12-30. Provisional: that the figures stand per 100 mL until they are saved, and the text under One serving.
- **Wherever the camera is opened, it reads all it can: a barcode, the front of a package and a nutrition label.** It
  has one icon that is not a barcode, and says that it is looking and for what. Decided on 2026-12-30. Provisional: the
  icon `camera.viewfinder`, the three names at the bottom with the one being read in bold, only their icons with large text, the system's spinner beside a line of text, a keyboard at the top for typing instead, and that a label is read by itself without a button.
- **Find from package chooses the text itself.** His words, translated: it "should search on text in
  the background, and not show it in the text field before it finds a combination with the best hit.
  Abstract this logic away from the user totally, and be smart."
- A swipe logs the last amount actually eaten; tapping opens a review. The amount is shown before
  the swipe, and the log can be undone in Log. Provisional, chosen by `coordination` on 2026-12-29: this
  holds for usual meals too, in Again. The row names the foods and grams, so
  the reason that unfolded in it is gone. Water starts at 250 mL per tap.
- For an unknown meal time, the person may choose morning, midday, evening or unknown. Morning
  starts at 04:00, midday at 10:00 and evening at 16:00. Apple Health receives 08:00, 12:00 or
  18:00 respectively, or the current time if earlier; unknown uses 12:00 or the current time if
  earlier. The food name in Health stays unchanged.
- Siri and Shortcuts open food search. Amounts are reviewed and confirmed before logging, including
  when a result is swiped. A neutral iPhone widget can open food entry. Training days show food and
  training together.

**Another training goal changes the food at once**, without the fourteen days and the 250 kcal. The
goal page shows it first. It never begins or ends losing weight, and a course he chose himself is
kept. Confirmed on 2026-12-28.

**Eaten, Burned and A week are on Weight from the start, plainly marked as an estimate**, and change to what is
measured when enough is known. He chose it on 2026-12-31 over a row that is hidden until then. Each figure is
marked by itself with "Estimate" on a line under its name, so that a narrow iPhone does not cut it. Eaten is known when two of three
days are written down. Burned is known when it is learned from the food and the weight. A week is measured when the pace is known and there is a weighing in the last 7 days. The
row is left out with fewer than four whole days of food, when food is probably not written down, after a yes to the
care question, and for somebody who is not known to be an adult. The words and the limits are from `adviser-nutrition`.

**Weight shows the trend as the large number, with the word Trend under it, and the last weighing below** (#309).

Provisional, chosen while he was away and not confirmed by him:

- The line for weight has a gap after 14 days without a weighing. A day with much less food than usual says "Some food may
  be missing", but not today, under 18, when the age is not known or after a yes to the care question. The limits are
  from `adviser-nutrition`.

- Steps and cardio start a little over what was done the last weeks and grow to what research
  advises. Water follows sex and today's training. These, protein and sleep are the same for
  every goal, as research does not tie them to one, and the page says so.
- A day counts as whole with two meals and half of what is burned.
- Training weights never change because of heart rate variability or pulse.
- Only a scanned product shows its pack, when its label is checked.
- While weight is hidden, the only food plan offered is to keep the weight.
