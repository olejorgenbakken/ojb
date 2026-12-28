---
name: apple-screen-check
description: Checks how an iPhone or Apple Watch screen really looks, in light, dark and the largest text, and against Apple's current Human Interface Guidelines. Use before calling a change to a SwiftUI screen, chart or watch page in products/ done, when taking screenshots in the simulator, or when a question about what the HIG says comes up. For web pages use accessibility-engineering, for the Swift language write-swift.
---

# Apple screen check

A screen that looks right at normal size in light mode says little about the rest. Most faults
found here were at the largest text, in dark mode or below the first screenful.

Steps 1 and 3 work anywhere. Step 2 needs a Mac with simulators named `Shared iPhone` and `Shared
Watch`. Without one, use pictures from someone who has it, or say that the screen was not seen.
The scripts are for Stabel. Another product needs its own paths in `shots.sh`.

## 1. Read what Apple says now

```sh
python3 .claude/skills/apple-screen-check/scripts/hig.py charts typography
```

The names are those in the address of each HIG page. The pages are drawn by JavaScript, so
fetching them the usual way gives nothing. Quote the page, and say so when an answer is your own
judgement. In Stabel the owner's exceptions in `taste/references/stabel.md` win over the HIG.

## 2. Take the pictures

Build first, from `products/stabel`:

```sh
xcodebuild -project Stabel.xcodeproj -scheme Stabel -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/xcode -quiet build
```

For the watch: `-scheme StabelWatch` and `generic/platform=watchOS Simulator`. Then:

```sh
.claude/skills/apple-screen-check/scripts/shots.sh phone /tmp/food.png -tab food -end 0.5
.claude/skills/apple-screen-check/scripts/shots.sh watch /tmp/watch.png -show session
```

It takes the turn, installs, takes the pictures, joins them in one sheet, puts light or dark back
and gives up the turn, also when it fails. The options after the file are those in the README of
Stabel. `WAIT=15` before the command waits longer than 8 seconds on the phone and 12 on the
watch.

- **See the whole page.** `-end YES` shows the bottom and `-end 0.5` the middle, in a `List` or
  `Form` on the phone. The same number is another place on the page at another text size.
- **Open the sheet in the next step**, not in the same round of tool calls as the script. That
  shows the old file.
- **A state no option reaches** needs a temporary change in the code. Check `git diff` before the
  commit. `simctl` cannot tap.
- **Do not delete the app to see a first launch.** That deletes its data. `-new YES` shows it, and
  `shots.sh` then leaves out `-example YES`, which would fill the log again.

## 3. Look for

- Words split in the middle, cut-off text, a number parted from its unit.
- Things on top of each other, and rows that should have become columns.
- A column of fixed width that squeezes the one beside it.
- Meaning shown by colour alone.
- Text on lines or bars in a chart, and labels that collide.

In a chart:

- Give it a name and a summary for VoiceOver, and hide marks that only help the drawing.
- A day without data is not zero. Leave it empty and write "6 of 7 nights".
- Limit the text size inside the plot, and write the exact values as text outside it.

## 4. Say what was not checked

VoiceOver has to be heard on a real iPhone or watch. Read the labels in the code or in
Accessibility Inspector, check that they say what the screen says, and write in the pull request
that VoiceOver was not run. Do the same for anything else that was not seen.
