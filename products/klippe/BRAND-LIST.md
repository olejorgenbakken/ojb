# What is left before Klippe looks as in `BRAND.md`

In this order. A row goes away when it is in `main`. Nothing here goes in the first build for TestFlight.

## 1. The world, being built on `kart/look`

Looked at in its unfinished pictures from 2026-12-29. Files: `Palette`, `Rock`, `Blocks`, `Frame` and `Windsock` in
`Sources/World`, `Sun.swift`, `Painter.swift` and `Renderer.swift`.

| What             | Now                                                           | Should be                                                                |
| ---------------- | ------------------------------------------------------------- | ------------------------------------------------------------------------ |
| Road and rock    | Grey blocks                                                   | Pale road on layered stacks. In place on the branch                      |
| Side of a road   | Straight and smooth on the branch, the walls are uneven       | Cut edges, as in the drawing. Fewer than the walls, for the frame budget |
| Water            | Rings that are always there                                   | A new ring where a part or the car falls in                              |
| Peaks by day     | Snow and road are near each other in tone                     | Measured: the road at least 1.5 to 1 against all that is large           |
| Night            | Cards of tracks are almost black, and the road is grey violet | The road takes the moonlight, also on the cards                          |
| Desert, evening  | Near the canyon in colour and shape                           | Lower and wider, with more sky                                           |
| Car              | Green, simple and with parts, on the branch                   | The spoiler paler than now. What is lost leaves a stump                  |
| Shadow in a jump | A hard grey square under the car on the branch                | The shape and tint of the car's shadow. It is how a landing is judged    |
| Colours twice    | `Palette` has four of the colours in `Brand`                  | One place, when the branches meet                                        |

## 2. The start of a run

| What   | Now                                                          | Should be                                                | Files                                        |
| ------ | ------------------------------------------------------------ | -------------------------------------------------------- | -------------------------------------------- |
| Camera | The beam fills the sky, and the panel covers half of the car | A view of its own: the car whole, an edge ahead, and sky | `Frame.swift`, `Camera.swift`, `Drive.swift` |
| Logo   | On a panel over the beam                                     | Right on the sky, light or dark after the hour           | `Menu.swift`, `Assets.xcassets`              |
| Launch | Apple's empty page                                           | Deep water, so that nothing flashes                      | `Klippe.xcodeproj`                           |

## 3. The menus, written and never compiled

`Sources/Klippe` cannot be compiled on Linux. The colours, the type, the cards, the ring, the panels and the logo are
written, and drawn in a browser with the same sizes. A Mac has to build them and take the pictures.

| What              | Look for                                                         | Files                      |
| ----------------- | ---------------------------------------------------------------- | -------------------------- |
| Type              | Both fonts are used, and not San Francisco                       | `Look.swift`, `main.swift` |
| Workshop          | Room for the car on the smallest iPhone, and the ring is not cut | `Menu.swift`               |
| Long names        | `UNLIMITED 3` on a small card, and all at the largest text size  | `Menu.swift`               |
| Cards of tracks   | Title and nuts can be read on each sky                           | `Menu.swift`, `Ink.swift`  |
| Top while driving | Text can be read over rock and in fog. It has no help there now  | `Top.swift`                |
| Speed ring        | Its five colours are not from here. Keep calm to hot, in fewer   | `Top.swift`                |
| Windsock window   | Evening behind it, from the branch                               | `WindsockView.swift`       |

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

| What              | Now                                               | Should be                                              | Files                       |
| ----------------- | ------------------------------------------------- | ------------------------------------------------------ | --------------------------- |
| Icon              | The right one, in one layer                       | Seen on an iPhone in light, dark, clear and tinted     | `AppIcon.icon`              |
| Pictures          | A frame, words and a script, tried with a drawing | Five true screens of 1320 x 2868                       | `ios/store/pictures`        |
| Texts             | A first draft                                     | Read by the repo owner, and compared with the build    | `ios/store/listing.md`      |
| Preview film      | None                                              | 15 to 20 seconds: a leap, a fall, the workshop, a leap | needs an iPhone             |
| Notes, TestFlight | "Everything is grey blocks"                       | Changed in the same pull request as the world          | `notes.md`, `testflight.md` |
| Privacy, answers  | None                                              | After `adviser-legal` and `adviser-apple`              | `ios/store`                 |
