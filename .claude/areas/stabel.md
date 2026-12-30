# Stabel

Everything in `products/stabel` except the 3D, the website and `store/`: the iPhone and Apple Watch apps, the
widgets, `core/` and `store/testflight.md`. That includes the pages the body is shown on. The rest of
`store/` belongs to `app-store`: tell it when a change makes a claim there wrong. The files in `3d.md`
belong to that session, and `web/` to `websites`. This one has no Xcode or simulator, so apps are built in GitHub
Actions and nothing is seen on a screen here.

Session: `session_01Y4CEwZF2kfnsSkvWN4Ry4R`

## What the next session must know

- **The core tests run here** in the Docker image `swift:6.2-noble`: `swift test` in `core/`, about five minutes
  for all of them, and quick with `--filter`. `phone/`, `watch/`, `shared/` and the widgets are only compiled
  by Apple's tools, so read them twice.
- **A pull request** is read as a draft by the advisers it concerns and `quality`, then `ci` sends it to Xcode
  Cloud, and `coordination` merges it. After a red build it is a draft again before the fix is pushed.
- **Questions about pain** are only in the repo owner's own TestFlight build, inside `#if OWN`. What is left before
  others get them is in https://github.com/olejorgenbakken/ojb/issues/395.
- **What is left** is in the issues with `area:stabel`, and what can wait from the last reviews is gathered in
  https://github.com/olejorgenbakken/ojb/issues/379.
