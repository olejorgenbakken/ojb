# How the app earns

Decided on 27 December 2026: the app is free. Nothing is locked, and there is no subscription. His
words: "theres no db to support, so no reason to ask for money. I would rather have a tip jar,
or/and a one time payment for a feature that takes a lot of time or effort".

On 28 December 2026 he asked for the tip jar at once, and not after the first release.

| When                | What                                                                         |
| ------------------- | ---------------------------------------------------------------------------- |
| The first release   | Free, with a tip jar that unlocks nothing                                    |
| Later, if at all    | One payment, once, for a new feature that takes a lot of time or effort      |
| If it gets a server | The question is asked again, since the reason above is that it costs nothing |

What is free in the first release stays free. Which feature could cost something is not decided.

## The tip jar

"Tip the developer" is the last thing under Today, More, Settings (`phone/TipPage.swift`), and is not mentioned elsewhere in
the app. It is hidden when payments are turned off on the device. It uses in-app purchase, since that is how Apple lets a developer be tipped (3.1.1).

The amounts and the place were suggested to him, and he said to build it. They are provisional.
He chose the name "Tip the developer". The other words are not his own.

| Product ID              | Type       | Name       | Description     | Norway |
| ----------------------- | ---------- | ---------- | --------------- | ------ |
| `ojb.stabel.tip.small`  | Consumable | Small tip  | Unlocks nothing | kr 29  |
| `ojb.stabel.tip.medium` | Consumable | Medium tip | Unlocks nothing | kr 59  |
| `ojb.stabel.tip.large`  | Consumable | Large tip  | Unlocks nothing | kr 129 |

The app gets names and prices from App Store Connect, so they are changed there without a new
build. A product ID can never be used again, also when the product is deleted.

By hand, at <https://appstoreconnect.apple.com>:

1. Under Business, accept the Paid Apps agreement, with bank and tax. Tips cannot be bought before it
   is active, not even in TestFlight.
2. Apply for the Small Business Program before the first tip, so Apple takes 15 % and not 30 %:
   <https://developer.apple.com/app-store/small-business-program/>
3. Under the app, In-App Purchases, make the three products above, with a picture of the page
   for review.
4. Add the three to the version when it is submitted. The first in-app purchase has to be reviewed
   with a version of the app.

To try it in a simulator, choose `store/Tips.storekit` in Xcode under Product, Scheme, Edit Scheme,
Run, Options, StoreKit Configuration, and run from Xcode. `run.sh` does not use that file. In
TestFlight a tip costs nothing.

## What makes more people find it

- A nomination for featuring in App Store Connect, at least three weeks before the release. Apple
  Watch, Health and an app that works without an account are what they look for
- Accessibility labels on the product page, once each is tried on a device. `answers.md` has which
- One product page for each search: gym plan, repetition counter, training at home

## What it must not do

Ads, selling data, or using Health for marketing. Apple forbids the last for health data (5.1.3),
and all three break what `privacy.md` says.
