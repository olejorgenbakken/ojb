# Stabel

Training and food for iPhone and Apple Watch, in `products/stabel`. Everything
here is stated by him unless it says otherwise. The Website section applies only
to `products/stabel/web`; all other sections apply to the app. It is the only
product with these exceptions, and nothing here applies to Media.

The colours and the logo come from the voice `stabel` in `packages/tokens`, and `voices.md` says what
each one means. The icons are in `shared/Icons.swift`.

## What it is for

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
- **One button, "Optimize to goal", makes every change that is needed.** The manual parts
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

## Apple

- **Health is approved, and the platform is to be used in full.** His words: "health integration is
  approved. i want full use of the plattform".
- **The app has to meet what Apple asks for on the App Store, and keep meeting it.**
  `products/stabel/release.sh check` says what is missing.
- **The app is free, with nothing locked and no subscription.** His words: "theres no db to support,
  so no reason to ask for money. I would rather have a tip jar, or/and a one time payment for a
  feature that takes a lot of time or effort". He asked for the tip jar on 2026-12-28.
  Provisional: three amounts, last under Settings and mentioned nowhere else.
  `store/pricing.md` has the rest.
- **The camera is approved for scanning barcodes on food.**
- **Privacy and the note about seeing a doctor are on the page for what is shown.** Approved.
- **The exercise texts from wger are rewritten in our own words.**
- **Food on the watch is information inside Stabel, and nothing is logged there.** His words: "food
  can be reduced to info on the watch, integrated well, without options to add anything about it
  there". There is one watch app.
- **Signing and uploading happen on GitHub, never on the Mac.** His words: "I don't have the ability to
  sign into xcode on this machine because of company policy". `store/testflight.md` has the steps.
- **The app is called Stabel**, on iPhone and on the watch. It is Norwegian for a stack. It was
  Progress until 2026-12-28, when he asked for "all references to the app" to be Stabel, folders and
  identifiers too, on the watch as well. Its target is `StabelWatch`, since the phone has `Stabel`.
- **The identifier is `ojb.stabel`**, and everything inside the app starts with it. His words: "identifikatoren
  skal ikke være party.lmfaole.stabel, men ojb.stabel". It cannot change after the first upload.
- **It has a logo: three slanted slabs, in near black on yellow.** Approved. It is a stack and an S, with
  one slope and upright ends. The drawing is `STABEL_MARK` in `packages/tokens`, and the yellow of
  the icon is the yellow of the app.
- **The brand is not finished.** By the list in `icons-and-imagery.md`:
  - Done 2026-12-28: no app called Stabel in the App Store in seven countries, the app icon seen on
    an iPhone and drawn in every variant, and the name in the app and the listing.
    Also the logo drawn at 16px, in one colour and on yellow, light and dark, and recognised.
  - Partly: names outside the App Store. A web search found no training app, gym or supplement called
    Stabel. The company register and Google Play were not searched. The nearest logos are Solana in
    shape and Technogym in colour. They were not compared side by side.
  - The picture for shared links is yellow with the logo, the name and the main line, decided on
    2026-12-28. It and `apple-touch-icon` are in `web/public/`. Not yet seen in a message or on a
    Home Screen.
  - Open: trademark for name and logo, the icon on a watch, the favicon in a tab, and the
    screenshots. The website is at `stabel.app`. `stabel.no` and `stabel.com` are taken.

## The brand in the app

The brief is his, and he approved how it is used:

- **Three pillars: training, food and recovery.** Training gives the signal and comes first. Food and
  recovery support it. They are never added up to one score.
- **The main line is "Muscle is built between sessions, too."** On the website the lines under it are
  "A strength training app for iPhone and Apple Watch." and "Free. Not yet in the App Store." Decided on
  2026-12-28. The last one changes when the app is there.
- **What was lifted last is shown in the set**, where the next one is decided.
- **A finished session is the logo with one line for each pillar**: what was lifted, what to eat, and
  when the muscles are rested. No trophies and no records.
- **Words are exact, down to earth and calm.** "Off target" and never "missed", "eaten" and never
  "over". Nothing promises a body, or that one thing led to another.
