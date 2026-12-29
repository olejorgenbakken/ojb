# Answers for App Store Connect

Checked against Apple's pages on 28 December 2026. The weekly check of the requirements
updates the date and what follows from it.

## App Privacy

**No, we do not collect data from this app.** Apple defines collection as transmission that allows
the developer or third-party partners access for longer than needed to service the request in real
time. It defines third-party partners as analytics tools, advertising networks, SDKs or other vendors
whose code is in the app. A barcode lookup is a direct web request to Open Food Facts, whose code is
not in the app. Open Food Facts sees the device's IP address and may log it. The app also sends
location rounded to about 10 km to Apple Weather when enabled. Revisit this answer if Open Food
Facts code is added or data goes through a server operated by the developer. Tips do not change it:
Apple takes the payment, and the app sends nothing about it to the developer.

## Age rating

| Question                        | Answer                                                  |
| ------------------------------- | ------------------------------------------------------- |
| Age assurance                   | Yes: birth date restricts the food plan to adults       |
| Health or wellness topics       | Yes: advice on exercise and food, and calories          |
| Medical or treatment            | None. Pain only lowers a weight or leaves something out |
| Social media                    | No. A picture is shared only through the share sheet    |
| Shared location                 | No. Nobody else sees it. Apple Weather gets it rounded  |
| Dating and relationships        | No                                                      |
| Other controls and capabilities | No                                                      |
| Other content descriptors       | None                                                    |
| Age category and override       | Not applicable. Apple calculates the rating             |

## Other declarations

- Regulated medical device: no. It has to be declared for Health & Fitness apps in the EU, the UK and
  the US, and is under App Information. Advice that diagnoses or treats would change the answer
- Accessibility labels: as in the table under Accessibility labels. None is declared yet
- Encryption: only what the system has, so exempt. It is in the build already
- Category: Health & Fitness
- Content rights: yes, the app has content from others, and has the right to use it. The licences
  are shown in the app
  - Exercises, under Training, Exercises, Sources: MoveKit (CC BY 4.0), free-exercise-db (public
    domain) and wger (CC BY-SA). The library made from them is published under CC BY-SA 4.0 on
    stabel.app/library, with the author of each exercise from wger
  - Food, under Food, Food plan, Sources: Matvaretabellen (CC BY 4.0), and Open Food
    Facts, with its data under ODbL and its pictures under CC BY-SA
- Price: free, with three consumable in-app purchases, which are tips and unlock nothing
- Trader in the EU: yes, answered by the owner on 28 December 2026. A trader's address, telephone
  number and e-mail are shown on the product page

## Accessibility labels

Declared for each device, and only when every common task can be done with it: plan, log a session, add
food and read recovery. What is known is from the simulator with example data, on 28 December 2026.
Pages change daily, so each Yes is checked again on the build that is submitted.

| Label                             | iPhone                                     | Apple Watch                                |
| --------------------------------- | ------------------------------------------ | ------------------------------------------ |
| Dark Interface                    | Yes                                        | Yes, always dark                           |
| Differentiate Without Color Alone | Yes                                        | Yes                                        |
| Sufficient Contrast               | Yes, calculated                            | Not measured                               |
| Larger Text                       | Yes                                        | Yes, seen on one size of watch             |
| Reduced Motion                    | In the code. Not tried with the setting on | In the code. Not tried with the setting on |
| VoiceOver                         | Not tried on a device                      | Not tried on a device                      |
| Voice Control                     | Not tried on a device                      | Not offered by Apple                       |

These are candidates, not declarations: the four common tasks must be checked against Apple's
criteria on the submitted build before a label is selected. Apple says labels are voluntary and
can only be published for devices with a live version. The rest is tried on a device once the app
can be installed: the four tasks with VoiceOver, then with Voice Control on iPhone, then with Reduce
Motion.

On iPhone, choosing a point in the strength chart with a finger is also tried, at the largest text size.

## Notes for review

