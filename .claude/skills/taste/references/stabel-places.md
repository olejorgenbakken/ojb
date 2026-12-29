# Stabel: places, equipment and swaps

Part of `stabel.md`, which says who stated it and has the list of the other files.

The following were approved for logging on 2026-12-28 and are implemented.
Delivery between real paired devices and VoiceOver on real devices remain unverified.

- **The app asks once, after a session at a place, whether to choose that place when near it.** No position
  is saved before a yes, and a no is not asked again. Decided on 2026-12-29. Provisional: leaving the page
  without an answer counts as asked, and nothing is asked when location is turned off for the app.
- **Faults of places, fixed on 2026-12-29.** The gym one begins with is a place like the others. Provisional:
  a removed place has Undo until the page is closed, and Start asks "3 exercises have no equipment at Hotel"
  with "Swap and start" and "Start without swapping".
- **A swap is for "This time" or "Not at Gym"**, and this time is the default. With more than one place, the
  question after the same swap twice is about the place and not the plan. Both can be undone. Decided on
  2026-12-29. Provisional: "Not at Gym" is on iPhone only, holds for that one exercise and not for others on the same
  machine, and counts in every session there.
- **"Heaviest here" is in the box where the weight is typed**, and is taken back there. The set then says "Heaviest
  here, so more reps". Decided on 2026-12-29. Provisional: it is on iPhone only, one for all exercises with the same
  free weight, one for each machine, and taken back by "Not the heaviest here".
- **What a place lacks is swapped for what is most alike.** How well known an exercise is only breaks a tie, and
  flat, incline and decline are told apart. When nothing there does the same, the exercise is left out and its sets go
  to another for that muscle. Decided on 2026-12-29. Provisional: where "nothing" begins is in the README, and the
  question says "More sets of" with the exercise that gets them.
- **A new place is one page, opened by "New place".** Home, Hotel and Gym are on top, the figure shows what goes
  and what comes in, with "24 of 31 exercises change", and one yes holds for every session. When nothing changes it
  says so. The pictures of equipment show it alone, without the figure. Decided on 2026-12-29. Provisional: it opens on Gym, nothing moves with reduced motion, and Undo is on Today
  until a session starts or another place is chosen.
- **With the largest text the answer is a line of its own over the button.** There is no figure, and the
  equipment is in rows. Chosen on 2026-12-29 from two.
- **The page of a place has its name, what is changed there, weights and machines, and all equipment behind one
  row.** Its button, such as "Change 12 exercises", is there only when something becomes different. The gym one
  starts with is always first in the list. Decided on 2026-12-29. Provisional: a removed machine has Undo until the
  page is closed, and its sets stay in the history.
- **A place chooses from 53 kinds of equipment**, by common names and with cardio machines in a group of their own.
  Decided on 2026-12-29. Provisional: a place saved before keeps the exercises it had, so it can have equipment
  ticked that is not there, such as an ab wheel at home. One tap takes it away. What needs a machine by its own text
  is no longer offered without it.
- **A machine's weight unit is remembered for that machine at that place.** A gym can have both
  kg and lb machines. For an exercise, the last machine used at that place is proposed and can be
  changed.
- **Machines have separate histories.** The previous machine gives a cautious starting estimate
  based on calculated strength, reduced by 10%, on a new one. Ask once whether older sets
  without a known machine belong to it; the link can be undone.
- **Weights for machines are kept for each place by themselves**, and start a little lighter at a new one. Decided on
  2026-12-29. With `adviser-training`: 90%, and half on a cable, with the reason in the session until the first set.
  The strength over time is from the place with the most times in eight weeks, and says which. Provisional: a shared
  picture says "at one place" and never which, and there is no page to change where older sets count.
- **The same swap made by hand twice is asked about for good**, on the "Swap?" card on Today, and is under
  Changes with the reason and Undo. A no is remembered. Decided on 2026-12-29. What counts as twice is
  settled with `adviser-training` and is in the README.