- **The card of the next session begins with the first exercise**: the name of the session, the minutes
  as a button, one line when something differs, "Starts with Barbell bench press, 80 kg × 8" with its
  picture, the rest of the exercises as small pictures that can be opened, Start with one tap, and the
  place with its icon and name. A long name is cut. Decided on 2026-12-29 from four sketches. It has no
  big body, and only the first exercise has its name and weight on it. The weight is the one the session
  would use now, and it is away while a session goes on.
- **The card says what the place changed**: "3 of 6 changed for Hotel". Decided on 2026-12-29.
- **Today has the same order all day**: the session, Take care, The day, Eat next, one thing to answer,
  Helps most now, 7 days. Only the card of the session changes size. Decided on 2026-12-29, with these:
  - The card gets small when a session is done today, or as many as were chosen are done in seven days:
    the finished session, and "Next: Legs" with a quiet Start. Large again the next day.
  - In a session it shows "About 22 min left" and Continue. The exercises and the warning are away.
  - "The day" stands right under the session. A tap on sleep opens Recovery, and one on food opens Food.
  - One thing to answer at a time, and "2 more" opens the rest in Changes. An Undo counts in that number.
  - Helps most now fits the hour: weighing in the morning, sleep in the evening.
  - A visible plus on the rows of Eat next logs what the row shows, with Undo. A tap opens the meal.
  - Eat next stays when little is left of the day.
  - Provisional: with the largest text Start comes before the exercises, so it is not below the edge. The
    small card says "3 sessions in 7 days" when nothing is done today. A tap on "Next: Legs" shows the whole card, the hours are 04 to 11 for weighing and 17 to
    04 for sleep, and the order of what is asked is the place, a missing answer on food, a swap, food setup,
    and then what changed.

Derived, and not confirmed by him:

- More than last time is said by one thing: weight, then sets, then repetitions at the same weight.
  An easy session is not compared.
- Food becomes Weight when food is off, and Today is shown when a chosen tab goes away.
- Steps stand under Training. They are for health, and never a way to eat more.
- What was lifted last is not on the watch, which has no room for it.

## Where it differs from the rest of the repo

| Subject       | Here                                                                                   |
| ------------- | -------------------------------------------------------------------------------------- |
| Who wins      | Apple's Human Interface Guidelines, at their newest, over this skill                   |
| Accent        | Yellow, for what is active, for progress and for muscles that are worked               |
| Other colours | One fixed colour for each area, always with its icon                                   |
| Illustration  | The 3D body, and nothing else. No mascots and no drawings                              |
| Icons         | Everywhere, and as little text as possible. A word stays where an icon is not obvious  |
| Grouping      | By cause: what leads to something stands beside it. The arrow between them is derived  |
| Search        | Never for the whole app. Only where something is chosen, such as a food or an exercise |

| Area     | Colour |
| -------- | ------ |
| Training | Yellow |
| Food     | Green  |
| Sleep    | Violet |
| Heart    | Rose   |
| Weight   | Blue   |
| Pain     | Red    |

**A colour is never the only thing that says something.** A state has a symbol too: a
check when it is fine and an exclamation mark when it is near the limit.

## The website

- **The homepage highlights selected features in an asymmetric bento grid.**
  There is no separate Features page; legacy `/features` URLs redirect to
  `/#highlights`.
- **Bento means visibly distinct cards, not open cells separated by whitespace.**
  Each card uses a flat `--surface` fill and the Stabel `--radius`, with no
  border, shadow or gradient. Every card contains a real simulator screenshot,
  not generated artwork. Card spans vary.
- **The app decides what the homepage shows.** `products/stabel/features.json`
  lists each feature, its words, its place and how the app opens on it. The page
  and `products/stabel/web/capture-screenshots.sh` both read it, so a feature is
  added there and nowhere else.
- **Every screenshot is in Apple's own product bezel, whole.** That goes for the
  cards too. The owner has accepted Apple's licence. The iPhone is black, and
  the watch is silver with a light band. Never crop, tilt, cover, recolour or
  add a shadow to the device, never draw one in CSS, and never commit the bezel
  files themselves. References:
  https://developer.apple.com/design/resources/#product-bezels
  https://developer.apple.com/app-store/marketing/guidelines/#section-products
