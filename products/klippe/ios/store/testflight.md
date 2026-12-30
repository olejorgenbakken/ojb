# To TestFlight

GitHub builds, signs and uploads, as for Stabel. The membership and the key are steps 1 to 3 in
`products/stabel/store/testflight.md`, and are shared by all the apps.

## 1. Register the identifier

At <https://github.com/olejorgenbakken/ojb/actions/workflows/stabel.yml>, choose Run workflow, `setup`
and the app `klippe`. It registers `ojb.klippe`, and then stops and asks for the app record.

## 2. Make the app record

At <https://appstoreconnect.apple.com/apps>, choose +, then New App.

| Field            | Value              |
| ---------------- | ------------------ |
| Platforms        | iOS                |
| Name             | Klippe: Loose Road |
| Primary language | English (U.S.)     |
| Bundle ID        | `ojb.klippe`       |
| SKU              | `klippe`           |
| User access      | Full access        |

`Klippe` alone was taken in the App Store. Under the icon it is still Klippe.

Run `setup` again. It says "Ready for the first upload" when nothing is missing.

## 3. Upload a build

In the same place, choose `testflight` and the app `klippe`. It only works from `main`. Apple needs some
minutes before the build can be installed.

## 4. Install it

The iPhone needs iOS 27 and Metal 4, which is iPhone 12 or later.

1. Under TestFlight, make a group under Internal Testing with automatic distribution, and add your own
   user. Internal testing needs no review.
2. Install TestFlight from the App Store, and accept the invitation.
3. Install the game. A build works for 90 days.

## Test Information

**Beta description**

> A small car on a road in pieces. Steer with one thumb and jump with the other. Choose a way by its road
> sign, pick up nuts, and spend them on the car in the workshop.
>
> The run is saved between tracks. Its code gives the same run to somebody else.

## Mac

The repo owner wants it from the code and through TestFlight, as long as an upload takes no longer (2026-12-29). It does
not: the build for iPhone and iPad runs on a Mac with Apple silicon, and there is no second archive.

- It needs macOS 27, since the app asks for iOS 27.
- **It is turned on for each group of testers**, once: the group, Settings, "Test iPhone and iPad Apps on Apple Silicon Macs".
- The window can be any size and fill the screen, because the app is for iPad too and can be turned all ways. It is driven
  with keys there, since a pointer is only in one place at a time.

Whether anybody has tried it there is not written down. From the code it is run as `README.md` says.

## Not tried yet

Several builds are uploaded, and the repo owner plays them on an iPhone. The front page and the end page have not been on
a device. An iPad, VoiceOver and the largest text are not tried in any build that is written down here.
