# Stabel

Training and food for iPhone and Apple Watch.

Training works: the app plans the session, chooses the weights, and keeps what is
logged in a file on the device. Training history, equipment and places are sent between
the phone and watch through WatchConnectivity, without a server or account. Training
on the watch saves each session in Health as a workout.
Reps for an exercise done with one arm or one leg are per side, and the weaker side counts.

Equipment keeps the unit and weight steps printed on it, separately for each place. The library says what each exercise
needs (`library/equipment.mjs`), by the names in `Spot.kit`.
The gym one begins with has the same identity on both devices, so what is added to it is found again, and it
is in the list until another gym is there. The latest choice of place counts on both devices. When something
in the session has no equipment at the place, Start asks first: swap and start, or start as it is.
New place answers for the whole week at once: `Log.week(at:)` in `Spot.swift` says what each exercise becomes
there, and one yes is remembered for every session, and Plan says so. Nothing is saved before it. When equipment
is added to a place or taken away, its page has a button that says how many exercises change. What was said not to
be there is kept.
The six kinds of equipment on the page are those that change the most exercises in the usual weeks. Which they are
is our own count. A machine that is removed is hidden and not deleted, so its sets are still told apart.
Suggestions round down to an available step; entered weights keep their exact physical
value and original unit. Machines, cables and Smith machines have separate histories,
and so have those at each place, since the same number is another weight there. A new one starts at 90% of the calculated
strength, and a cable at half, since the number on one can be twice as heavy as on another. The share is our own judgement.
Sets from before places were kept count at one gym: the chosen one, or the one with most equipment.
On iPhone, a tap on the weight types it, and a tap on the next set does so during the rest. There, "Heaviest here"
keeps it as the most there is at that place: of the barbell, dumbbell or other free weight, or of that machine. The
app then asks for more repetitions, and the same box takes it back. On Apple Watch, a tap on the next set changes its
weight with the crown. The plates on each side of a barbell are shown when the place says what the bar weighs.
Swap is for this time, or for every session at the place with "Not at Gym", which "Back to" and the page of the place
take back. The same swap made twice is asked about for the place when there is more than one. The icons at the top open This session, with last time and the
logged sets under each exercise: a tap does that exercise now, and a swipe leaves it out, with Undo until
the session page is hidden. A tap on a set corrects it, and a swipe removes it. More holds Equipment,
Swap exercise, which also has Do it later, Undo last set, Pain and End session. A session with nothing done in it for 12 hours ends when the app opens, with the time of
its last set. On iPhone, a tap on the minutes on Training chooses less time for that session only: stretches go first, then
sets and exercises that are worth least for the time, and never the first exercise, which can get fewer sets. Heavy ones keep three sets, and fast ones all. What is
left out is shown, the whole session is one tap away, and it is not left out again the next time when something else can be.
Switch, in the card on Training, chooses one before its turn on both devices, where the latest choice counts; the one
that was skipped comes back within the round. The widgets on
iPhone name the chosen one, and a tap on a widget opens what it shows: the session, Food or Training. A session that is put away for it goes on in the bar at the bottom. Finished
sets are editable under Training, All sessions, then the exercise. A swipe there removes a set or a
session, and Log brings it back. A session without a set left is not
kept. What was removed is remembered as removed, so an old copy does not bring it back.
Reps left uses a slider from 0 to 4+. Next logs the set; moving the slider does not.
An untouched slider records no answer. Reps left can be turned off under Settings on the phone.
Debug example and new-user launches do not read or synchronize saved training,
including previously queued training transfers, or exchange shared display choices.
`Store.lastSaveSucceeded` reports
the latest local save independently of sync; `storageProblem` holds a read or write
failure and clears after a successful save.

Both devices end with the same training, in whatever order and however often what they send comes.
`SyncTests` tries that on a thousand random courses. Sets that come after a session was ended are
kept in it, and one that was undone stays so. Sync keeps independent sets from both devices. Conflicting revisions count once and
use the lower strength for the next suggestion, but not for records or trends. Choose
the correct version under All sessions after finishing. Of two sessions
that were started apart, the one with the most sets goes on, on both devices, unless it had no set
in the three hours before the last one in the other. The other waits under
All sessions with its sets. The watch sends the current set's weight, repetitions and chosen reps left
to the phone. A forwarded Action press sends the phone's chosen numbers to the watch. The last
outgoing snapshot is retained across disconnection; a failed transfer is tried again by itself, and when the app opens. An error is shown after three failures in a row, and goes when one gets there. When the other app
can be reached, the latest session also goes at once as a message, since a file can take minutes.
A message from the watch opens the iPhone app in the background. One from the iPhone does not open
the watch app. Example data is never sent. Delivery has not been verified on a real paired iPhone
and watch.

The iPhone shortcut Next Set or Skip Rest can be assigned to the Action button. It starts the
next session, logs a set, skips rest or advances a stretch. If the watch is running a session,
it performs the action and returns a receipt; a paired watch that cannot be reached prevents
the phone from logging blindly. An unanswered press is not retried. On Apple Watch Ultra the
first Action-button press starts the session, and later presses take the next step.
Repeated Action presses within one second of an action are ignored. These controls have not
been verified on physical devices.

The Live Activity has one button, "Skip rest" in a rest and "Done" else. It names the set it was drawn for,
and does nothing but draw itself again when that set was logged or the rest ended in the meantime, also on
the watch. A set logged there has no repetitions left unless they were chosen before, and the session page
says "Set logged" with Undo until something is done after it. A stretch has no button, since it counts down in
the app. iOS only lets a button act when the iPhone is unlocked. On Apple Watch and in CarPlay it is a small card
without a button, and a tap on the watch opens Stabel there.

Pictures under Settings is off to begin with. When it is on, the Training and Recovery widgets and the Live
Activity have a picture. The app copies the ones that are needed to `widget-data/pictures` in the shared
folder, since the extension has none of its own. In a small widget the last line goes first when there is too little room, and then the picture.