- **The pictures update themselves.** `products/stabel/web/nightly.sh` takes
  them again at night when the app has changed in `main`, and publishes straight
  to `main` without review.
- **Standout features may break out of the grid as full-bleed sections.**
- **The homepage shows selected differentiators, not an exhaustive feature
  list.** Keep each card to a short heading and one brief sentence.
- **Only advertise implemented features.** Verify claims against the app. The
  Live Activity exists.

**The plates on a bar have the colours of competition plates**: red 25, blue 20, yellow
15 and green 10 kg. They are things and not states, so red there does not mean pain.
Offered and not chosen: grey plates.

## Training

The following were approved for logging on 2026-12-28 and are implemented.
Delivery between real paired devices and VoiceOver on real devices remain unverified.

- **A short wait of unknown length uses the system's own spinner**, such as looking up a barcode.

- **The app asks once, after a session at a place, whether to choose that place when near it.** No position
  is saved before a yes, and a no is not asked again. Decided on 2026-12-29. Provisional: leaving the page
  without an answer counts as asked, and nothing is asked when location is turned off for the app.
- **The same place is chosen on both devices**, and the latest choice wins. The watch shows places by name.
  Decided on 2026-12-29.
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
- **A place chooses from 53 kinds of equipment**, by common names and with cardio machines in a group of their own.
  Decided on 2026-12-29. Provisional: a place saved before keeps the exercises it had, so it can have equipment
  ticked that is not there, such as an ab wheel at home. One tap takes it away. What needs a machine by its own text
  is no longer offered without it.
- **A machine's weight unit is remembered for that machine at that place.** A gym can have both
  kg and lb machines. For an exercise, the last machine used at that place is proposed and can be
  changed.
- **A proposed weight between available steps goes down**, with repetitions adjusted. After
  4+ reps left, when a step up is more than 34% and the minimum repetitions with two left
  would not be reached, the weight stays and repetitions go up. Four reps left means four or
  more, so this is not applied to smaller steps. The 34% limit is the training agent's
  judgement, not a research finding.
- **Machines have separate histories.** The previous machine gives a cautious starting estimate
  based on calculated strength, reduced by 10%, on a new one. Ask once whether older sets
  without a known machine belong to it; the link can be undone.
- **The phone and the watch agree by themselves.** His words, translated: "I want the connection
  to be so good that it does not matter. They talk to each other when they find each other, and
  update each other." A session is started, logged, corrected and ended on either, in or out of
  reach. That a set came after the session was ended is therefore not asked about: it is kept.
- **Of two sessions started apart, the one with the most sets goes on.** His words, translated: "if
  I have logged more on one device than the other, shouldn't the one with the most win?" The other
  waits under All sessions with all its sets. Only a session with a set in the last three hours
  takes over, so a forgotten one waits. Provisional: with as many, the one with the newest set.
- Provisional, chosen by `coordination` on 2026-12-29 and not confirmed by him: the icons at the top
  of the session open "This session", where a tap does an exercise now and a swipe leaves it out,
  with Undo. Swap begins with "Back to" the exercise that was swapped out. A session with nothing
  done in it for 12 hours ends by itself, at its last set. "Another session" on Today chooses one
  before its turn, for this time only.
- Provisional, chosen the same way after he said that there is too much to take a stand on: what
  goes with strength is under Training and not on Today. The repo owner decided on the same day that it
  shows only when there is a pattern, and is counted in the background until then. Pain is one section in Recovery. A meal
  without an exact time is in the list of the day, last when the time is unknown.
- **Training history is shared between phone and watch.** Keep both versions of a conflicting
  edit and ask which is right. Until it is answered, count the set once, use the lower strength
  estimate for the next suggestion, and omit it from records and trends.
- **Reps left on iPhone uses a stepped slider, with a prominent Next button.** Approved:
  "make reps left a slider, with next a prominent button, like on the watch".
  The range is 0 to 4+, where 4 means four or more. Changing it does not log a set;
  Next confirms the displayed weight, repetitions and repetitions left. The controls for
  repetitions themselves stay unchanged.
