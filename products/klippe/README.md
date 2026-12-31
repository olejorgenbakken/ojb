# Klippe

A small car on a road in pieces, for iPhone and Mac. `VOCABULARY.md` has every word that is shown, and
`ios/store/testflight.md` says how it gets to an iPhone. `brand/BRAND.md` says what it looks like.

On a Mac with Metal 4 and Xcode 27, in this directory:

```sh
swift run -c release KlippeMac
```

The rules, without a window:

```sh
swift test -c release -Xswiftc -enable-testing
```
