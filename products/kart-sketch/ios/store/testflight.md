# To TestFlight

GitHub builds, signs and uploads, as for Stabel. The membership and the key are steps 1 to 3 in
`products/stabel/store/testflight.md`, and are shared by all the apps.

## 1. Register the identifier

At <https://github.com/olejorgenbakken/ojb/actions/workflows/stabel.yml>, choose Run workflow, `setup`
and the app `kart`. It registers `ojb.kart`, and then stops and asks for the app record.

## 2. Make the app record

At <https://appstoreconnect.apple.com/apps>, choose +, then New App.

| Field            | Value                                                                  |
| ---------------- | ---------------------------------------------------------------------- |
| Platforms        | iOS                                                                    |
| Name             | Not chosen. A working name will do, and can be changed until a release |
| Primary language | English (U.S.)                                                         |
| Bundle ID        | `ojb.kart`                                                             |
| SKU              | `kart`                                                                 |
| User access      | Full access                                                            |

Run `setup` again. It says "Ready for the first upload" when nothing is missing.

## 3. Upload a build

In the same place, choose `testflight` and the app `kart`. It only works from `main`. Apple needs some
minutes before the build can be installed.

## 4. Install it

The iPhone needs iOS 27 and Metal 4, which is iPhone 12 or later.

1. Under TestFlight, make a group under Internal Testing with automatic distribution, and add your own
   user. Internal testing needs no review.
2. Install TestFlight from the App Store, and accept the invitation.
3. Install the game. A build works for 90 days.

## Test Information

**Beta description**

> A small car on a road in pieces. Drag to steer, and lift the thumb to jump. Choose a way by its road
> sign, pick up nuts, and spend them on the car in the workshop.
>
> Everything is grey blocks for now, since it is how it plays that is tried. The run is saved between
> tracks, and only on this phone. A later build can begin a new run.

## Mac

Not in TestFlight yet. It needs a sandbox, another signature and its own way through `release.sh`. On a Mac
the game is started with `swift run Sketch` in `products/kart-sketch`.

## Not tried yet

No build is uploaded, and nobody has seen the game on an iPhone. The icon is a picture for the time being.