- **A logged set can be corrected on the phone**, including after the session is finished.
- **A set and a whole session can be removed afterwards**, with Undo and a clear word on what disappears.
  A workout already in Apple Health may stay there, and the app says so. Decided on 2026-12-29.
- **The weight of a set can be typed**, by a tap on the number. The buttons stay. Decided on 2026-12-29.
- **The logging screen keeps the 3D figure and the current set controls.** Approved: "Behold 3D-figuren
  synlig". Last time and the logged sets stand under each exercise in This session. Equipment, Swap,
  Undo, Pain and End stay in More. Decided on 2026-12-29, in place of having all of it under More.
- **Less time today** is chosen by a tap on the minutes on Today, for this session only. What is left out is
  shown, with Undo, the plan does not change, and the same exercises are not cut each time. Decided on
  2026-12-29. Provisional: the times are 20, 30, 40 and so on, it lasts the day, and it is on iPhone only.
- **The same swap made by hand twice is asked about for good**, on the "Swap?" card on Today, and is under
  Changes with the reason and Undo. A no is remembered. Decided on 2026-12-29. What counts as twice is
  settled with `adviser-training` and is in the README.
- **Sync tries again by itself**, also when the app opens and after a failed transfer. An error that lasts
  is still shown. Decided on 2026-12-29. Provisional: it lasts when three in a row have failed.
- **A tap on pain can be undone**, on both devices: "2 exercises left out" and Undo. Sets logged in between
  are kept, and a session that was closed opens again. Decided on 2026-12-29. Provisional: "Lighter after
  pain" on Today, asked for by `adviser-training`, and that it stands until another session starts.
- **The next weight can be changed during the rest**, by a tap on the next set, on both devices. Decided on
  2026-12-29. Provisional: on the watch it is the number for the crown, since a watch has no number pad.
- **The plates on each side of a bar are shown**: "20 + 10 each side". Nothing is shown when it is not known what the
  bar weighs. Kilos first. Decided on 2026-12-29. Provisional: they are the plates the figure has on, 25 and 15 kg
  too, and several of one size are "2 × 20".
- **The watch says the name of the next exercise** in the rest before it and in its first set. Decided on 2026-12-29.
- **Why a session is lighter is said before the start**: "Lighter after 5 weeks away". Decided on 2026-12-29.
- **The watch follows "Another session"** chosen on the iPhone, and the latest choice wins. Decided on 2026-12-29.
- **Said no to on 2026-12-29, so not to be proposed again:** keeping the iPhone awake in a session.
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
  after the favourites, Food shows five until all are asked for, Today keeps its two under Eat next, and a
  favourite no longer asks for a serving, as the row shows the amount that was eaten last.
- **Water is two rows**: how much of the target, with a plus, and one Undo after a change. The row opens
  the history, where the amount per tap is chosen. Decided on 2026-12-29.
- **A whole meal is moved by a tap on its time**, with Undo. Decided on 2026-12-29. Provisional: the time is a
  row on the page of the meal, and what was eaten a little later stays that much later.
- **An earlier weighing can be corrected or removed**, in a list under the chart, with Undo. The food plan
  is worked out again, and weight from other apps is corrected there. Decided on 2026-12-29. Provisional: the
  list has the days the chart shows, only the figure can be corrected, a figure that is over 5 % from
  the nearest one says so, and the limits for the plan are in the README.
- **Servings can be edited, foods can be changed after they are logged, and meals can be saved.**
- **A food shows everything known about it**, not only the macros.

He was asked about these and approved them:

- The food plan is set up the first time it is wanted. It changes at most every fourteen days, by
  at most 250 kcal.
- Four tabs: Today, Training, Food and Recovery. The last three are the pillars of the brand, and he
  asked for the tabs to follow them.
- Correcting a food changes earlier meals too, unless he turns that off.
- Foods to eat more of are never raw meat, fish or beans, and never liver. What is lowest in a week
  is named from four whole days.
- A pattern is only told when it is 99 % sure, and it never changes the plan or the weights.
- The icons are Apple's food emoji, in full colour on a neutral disc. Names are in English, and a
  search in Norwegian finds them too.
- The camera reads the barcodes of foods.
- **Find from package chooses the text itself.** His words, translated: it "should search on text in
  the background, and not show it in the text field before it finds a combination with the best hit.
  Abstract this logic away from the user totally, and be smart."
