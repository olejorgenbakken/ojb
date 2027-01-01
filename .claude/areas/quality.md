# Quality

The tests, what they must cover, and trying what other sessions made before it goes into `main`. It
says what it tried, what failed and what it could not see, and the owner of the area makes the fix. A
session in Claude Code or Copilot has no Xcode and no simulator, so an app that compiles is not seen.
A Grok Build session on macOS can open the simulator, and still says what it did not see. The workflows
that run the tests belong to `ci`, which asks before a test runs less often.

Session: none. Each change is tried by a fresh one, which reads this file and the change.

## How a change is tried

1. Take a copy of the pull request outside the repo: `git fetch origin pull/<n>/head`, then `git archive`. Never
   try it in the checkout.
2. Read the difference, and ask for each line what a person could lose by it: data, a session, a run, money.
3. Run its own tests. Then write a small program that does what they do not: random touches in random order,
   damaged files, a lost connection, a stop in the middle, a saved file from the build people have now.
4. Compare each sentence that people read with the code: `notes.md`, `privacy.md` and the words on the page.
5. See that the head has not moved, and answer the maker, `ci` and `coordination` with the commit, what was tried
   and what was not seen. Only what hurts a person or stops an upload holds a change back, and lost data too when the app is shared.

## On Linux

Swift runs in Docker with the image `swift:6.4`, as a user that is not root, with the copy mounted. `swift.yml`,
`subscriptions-core.yml` and `klippe.yml` have the commands. Four tests of Stabel need Apple, and `swift.yml` skips them.

**Where Docker does not run,** which is so in the cloud, the compiler from `download.swift.org` for Ubuntu 24.04 works: 1 GB, unpacked
in the scratchpad, with its `usr/bin` first in `PATH`. A first build of Klippe takes two to three minutes. Work in a copy of the repo.

- **Stabel:** `products/stabel/core`, the widgets in `products/stabel` and `packages/tokens/apple` are tested.
- **Backrow:** `products/subscriptions/core` is tested.
- **Klippe:** all but the app itself. `swift run -c release Preview out.png` draws the road, the workshop and the
  choice of track. `Sources/Preview/Scenario.swift` has the options.
- **A page in SwiftUI** is compiled in a small package with stand-ins for the types from Apple, Swift 6 and
  `.defaultIsolation(MainActor.self)`. A stand-in must do what the app does, or it hides the fault.
- **The websites:** build, and `playwright test --trace off` with the browser that is installed. For a change that moves
  code, build before and after and compare the finished HTML.
- **The notes:** `twice` and `faults` in `scripts/release-notes.mjs` must both be empty.

The programs from the first session were made for one change each, and are not kept.

## What has often been wrong

- **Compiles on Linux and not on a Mac.** `@State` with an `if` as its first value. A type in the app with the same
  name as one in `core`, also when `private`. A missing argument inside `#if OWN`. A widget that uses a file only the app has.
  `Double?` where `CGFloat?` is asked for. A long `body`.
- **Stops when run.** A closure without `@Sendable` in a class on the main actor, given to an API from Apple that calls it
  from another thread.
- **What is shown is not what is saved**, after a value is typed and the page is closed at once.
- **The watch and the phone** answer in the other order, late or twice. Undo and redo bring back half of it.
- **A file from an older build** has a name that is gone, or one thing twice.
- **A text about data** that is right for the app and forgets the website, or the other way.
- **A test that is green whatever the code does.** Break the code, and see that the test is red.
- **My own mistakes:** a fault told before it was tried in the real code, a number not counted twice, and a yes that was
  said to hold for a later change. A correction is sent at once.

What only a real device can show is in the issues with the label `quality`.
