# Answers for App Store Connect

Checked against Apple's pages on 28 December 2026. The weekly check of the requirements
updates the date and what follows from it.

## App Privacy

**No, we do not collect data from this app.** Apple defines collection as transmission that allows
the developer or third-party partners access for longer than needed to service the request in real
time. It defines third-party partners as analytics tools, advertising networks, SDKs or other vendors
whose code is in the app. A barcode lookup is a direct web request to Open Food Facts, whose code is
not in the app. Open Food Facts sees the device's IP address and may log it. The app also
fetches the picture of the product from there, and the food table from Matvaretabellen. It sends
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

Apple takes 4000 bytes, without the marks at the start of each line. What was not tried on devices is in
`testflight.md`.

> No account is needed. Everything opens after the welcome, which can be skipped.
>
> Health: the watch app starts a strength workout for each session, when Health is allowed, so
> repetitions are counted with the wrist down. Background mode: workout-processing. The workout is
> saved when the session ends with at least one set that is not a warm-up. Heart rate is left out
> when Sleep and pulse is off under Settings. iPhone reads weight, height, birth date and sex to fit
> the food plan, steps, sleep, resting pulse and heart rate variation for recovery and advice, and
> workouts from other apps and VO2 max to count cardio. It reads and saves what was eaten, and saves
> weight. All can be refused, and the app still works.
>
> Location and WeatherKit: choose Today, More, Settings, then turn on Dress for the weather. The body
> in Training, Recovery is dressed for the weather, and Apple Weather with its data sources is shown last on
> that page. It is off to begin with. Location is also asked for by Choose when near on a place, by a yes to
> the same question after the first session at a place, by Sit at a desk at the
> office, and by the Stabel widget, and is not sent to any server from there.
>
> Other permissions: notifications, for when a rest is over, asked at the first rest. Motion on the
> watch, to count. Camera, to scan food. Photos, to save a picture that is shared.
>
> Network: Open Food Facts for a scanned barcode and its picture, Apple Weather as above, the App Store
> for tips, and Matvaretabellen, a public food table, about once a month over Wi-Fi.
>
> Food: choose Food, then Scan, and point the camera at a barcode. What Open Food Facts has is shown
> before it is logged. If it has nothing, the values are typed. To read a label, choose Food, Add food,
> New food, Read nutrition label. It is read on the phone.
> To search using a name on a package, choose Food, Add food, Find from package and point the camera at
> the front. It searches the foods on the phone by itself and sends nothing. The hits are shown, and
> nothing is logged before a food is chosen.
> The watch shows what is eaten today, or what is left with a food plan. Nothing is logged there.
>
> Food plan: only for those who are 18 or older. It gives no plan for losing weight close to
> underweight. Such a plan is never below the energy used at rest and in training, or below the
> estimated daily use when that is lower. Before the first one it asks about pregnancy, breastfeeding
> and eating disorders. With a yes there is no such plan and calories are hidden. It says to ask a
> doctor first with illness or medicine.
>
> Counting: start a session on the watch. On iPhone, choose More, Swap exercise and search for a
> biceps curl, then curl the arm with the watch when no rest is running. The number follows. Without
> movement the planned number stays.
>
> Logging: finished sets are under Training, All sessions, the session, then the exercise. Sessions
> sync between the paired devices without an account.
>
> Widgets and Live Activity: start a session on iPhone and lock the screen to see the next set and the
> rest timer. Skip rest and Done work there once the iPhone is unlocked. 15 minutes after a set that has
> no rest after it, it says that it may be out of date. From midnight to 06:00 the widgets can say good night.
>
> Action buttons: on iPhone, assign the Next Set or Skip Rest shortcut to the Action button.
> It starts a session, logs the current set or skips rest. On Apple Watch Ultra, select Stabel
> under Workout in Action Button settings.
>
> Tips: choose Today, More, Settings, then Tip the developer at the bottom. The three in-app purchases
> unlock nothing, so there is nothing to restore.
>
> Method: the studies behind goals, sets and swaps are under Training, Exercises, Sources, and how the
> food plan is made is in the food plan, under Sources. Both link to the studies. The app
> gives no diagnosis or treatment.

## Where Apple's rules are met

| Rule         | What it asks                                | Where                                                                                                                        |
| ------------ | ------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| 1.4.1        | Say how figures are found, and see a doctor | Sources, in the food plan too, and the notes under Today, Settings and in the food plan                                      |
| 2.1          | Nothing made up or unfinished               | Food and weight are the person's own, or empty                                                                               |
| 2.5.4        | Background modes only for their purpose     | `watch/stabel/Awake.swift`                                                                                                   |
| 3.1.1        | Tips go through in-app purchase             | `phone/TipPage.swift`, shown under Today, More, Settings, Tip the developer                                                  |
| 5.1.1        | Privacy policy in the app and the listing   | `privacy.md`, shown under Today, More, Settings, Privacy                                                                     |
| 5.1.2, 5.1.3 | Health data never for ads or in iCloud      | No server and no advertising. Weight, height, birth date and sex read from Health are left out of the file that is backed up |

## Pictures

None are taken yet. They are taken when the 3D body is finished, from the build that is submitted, with
example data. iPhone is 1320 x 2868, from Pro Max. Apple Watch is one size for all: 422 x 514 from
Ultra 4, or 416 x 496 from Series 12. `run.sh phone -example YES` opens the app with eight weeks of
training in it.

The order and the words are provisional, chosen while the repo owner was away. The three pillars come
first, since they tell what the app is for. The words stand above the picture of the app, with the app's
own colours.

| iPhone | Says                                           | Page, and what has to be seen                                   |
| ------ | ---------------------------------------------- | --------------------------------------------------------------- |
| 1      | Training gives the signal                      | A working set: the body, the suggested weight and repetitions   |
| 2      | Food gives energy and building blocks          | `-tab food`, with a food plan and a meal                        |
| 3      | Recovery makes room for adaptation             | `-tab recovery`, with muscles that are rested and some that not |
| 4      | See how it is done, from the sides that matter | `-tab training -exercise barbell-bench-press`                   |
| 5      | The plan fits the equipment that is there      | `-tab today -at gym -place YES`                                 |
| 6      | Leave out what is not wanted                   | `-tab today -shown YES`                                         |

| Watch | Page, without words above it            |
| ----- | --------------------------------------- |
| 1     | A set where the repetitions are counted |
| 2     | The next session, with Start            |
| 3     | What is left to eat today               |

- Picture 1 does not say what was lifted last, since that is under the icons at the top.
- A picture shows only an exercise that has a movement, and nothing from a real log.
- Each is looked at beside its words before it is uploaded.

iPhone Duo pictures are required from April 2027 for apps built with the iOS 27.1 SDK or later.

## One watch app

Training is the only one, since an iPhone app can only bring one. It shows what is eaten or
left to eat today, which iPhone sends to it. It reads nothing about food from Health, so its Health text says
only what the workout needs.