- A swipe logs the last amount actually eaten; tapping opens a review. The amount is shown before
  the swipe, and the log can be undone. Provisional, chosen by `coordination` on 2026-12-29: this
  holds for usual meals too, in Again. Eat next has a plus in place of it. The row names the foods and grams, so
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

Provisional, chosen while he was away and not confirmed by him:

- Steps and cardio start a little over what was done the last weeks and grow to what research
  advises. Water follows sex and today's training. These, protein and sleep are the same for
  every goal, as research does not tie them to one, and the page says so.
- A day counts as whole with two meals and half of what is burned.
- Training weights never change because of heart rate variability or pulse.
- Only a scanned product shows its pack, when its label is checked.
- While weight is hidden, the only food plan offered is to keep the weight.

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
- **On Training it shows the week's sets**, and rest stands in Recovery alone. Decided on 2026-12-29.
  Provisional: a muscle has its full colour at 80% of the sets the plan gives in a week, and at no
  fewer than four for one that mostly helps. The text says "most of the planned sets", not "enough",
  since 80% is a judgement. In an easy week it says that instead of a count.
- **The seat is round and full when it stands, and tight in a deep squat.** He turned down one that
  was pointed or flat when standing, and one that hung under the thighs. How is derived: the muscle
  is drawn in as the hip bends.
- **It is never cut by the frame it is in.**
- **It stands in an empty room with no decoration.** There is only the body and what it
  trains with. Detailed rooms were built and turned down: they looked uncanny and random.
  One seamless surface is derived.
- **The room depends on light or dark mode, and on the time of day.** This replaces a colour for
  each kind of place. Derived: that the place no longer changes it, and the colours, which are
  near grey by day, rose in the morning, violet in the evening and blue at night.
- **In Recovery the body responds to state: in bed when it is night, at the office when the phone
  is there.** The bed and the desk are the exception from no decoration. Derived: night is 22 to 7
  by the clock and wins over the office, there is no duvet so the muscles are seen, it turns over
  when the most tired muscle is behind, the office is saved with one switch and is not a place to
  train, and the light on the body follows the sun.
- **In Recovery it is never just standing there.** It has a random pose for each visit, "a bit like
  a Mii", as funny and personal as it can be, so the app feels like it has a personality. A tap
  makes it stand up, and all of it can be turned off. Derived: which poses there are, a new one
  every 15 to 20 seconds, calmer ones with tired muscles or outside 9 to 20, and that a second tap
  goes back to a pose.
- **It has things around it in many of the poses, and Z's that move when it sleeps.** The movements
  are natural and nothing goes through anything else in an odd way. Derived: which things, that a
  thing belongs to what the body does, that it crouches on its way down to the floor and up again,
  and that the way between two poses is measured too.
- **Cute, not corny. "Too many easter eggs are no longer easter eggs."** Derived: most poses are
  everyday ones, a striking one comes in 1 of 8 and never twice in a row, the bear is in one of the
  two ways to sleep, and there are no notes, signs or symbols besides the Z's.
- **It wears clothes there, by the time of day, the season, the place and the weather**, cold and
  hot, from WeatherKit. Derived: which clothes, cold below 10 °C and hot above 20 °C as it feels,
  the season when there is no weather, that a tap takes the clothes off so the muscles are seen,
  and that sending the location to Apple Weather is its own switch, off to begin with.
- **The view fills the whole screen when training**, with the controls on top of it.
- **A page or card with the exercise at its top has the colour of the scene.** Grey text on
  it is darker than elsewhere, so it can be read, which is derived.
- **An exercise is shown with its movement wherever it is chosen or comes next**: during a
  rest, in the watch's list of swaps and in a suggested swap. The watch ends a workout with
  the trained muscles on the body.
- **It can be turned, tilted and zoomed.**
- **It is drawn with SceneKit.** RealityKit was chosen first, but it is missing on the
  watch and adds little to a room this plain.
- **The weight on the bar is the weight that is chosen.**
- **Weights let the exercise be seen when they are in front of it**, and they do it
  gently. They open from the middle and keep their edge and colour, which is derived.
