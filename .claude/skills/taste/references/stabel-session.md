# Stabel: the session

Part of `stabel.md`, which says who stated it and has the list of the other files.

## Training

The following were approved for logging on 2026-12-28 and are implemented.
Delivery between real paired devices and VoiceOver on real devices remain unverified.

- Provisional, a yes from `adviser-training` and not confirmed by him: all the sets of an exercise are done
  before the next one begins, with the full rest between them. The plan no longer
  goes back and forth between two exercises (#641), so a session holds fewer sets in the same time, and two days a
  week for strength or power take up to 64 minutes when 60 is chosen.
- Provisional, read by `adviser-training` and not confirmed by him (#309): before a session it says when the
  muscle that takes longest is rested, "Chest resting, 12 h left". It is the same muscle
  and the same hours on both devices, in place of a percentage. Every main
  muscle the app names counts, but not in a stretch.

- **A short wait of unknown length uses the system's own spinner**, such as looking up a barcode.

- **A proposed weight between available steps goes down**, with repetitions adjusted. After
  4+ reps left, when a step up is more than 34% and the minimum repetitions with two left
  would not be reached, the weight stays and repetitions go up. Four reps left means four or
  more, so this is not applied to smaller steps. The 34% limit is the training agent's
  judgement, not a research finding.
- **The weight shown is one the equipment has**, such as 20 or 22.5 lb, and never only a rounded 22 (#647).
  Decided by him on 2027-01-01, with the exact number kept in the calculation. Provisional, not said by him:
  the crown goes to the next weight there is in the direction it is turned, what the app suggests still goes
  down, and what somebody types stays as typed. Not decided: what is shown when the steps are
  not known, and how an old set in another unit is shown.
- Provisional, chosen by `coordination` on 2026-12-29 and not confirmed by him: the icons at the top
  of the session open "This session", where a tap does an exercise now and a swipe leaves it out,
  with Undo. Swap begins with "Back to" the exercise that was swapped out. A session with nothing
  done in it for 12 hours ends by itself, at its last set. "Switch" on Training chooses one
  before its turn, for this time only.
- Provisional, chosen the same way after he said that there is too much to take a stand on: what
  goes with strength is under Training and not on Plan. The repo owner decided on the same day that it
  shows only when there is a pattern, and is counted in the background until then. Pain is only on Training, as a quiet "Something hurts" at the bottom, decided on 2026-12-30. What hurts
  now is still under the session. A meal
  without an exact time is in the list of the day, last when the time is unknown.
- **Reps left on iPhone uses a stepped slider, with a prominent Next button.** Approved:
  "make reps left a slider, with next a prominent button, like on the watch".
  The range is 0 to 4+, where 4 means four or more. Changing it does not log a set;
  Next confirms the displayed weight, repetitions and repetitions left. The controls for
  repetitions themselves stay unchanged.
- **A logged set can be corrected on the phone**, including after the session is finished.
- **A set and a whole session can be removed afterwards**, with a clear word on what disappears.
  A workout already in Apple Health may stay there, and the app says so. Decided on 2026-12-29.
- **The weight of a set can be typed**, by a tap on the number. The buttons stay. Decided on 2026-12-29.
- **The logging screen keeps the 3D figure and the current set controls.** Approved: "Behold 3D-figuren
  synlig". Last time and the logged sets stand under each exercise in This session. Equipment, Swap,
  Undo, Pain and End stay in More. Decided on 2026-12-29, in place of having all of it under More.
- **A tap on pain can be undone**, on both devices: "2 exercises left out" and Undo. Sets logged in between
  are kept, and a session that was closed opens again. Decided on 2026-12-29. Provisional: "Lighter after
  pain" on Training, asked for by `adviser-training`, and that it stands until another session starts.
- **Pain is followed up with questions, only in the repo owner's own TestFlight**, as in the sketch he said yes
  to on 2026-12-29. "Which of these hurt?" when the pain is new, and after Same or Worse. "Did it hurt?" in the
  rest after the first set of one that is lighter. "Right shoulder since last time?" the day after: Gone,
  Better, Same or Worse, chosen over asking what to do in this session. Warning signs come first. Every
  question changes something in the training, and all can be left without an answer, which keeps the
  careful choice. No question sounds like an examination, and no answer names a cause or an injury. Never on
  the Lock Screen, in a notification, a widget or a shared picture. No other build has the code. <https://github.com/olejorgenbakken/ojb/issues/395>
  has what is left before others get it. Provisional: the warning signs are asked
  again after Worse, which exercises hurt is only asked on the phone, "Did it hurt?" on the watch stands
  without the line on what Stabel cannot do, for want of room, the
  answer in a set can be undone until the next set is done, and "Did it hurt?" stands above the time that is left.
- **The next weight can be changed during the rest**, by a tap on the next set, on both devices. Decided on
  2026-12-29. Provisional: on the watch it is the number for the crown, since a watch has no number pad.
- **Skip in the rest ends that rest and nothing else, and moving to another exercise never ends it** (#642).
  That is also when one is swapped or left out. Decided on 2027-01-01. Provisional: a tap within a second after Start, Done and Skip have changed place is ignored,
  since it was for the one that was there before.
- **The plates on each side of a bar are shown**: "20 + 10 each side". Nothing is shown when it is not known what the
  bar weighs. Kilos first. Decided on 2026-12-29. Provisional: they are the plates the figure has on, 25 and 15 kg
  too, and several of one size are "2 × 20".
- **Music on the watch is the system's own Now Playing page**, one swipe from the exercise. The repo owner said yes on
  2026-12-30: "Bygg for klokka". Nothing on the iPhone. The session still opens on the exercise. Provisional: the page is right
  after the exercise, before the one on the whole screen, so it never changes place. It stays open when a rest ends or a
  set is logged with the Action button, and the haptics are felt there. Lowering the wrist goes back to the exercise, as in Apple's
  example. "Not saved" comes in front of it. While it is open the crown and a double tap never reach the exercise.
- **The watch says the name of the next exercise** in the rest before it and in its first set. Decided on 2026-12-29.
- **Why a session is lighter is said before the start**: "Lighter after 5 weeks away". Decided on 2026-12-29.
- **Haptics say that a rest is about to end, that a session starts and that a food is found.** Decided on
  2026-12-29, with a switch for all of Stabel's haptics on both devices, on from the start. A light one comes
  with 10 seconds left, and a firm one at the end. Nothing is felt when a food is not found. Provisional: the
  end of a rest and the start of a session feel the same, since both say "begin", and one feeling has one
  meaning. A found food feels like a logged set, "done". A rest shorter than 20 seconds has only its end.
- **Said no to on 2026-12-29, so not to be proposed again:** keeping the iPhone awake in a session, and
  haptics for holds and stretches, for the planned repetitions reached, for a muscle that is found, for
  turning the body and for more than last time.
- **The Lock Screen shows the weight that was chosen**, and not the planned one. A fault, fixed on 2026-12-29.
- **Said no to on 2026-12-29, so not to be proposed again:** a finished session that saves itself ("Done"
  stays), carrying the time from one food to the next when an earlier day is filled in, and a choice to
  take a break.
- **Reps left can be hidden, on the phone for both devices.** An unanswered set stays unknown; no value
  is selected in advance. Existing answers are kept when hidden. Approved as the alternative
  to timing-derived RiR: "ellers la brukeren velge om RiR skal vises eller ikke".
  The training agent rejected timing-derived RiR: the current watch counter measures neither
  lifting velocity nor a validated relationship with RiR.
- **Repeated Action presses within one second of a completed action are ignored.** Approved:
  "Ignorer nye trykk i ett sekund etter en utført handling".
- **What a plan has, decided on 2026-12-29:** abs count only where they are the main muscle. A plan has a direct
  exercise for abs, and at least two direct sets for the shoulders. Arms may lose a set for it.
- **Size plans use the long version of three exercises:** standing calf raise, seated leg curl and overhead triceps
  extension. Only these three. A plan somebody has does not change by itself. Decided on 2026-12-29.
  Derived: that holds for someone who never chose a goal too, so they keep the week they began with.
- **A chosen muscle changes the plan.** Two short rounds may pay for a long one, and one smaller exercise may be
  exchanged for one with the muscle as the main one. When nothing can change, the app says so. Decided on 2026-12-29.
  Provisional: the words "No more sets for", and that the plan then stays as it was. Refused: one main lift for the
  chosen muscle in strength, and a version on one leg when the weights at home are too light.
- **Strength shows main lifts only, and power also shows the lifts the plan does fast**, when exercises are filtered.
  Decided on 2026-12-29.
- **A set on one side at a time says "each arm", "each leg" or "each side"**, and is timed as both. Provisional:
  the words, and that history does not have them.
- **The length of a session holds when the weights have grown.** Provisional: "40 min now, and up to 58 min as the
  weights grow." where the length is chosen.

## How an exercise is explained

- **How to do an exercise is two to four short points**, with a link to the original.
  Offered and not chosen: the whole text.
- **Write the wger CC BY-SA instructions in our own words**, from the exercise itself,
  not by paraphrasing the source. It is unclear whether the licence permits the App
  Store's copy protection. Write instructions for exercises that have none, too.
  Leave an exercise without instructions if its name does not make the technique clear.
