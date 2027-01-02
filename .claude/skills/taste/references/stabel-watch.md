# Stabel: the watch, and how the two devices agree

Part of `stabel.md`, which says who stated it and has the list of the other files.

## The watch

**One app, Stabel.** The crown changes the number, a double tap takes the likely answer, and
the watch taps the wrist when a rest is over. There was a Food app too, and he chose to remove it.

**It has four pages at most: Today, a suggested swap, Muscles and Food.** The place is an icon on Today, and
the switches are changed on the iPhone. Decided on 2026-12-29.

**A muscle has one of four states, with the same icons as on the phone**: ready, done, resting or hurts. It
says the sets when it is ready and the hours when it rests, and never percent. Pain comes first, then rest, then
done, and done is the whole lower goal for the week. Decided on 2026-12-29. Provisional: only a muscle that is
ready has its colour, and Today says "Ready" or the hours for the muscle that takes longest.

**Food is one page in it, only to look at**: what is left today of calories, protein, carbs and
fat. What is off under Settings is not there. How is provisional:

- The phone sends the figures, and only those that are on. The watch does not read food from Health.
- There is no page until the phone has sent something, or when there is no plan and nothing eaten.
- Without a plan it says what is eaten, since there is nothing to be left of.
- On a day the phone has not sent, nothing is eaten yet and the targets are the same.

**The watch counts the repetitions**, which he asked for. He has approved these:

- The count replaces the planned number while the set is done, and the crown corrects it. A count
  far below the plan does not: the planned number stays, with the count beside it, and a tap uses it.
  He chose this from drawings (#640, 2027-01-02). The limit is under half and at least 4 below,
  which is provisional.
- The count is adjusted after three misses in the same direction for an exercise.
- Reps are for each side in one-sided exercises.
- It only counts, and says nothing about form. "Last reps got shorter" was built, and he chose
  to remove it.
- A session is a workout to the watch, so it counts with the wrist down. It is saved in Health,
  and left out when no set was logged.

**Training can be on the watch face**, and opens the session for today. How is provisional:

- The logo and no figures. A tap does not start the session, since it may be a mistake.

The rest was chosen while he was away, so it is provisional:

- "Reps left" is one number for the crown, from 0 to 4+ and 2 to begin with, beside a check.
  Five buttons were 28 pt wide on 40 mm, which is Apple's least.
- End shows the summary first when a set is logged, as on the phone.

## How the phone and the watch agree

The following were approved for logging on 2026-12-28 and are implemented.
Delivery between real paired devices and VoiceOver on real devices remain unverified.

- **The same place is chosen on both devices**, and the latest choice wins. The watch shows places by name.
  Decided on 2026-12-29.
- **The phone and the watch agree by themselves.** His words, translated: "I want the connection
  to be so good that it does not matter. They talk to each other when they find each other, and
  update each other." A session is started, logged, corrected and ended on either, in or out of
  reach. That a set came after the session was ended is therefore not asked about: it is kept.
- **Of two sessions started apart, the one with the most sets goes on.** His words, translated: "if
  I have logged more on one device than the other, shouldn't the one with the most win?" The other
  waits under All sessions with all its sets. Only a session with a set in the last three hours
  takes over, so a forgotten one waits. Provisional: with as many, the one with the newest set.
- **Training history is shared between phone and watch.** Keep both versions of a conflicting
  edit and ask which is right. Until it is answered, count the set once, use the lower strength
  estimate for the next suggestion, and omit it from records and trends.
- **Sync tries again by itself**, also when the app opens and after a failed transfer. An error that lasts
  is still shown. Decided on 2026-12-29. Provisional: it lasts when three in a row have failed,
  and it says only "Training has not synced. It is tried again by itself." The cause is in the system's log, with no path on the screen.
- **The watch follows "Another session"** chosen on the iPhone, and the latest choice wins. Decided on 2026-12-29.
