# Klippe

A roguelike with a small car on a road in pieces, for iPhone, Mac and Apple TV. The
rules, the drawing, the sound and both apps are in `products/klippe`, and what is decided is in
`docs/superpowers/specs/2026-12-28-klippe-design.md`. `VOCABULARY.md` has every word that is shown.

The drawings, the approved boards, the number plates and the program that draws the films are in `products/klippe/design` on
the branch `claude/kart-sketch`, which is an archive. `README.md` there says what each is.

**No session works here all the time.** What is left is the issues with the label `area:klippe`, and `coordination` starts a
session for one of them.

## Where it is

- **One build for iPhone, iPad and Mac in TestFlight**, chosen by the repo owner on 2026-12-29, since it makes no upload
  longer. `ios/store/testflight.md` says what is turned on for a Mac. From the code it is run as `README.md` says. The identifier is `ojb.klippe`, and cannot be changed after the first upload.
- **The game is for two thumbs, upright and on its side**, also chosen then: the first steers, and the other jumps with a tap
  and glides while held. Which is which goes by who came first and not by the side (2026-12-30). A flick jumps too. One thumb is a setting, with the volume and colour blindness.
- **When the phone is turned on a track the picture turns**, and the car waits until the thumbs are on the screen.

## What it is called and looks like

Chosen by the repo owner on 2026-12-29, from drawings:

- **The name is Klippe.** Skerry was liked first, and an app on the App Store has it already.
- **The icon is the car tipping over an edge that gives way.** The car is lichen green, `#C9D24A`.
- **The logo is the name in layers of rock, where the last letter falls** under the car. The type is Dela Gothic One.
- **The world is layered rock above still, dark water**, with the light of the place and the hour. Nothing large is as
  pale as the road. Water stays in the background, since the game is not calm.
- **The colours of the menus**: `#2C2440` deep water, `#F3E7D6` pale stone, `#F0C3AE` evening, `#C9D24A` lichen.

**`products/klippe/BRAND.md` has the rules**, with what is only proposed, and `BRAND-LIST.md` what is left to change.

## What the repo owner chose on 2026-12-30

**Always**

- No name of a thing in capitals. The logo is a drawing, and stays.
- Nothing lifeless is made human: no face, limbs or feelings, in pictures, movements or words. Lamps and grille must not look
  like a face. Animals may have one.
- Nothing fades. A thing swings out, comes up from an edge or turns into what it becomes. Only Reduce Motion fades.
- The land may move by itself, at most two things at a time. The car and the page wait for a touch.
- Haptics only for what means something. Silent until the volume is changed while the game is open.
- The road below and the big one in the sea are never told of in the store, in pictures or in notes. Their code may be public.

**The game**

- While driving there are only a windsock at the upper left and two nuts at the upper right, fastened to the edge of the
  screen and never to the car. The black nut has ×. The brass one has the nuts of the track. It starts at the bottom of its thread, and
  how far up it is, is that number of the most this car can get on the chosen track (`mostNuts` in `Game.swift`). The windsock
  has a band for each part. The pause button shows when no thumb is down.
- At the finish the same nut counts, and what paid stands beside it. The black one pushes it up, and then it goes down and off the
  thread. In the workshop the windsock is on a pole.
- **It is one nut from the drive to the workshop**, and never one that is hidden and another that is shown. The thread is right above its
  place there on every screen (`Stand.nut`), so it falls straight. The world draws it there too, and the page only leaves room.
- **The page lets the nut go** (`isPageOpen`), and no time of its own does. It stands on the edge of the stone. How it hits is worked out as
  for a stiff body (`Tumble.swift`), with the sound and the knock at the touch.
- Two drawn thumbs for the first three starts, and then the tail lamps say it.
- The choice of track: the picture comes to you, and then the world is built towards the car, in 0.85 seconds. A touch goes back.
- The car is the green pickup. Each upgrade is a real thing from a car, at its own place, and its sign shows the same thing.
- Parts come back only through upgrades and finds. The shop is wholly random, also when the car is damaged.
- Lamps lights what is hard to see.

**After this build**, in issues: the number plates (#487), the privacy page (#488), forced tracks (#489), the crate (#490) and
the pictures for the App Store (#491).

## The forest

- **The seed picks one type for a track** (`Woods.swift`), from a draw of its own, so that nothing else on the track changes. A
  type is data. A new kind of tree is a case with its crown and colours, a mesh, and a line in a type.
- **The places for trees are fixed in the world** and not along the road, so the same trees stand there when a way is taken.
- No tree hides the next 60 metres of road or the signs between two ways. Tests hold it for all types.
- **Chosen by the repo owner on 2026-12-30, from pictures**: the light haze (0.85), trestles of round logs under the road, and all
  six types. The trees are to have the height and the width they have in nature.
- **The ground goes between a ravine and a hillside along a track, from the seed** (the repo owner, 2026-12-30), with trees of 9 to 16
  metres. The road near the ground was turned down. **(proposed)** The change is slow and never a step in view, from a draw of its
  own. The hillside rises on either side, and lies 2 metres deeper than in the picture, so that the whole fall is seen. The rule for a
  fall stays. It is not built yet: #523 has the sketch.
- `ground`, `depth` and `haze` in a type are not drawn yet, since `Blocks.swift` does not read them. The rest is in #523.

## How it is built

- `Driving` has the rules and `World` what is drawn. Both are plain Swift, and are tested on Linux.
- `Sources/Klippe` is the app. It is a program in the package on a Mac, and `ios/Klippe.xcodeproj` on an iPhone.
- **Swift on Linux** is the Docker image `swift:6.4`. `swift test -c release -Xswiftc -enable-testing` in `products/klippe`, with a
  `--scratch-path` outside the repo. SwiftUI and Metal are not compiled there, so a new commit is built on a Mac too.
- `Preview` draws the game without a phone, as pictures and frames of a film.
- `klippe.yml` builds and tests both on a Mac, for a push to a branch under `claude/` that changes the game and whose newest
  commit has the line `Mac-build: yes`. It has no key. The upload is `stabel.yml` with the app `klippe`.
- The Macs at GitHub have no Metal 4, so the pictures from there show the menus, and never the road.
- **A stored property of a class is never passed as `inout` to what can read it again.** A release build can read it even where the source
  would not, and Swift stops the app, while a debug build goes on. It stopped the choice of track in 202612301942, and was seen on Linux
  with `Renderer.swift` in release and a stand-in for Metal that draws nothing. Nothing else runs `Renderer.hang` before a phone.
