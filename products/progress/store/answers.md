# Answers for App Store Connect

Checked against Apple's pages on 27 December 2026. The weekly check of the requirements
updates the date and what follows from it.

## App Privacy

Data not collected. Nothing reaches the developer. A barcode goes to Open Food Facts only to
answer the lookup at once, so it does not count as collected under Apple's definition as long as
they do not keep it for the app. Change the answer before anything is synchronised through a
server.

## Age rating

| Question                  | Answer                                                  |
| ------------------------- | ------------------------------------------------------- |
| Health or wellness topics | Yes: advice on exercise, and counting of calories       |
| Medical or treatment      | None. Pain only lowers a weight or leaves something out |
| Everything else           | None                                                    |

## Other declarations

- Regulated medical device: no
- Encryption: only what the system has, so exempt. It is in the build already
- Category: Health & Fitness
- Content rights: the app has content from others, under the licences on its Sources page.
  Instructions from wger are used only where they are CC0. Its names, muscles and equipment are used with credit
- Price: free, with no in-app purchases
- Trader in the EU: has to be answered for a free app too. An app that is free and earns nothing
  normally means not a trader, but the answer is the developer's own. It is asked again before the
  tip jar. A trader's address, telephone number and e-mail are shown on the product page

## Notes for review

> No account is needed. Everything opens after the welcome, which can be skipped.
>
> Health: the watch app starts a strength workout for each session, so repetitions are counted
> with the wrist down, and saves it when the session ends. Background mode: workout-processing.
> iPhone reads weight, sleep and pulse to fit the plan, and saves what was eaten. All of it can be
> refused, and the app still works.
>
> Counting: open a session on the watch, choose an exercise such as a biceps curl, and curl the
> arm with the watch. The number follows. Without movement the planned number stays.
>
> Method: how weights, sets and swaps are decided is under Training, Exercises, Sources, with
> links to the studies. The app gives no diagnosis or treatment.

## Where Apple's rules are met

| Rule         | What it asks                                | Where                                               |
| ------------ | ------------------------------------------- | --------------------------------------------------- |
| 1.4.1        | Say how figures are found, and see a doctor | Sources, and the note under Today, Shown            |
| 2.1          | Nothing made up or unfinished               | `release.sh` stops until the food pages read Health |
| 2.5.4        | Background modes only for their purpose     | `watch/training/Awake.swift`                        |
| 5.1.1        | Privacy policy in the app and the listing   | `privacy.md`, shown under Today, Shown, Privacy     |
| 5.1.2, 5.1.3 | Health data never for ads or in iCloud      | The app has no server and no advertising            |

## Pictures

iPhone, and one size of Apple Watch for all: 422 x 514 from Ultra 4, or 416 x 496 from Series 12.
iPhone is 1320 x 2868, from Pro Max. `run.sh phone -example YES` opens the app with eight weeks of
training in it.

iPhone Duo pictures are required from April 2027 for apps built with the iOS 27.1 SDK or later.

## One watch app

Training is the only one, since an iPhone app can only bring one. Food on the watch is to be
information in Training, with nothing to log there. When it is built, the notes for review and the
Health text of the watch app have to say that it reads what was eaten.
