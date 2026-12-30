# Klippe

A roguelike with a small car on a road in pieces, for iPhone, Mac and Apple TV. The
rules, the drawing, the sound and both apps are in `products/klippe`, and what is decided is in
`docs/superpowers/specs/2026-12-28-klippe-design.md`. `VOCABULARY.md` has every word that is shown.

The first session, `session_01Y4CEwYYKYt4xX9wQeza9QZ`, ended on 2026-12-30. Its drawings, the approved boards and the number
plates are in `products/klippe/design` on the branch `claude/kart-sketch`, and `README.md` there says what each is.

## Where it is

- **The next build is https://github.com/olejorgenbakken/ojb/pull/465.** Its text says what is left.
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

- While driving there are only two nuts at the upper left and a windsock at the upper right, fastened to the edge of the
  screen and never to the car. The brass nut has the nuts of the track and rests on the black one, which has ×. The windsock
  has a band for each part. The pause button shows when no thumb is down.
- At the finish the same nut counts, and what paid stands beside it. In the workshop the windsock is on a pole.
- Two drawn thumbs for the first three starts, and then the tail lamps say it.
- The choice of track: the picture comes to you, and then the world is built towards the car, in 0.85 seconds. A touch goes back.
- The car is the green pickup. Each upgrade is a real thing from a car, at its own place, and its sign shows the same thing.
- Parts come back only through upgrades and finds. The shop is wholly random, also when the car is damaged.
- Lamps lights what is hard to see.

**After the build**

1. The number plates with Game Center: all 79 are approved, drawn and written. The daily run has one leaderboard. Nothing is
   made at Apple before the repo owner has seen the IDs, the points and the hour a new day starts.
2. The privacy page in Settings, hidden while `ios/store/privacy.md` has square brackets.
3. Forced tracks: one on track 3, 4 or 5, and always on 8. The half-finished bridge, the power cut, the toll road and the big one
   are drawn and tried first, and not a torn windsock. The tunnel gives way to one.
4. The crate, and shorter stretches without a jump.
5. All eight pictures for the App Store, with the new car.

## How it is built

- `Driving` has the rules and `World` what is drawn. Both are plain Swift, and are tested on Linux.
- `Sources/Klippe` is the app. It is a program in the package on a Mac, and `ios/Klippe.xcodeproj` on an iPhone.
- **Swift on Linux** is the Docker image `swift:6.4`. `swift test -c release -Xswiftc -enable-testing` in `products/klippe`, with a
  `--scratch-path` outside the repo. SwiftUI and Metal are not compiled there, so a new commit is built on a Mac too.
- `Preview` draws the game without a phone, as pictures and frames of a film.
- `klippe.yml` builds and tests both on a Mac, for a push to a branch under `claude/` that changes the game and whose newest
  commit has the line `Mac-build: yes`. It has no key. The upload is `stabel.yml` with the app `klippe`.
- The Macs at GitHub have no Metal 4, so the pictures from there show the menus, and never the road.