- **It never goes through the equipment or itself, and it holds and rests on it
  exactly.** This is measured, and the build stops when a movement is wrong.
- **All exercises get a movement**, and it has to be right and look natural. One without shows
  its muscles, not a movement that is nearly right, which is derived.
- **The equipment is dark in light and dark mode alike**, decided 2026-12-29. In dark mode it is not
  made light to be seen: its edges catch the light. The pictures have texture: knurled
  steel, leather with a seam, rubber, painted frames and cast plates. The texture fades out when the
  picture is small. It is in the pictures only: a figure that moves goes without it, since it made a
  squat about a sixth slower to draw. The body and the equipment stand in the same light.
- **The equipment looks like what gyms have**, and like one gym: the same tubes, pads and weights, in
  the sizes that makers give, on a foot that does not tip. No maker's mark, and nothing yellow.
- **The body moves from one exercise to the next** instead of being swapped. The old equipment draws
  back, the body moves with its muscles changing colour on the way, and the new equipment grows
  around it. It takes about two seconds and nothing bounces.

Provisional, chosen while he was away and not confirmed by him:

- With reduced motion the body is swapped at once.

## Text

- **The font is San Francisco**, the system's own.
- **How to do an exercise is two to four short points**, with a link to the original.
  Offered and not chosen: the whole text.
- **Write the wger CC BY-SA instructions in our own words**, from the exercise itself,
  not by paraphrasing the source. It is unclear whether the licence permits the App
  Store's copy protection. Write instructions for exercises that have none, too.
  Leave an exercise without instructions if its name does not make the technique clear.

## The first launch

- **What the app is used for is chosen in the welcome**, and it says what happens when something is
  off.
- **The welcome is short, and a feature is set up when it is first met.** He asked for both to be
  looked into.
- **Weight, height, age and sex are filled in from Health**, so a person types less, and it must work
  when Health is refused.

Provisional, how it was done and not confirmed by him:

- It opens on what the app is for, in yellow, with the logo. It asks for nothing and is not counted.
- Three pages follow: goal and place, what is shown, and the first session.
- Sessions a week, the longest session and what comes first are changed on the session itself, which
  follows at once.
- Weight, height, age and sex moved from the welcome to the food plan, the only place that uses them.
- Everything is still on to begin with. Calories and nutrients are chosen with the first food plan.
- What is on takes no room before it is set up, other than the one place that offers it.
- One line for each switch says what goes when it is off, before it is turned off.

## What a person can leave out

He asked for the app to be more personal without losing what it is for, and for a way to turn
off what is hard for someone who is sensitive about their body. He has approved these:

- Seven switches: food, calories, nutrients, weight, sleep and pulse, the body, and its poses and
  clothes. All are on to begin with. They are separate, because someone may want protein without
  calories. Reps left came later as the eighth, and is described with the training rules above.
- The page is called Settings, and has the privacy note and the note about seeing a doctor. Shown is the
  heading over what is turned on and off. The switches for the office and the weather are there too, and
  not in Recovery. Decided on 2026-12-29.
- The body stays where it shows how an exercise is done. Elsewhere muscles are their first two
  letters.
- **What is off is not used either.** It is not read from Health, and with weight off the app
  does not offer weight loss or ask for weighing.
- **The phone and the watch have the same settings.** They are changed on the iPhone, decided on
  2026-12-29.

Offered and not chosen: a figure with a more ordinary build.

How the rest works was chosen while he was away, so it is provisional:

- What is off is gone everywhere, also from VoiceOver and from reasons. No empty place, no
  "hidden", and the app never offers to turn it on again.
- The page does not ask why, and there is no "sensitive" mode, since that would name the person
  instead of the choice.
- The switches come before the first body in the welcome, so it is never shown to someone who turns it off.
- Training is unchanged by the switches except Reps left: sets without an answer use completed
  repetitions for progression. Previously recorded answers are retained.
- A plan for losing or gaining becomes one that keeps the weight while weight is off, and comes
  back when it is on again. The app does not change the plan in between.
- A new food plan needs one weight. It is typed once when none is known, and then never shown.
- Height, sex and age are only read for food. Steps have no switch and are always read.

