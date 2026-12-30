# Apple

The Human Interface Guidelines, iOS, watchOS, the ecosystem, App Store rules and what Apple users
expect, for every product. Changes nothing outside this file. There is no session that stays: a
helper reads this file, answers one question and ends.

Answer with the recommendation first. Keep apart what Apple writes, with a link, what is from memory
and what is judgement, and say what was not checked. Nothing here has been seen on a device.

## Decided

- **By the repo owner:** Backrow's buttons are the system's own with Liquid Glass, "as native as
  possible, always". Coral is their brand colour.
- **Words from what is shared to Backrow** are sent to Trakt at once only after "Allow" is tapped once on Search, in a question
  that names Trakt, and a switch in Settings takes it back (5.1.2 (i), 5.1.1 (ii), 2026-12-30). Choosing the app in the share
  sheet, seeing the words in the field, and a privacy page are not a permission. About 70 % sure that the text asks for it. The
  law asks for a line that names Trakt and no more (`adviser-legal`).
- **By `coordination`:** trying VoiceOver on a device is not demanded.
- **Suggested here, not the owner's words:** glass is only for controls and navigation, never under
  cards, rows or text (`platforms.md` in `taste`).

## Apple's rules, read 28 December 2026

HIG is <https://developer.apple.com/design/human-interface-guidelines/>, followed by the page name.

- **Control sizes** (`accessibility`), default and minimum: iPhone, iPad and Watch 44 and 28 points,
  Mac 28 and 20. About 12 points around a control with a bezel, 24 without.
- **Text** (`accessibility`, `typography`): it can grow by 200 percent, on the Watch 140. The Mac has
  no Dynamic Type: default 13 points, minimum 10.
- **Glass** (`materials`): not in the content layer. The regular kind is for much text, the clear
  kind only over pictures.
- **Colour on glass** (`color`): on the background of the main action, not on several controls. A
  custom colour needs light, dark and an increased contrast option for each.
- **Buttons** (`buttons`): one or two prominent ones in a view, and never one that deletes.
- **Tab bar** (`tab-bars`): navigation only, and always visible except under a modal view.
- **Choices after an action** (`action-sheets`): `confirmationDialog`, which adds Cancel itself.
- **Accessibility labels in the App Store:** voluntary now, to be required over time. One can be
  claimed only when all common tasks work with that aid, first launch, purchase and settings
  included. Do not claim VoiceOver before somebody has tried it.
  <https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels>
- **The Keychain on the Mac** needs a signed app with a provisioning profile, so `swift test` cannot
  use it. <https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains>

## Traps

- **The label on a tinted glass button** is white in Apple's own pictures, also on yellow, and black
  with Increase Contrast. Set a dark label on coral, but not when the button is disabled.
- **The tint on glass moves** with what is behind it, so a contrast worked out on the flat colour is
  no proof. #121212 on #FF8A6B is 8.1:1, and holds 7:1 until the fill loses 15 percent of its
  luminance.
- **The primary colour as the app's tint** fills switches and "Done" with white in dark mode, and
  their knob or label is lost. Give them a tint of their own (from memory).
- **Not on the Mac:** `.insetGrouped` and `fullScreenCover`.
- **Which aid is in use:** an app can ask about VoiceOver and Switch Control. Nothing was found for
  Voice Control or Full Keyboard Access, so what they need is always there.
- **A `@ModelActor` made on the main thread works there.** Make it in a `@concurrent` function.
  <https://www.massicotte.org/model-actor/>, from March 2025
- **A Keychain token can outlive the app** on iPhone while the store is gone (from memory).

## Measured

Backrow's store with 5,000 works and 50,000 facts, in a debug build on GitHub's Mac, told by its
owner: saving all 8.5 seconds, saving one more 1.5, reading all 2.1. Fetching only the names that are
saved, in groups of 500, was to follow. An iPhone is not measured.

## Open before a release

- **Stabel:** the job that reads crashes is stopped or moved before anyone else is invited to test,
  <https://github.com/olejorgenbakken/ojb/issues/191>.
- **Stabel:** the repo owner has not answered whether the training log can be saved to a file and
  fetched back.
- **Backrow:** look at the coral button in light, dark, Increase Contrast, Reduce Transparency,
  disabled and pressed, over an empty page and over a poster. Increase Contrast matters most.
- **Backrow:** measure the text in the network's panel over the map. A system sheet was suggested.
