# Kart

A roguelike with a small car on a road in pieces, for iPhone, Mac and Apple TV. It has no name yet. The
rules, the drawing, the sound and both apps are in `products/kart-sketch`, and what is decided is in
`docs/superpowers/specs/2026-12-28-kart-game-design.md`. `VOCABULARY.md` has every word that is shown.

Session: `session_01Y4CEwYYKYt4xX9wQeza9QZ`

## Where it is

- **It is played to find out what is fun.** All is grey blocks on purpose. The look and the name wait for the repo owner.
- **iPhone first, in TestFlight, and then Mac**, chosen by the repo owner on 2026-12-29. The identifier is `ojb.kart`.
- **On a phone, a drag steers and a lift jumps**, also chosen then. It is easy to change after it is tried.

## How it is built

- `Driving` has the rules and `World` what is drawn. Both are plain Swift, and are tested on Linux.
- `Sources/Sketch` is the app. It is a program in the package on a Mac, and `ios/Kart.xcodeproj` on an iPhone.
- `kart-sketch.yml` builds and tests both on a Mac, for a push to `claude/kart-sketch` whose newest commit has the
  line `Mac-build: yes`. It has no key. The upload is `stabel.yml` with the app `kart`.
- The Macs at GitHub have no Metal 4, so the pictures from there show the menus, and never the road.