> No account is needed. Everything opens after the welcome, which can be skipped.
>
> Health: the watch app starts a strength workout for each session, so repetitions are counted
> with the wrist down, and saves it when the session ends. Background mode: workout-processing.
> Heart rate is left out of it when Sleep and pulse is off under Shown.
> iPhone reads weight, height, birth date, sex, steps, sleep, resting pulse and heart rate variation
> to fit the plan, workouts from other apps and VO₂ max to count cardio, reads and saves what was eaten, and saves weight. All of it can be refused, and
> the app still works.
>
> Location and WeatherKit: choose Recovery, then turn on Dress for the weather below the pain. The
> body is dressed for the weather, and Apple Weather with its data sources is shown under the
> switch. Off, which it is to begin with, the location stays on the device.
>
> Food: choose Food, then Scan, and point the camera at the barcode of any packed food. The
> product comes from Open Food Facts and is shown before it is logged. To read a nutrition label,
> choose Food, Add food, New food, then Read nutrition label. The values are read on the phone and
> shown for review before they are saved; neither the image nor the recognized text is kept or sent.
> To search using a name on a package, choose Food, Add food, Find from package and point
> the camera at the front of it. It searches the foods on the phone by itself and sends nothing
> elsewhere. The hits are shown, and nothing is logged before a food is chosen.
> Food can also be found by name with Add food. The watch app shows what is
> eaten today, or what is left with a food plan. iPhone sends it, and nothing is logged there.
> On Food, choose a water amount to log water with one tap. Swipe a food in Add food to make it a
> favourite; it can then be logged from Food in one tap. Water logged under Water stays on iPhone.
> The Add Food shortcut opens food search and requires the amount to be confirmed before logging.
>
> Food plan: it is only for those who are 18 or older. It gives no plan for losing weight close to
> underweight, and never less energy than the body uses at rest and in training. Before the first
> plan for losing weight it asks about pregnancy, breastfeeding and eating disorders. With a yes
> there is no such plan and calories are hidden. It says to ask a doctor first with illness or
> medicine.
>
> Counting: open a session on the watch, choose an exercise such as a biceps curl, and curl the
> arm with the watch. The number follows. Without movement the planned number stays.
>
> Logging: More, Equipment on the set screen remembers kg or lb and the available weight steps for
> that equipment at that place. On watch it is in the session's control page. On iPhone,
> More, All logged sets opens earlier sets and warm-ups and their editors. Reps left can be turned
> off in Shown. An untouched slider records no answer; existing answers are retained when hidden.
> Finished sets are under Training, All sessions, then the exercise. Sessions and equipment
> sync between the paired devices without an account. Different versions of a changed set
> are kept for a choice on iPhone after finishing. Draft counts and chosen answers are shared;
> they become training history when the set is logged.
>
> Widgets and Live Activity: add Stabel widgets from the iPhone widget gallery. Food widgets show
> only food logged on this iPhone after local origin was recorded, not food from Health or the watch.
> From midnight to 06:00 the widgets say good night and show what is next, unless a session is active.
> When iPhone is locked and nothing could be read, they ask to unlock it.
> The Stabel widget can use location to prioritize a session near a saved place. Start a session
> on iPhone and lock the screen to see its next set, including weight, and rest timer. The widgets
> and Live Activity do not send data to a server. HealthKit can mirror a watch workout session to
> iPhone; the session's sets reach iPhone through the paired-device training sync.
>
> Action buttons: on iPhone, assign the Next Set or Skip Rest shortcut to the Action button.
> It starts a session, logs the current set or skips rest. On Apple Watch Ultra, select Stabel
> under Workout in Action Button settings; the first press starts a workout and later presses
> advance it. The paired-device action and hardware buttons have not been tested on devices.
>
> Watch face: add Stabel, Training or Recovery as a circular, corner, inline or rectangular
> complication. Stabel opens Training without starting a session. Training shows the next set,
> including weight. Recovery shows muscle rest estimated from logged sets and opens the muscle list.
>
> Tips: choose Today, More, Shown, then Tip the developer at the bottom. The three in-app purchases are tips to
> the developer. They unlock nothing, so there is nothing to restore.
>
> Method: how weights, sets and swaps are decided is under Training, Exercises, Sources, and how the
> food plan is made is in the food plan, under Sources. Both link to the studies. The app
> gives no diagnosis or treatment.

## Where Apple's rules are met

| Rule         | What it asks                                | Where                                                                                                                        |
| ------------ | ------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| 1.4.1        | Say how figures are found, and see a doctor | Sources, in the food plan too, and the notes under Today, Shown and in the food plan                                         |
| 2.1          | Nothing made up or unfinished               | Food and weight are the person's own, or empty                                                                               |
| 2.5.4        | Background modes only for their purpose     | `watch/stabel/Awake.swift`                                                                                                   |
| 3.1.1        | Tips go through in-app purchase             | `phone/TipPage.swift`, shown under Today, Shown, Tip the developer                                                           |
| 5.1.1        | Privacy policy in the app and the listing   | `privacy.md`, shown under Today, Shown, Privacy                                                                              |
| 5.1.2, 5.1.3 | Health data never for ads or in iCloud      | No server and no advertising. Weight, height, birth date and sex read from Health are left out of the file that is backed up |

## Pictures

iPhone, and one size of Apple Watch for all: 422 x 514 from Ultra 4, or 416 x 496 from Series 12.
iPhone is 1320 x 2868, from Pro Max. `run.sh phone -example YES` opens the app with eight weeks of
training in it.

The first three tell what the app is for, in this order, with the app's own pages and colours:

| Picture | Says                                  | Page                             |
| ------- | ------------------------------------- | -------------------------------- |
| 1       | Training gives the signal             | A set, with what was lifted last |
| 2       | Food gives energy and building blocks | `-tab food`                      |
| 3       | Recovery makes room for adaptation    | `-tab recovery`                  |

iPhone Duo pictures are required from April 2027 for apps built with the iOS 27.1 SDK or later.

## One watch app

Training is the only one, since an iPhone app can only bring one. It shows what is eaten or
left to eat today, which iPhone sends to it. It reads nothing about food from Health, so its Health text says
only what the workout needs.