Food and weight work too, on the phone, through [Apple Health](#apple-health). The watch shows
what is left to eat today, on a page in Training, and nothing is logged there.
On Food, water is one row, such as "750 of 2,000 mL water", with a plus that logs 250 mL until another amount is
chosen. The row opens the water of today and that amount. The time of a meal is a row on its page, and a
tap moves all of it. What is eaten again is one list,
**Again**, on Food and in Add food: the favourites first, then what is usual at this hour, then the other
saved meals. The plus or a swipe logs what the row says, a tap opens it, and a swipe in Add food makes a favourite. Water logged under Water is
kept on the phone and in its backup, not sent to Health or the watch.
The Add Food shortcut opens food search; the amount is reviewed before logging.

**Search** is a tab for exercises and, while Food is on, for food. Before anything is typed it shows what is usually
eaten at this hour, the exercises of the next session and the muscles. A barcode that is typed is looked up, and
what is not found can be made as a new food.

## What is left

As of 28 December 2026. Remove a line when it is done.

### Needed before release

- **Privacy:** the submitted build and the website have to show the same `store/privacy.md`. Build
  202612281949 has the text at 01f1b24. Every later change needs a new build.
- **App Store pictures:** there are none for iPhone or Apple Watch.
- **Release check:** `to=store` runs it before it uploads. It said Ready at e75b26e. Run it again on
  the `main` that is submitted.

### Only the owner can do

- **Apple:** complete the App Store Connect fields in `store/answers.md` and `store/listing.md`.
  Build 202612281949 was uploaded from `main` at 01f1b24; Apple's processing has not been confirmed.
- **EU:** trader status is yes. Enter the address, telephone number and e-mail in App Store Connect;
  they are shown on the product page.
- **Contact on stabel.app/support:** the law asks for address and telephone number there when tips
  are sold. Set `VITE_ADDRESS`, on one line, and `VITE_PHONE`, with +47, where the website is built,
  and build it again. Until then the page shows only name and e-mail. They are kept out of git on
  purpose. The build does not stop when one is missing. It has to from the day tips are sold.
- **The day stabel.app moves:** read Cloudflare's terms again, since a change is reported for
  15 January 2027, and check that it sets no cookies.
- **Locked files:** decide if a widget may try to open one and be refused by the system, as it does
  now.
- **Provisional choices:** confirm or change those in `.claude/skills/taste/references/stabel*.md`.

### Only a real iPhone and Apple Watch can prove

- **Installing:** through TestFlight, on the iPhone and the paired watch.
- **Repetitions:** counting on real sets, on either wrist, and learning from corrections.
- **Action button:** a whole session on each device, also with the other one away.
- **Sync:** sets, presses and food figures arrive, also after one device was out of reach.
- **Restart:** the logs survive the app starting before the first unlock.
- **Widgets:** on a locked iPhone, after midnight and after a restart.
- **Watch face:** Stabel, Training and Recovery in every size, and that they update by themselves.
- **Pictures outside the app:** on small and medium widgets in every size of iPhone, with a tinted Home Screen,
  on the Lock Screen, and on the card in the Smart Stack of Apple Watch and in CarPlay.
- **Live Activity:** the Lock Screen and its margins, the Dynamic Island, a long rest with the
  iPhone locked, that "Skip rest" becomes "Done" when the rest is over, and both with the watch training.
- **Camera:** barcodes, nutrition labels and package text on Norwegian packs, and that Scan changes between them.
- **Health:** real data with access given, refused and partly given, and no food counted twice.
- **Accessibility:** VoiceOver and Reduce Motion on both, and Voice Control on iPhone. Do not declare
  them in the App Store before that.
- **The card on Training:** a tap on the picture opens the exercises, and each opens its page.

### Can wait

- More one-tap ideas for the watch: none are chosen.
- Other income than tips (`store/pricing.md`).
- Norwegian food names in package results, and two foods with "added," in the name that do not find
  themselves.
- "Matvaretabellen" is split over two lines at the largest text.
- Contrast on the watch has not been measured.
- Widgets can be out of date when the watch logs while the iPhone is locked, until the app next runs.
- 15 small faults in how limbs meet in the 3D movements. The worst is `stretch hamstring`, about 6 cm.

## Run it

Boot an iPhone or an Apple Watch simulator, then run this. `watch` is the
app for the watch:

```sh
products/stabel/run.sh phone
products/stabel/run.sh watch
```

`-example YES` shows eight weeks of made-up training and food that is never saved. Use it with
the rest, since `-session` and `-sets` write to the real file without it. `-sets 4`
logs four sets, and `-quiet YES` asks for no permission.

Pages open directly: `-tab plan|training|food|search`, `-session`, `-pain`,
`-changes`, `-shown`, `-add`, `-tab training -library all` and
`-tab training -exercise barbell-squat` on the phone, `-tab search -look press` for a search, `-show session` and `-top 1` in
Stabel on the watch, where `-top 5` is food. `-tab training -goal strength` opens
the goal, `-targets YES` with it opens the targets, `-minutes 45` sets its length, and `-filter YES` with the library opens its filters. `-aim power` and
`-flexible YES` set the goal of the made-up training. `-at home`, `hotel` or `gym` sets
the place, `-move YES` with `-show session` plays a recorded set to the counter on the watch,
`-sets 5 -rest YES` with it shows the rest after five sets,
`-end YES` scrolls to the bottom of the page on the phone and `-end 0.5` to the middle,
`-muscle Back` with `-tab training` the muscle that is looked at,
`-sun -10` the height of the sun, `-morning YES` that it is rising, and `-eye "0.5 0.2 1"` the turn, tilt and zoom.

`SIMULATOR="My iPhone"` before the command picks one simulator by name, when several are
booted.

`-food NO`, `-calories NO`, `-nutrients NO`, `-weight NO`, `-recovery NO` and `-body NO`
open the app without them.

## The website

`web/` is stabel.app, and `websites.yml` publishes it to Cloudflare when it changes in `main`. `features.json` has each
feature on the homepage: its words, its place, and the launch options that open the app on it.
A feature is shown there once it has a picture.

```sh
products/stabel/web/capture-screenshots.sh   # takes every picture again, in Apple's product bezels
products/stabel/web/nightly.sh install       # takes them at 03:30 on this Mac, when the app has changed
```

The nightly run works in a clone of its own, pushes the pictures to `main`, and shows a notification
when it fails. The log is `~/Library/Logs/Stabel website.log`. The first capture on a Mac downloads the
bezels and shows Apple's licence, so run it in a terminal.

## What was done, and taking it back

**Log**, at the bottom of Plan, lists what was done in the last nine weeks, with what the app changed by itself and
why. A row opens where it is changed, and has Undo, or Redo when it was undone. Undo is there only while
everything is as that row left it, so that nothing newer is lost.

Undo is nowhere else, except where Log does not reach: in a session that is on, such as Undo last set, an exercise
that was left out, pain, or a removed set, which also has it after the session until the app is closed, and on Apple Watch. A row that was swiped has a red
Remove, `RemoveButton`, since the colour of the app would make it yellow.

Nothing reports to the list. `Journal` compares the log and the food at each save with what they were before, and
`Deed` in the core says what differs. One save of food is one row. Edits of the same place, food or choice within
ten minutes are one row too. The first time, the list is filled with the sessions, meals, water, weighings and
pain that are there with a date. A session from the watch has the time it ended, and food that comes from Health
later is not listed. It is in `NotInBackup/journal.json` on iPhone, without positions and without
a weight read from Health, so the app asks before it removes such a weight. A goal and a swapped exercise are
in `Log.changes` already, and are shown among the rest. The switches in Settings, and the choice of a place or a
next session, are not on the list.

**Reset**, under Settings, deletes training, food and weight, or everything, after a question. `Log.cleared` and
`Diary.cleared` hold the date, and nothing from before it is merged or read again. A watch with an older app keeps
its own copy until it is updated, but cannot bring it back on iPhone, since a place has the date it was made. Of a
session that went on on a watch out of reach, the sets done after the reset are kept. Reset cannot be used during a
session on either device, or before the files are read.

## What can be left out

**Settings**, in the bar on Plan, has the page Features, with a switch for each thing that is part of the
app or not. The second page of the welcome has four of them. Everything is on until it
is turned off, and what is off is gone from every page, with nothing about it left. Under Workout is how a session
goes: Rest, Warm-up sets, Reps left and Count reps. Haptics and Pictures, which is off to begin with, stand by themselves. All but Rest, Warm-up sets and Pictures are in `shared/Shown.swift`.

| Off                    | What goes                                                           |
| ---------------------- | ------------------------------------------------------------------- |
| Food                   | Its tab and its part of the week                                    |
| Calories               | Every number of them, the ring, and eaten against burned            |
| Protein, carbs and fat | The bars, and the grams in each meal                                |
| Weight                 | The number, the curve, the goal and the pace                        |
| Sleep and pulse        | Both of them, also in workouts. Training keeps the muscles and pain |
| Body                   | The body, except where it does an exercise. Muscles become letters  |
| Reps left              | The question and displayed answers; recorded answers are kept       |
| Count reps             | The watch does not count or read motion. The crown sets the number  |
| Haptics                | What the app lets the hand feel, on both devices                    |

Sets without reps left use completed repetitions for weight suggestions; no answer is guessed
from watch timing. Reps left is not offered during welcome. The switches are on
the phone, and a choice is sent to the watch by `shared/Pair.swift`, where the newest wins. It
arrives also when the other app is closed, the next time that one opens. Other values can be sent
the same way, each under its own name. Delivery has not been tried between a real phone and
watch: the simulators said that the watch app was not installed.

Rest and Warm-up sets are in `core/Sources/Training/Options.swift`, saved with the training log and joined with the
other device the same way, where the newest counts. They change neither the plan, the sets nor the weights, and the
time of a session follows. Longer is a third more rest. Shorter is a third less, and never under 60 seconds for one joint
or 90 for the others, since [resting over a minute may give a little more growth](https://doi.org/10.3389/fspor.2024.1429789).
The shares and the floors of 60 and 90 seconds are our own judgement. Stretches and the rest after a warm-up set stay as they are. In a
session that is on, a choice counts from the next rest and for the exercises that have not begun. With warm-up sets
off, the first heavy lift of a session says that a few lighter reps first are advised.

What is new or moved in the app is checked against these:

- **Its own switch**: each part asks for its own, such as `Shown.weight.isOn`, and not the whole
  page for one. That includes what VoiceOver says and a reason that names it.
- **Not used either**: what is off is not asked for, not read from Health, not learned from, not
  part of any advice and not sent to the watch.
- **While it is open**: a switch can be turned while the watch is used, so a page or tab that goes
  leaves the person somewhere that is still there.
- **On again**: what was chosen comes back, and is read again.
- **Look at it off**: open it with `-weight NO` and so on, not only with everything on.

Without weight the food plan can only keep the weight, since losing or gaining
has to be followed on the scale. Without food, the weight is in The week on Plan, where a tap opens the earlier ones. A plan that was made for losing or gaining does the same until
weight is on again, and then it comes back as it was.

## The first launch

The phone opens on what the app is for, in its own colour. It asks for nothing, so it is not counted.
Three pages follow. The first asks for the goal and the place. The second has a switch for food, weight,
sleep and pulse, and the body, each with what goes when it is off. The third is the session, which
changes at once with sessions a week, the longest session and what comes first. Everything is chosen
already, Skip leaves it as it is, and it is shown once. It is in `phone/Welcome.swift`. The watch opens
at a session that is ready to start. The rest is explained where it is first used. What is on but not
begun takes no room: food is in The week on Plan once there is a food plan or the first logged food, and sleep, steps and
cardio once something is known about them.

`-new YES` shows it again, and saves no training or food. `-step 0` opens the goal, `-step 1` what is shown, `-step 2` the
session and `-step 3` what comes first, with `-goal strength` or `-place home` chosen, and
`-press start`, `later` or `skip` leaves it from there. `-tab plan`, `-session`, `-sets 1` and
`-rest YES` go past it, to the app, the first set and the first rest.

| Where             | What only a new person sees                 | Until                               |
| ----------------- | ------------------------------------------- | ----------------------------------- |
| Plan, phone       | The assumed goal, if the welcome is skipped | A goal is chosen or training begins |
| Today, watch      | The assumed goal, in place of how rested    | The same                            |
| Food plan, phone  | Calories and nutrients, on or off           | The first food plan                 |
| Reps left, both   | What the number means                       | The first answer                    |
| First set, watch  | Health and motion, asked for by the system  | The permissions are answered        |
| First rest, phone | What the notification is for                | The permission is answered          |

A change to one of these places, a new permission or a new default is not done before it
has been seen with `-new YES` on both devices:

- Start works without choosing anything first, and Skip leads to a session that is ready
- Something new that changes the plan has its page in the welcome, or a default that needs none
- A permission is asked for where it is used, never at launch
- No made-up figure looks like the person's own
- Nothing is explained twice, or after it has been used

Food has `-tab food -show today|week|iron|days|day|plate`, and
`-tab food -add YES -search salmon -show amount|servings|nutrients|nutrient|correct|picker`,
or `-show dish` for a saved meal.

A finished session is shared as a picture. `-sets 9 -session YES -ending YES -sharing YES` opens it.
So are progress in an exercise, with `-tab training -exercise barbell-bench-press -sharing YES`, and a
month, with `-tab training -show sessions -sharing YES`.

## The pages

- **Plan**: how it goes, over time. The goal is on top with a graph of the last eight weeks and where it goes: the
  weight when there is a goal weight, or else the exercise that was done most. Weight that falls too fast or without a
  plan, underweight and little food are told in the same card, with what was done and when to see a doctor. Then one
  suggestion, and the week: each day has an icon for training, food, sleep and steps. It is filled when the goal for the
  day was reached, pale when it was not, a ring for the session that is next, and a dot when nothing is known. Today is
  chosen, and the rows under it are about the chosen day. Log is at the bottom.
  Four weeks in a row with fewer sessions than planned, and at least one in each, gives a suggestion to plan for fewer
- **Training**: now. The session is first, then what hurts, the body with one state for each muscle, the sessions of the
  plan, cardio, steps and sleep in one group, and what goes together with strength once there is a pattern. "Something
  hurts" is last. After a pause of twice the usual days between sessions, and five or more, the session is a short one,
  unless another length is chosen that day. A tap on a muscle opens a sheet with its sets, strength and rest, and the
  body moves in on it
- **Food**: today. What is left, as a ring with a colour for each of protein, carbohydrate and fat, the button to log
  food, water, what was eaten, and what is eaten again. A tap on what is left opens all nutrients and the targets

Only days since the food plan last changed are measured against it. The others are filled when food is written down.
A day has food as planned when the energy is within a tenth of the target and the protein is nine tenths of it or more,
a night is enough from 7 hours, and steps are measured against the goal there is now. Energy that protein,
carbohydrate and fat do not explain, such as alcohol, is grey in the ring when it is over a twentieth of all.
The strength on Plan is the estimated best, as on Training, and the share is the middle one of the exercises followed.
How much it changed is a straight line through all the sessions in eight weeks, without the first ones where every set
had 4 or more left. It takes 5 sessions over 4 weeks, and under twice its error it says "About the same".

- **Search**: every exercise, and food while it is on

Training comes first, and food and recovery support it. They are never added up to one score.

## What is where

- `core/`: how training is decided, without any page. `xcrun swift test` there
- `phone/`: the app for iPhone, with everything in it
- `watch/stabel/`: the app for the watch, with what is left to eat in `Food.swift`
- `widget-data/`, `widgets/`, `widgets-place/`: the shared snapshot, widgets, control and Live
  Activity. `xcrun swift test` in `products/stabel` tests the snapshot rules. The snapshot cannot
  be read while iPhone is locked, so a widget plans a week ahead each time it reads. A later day
  drops what belonged to the day it was saved
- `reps/`: the network that counts repetitions, and how it is made
- `shared/`: the 3D body, how it moves and the icons
- `brand/`: the colours and the logo, written by `pnpm generate:tokens`
- `library/`: the exercises, and how they are merged
- `body/`: what the body is made from. `body/bake.sh` rebuilds it and takes the
  pictures in `stills/` and `moves/`. `body/pictures.sh` takes the ones `moves/` is missing,
  a small one of each movement for the lists. With `all` it takes every one again, and the equipment
  alone, light and dark, from `body/things.swift` into `phone/kit/`. `body/film.sh` films them.
  `shared/Theatre.swift` is its light and camera, for the apps and the pictures alike, and
  `shared/Space.swift` is the empty room and its light, and
  `shared/Platform.swift` is what the exercises stand on during a session on the phone

## Release

`Stabel.xcodeproj` builds everything. A folder is a part of the app, so a new Swift file needs no
change there. The project goes to
the App Store as one app: Stabel, for iPhone with the watch app inside it. Its icon is
`watch/icons/AppIcon.icon`, for both.

```sh
products/stabel/release.sh check
```

It builds without signing and says what App Store review would stop. Signing and uploading happen
only on GitHub, in `.github/workflows/stabel.yml`, because the key is in the secrets there:

```sh
gh workflow run stabel.yml -f to=testflight
```

`testflight` sends a build that only the team can install, also while the listing is unfinished.
`store` sends one that can be submitted, and stops at whatever `check` finds. `setup` tries the key
and registers the identifiers in the Xcode project with Apple, which the uploads do too, so a new
extension needs nothing by hand. `archive` builds
without uploading, to test the workflow. All of them are only started by hand, and what uploads stops
unless it starts on `main`. With `-f app=backrow` they do the same for Backrow.

`preview` builds a branch for the simulator, with the watch app inside, and keeps it for one day.
Use it to try a pull request before it is merged:

```sh
gh workflow run stabel.yml --ref <branch> -f to=preview
gh run download <run id> -n stabel-simulator
unzip Stabel.zip
xcrun simctl install "Shared iPhone" Stabel.app
```

It cannot be installed on an iPhone. That takes `testflight`, after the merge.

- `store/testflight.md`: what has to exist before the first upload, and how it gets to the iPhone
  and the watch
- `store/listing.md`: the texts on the product page
- `store/answers.md`: privacy, age rating, notes for review, and where each of Apple's rules is met
- `store/privacy.md`: the privacy policy. The app shows the same file
- `store/pricing.md`: how the app earns, and what the tip jar needs in App Store Connect
- `store/Tips.storekit`: the tips, for trying them in Xcode without paying

Change `privacy.md` and `answers.md` together with anything that reads new data or sends
something.

## The watch face

`watch/face` has three complications, each as a circle, in a corner, as a line or in a rectangle:

- Stabel shows the logo, and opens the session for today or the one that is going on.
- Training shows the next set with its weight, and opens the same.
- Recovery counts the muscles that are recovering, and opens the muscle list.

None of them starts a session, since a tap there may be a mistake. The watch app writes what Training and
Recovery show to the app group, and the watch face only reads it there.

## How repetitions are counted

The watch counts from how the wrist moves. `core/Sources/Training/RepCounter.swift` does it on
the watch. Of the movement, a set keeps only the count (`Felt.swift`). The movement itself is not
kept or sent, and nothing is said about form.

- A small network says when repetitions are being done, since walking and picking up a weight
  look like repetitions too. Within that time the tops of the movement are counted
- The number is live, with a watch beside "reps". Turning the crown on it wins for that set
- A count under half of the plan, and at least 4 below it, more likely missed than the set did. The
  planned number then stands, with the count small beside the watch symbol, and a tap on it uses the
  count. The checkmark logs the planned number. Both limits are judgement and are not measured
  (`Felt.swift`). So each set begins with the plan, and the count takes over at about half of it
- When the movement is too uneven to count, the planned number stays, and the set is kept without a
  count
- If motion sensing fails, the partial count is discarded and the planned number returns without the
  watch symbol. A number already changed with the crown stays
- A pause of up to 8 seconds is within the set. That is chosen from the recordings
- Short repetitions count like the others
- The iPhone is told the weight and the count (`NextSet.swift`), so a set that is logged there gets
  them too. A number that was changed on the iPhone stays
- A press that logs without the set being seen goes through `Store.press()` on the iPhone. When
  the watch app is running with a session, the watch carries it out and answers with what it did,
  so it is done once. When it has no session, the iPhone does it. When a watch with the app cannot
  be reached, nothing is logged, and the answer says whether it last said that it is training

Where it cannot count, the planned number stays, as before:

- The hands are still or on the frame, as in pull-ups, leg press and leg curls.
  `Exercise.movesWrist` has the list
- Lunges and one leg at a time. The number is for each side, and the watch feels both legs
- The screen went to sleep during the set, and Health was not allowed. Only a workout may go on with
  the wrist down, so `watch/stabel/Awake.swift` starts one for the session. It is saved in Health
  with heart rate and energy, unless no set was logged. With sleep and pulse off when the session
  starts, heart rate is left out, but the watch still measures it and keeps it in Health. It may end a
  workout in Apple's own app
- Another app started a workout during the session, which ends this one. What was done until then is
  saved in Health, the sets stay in the log, and the watch says so. It does not start a new one for
  that session, since that would end the other app's

`Awake.shared.follow()` makes the workout match the log: it starts, goes on or ends. Whatever starts a
session calls it after `Store.shared.start()`. It answers false when no workout is running, as when
Health was not allowed. After a crash it goes on with the workout that was running.

### What it learns

When the number is changed, the difference from the count is kept with the set. When the last three
counted sets of an exercise were wrong in the same direction, the smallest of those differences is
added to the next count. More than 3 is not used, since that set was not felt well. A set where the
count is far below what was logged, by the limit above, is left out, since the count was set aside.

The network itself does not change. Training its last layer on a person's own sets was tried on the
recordings, and made it worse: from 83 % within one to between 72 and 78 %. The rule above has
only been tried in a simulation. A watch that is always 2 off went from 19 to 57 % within one there,
and one with nothing to learn stayed at 82 %.

### How good it is

Measured with `reps/check.swift` on people the network was not trained on, 1,137 sets:

| Off by    | Sets |
| --------- | ---- |
| Nothing   | 50 % |
| 1 at most | 82 % |
| 2 at most | 87 % |

Since then a set that is too uneven shows the planned number instead. That was measured with a copy
of the counter in Python, on the same 1,137 sets and with networks trained again, and not with
`check.swift`. Of the 89 % of the sets that were shown, 58 % were right, 88 % were within one and
93 % within two. With all sets counted, the copy had 54, 83 and 88 %.

Within one it is right in 89 to 96 % of the sets of curls, 82 % of shoulder presses and 77 % of
chest presses. In 1,797 minutes of something else it counted fewer than 4 in 73 % of them.

The recordings were made with a sensor on the right arm. It has not been tried on a watch, or on
the left wrist, so the figures there are not known.

### Making the network again

The recordings are `exercise_data.50.0000_multionly.mat` from
[Microsoft's Exercise Recognition from Wearable Sensors](https://github.com/microsoft/Exercise-Recognition-from-Wearable-Sensors),
94 people, under the licence in `reps/LICENSE`. `reps/set.bin` is a set from them, for the tests.
`steps.py` reads them, `train.swift` makes `network.bin` in about a minute on the GPU of a Mac,
and `check.swift` measures. Each says at the top how it is run.

## How training is decided

Nothing is guessed by a language model. All of it is in `core/`, and the numbers there
are chosen by us from common practice, not measured on anyone:

- The weight goes up when every set reaches the top of its range with reps left
- When it is not recorded how many repetitions were left, it stays unknown and is never guessed,
  also not from how fast they were. Then only the repetitions done count: the weight goes up a
  step when every set reaches the top of the range, down a step when all are under it, and
  otherwise the next time is one repetition more. During a session it only changes when a set is
  two or more outside the range. The change over time is then measured by repetitions done for
  every session compared, so that a missing answer does not look like less strength
- Without a weight the repetitions go up instead, and strength is followed in repetitions. With
  a weight added, the body counts as 70 kg for everyone, so losing weight does not look like
  losing strength
- The first weight of an exercise is a careful guess, and the first session corrects it
- After a break from an exercise the weight is 10 % less when it lasted over 3 weeks, 20 % less
  over 3 months, and 30 % less over a year. After five years it starts as a new exercise.
  Over 3 months the sets are halved too, unless something else has trained the same muscles.
  [More is lost the longer the break](https://doi.org/10.1111/sms.12047), and
  in the one study of the thigh, the muscles
  [got as sore as the first time](https://doi.org/10.1111/sms.70381) after 12 weeks. No study gives
  a curve, so the steps are our own judgement
- When the same exercise is swapped for the same other one by hand two times in a row, at the usual gym and not
  for pain, the app asks whether to change the plan. It does not ask when a muscle would get under 4 sets a
  week or one that comes first would get fewer. After a no it waits 16 weeks and two new times. The limits
  are our own judgement
- After 16 weeks where the strength in an exercise is flat or falling, the app asks whether to swap
  it, at most once a month. A break starts the 16 weeks over, and does not lead to an easy week.
  Nothing is swapped without a yes, and after a no it waits 16 weeks. The limits are our own judgement
- A week is made easier when most exercises get weaker
- Pain lowers the weight to 90% of what was lifted before it, or leaves the exercise out, for up to seven days. For
  a knee, a shoulder or the lower back, what moves the joint counts too, such as a pull-up, and for a shoulder
  what is done with the arms overhead or hanging.
  It is 90% of the same weight each time, and never more than the last time it hurt. In the middle of an
  exercise, the sets that are left go to 90% of the last one, once in a session. What has nothing lighter has
  one set fewer
- The first time after pain is 90% too, and Plan says "Lighter after pain". The next goes back to the weight
  from before when every set had enough repetitions with 2 or more left. It is the full weight at once only
  when the pain was said to be gone and the exercise was done at 90% while it hurt. After more than three
  weeks of pain, it starts with the last weight and goes on from there. What is lifted with pain counts neither as weaker nor as
  standing still. No study was found behind these figures: they are our own judgement
- Before the app kept when a pain began, each time it was told took 10% off the last weight. Such falls are
  recognised when the file is read, and the first of them is when that pain began. So the weights from before
  it are found, unless it hurt for more than three weeks or has been over for nine.
- **Only in the build the repo owner gets,** pain is followed up. The code is inside `#if OWN`, which only
  `release.sh testflight` and Debug set, and the tests of the core, and `release.sh` stops when it is in another build. What is left
  before others get it is in <https://github.com/olejorgenbakken/ojb/issues/395>. There:
  - Each new pain asks for warning signs. With a yes, all that uses the place is left out until it is said to be
    gone or the question is answered again. Which sign it was is not saved. It is asked again after Worse, and when
    the pain is told to be stronger
  - "Which of these hurt?" has the exercises that use the place, on the phone. What hurts is left out, and what
    does not stays at 90%. What is not answered is as above
  - "Did it hurt?" comes in the rest after the first set of one that is lighter. After a no, the next session
    has the usual weight. After a yes, the next set is lighter and it is asked once more, and a second yes
    leaves the exercise out until it is said which exercises hurt. After a yes and then a no, it is at 90% the next
    time too
  - "Since last time?" comes the day after a session that used the place, or after a week. After Worse, all that
    uses it is left out until it is said which exercises hurt. Pain does not end by itself
  - What was left out comes back at 80, 90 and 100% of the weight from before, and what was lighter at 90 and
    100%. Each is done again until every set had enough repetitions, with 2 or more left when that is known.
    After more than three weeks,
    what was left out goes on from 80%, and what was lighter from its last weight. The steps are our own judgement
  - With Same or Worse two weeks after it began or was better, or with Worse twice, it says to see a doctor
- What was told about pain can be undone, on both devices, until another session starts or something else is
  told. Exercises, sets and weights are as before, and the sets done since are kept

Except for the swap and what "Follow this plan" does, the app does this by itself. It always says why, and
every change can be undone.

### The goal

One main goal, muscle, strength or power, with flexibility and balance as additions to any of them.
Balance is offered from 65, and to those whose age is not known.
A new goal starts with the next session. One button, "Follow this plan", makes every change
the goal, the priorities and the length need. What changes can be read before it is pressed,
and all of it can be undone at once in Log.

| Goal        | What the plan does                                              | From                                                                                                                                |
| ----------- | --------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| Muscle      | About ten sets or more a week for a muscle, light or heavy      | [ACSM 2026](https://doi.org/10.1249/mss.0000000000003897)                                                                           |
| Strength    | 3 to 5 heavy repetitions, first in the session, two days a week | ACSM 2026 and [Pelland 2025](https://doi.org/10.1007/s40279-025-02344-w)                                                            |
| Power       | 3 fast repetitions, far below the heaviest weight               | ACSM 2026                                                                                                                           |
| Balance     | A minute on each leg after the session                          | [World Health Organization](https://doi.org/10.1136/bjsports-2020-102955), three days a week from 65. How long is our own judgement |
| Flexibility | Holds of 60 seconds after the session                           | [Ingram 2024](https://doi.org/10.1007/s40279-024-02143-9), about half of the most that is known to help                             |

A muscle that helps counts as half a set, as in Pelland. Abs count only where they are the main
muscle, since they hold the body still in most lifts without being trained by it. That is our own
judgement. The hamstrings do not count in squats, leg presses, lunges, split squats, step-ups and hip
thrusts. They hardly grew in [squats](https://doi.org/10.1007/s00421-019-04181-y), nor in [hip
thrusts](https://doi.org/10.3389/fphys.2023.1279170), and the rest is judgement. The shoulders count as
helping in every row, also by judgement. `helpsIn` in `library/facts.mjs` has both. There is no goal for endurance,
because ACSM found too few comparisons to build one on.

### The muscles that come first

Any of ten muscles can come before the others: chest, shoulders, biceps, triceps, back, abs,
quads, hamstrings, glutes and calves. Chest, biceps and triceps do until something else is
chosen. These ten are the ones the plans train directly. The library can also be opened for
forearms, traps, lower back, obliques and inner thighs.

- `Fit.swift` tries other sessions for the muscles that were chosen, and moves sets to them
  within a session. Two short rounds can pay for a long one, and one exercise for a single joint can
  be exchanged for one with the chosen muscle as the main one. Heavy sets, fast sets and stretches are
  never moved
- What comes first never gets fewer sets than without a choice. When it gets no more, the plan stays as
  it was, and the page says "No more sets for" with the muscle
- A muscle that already gets about what helps changes little, as chest and arms do for size

### The number of sessions

Two to five sessions a week are chosen with the goal, and five are there to begin with. Growth
follows the sets in a week and not how many days they are spread over
([Schoenfeld 2019](https://doi.org/10.1080/02640414.2018.1555906)), so with fewer sessions each
of them trains the whole body or half of it. Every muscle is trained twice a week and gets four
sets or more. Two sessions give fewer sets in all than five, and "The training week" shows how many.

A plan has a direct exercise for abs and two direct sets or more for the shoulders. The front of the
shoulders works in every press, but the side and the back were [much less
active](https://doi.org/10.2478/hukin-2020-0033) in a bench press, in one study that measured activity and
not growth. Two is our own judgement.

Size plans use the exercise that trains the muscle when it is long for three muscles, where studies found
more growth: [calves](https://doi.org/10.3389/fphys.2023.1272106),
[hamstrings](https://doi.org/10.1249/MSS.0000000000002523) and
[triceps](https://doi.org/10.1080/17461391.2022.2100279). Across all exercises the difference is
[trivial](https://doi.org/10.1055/a-2615-4935), so the others are chosen without it. Two sessions a week
have dumbbells for the bench press, since warming up for a second heavy bar takes the time of the sets.
They also have two sets of leg curls, so that the hamstrings get four sets without the squats.

### The length of a session

The wanted length is chosen with the goal, from 30 to 90 minutes and 60 to begin with.
`Fit.swift` finds what to change, the page shows it, and nothing changes before it is
accepted. What was accepted is stored, so a plan never changes by itself later. Someone who has begun
without choosing a goal keeps the week they began with, and a goal from before every plan was stored
keeps the usual week as it was then (`Program.before`). The better exercises come when
something else is chosen in the goal. All of it is worked out once for each choice, away from the screen

- Growth follows the square root of the sets in a week (Pelland 2025), so what is lost for
  each minute saved can be calculated. The least costly change is made first
- No muscle goes below four sets a week, or gets more than 18 because there is time left
- The first exercise in a session, the fast sets and three heavy sets always stay. One of five fast sets
  can go when nothing else is left. When that takes longer than wanted, the page says how short it gets
- An exercise done with one arm or leg at a time takes the time of both sides, 80 seconds for a set and
  30 for a fast one, and the text says "each arm", "each leg" or "each side"
- The first sessions are short, since light weights need no warming up. A plan is fitted to what it takes
  with heavy ones, and the page says both. A fast lift has one warm-up set, as it is light in itself

That what comes first counts three times, that a lost set for another muscle has a small price
of its own, and that a stretch weighs the same as a set, are our own judgement and are not
measured. How long a session takes is an estimate too, and so are the seconds.

### Which exercise can stand in for another

`Swap.swift` compares what is known of two exercises: muscles, movement, equipment,
joints, load on the back, length of the muscle, level, and whether the chest is trained up, straight
ahead or down. The method is
[Gower's similarity](https://doi.org/10.2307/2528823), where an unknown is left out and
not counted as different. How much each trait counts is our own judgement and is not
measured. How well known an exercise is says only which of two that are as alike comes first,
and one without an explanation comes after the good matches that have one.

When the best match at a place is under 0.6, nothing there does the same, such as a leg extension at a
hotel. Then the exercise is left out, and its sets go to another in the session with the same main muscle,
up to five sets for one exercise. Heavy sets are not a place for them: when only a heavy exercise is left
the sets are left out, and "Left out" says so. When the week then has under four sets for the muscle, the
heavy one gets up to four. When the goal changes it is asked about again. Without any the best match is used. The limit is our own judgement.

The first weight after a swap is 85 % of what the old exercise says, or 70 % to a front squat
or an incline bench press, where [less](https://doi.org/10.3389/fphys.2025.1727141)
[is lifted](https://doi.org/10.1515/hukin-2017-0047). It is only worked out between
exercises named as alike in `Swap.alike`, such as a bench press and an incline one. It is
used when the old one was done in the last 21 days, and not with pain, in an easy week or
for fast sets. All else starts light and climbs with the sets. The shares and the list are
our own judgement.

## The exercises

`library/exercises.json` is three open sources merged to one library, where an
exercise is there once with its other names. `node library/build.mjs` rebuilds
it and says how many there are. It fails on a word it does not know, so
`library/words.mjs` is where a new muscle, equipment or spelling is added. `library/corrected.json` has
what was read in the texts and is wrong in the sources: what is done one side at a time, which muscles help,
how many joints move, and how long the muscle is.

- [MoveKit](https://github.com/movekit-dev/exercise-database): names, muscles and
  equipment. CC BY 4.0
- [free-exercise-db](https://github.com/yuhonas/free-exercise-db): names, muscles
  and equipment. Public domain
- [wger](https://wger.de): more exercise names, muscles, equipment and links, and
  instructions where the source text is CC0. Other wger data remains attributed
  to its source

The library is made partly from wger, so it is shared under the same licence,
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). The website has it at
stabel.app/exercises.json, copied from here when it is built, and stabel.app/library
says what it is made from. `credits` holds the name, author, address and licence of
each wger exercise in it, for the licence and not for the app. `isFromHistory` marks an
author found only in wger's history, and without `by` wger gives none.
`library/build.mjs` stops on a wger licence that cannot be shared this way.

Track instruction licences and provenance through the whole build:

- `library/short.json` stores instructions by source id. `own/` marks text
  written from the exercise itself; the source link still identifies the exercise.
- `library/build.mjs` admits only text marked `own/` and CC0 wger instructions, so
  a rebuild cannot restore excluded text. The licence is that of the text, which in
  wger is not always that of the exercise. Keep source and licence metadata in
  `howFrom` for included source text.
- free-exercise-db does not say where its instructions come from, so none of them
  are used. The ones here were written by a language model from the name, muscles
  and equipment alone, without seeing the old text.
- Keep wger credited on the Sources page for its names, muscles, equipment and
  links, even when its non-CC0 instructions are excluded. Keep Store statements
  aligned with the instruction text actually included.

Instructions are two to four short points. The CC0 texts were shortened from their
source by a language model. All were checked for length and figures, not by anyone
who teaches lifting. `null` marks an instruction withheld, and `TRAINS`
corrects a source that names the wrong muscle.

An `own/` entry set to `null` holds back instructions. The following names do
not identify a single technique clearly enough:

- Abdominal stabilization
- Abdominals stretch variation four
- Abdominals stretch variation one
- Abdominals stretch variation three
- Abdominals stretch variation two
- Adductor / groin stretch
- Adductor slide (slider adduction test)
- Alternate walking
- Anti-gravity press
- Approach jump
- Arm and neck stretch
- Arm raises (T/Y/i)
- Band d2 flexion
- Banded shoulder drills
- Barbell silverback shrug
- Barbell triceps extension
- Bear walk 2
- Bench dips on floor
- Bent high pulls
- Bizeps curls trifecta
- Black widow knee slides
- Blaze
- Body-up
- Bodyweight biceps curl
- Braced squat
- Butterfly narrow grip
- Butterfly Superman
- Cable back pressure
- Cable kickback
- Cable press around
- Cable side pressure
- Cable tri extension, internal rotation
- Cable triceps press
- Cat plank
- Chain handle extension
- Core rotation
- Crossbody hamstring stretch
- Curl, with shoulder elevated
- Decline push-up depth jump
- Delt stretch
- Depth jump leap
- Drag pushdown
- Dragon squat
- Drop curl
- Dumbbell frog press
- Dumbbell shoulder rotations
- Dumbbell Superman
- Dumbbell upper chest variation
- Dynamic planche
- Dynamic side hold
- Elephant walks
- Extended range single-arm kettlebell floor press
- External rotation stretch
- Flexor incline dumbbell curls
- Front pull narrow
- Front pull wide
- Front raise and pullover
- Full sit outs
- Glute drive
- Hamstring chokes
- Hamstring kicks
- Hercules pillars
- High row
- High-cable lateral raise
- Hip hinge
- Horizontal shoulder flexion stretch
- Horizontal traction isometry
- Incline bench pulldown
- Incline shoulder press up
- Incline static hold
- Inverted lat pulldown
- Iron cross
- Iron crosses (stretch)
- Kettlebell assisted Bulgarian split squat
- Kong curl
- Kreis press dumbbell
- Lat pull dumbbell
- Lateral push off
- Lateral walk
- Leg and hip stretch
- Leg raise
- Leg raises, standing
- Leg swings
- Leg wheel
- Levitation crunch
- Linear 3-part start technique
- London bridges
- Lunge sprint
- Lying dumbbell curls
- Machine goblet sissy squat
- Mb throw
- Medicine ball booklet crunch
- Mentzer pulldown
- Modified pulldown
- Negative crunches
- Omni cable cross-over
- Overhead press isometric
- Preacher curl, externally rotated
- Preacher curl, internally rotated
- Pullback
- Quadratus lumborum stretch
- Quick leap
- Reach ups
- Rocking triceps pushdown
- Rocky pull-ups/pulldowns
- Rope pullover/row
- Rotator cuff endurance test (internal rotation, resistance band)
- Round the world shoulder stretch
- Row
- Scissors
- Seated corkscrew
- Seated W curl
- Shoulder raise (dumbbell)
- Shoulder width three-point push-up
- Side straight-arm pulldown (cable)
- Single dumbbell raise
- Single-arm cable fly
- Single-arm kettlebell para press
- Single-cone sprint drill
- Single-leg side glute press
- Sit-up elbow thrust
- Skipping, standard
- Splinter sit-ups
- Squat with plate movers
- Standing wall shoulder opening stretch
- Supine press
- Suspended crossess
- Suspension clock press
- Suspension inverted biceps curl
- Suspension inverted shoulder press
- Suspension power pull
- Suspension resisted rotation
- Suspension shoulder scarecrow
- Suspension split fly
- Suspension sprinter start
- Toe taps
- Toe touch
- Towel Superman
- Trap press
- Triceps extensions on cable
- Triceps extensions on cable with bar
- TRX gorilla biceps curl
- TRX obliques
- Tyson push-ups
- Upper back
- Upper external oblique
- W-raise
- Walking bridge
- Wall drills
- Wall-hold rotation
- Wrist rotations with straight bar

These are also withheld, because they put a loaded bar at or behind the neck:
Barbell guillotine bench press, Behind-the-neck press, Bradford/rocky presses, Lying
close-grip barbell triceps press to chin, Neck press, Push press behind the neck,
Wide-grip pulldown behind the neck and Wide-grip rear pull-up.

Exercises are the same when their names are, when a source says so, or when
`JOINED` does. Different resistance is always another exercise. One where no
source names a muscle is left out. A rebuild reads the checked-in
`exercises.json` to retain existing IDs and source order. It stops if an existing
exercise disappears, splits or joins another, rather than changing the IDs used
by workout logs.

`library/moves.mjs` ties an exercise to its movement, 1,387 of 1,850. Rules read the name and
the equipment, `EXACT` and `SHOWS` name the ones the rules cannot. Exercises that are done the
same way share one. A movement that `body/fit.sh` stops is not used, and `library/checked.json`
has the result. An exercise without a movement shows its muscles, never one that is nearly right.

`library/facts.mjs` adds what the sources do not say: the movement, the joints that
bend, how much is asked of the back, how well the body is supported, and whether the
muscle works long or short. These are rules written by hand from the name and the
equipment, not measured. Filters and swaps are built on them. An exercise with an
unknown trait is never said to be easy on anything.

Whether an exercise works several joints or one decides its repetitions, rest and first weight.
The sources say so for 998 of the 1,445 strength exercises. For 344 of the others, `jointsOf`
works it out from the joints that bend, and it agrees with the sources in 845 of the 880 it can
answer. It never replaces what a source says. The last 103 are left out: those that are held,
stretches the sources have as strength, a few whose name does not say enough, and the movements
the sources disagree about, which are braces, hip extension, hip flexion, pullovers, back
extension and trunk rotation. They get the repetitions and rest of an exercise for one joint.

A push-up on dumbbells or kettlebells is loaded with the body, and what the hands are on is
something it needs. `LOADED` corrects the resistance where the source has the wrong one.

## The food

The plan starts at resting energy from weight, height, age and sex
([Mifflin and others](https://doi.org/10.1093/ajcn/51.2.241)) and activity
([National Academies](https://doi.org/10.17226/26818)). Such a formula
[misses by a lot for one person](https://doi.org/10.1038/s41598-024-66767-7), so once there
are enough whole days of food and enough weighings, the app works out what is really burned
and moves the plan towards it. It changes the plan by itself, says why in Log, and
each change can be undone.

Before a target, a limit or a piece of advice about training, food, sleep, steps or weight is
added, changed, moved or reworded: find the newest systematic review or guideline, and check
that it has not been corrected or withdrawn. Note who it studied and how sure it is, and use it
only for what it measured. The source for steps is about health, so steps are not advice about
energy. Say what is our own judgement. Give no advice where the source does not hold, such as
for someone under 18, pregnant or ill, or with an eating disorder. Put the source here and in
the app, and test the limit.

| What          | Rule                                                                 | From                                                                                                                                        |
| ------------- | -------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| Losing weight | Half a percent a week, at most 500 kcal under a day                  | The 500 from [Murphy and Koehler](https://doi.org/10.1111/sms.14075)                                                                        |
| Protein       | 1.6 g for each kilo a day, 2.0 when losing                           | [Morton](https://doi.org/10.1136/bjsports-2017-097608), [Refalo and others](https://doi.org/10.1519/SSC.0000000000000888)                   |
| Fibre         | 25 to 35 g a day                                                     | [Nordic recommendations 2023](https://doi.org/10.6027/nord2023-003)                                                                         |
| Steps         | Up to 7 000 a day, 8 500 when losing                                 | [Ding and others](<https://doi.org/10.1016/s2468-2667(25)00164-1>), [Saadeddine and others](https://doi.org/10.3390/ijerph23040522)         |
| Water         | 2 L a day for men, 1.6 L for women, 0.5 L more for each hour trained | [EFSA](https://doi.org/10.2903/j.efsa.2010.1459), [ACSM](https://doi.org/10.1249/mss.0b013e31802ca597). The half litre is our own judgement |
| Sleep         | Advice under 7 hours                                                 | [AASM and SRS](https://doi.org/10.5665/sleep.4716)                                                                                          |
| Bedtime       | Advice when it moves more than 90 minutes                            | [Huang and others](https://doi.org/10.1016/j.jacc.2019.12.054)                                                                              |
| Cardio        | Up to 150 moderate minutes a week, a hard one counts twice           | [World Health Organization](https://doi.org/10.1136/bjsports-2020-102955)                                                                   |
| Strength      | Advice under 2 sessions a week                                       | [American College of Sports Medicine](https://doi.org/10.1249/mss.0000000000003897)                                                         |

The 2.0 when losing is 1.9 rounded up, where those who lifted on average kept their fat-free mass in
[Refalo and others](https://doi.org/10.1519/SSC.0000000000000888). They call it exploratory, and
studied people who were about 19 to 32, had lifted and did not have obesity. For others the figure
is our own judgement. That more protein helps with overweight too is from
[Belfield and others](https://doi.org/10.1016/j.ajcnut.2026.101542), who compared about 0.8 with
1.25 g and found a small difference.

The pace, protein, fat and fibre can be chosen in Your plan. The fastest pace for losing is 0.7 % a week, from
[Garthe and others](https://doi.org/10.1123/ijsnem.21.2.97), and never more than 500 kcal under what is burned.
Protein goes from 0.8 to 3 g for each kg, near the range in
[Jäger and others](https://doi.org/10.1186/s12970-017-0177-8). There are always 50 g of carbohydrate, as those who
lift lost more fat-free mass with next to none in
[Ashtary-Larky and others](https://doi.org/10.1080/10408398.2021.1890689). The exact limits are our own
judgement. A date never changes the food.

The targets are in Your plan, under Steps, cardio, water and sleep. Another training goal moves the food between keeping and
gaining weight, shown first and possible to undo, and never begins or ends losing weight. Energy is
learned from the food and the weight. Steps start a little over what was walked in the two weeks
before this one, as in [Adams and others](https://doi.org/10.1371/journal.pone.0082901), and cardio
20 % over the three weeks before. How fast they grow is a judgement, not a finding. Activity goes by
the steps, the sessions, and cardio and strength from other apps that gives no steps. Protein, water,
steps, cardio and sleep do not depend on the training goal, since no study here ties them to one.

Bedtime is a standard deviation over 14 days, and the study shows what goes together, not a cause.
Cardio is what was recorded as a workout in any app, apart from strength and calm sessions. A
brisk walk that was not recorded is unknown, so the app advises on cardio only when some was
recorded in the last four weeks. Hard is 6 METs or more. Without METs a run is hard and the rest
is moderate. Someone under 18, or who answered yes about pregnancy, breastfeeding or eating disorders,
gets no advice to move more. Strength sessions from other apps count only towards the energy in the
food plan.

What the weight says counts by how sure it is, since weight
[goes up and down through the week](https://doi.org/10.1371/journal.pone.0232152). The plan
changes only for a difference that chance gives less than one time in twenty. When much less food
is written down than the weight says, which is
[common](https://doi.org/10.3389/fendo.2019.00850), the app asks for all of it and the plan
stays as it is.

An earlier weighing can be corrected or removed under the chart on Weight, when it was made here. The plan is
then worked out again at once, without the two weeks, as "Weight was corrected" in Log. It keeps the
course and the goal, moves only when a figure was wrong by a kilo or more and the energy by 100 kcal, and takes away at most 250 kcal at a time when it was
learned. A goal that only the wrong figure had reached is not reached any more. Without any weighing left the
plan keeps the weight until the next one. These limits are our own judgement.

A plan for losing weight never goes under resting energy and what
[training](https://doi.org/10.1016/j.jshs.2023.10.010) and cardio take, also from other apps, as
[too little energy](https://doi.org/10.1136/bjsports-2023-106994) does harm. No plan aims under a
BMI of 18.5, or under [23 for losing from 65 years](https://doi.org/10.3945/ajcn.113.068122).
Before the first plan for losing weight the app asks about pregnancy, breastfeeding and eating
disorders. With a yes there is no such plan, and calories are hidden. The answer is in
`care.json`, which is left out of the backup. Plans are for adults only. How many days are enough, how much may change at once and the exact limits are our own
judgement. All of it is in `core/Sources/Training/Dietitian.swift`, `FoodPlan.swift` and
`Diary.swift`, and is not medical advice.

- [Matvaretabellen](https://www.matvaretabellen.no), Norwegian Food Safety Authority:
  2 118 foods in `library/foods.json`. CC BY 4.0, shortened. The phone asks for a newer
  table once a month, on Wi-Fi, and downloads it only when it has changed.
  `library/foods/main.swift` makes the copy in the app.
- [Open Food Facts](https://world.openfoodfacts.org): products by barcode, shown for
  correction before they are used. Open Database License.

Scan is one page, `phone/Scanner.swift`, wherever the camera is opened. It looks for a barcode, the front of a
package and a nutrition label at the same time, says so at the bottom, and marks the one it reads now. The first it
is sure of closes the page. When a food is to be logged, a barcode is looked up, a front gives the foods it can be,
and a label begins a new food. In New food, a barcode and a label fill in the figures that are empty, with where they came from, and a front gives only the name.

A barcode in view always goes first. A label is known by three different rows in it, `FoodLabel.isSeen`. When it has
been in view for a moment, a picture is taken by itself and its table is read on the device. The picture and the text
are not kept or sent. It is accepted when energy, fat, carbohydrate and protein are read, or at the third try with what there is.

A label per 100 ml keeps its figures on the page, so that they can be compared, and they are saved per 100 g. 100 ml is counted as 100 g, except for oil, honey, ketchup and ice cream, which the Norwegian food table has another weight for. Under One serving are the sizes the kind is mostly eaten in, such as a glass or a piece, and the whole package when its size is known. None is filled in before it is pressed, and any other number can be typed. A size is there when at least two foods in the table have it and they agree. A syrup or a powder gets none, which the energy tells from the drink it is mixed into. The kind comes from `library/kinds.json`, then the word meanings of the system, and last Apple's model on phones with Apple Intelligence. The model only chooses among the kinds, and never gives a figure. It has not been tried.

A front is searched for among the foods already on the phone. `Package.swift` weighs large text, text that is seen in
many frames and rare words the most, and answers when one food, or at most five, stand out for about a second. No
image or text is sent. The largest text can be saved as the name of a new food. None of this has been tried with a
real camera.

What is logged keeps its own figures, so a newer table never changes an old day. Everything
logged can be changed afterwards: the food, the amount, the time and the figures. A correction
changes earlier meals too, unless that is turned off.

- **Unknown time**: choose morning, midday, evening or unknown. The meal still counts for its day,
  but not as a known time in suggestions or the time since eating before training. Health and other
  apps show an approximate time as though it were exact.
- **Servings**: each food can have its own, such as a bowl. Its amount is then counted in it.
- **Saved meals**: found under Again, logged with the plus or a swipe, and opened to change what is in
  them or how much to log. They are on the phone only, not on the watch.
- **Log again**: open an earlier meal to review its foods, amounts and a new time before logging it
  again. The earlier meal stays unchanged.
- **Nutrients**: 29 besides energy and macros, for a food, a meal, a day or a week, against the
  [Norwegian reference values](https://www.helsedirektoratet.no/rapporter/referanseverdier-for-energi-og-naeringsstoffer).
  A sum says "at least" when a food says nothing about it. What there was least of is
  only named from four whole days, with 90 % of the food known and under 90 % of the
  recommended. Those limits are our own judgement.
- **Much of it**: foods with most of a nutrient in one helping. Never raw meat or fish, and never
  liver, which has more vitamin A in a helping than is safe in a day.
- **Icons and names**: `library/kinds.json` gives each food a kind, with other names for it and
  one of Apple's symbols in the colour of the food. Search uses it, in English and Norwegian.

## Patterns

`core/Sources/Training/Findings.swift` learns, on the phone, how sleep, energy the week before and hours since the last meal go together with how strong a
session was. The first times with an exercise are left out while every set has 4 or more left, since the
weights are careful then and climb fast. It is a Bayesian regression that starts at no effect. It speaks from 20 sessions,
when it is very sure, since it looks again after every session, when the direction is the one expected, and when it predicted later
sessions better than no model. Training says nothing about it until then. It shows what goes together, not what causes it, and never
changes the plan. Carbohydrate the day before is not used, since
[none of seven studies](https://doi.org/10.3390/nu14040856) over 2 to 7 days found a benefit. That energy the week
before and a recent meal help is our own judgement.

## Apple Health

The code is in `shared/Health.swift`. It reads weight, height, birth date, sex, steps,
workouts, VO₂ max, sleep, pulse and heart rate variability, and writes food and weight. The watch gets
what is left to eat from the phone, and does not read food from Health. Each kind is asked for where it is first
used, and what is turned off under Settings is neither asked for nor read.

Food writes only the nutrient types allowed in Health. With all food writes refused, the food
log still works locally without repeated errors, and previously allowed food reads continue.
Actual read and save failures still report their cause. Each food correlation and
its nutrient samples have stable sync identifiers; corrections replace the previous values,
and removing food replaces its known nutrients with zero. An older version from this device,
with its nutrient samples, is deleted only for a food in the local log when a newer version is
already in Health or was saved successfully. A replacement missing nutrient types or write access
keeps the older Health data and reports the cause after the found food is merged and saved locally.
Samples already replaced by HealthKit, and samples shared
with a newer correlation, are not deleted again. Loose legacy samples are not searched for or deleted;
they need to be removed in Health itself. Finished watch workouts use the
training session's identifier so a repeated save does not create a second workout.
The Health sample checks run with `swift test --package-path products/stabel --filter FoodHealth`;
they do not read or write a Health store.

Weight, height, birth date and sex read from Health are not written to a file that a backup takes to
iCloud, as Apple's rule 5.1.3 does not allow health information there. Food that Stabel saved in
Health itself is read back and kept with the log, so it is in the backup. `Diary.kept` leaves out the
weights, height, birth date and sex from there, and they are read again. `Person.origins` tells what
was typed in from what was read. A file from before it was there does not say, so a fact that is the
same in Health is counted as read from there.

What was typed in about the body is left out of the backup too: weighings, height, birth date and sex,
and the food plan with its history, since it holds the weight. `FoodFiles` keeps them in
`NotInBackup/body.json`, and moves what an older `food.json` had there. A file that cannot be read is
deleted, and the app says so. They do not follow to a new phone through a backup. A weight that was
saved to Health is read from there again.

Pain is left out too. `LogFiles` keeps it in `NotInBackup/pain.json`, and moves what an older
`training.json` had there. The folder the watch and the phone send from is left out as well, since
what is sent holds pain. Pain that is over is kept for nine weeks, so that the weights from before it are
found, and is then deleted. Pain does not follow to a new phone through a backup.

A log that cannot be opened is not a broken one. iPhone and Apple Watch lock the files from a restart
until the first unlock, and the app may be started before that. `Store.isUnread` is then true: nothing
is saved, sent or merged, and no session is ended, until the log is read. What comes from the other
device waits in `NotInBackup/Inbox`, and is removed only after it is merged and saved. Only a file that
opens but holds something else is deleted, and the app says so.

Food follows the same rule. `Kitchen.isUnread` stays true until both `food.json` and `care.json` can
be read. While they are unread, food is not saved, sent to Health or the watch, or shown as an empty
log. The care answer stays in `NotInBackup/care.json`; an existing root `care.json` is moved there
only after it is read and saved. A corrupt answer is deleted, and an empty file in `NotInBackup`
says that it was lost. No answer is presumed, no body weight is shown, and plan advice waits until the answer is given again. Step and cardio targets stay hidden when the
answer says care is needed.

It has not been tried with real health data, and neither has sending from a real phone to
a real watch, or the barcode scanner with a real camera.

## The body

The mesh, skeleton and weights in `body/source/` come from
[MakeHuman](https://github.com/makehumancommunity/makehuman) and are CC0.
`bake.mjs` makes every muscle larger than in the source. The
muscle map and the movements are made here. The
head has no face on purpose: the body shows a movement, not a person. The bar is
loaded with the plates the chosen weight needs, and a machine lifts that much of its
stack. Free weights are in `shared/Moves.swift`, machines and cables in
`shared/MachineMoves.swift`, built from the parts in `shared/Machine.swift`. The rest are made
from patterns in `shared/Patterns*.swift`, where a few words such as `row bent dumbbells` say
the position, the equipment and the path. Each movement
names the sides that show good technique, and the camera moves to the next one while
the body rests between two repetitions.

`bash body/fit.sh` measures every point of the skin against every piece of equipment, all
the way through each movement. It fails when something goes through the body, when a hand
misses or slides along what it holds, or when a pad, a foot or a carried bar does not
touch. It also fails when a hand or a forearm goes into the trunk, a leg or the other
arm, when one leg goes into the other, when what is held meets the machine, and when a
carried bar rolls along the body. `run.sh` and `bake.sh` stop when it fails. Skin may
give way by a few millimetres, and by more under a pad or a heavy bar; the limits are at
the top of `body/fit.swift`, and are wider for a movement made from a pattern.
It runs on Linux too, with Docker: `body/linux/` has the small part of Apple's frameworks that the
check needs. It places and measures, and draws nothing, so pictures and films still need a Mac. The
whole library gave the same 891 answers there as on a Mac.
A bar and a cable are also looked for inside the body, since no point of the skin is ever deep in
something that thin. A cable keeps a centimetre away from the head, and nothing but a pad goes into it.

`bash body/fit.sh -library` measures every movement the library asks for. It cannot say whether
a position is the right one for the exercise, so look at a new movement before it is used. It does not measure an upper arm against the trunk, or
parts that fold against each other, such as a thigh and the belly. Fingers close around `Grip.radius`, so everything held has that
thickness.

Plates and dumbbell heads that are in the way of the camera open from the middle until
only the edge is left, on both sides, and close again when the camera moves on.

The movements have not been checked
by anyone who teaches lifting, so do not learn technique from them yet.

`bash body/film.sh "Squat" "Bench press"` films movements and the change between them, without
a simulator. It writes `body/build/film.mp4`, and `body/build/film.png` with a row of frames for
each. Look at the first frame of a row too: a colour that disappears at once is only seen there.

`bash body/fit.sh -changes` measures the way between two movements, and fails when an arm or a leg
goes through the body. Run it after a change to how the body moves in `shared/Theatre.swift`. It
takes about four minutes on every core, so `run.sh` does not. It then measures again without the
arms opening, and fails if that finds nothing, since the check itself is broken then.
It covers every pair of the movements written out and seven made from patterns, not the whole
library. Going between a squat and every movement in the library, 15 of 1698 changes still
fail, the worst by about six centimetres (`stretch hamstring`). It does not measure the equipment on
the way, an upper arm against the trunk, or feet that slide.

### Adding a movement

1. Write the pattern in `shared/Patterns*.swift`, and tie exercises to it in `library/moves.mjs`.
   A key written twice there drops the first one without a word; `pnpm lint` finds it.
2. Run `bash body/fit.sh -library`. When a movement fails, fix it or drop it. Do not widen the
   limits to let it through.
3. Run `node library/build.mjs`, which gives the exercises the movements that passed.
4. Run `bash body/pictures.sh`. It takes only missing pictures, so delete the old one in `moves/`
   first when a movement has changed.
5. Look at every new picture beside the exercise's text. The check has passed a stair climber
   on pedals and a long jump that was a small hop. Leave an exercise without a movement when it
   is only nearly right.
6. Update the count under "The exercises".
