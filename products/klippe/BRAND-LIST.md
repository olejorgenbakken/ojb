# What is left before Klippe looks as in `BRAND.md`

In this order. A row goes away when it is in `main`. Nothing here goes in the first build for TestFlight.

## 1. The places

The six places are built, with their rules, and are approved for TestFlight by the repo owner on 2026-12-29. What is left:

| What           | Now                                                | Should be                                        | Files           |
| -------------- | -------------------------------------------------- | ------------------------------------------------ | --------------- |
| Sound of sea   | The notes and the echo of the game, tuned lower    | Waves against piles, and a bell on a buoy        | `Tones`         |
| Sound of roofs | The same, tuned higher                             | A town far below, and a clock that strikes       | `Tones`         |
| Canyon         | Layers and deep water                              | Perhaps an arch over the road. Not chosen        | `Canyon.swift`  |
| Forest, night  | Greyer than the other places                       | More of its own green, without a darker road     | `Palette.swift` |
| Machines       | Two colours on the bonnet, hard to tell apart      | A shape for each                                 | `Blocks.swift`  |
| The edge       | Holds. The icon and the logo say that it gives way | A question to the repo owner, with pictures      | `Blocks.swift`  |
| On an iPhone   | Drawn on Linux by a copy of the shader             | Seen on a screen, with the time each frame takes |                 |

## 2. The start of a run

| What   | Now                                                          | Should be                                                | Files                                        |
| ------ | ------------------------------------------------------------ | -------------------------------------------------------- | -------------------------------------------- |
| Camera | The beam fills the sky, and the panel covers half of the car | A view of its own: the car whole, an edge ahead, and sky | `Frame.swift`, `Camera.swift`, `Drive.swift` |
| Logo   | On a panel over the beam                                     | Right on the sky, light or dark after the hour           | `Menu.swift`, `Assets.xcassets`              |
| Launch | Apple's empty page                                           | Deep water, so that nothing flashes                      | `Klippe.xcodeproj`                           |

## 3. The menus, written and never compiled

`Sources/Klippe` cannot be compiled on Linux. The colours, the type, the cards, the ring, the panels and the logo are
written, and drawn in a browser with the same sizes. A Mac has to build them and take the pictures.

| What              | Look for                                                                       | Files                      |
| ----------------- | ------------------------------------------------------------------------------ | -------------------------- |
| Type              | Both fonts are used, and not San Francisco                                     | `Look.swift`, `main.swift` |
| Workshop          | Room for the car on the smallest iPhone, and the ring is not cut               | `Menu.swift`               |
| Long names        | `Viewpoint` and `Priority 3` on a small card, and all at the largest text size | `Menu.swift`               |
| Day and night     | The page changes with the hour of the game, and the logo with it               | `Look.swift`, `Menu.swift` |
| Cards of tracks   | Title and nuts can be read on each sky                                         | `Menu.swift`, `Ink.swift`  |
| Top while driving | Text can be read over rock and in fog. It has no help there now                | `Top.swift`                |
| Speed ring        | Its five colours are not from here. Keep calm to hot, in fewer                 | `Top.swift`                |
| Windsock window   | Evening behind it, from the branch                                             | `WindsockView.swift`       |

## 4. The rest of the game

| What           | Now                                       | Should be                                                    | Files                          |
| -------------- | ----------------------------------------- | ------------------------------------------------------------ | ------------------------------ |
| Signs          | Real signs, that look like guests in rock | The same signs. Footings of stone, and the light of the hour | `Signs.swift`                  |
| Nut            | One model, with a rim of its own brown    | Brass `#E3A733` in the light of the workshop                 | `Nut.swift`                    |
| Finish         | Black and white squares                   | Deep water and pale stone                                    | `Blocks.swift`                 |
| Fall           | A part is counted down                    | The part is seen to come off, fall and make a ring           | `Blocks.swift`, `Frame.swift`  |
| Shimmer, burst | White at the edges of the screen          | Lichen or pale stone                                         | `Edges.swift`, `Effects.swift` |
| Sound          | `toybox`                                  | The same. One new sound for what hits the water              | `Cue.swift`, `Hits.swift`      |

## 5. Icon and store

| What             | Now                         | Should be                                               | Files                  |
| ---------------- | --------------------------- | ------------------------------------------------------- | ---------------------- |
| Icon             | The right one, in one layer | Seen on an iPhone in light, dark, clear and tinted      | `AppIcon.icon`         |
| Pictures         | None                        | The car up close, taken on an iPhone where it is played | `ios/store`            |
| Texts            | A first draft               | Read by the repo owner, and compared with the build     | `ios/store/listing.md` |
| Preview film     | None                        | 15 to 20 seconds: a leap, a fall, the workshop, a leap  | needs an iPhone        |
| Privacy, answers | None                        | After `adviser-legal` and `adviser-apple`               | `ios/store`            |
