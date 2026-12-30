# Stabel

Everything in `products/stabel` except the 3D, the website and `store/`: the iPhone and Apple Watch apps, the
widgets, `core/` and `store/testflight.md`. That includes the pages the body is shown on. The rest of
`store/` belongs to `app-store`: tell it when a change makes a claim there wrong. The files in `3d.md`
belong to that session, and `web/` to `websites`. This one has no Xcode or simulator, so apps are built in GitHub
Actions and nothing is seen on a screen here.

## What the next session must know

- **The core tests run here** in the Docker image `swift:6.2-noble`: `swift test` in `core/`, about five minutes
  for all of them, and quick with `--filter`. Mount all of `products/stabel`, skip what `swift.yml` skips, and add
  `--skip Locked`, since those fail for the root user of the image. `phone/`, `watch/`, `shared/` and the widgets are only compiled
  by Apple's tools, so read them twice.
- **A pull request** is read as a draft by the advisers it concerns and by a fresh session, which then sends it to
  Xcode Cloud with `scripts/ready.sh`, and `coordination` merges it. After a red build it is a draft again before the fix is pushed.
- **Questions about pain** are only in the repo owner's own TestFlight build, inside `#if OWN`. What is left before
  others get them is in https://github.com/olejorgenbakken/ojb/issues/395.
- **A drawing first** (the repo owner, 2026-12-30): "kan jeg få se visuelle endringer før du sender dem videre ut". What
  looks different is drawn as a private artifact in light and dark, with the app's own pictures and the largest text, and
  is built after a yes. How it looks is otherwise decided from the `taste` skill, marked provisional, and listed for them.
- **What they keep saying about looks**: fewer words, one job for each card, the same indent, no progress bars, an
  icon with its colour before a sentence, and no button where a tap on the row is enough.
- **Every upload to TestFlight needs its own yes** from the repo owner. `coordination` does it, never this session.
- **The limits for food, weight and training** that the advisers set are in the code beside each limit, in
  `README.md` and in `stabel-plan.md` and `stabel-food.md`. Do not loosen one without a new yes from the adviser.
- **Swift that only fails at Apple**: a function of the main actor as a value in a `static let`, a long `body`, `.sheet` on a row in
  a `ForEach`, a property of the view read in `visualEffect`, and `a?.x = f(a)` on something observed.
- **What is left** is in the issues with `area:stabel`, and what can wait from the last reviews is gathered in
  https://github.com/olejorgenbakken/ojb/issues/379.
