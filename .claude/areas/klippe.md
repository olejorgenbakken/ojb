# Klippe

A roguelike with a small car on a road in pieces, for iPhone, Mac and Apple TV. The
rules, the drawing, the sound and both apps are in `products/klippe`, and what is decided is in
`docs/superpowers/specs/2026-12-28-klippe-design.md`. `VOCABULARY.md` has every word that is shown.

Session: `session_01Y4CEwYYKYt4xX9wQeza9QZ`

## Where it is

- **It is played to find out what is fun.** All is grey blocks until the look below is built.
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

## How it is built

- `Driving` has the rules and `World` what is drawn. Both are plain Swift, and are tested on Linux.
- `Sources/Klippe` is the app. It is a program in the package on a Mac, and `ios/Klippe.xcodeproj` on an iPhone.
- `klippe.yml` builds and tests both on a Mac, for a push to `claude/kart-sketch` whose newest commit has the
  line `Mac-build: yes`. It has no key. The upload is `stabel.yml` with the app `klippe`.
- The Macs at GitHub have no Metal 4, so the pictures from there show the menus, and never the road.