## Sharing a session

He asked for sharing the session just done, like Strava, made for social media and easy before
anything else. He has decided these:

- The branding on the picture is quiet, since a picture that looks like an advert is not shared.
- The body on the picture can be turned off.

How is provisional:

- One picture, 9:16, ready when the page opens. What matters keeps 15% from the top and bottom, so
  it is not covered in a story and not cut when a feed makes it 4:5. There is no choice of format.
- The logo is small, white and in the corner. The name of the app is not on the picture.
- A photo of one's own can be put behind it. It is the one tap that replaces Strava's transparent
  sticker, which has to be saved and placed by hand.
- The choice of body is remembered. Weights are off each time, so they are never shared by habit.
- With Body off under Settings there is no switch for it.
- Few exercises, and "And 2 more" for the rest, since a story is seen for seconds.
- Food, recovery, pulse, body weight, pain and place are never on it, and neither are exercise
  pictures.
- The system share sheet, and no direct button for one service, since Instagram's needs a Meta
  developer account.
- Earlier sessions are under Training, All sessions, and are shared from there too.

He then chose two more pictures from a list of suggestions: progress in one exercise, and the
month. They use the same page and the same picture. How is provisional:

- Progress is shared from the page of the exercise, and only when it has gone up over eight weeks.
- The figure is worked out and not lifted, so the picture says "Estimated one-rep max".
- The gain is always on it, since it is the point. The weights it is between need Show weights.
- The time is from the first session to the last, as it was, and not always "8 weeks".
- A month is shared from All sessions. It is this month, or the one before during the first seven
  days, and another can be chosen.
- A month shows the muscles with the most sets. The more sets, the brighter on the body.
- A month has no total of kilos, since it says little and invites comparison.

## The watch

**One app, Stabel.** The crown changes the number, a double tap takes the likely answer, and
the watch taps the wrist when a rest is over. There was a Food app too, and he chose to remove it.

**It has four pages at most: Today, a suggested swap, Recovery and Food.** The place is an icon on Today, and
the switches are changed on the iPhone. Decided on 2026-12-29.

**Food is one page in it, only to look at**: what is left today of calories, protein, carbs and
fat. What is off under Settings is not there. How is provisional:

- The phone sends the figures, and only those that are on. The watch does not read food from Health.
- There is no page until the phone has sent something, or when there is no plan and nothing eaten.
- Without a plan it says what is eaten, since there is nothing to be left of.
- On a day the phone has not sent, nothing is eaten yet and the targets are the same.

**The watch counts the repetitions**, which he asked for. He has approved these:

- The count replaces the planned number while the set is done, and the crown corrects it.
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

## What a plan rests on

The owner decided that the pages where a plan is made say that it is built on mathematical models
and research, at the very bottom of the page. No page may suggest that a professional has checked
the plan or the movements. The wording is not his own.

## Outside the app

The owner chose these for Siri, widgets and the Lock Screen:

- A shortcut and an iPhone control start today's session. When it cannot be started directly,
  the app opens and shows the next step.
- iPhone widgets show 7 days, training, food, recovery, or content that changes with what is
  relevant. The 7 days widget shows training and food. Widgets do not use Health data.
- The dynamic widget shows an active session first and prioritizes the next session near a saved
  training place. Time, usual meals and the last session also inform relevance. Otherwise food
  comes first when there is an Eat next suggestion, then recovery, then the next session.
- **A widget opens what it shows**, and a session that is going on is not ended by it. Decided on 2026-12-29.
  Provisional: for food or recovery the session page is put away, and is a tap away in the bar at the
  bottom. The Live Activity opens the session too.
- Widgets are never empty after midnight. They show something relevant, or something pleasant
  about night or sleep. The hours (00:00 to 06:00) and the wording are not the owner's own.
- A Live Activity shows the rest time and next set, including the load. The load is marked for
  the system to hide when its privacy setting requires it.
- In a widget only the icon has the colour of its area. In the Dynamic Island the logo is yellow, and
  the smallest view shows the rest, or else the number of the set. Settled by the advisers, not by
  the owner.
- On Apple Watch Ultra, a subsequent Action-button press finishes the set with its current
  values, or skips the rest when resting.
