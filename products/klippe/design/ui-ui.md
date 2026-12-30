# The top of the screen and the workshop

Pictures: `top.png`, `top-night.png` (night, a part lost), `workshop.png`. Sources: `top.html`, `workshop.html`.

## What the winners do

No screenshot was seen: apple.com, the App Store and Apple's picture server are blocked here. What follows is read, not seen.
"Search" means only a summary of the page was read.

- **Draw few controls.** Afterplace (Design Award 2023, Delight and Fun) avoided controls on the screen, for play
  [with one thumb while standing in line](https://developer.apple.com/news/?id=3exkgv43).
- **Do not shrink a large screen.** BALL x PIT ([iPhone Game of the Year 2026](https://developer.apple.com/app-store/app-store-awards/))
  offers three choices at a time. One [review](https://m-s-y.com/en/app/review/ball-x-pit/) finds its text small on a phone (search).
- **Never sell by dragging.** Balatro ([Design Award 2025](https://developer.apple.com/design/awards/2025/)) sold jokers
  [by accident on phones](https://opencritic.com/news/6430/balatro-mobile-port-has-unexpected-problem), and its sell area was moved (search).
- **Apple's guidelines:** text of [at least 11 pt, buttons of 44 pt](https://developer.apple.com/design/human-interface-guidelines/designing-for-games),
  and [hide what is not relevant now](https://developer.apple.com/design/human-interface-guidelines/game-controls).

## The top

All stay below the Dynamic Island and above the signs ahead.

| Idea          | What it is                                                                                                                                          | Weakness                                                              |
| ------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| A Instruments | Today's content, tidied. The badge that works grows.                                                                                                | Ten things to read. Small.                                            |
| B Road sign   | A dark board with white plates. What works drops lower.                                                                                             | Covers most sky, and can be taken for a sign ahead.                   |
| C One window  | Speed is a ring around the windsock, with a mark at top speed. Nuts are to the left. Parts are the blocks on the car. A badge comes while it works. | The ring must be learnt. Parts are only on the car until one is lost. |

**Recommended: C.** The eye has one place to go, and a boost is seen because the rest is quiet. Turning and jump
height would move to the workshop (not drawn there). If C is hard to read in dust or rain, put its numbers on B's plates.
Contrast is above 11 by day, and not proven in rain and dust.

## The workshop

All fit without scrolling. None says what fits together. Selling takes two taps.

| Idea          | What it is                                                                                                               | Weakness                                                                           |
| ------------- | ------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------- |
| A Counter     | All is signs. The chosen one is explained at the bottom, with one button.                                                | Offers cannot be compared without tapping.                                         |
| B The car     | The car in the middle, slots around it. The car wears an offer before it is paid for. Repair points at the missing part. | Tracks are far from the thumb. Not every change can be seen on the car. Most work. |
| C The way out | Offers with words and price, one tap to buy. Tracks are three pictures at the bottom.                                    | Most text. A slip of the thumb buys or drives.                                     |

**Recommended: B.** The damaged and rebuilt car is what sets this game apart, and here it is the shop itself. A is a
good first step, with the same way of choosing.

## On the Mac

- **Top C** works as it is: the ring follows the window's size. B's board would need a largest width.
- **Workshop B** suits a wide window: beam above, car in the middle, offers below or beside. Arrow keys move the
  black selection and Space presses the button.
- **Apple TV** needs text of 23 pt or more.

## What changes in the code

Estimates, not tried.

- **Top A**, small: `Dashboard` in `main.swift`, `Speedometer.swift`.
- **Top B**, medium: `Dashboard` becomes a board, `Badge` is reused.
- **Top C**, small to medium: `Speedometer` around `Windsock.window`, moved below the Dynamic Island. `Dashboard` shrinks.
- **Workshop A**, medium: `MenuView` in `Menu.swift`. Buying takes a selection first.
- **Workshop B**, large: the same, and a still camera on the car in `World` and `Drive`.
- **Workshop C**, medium: `MenuView`, and three pictures of tracks.

`Run` and the rules do not change.

## About the drawings

Road, car, windsock and signs are the game's own. Inter stands in for the system font. The
missing part is retouched. The workshop has three parts of four, so that a repair can be shown.
The rounded cards and buttons are Claude's proposal.
