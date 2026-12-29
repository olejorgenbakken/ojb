# Stabel: the website

Part of `stabel.md`, which says who stated it and has the list of the other files.

## The website

- **The homepage highlights selected features in an asymmetric bento grid.**
  There is no separate Features page; legacy `/features` URLs redirect to
  `/#highlights`.
- **Bento means visibly distinct cards, not open cells separated by whitespace.**
  Each card uses a flat `--surface` fill and the Stabel `--radius`, with no
  border, shadow or gradient. Every card contains a real simulator screenshot,
  not generated artwork. Card spans vary.
- **The app decides what the homepage shows.** `products/stabel/features.json`
  lists each feature, its words, its place and how the app opens on it. The page
  and `products/stabel/web/capture-screenshots.sh` both read it, so a feature is
  added there and nowhere else.
- **Every screenshot is in Apple's own product bezel, whole.** That goes for the
  cards too. The owner has accepted Apple's licence. The iPhone is black, and
  the watch is silver with a light band. Never crop, tilt, cover, recolour or
  add a shadow to the device, never draw one in CSS, and never commit the bezel
  files themselves. References:
  https://developer.apple.com/design/resources/#product-bezels
  https://developer.apple.com/app-store/marketing/guidelines/#section-products
- **The pictures update themselves.** `products/stabel/web/nightly.sh` takes
  them again at night when the app has changed in `main`, and publishes straight
  to `main` without review.
- **Standout features may break out of the grid as full-bleed sections.**
- **The homepage shows selected differentiators, not an exhaustive feature
  list.** Keep each card to a short heading and one brief sentence.
- **Only advertise implemented features.** Verify claims against the app. The
  Live Activity exists.
