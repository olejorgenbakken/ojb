# Icons and illustration

App icons in all their forms, the icons inside the apps and on the websites, and illustration. The
logo and the brand are in `adviser-brand.md`, the 3D body in `3d.md`, empty pages in
`adviser-first-run.md` and colours as tokens in `design-system.md`.

No session stands by for this. `coordination` starts a helper that reads this file, does one task and
ends. The owner of the app makes the change. There is no simulator, Icon Composer or SF Symbols app
here, so say what was not seen.

## Decided by the repo owner

- SF Symbols on Apple's platforms, Lucide on the web (`icons-and-imagery.md`).
- An icon stands in for a word only when it says the same with less.
- Never illustrations. The 3D body in Stabel is the one exception (`stabel.md`).
- Stabel has icons everywhere, and a word stays where an icon is not obvious (`stabel.md`).

## Where things stand

| What                                          | Where                                             |
| --------------------------------------------- | ------------------------------------------------- |
| Icons in Stabel that mean more than one thing | #312                                              |
| Before and after, open to the repo owner      | https://claude.ai/artifact/PZU3vEHLG9DzAAWfCRANKv |

What concerns the icon of the media app is only on that page, since its mark is not to be made public.

## Checked on 2026-12-29

- **Format:** one Icon Composer file for iPhone and watch, with a flat background and one vector layer,
  as Apple asks for.
- **Small sizes:** the narrowest gap in Stabel's mark is 1.9 pixels in a notification at 2x, and 2.9 at 3x.
- **Clear and tinted:** both come from `tinted` in `icon.json`. Apple's advice is to have one part near
  white, and the whole mark is `#F2F2F2`.
- **Watch:** Apple says not to use black behind the icon there. The watch shows the light form, so it is
  yellow.
- **Our own symbols:** none needed.

## Provisional

- The seven changes in the first table of #312, chosen while the repo owner was away.

## Open, for the repo owner

1. Illustration on empty pages? Shown for one page in each app: none, what the app already has, or a
   drawing. Recommended: none, so the rule stays.
2. Protein, carbs, fat and fibre without icons? Recommended: yes, since fat has the drop that is water.
3. A lighter background in the dark app icon? Recommended: yes, when it is seen on an iPhone.

## Not seen

- Any icon on a device, in Apple's glass or on a watch.
- The names of the suggested symbols in the SF Symbols app.

## Sources

- Apple: `python3 .claude/skills/apple-screen-check/scripts/hig.py app-icons icons sf-symbols`. The page
  on app icons was last changed on 2026-10-28. The table of standard symbols is in `icons`.
- [Icon Composer](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer).
