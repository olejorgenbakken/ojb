# Design system

What makes the products look and speak like one house, as code: `packages/tokens`, with colour, type,
space, the voices and what is generated for the web, Apple and Android, and `scripts/taste/` with the
check that enforces the rules. `coordination` owns the area. It is looked after by helpers: each reads
this file, does one task and ends.

Keep code, tokens and check in step with the `taste` skill, which is the repo owner's own words. Never add a
rule they have not stated. What is not decided goes to `coordination`, with two or three options. Read
`voices.md`, `colour.md`, `global-first.md` and `platforms.md` in the skill first.

## Decided about Backrow

By the repo owner on 2026-12-28, unless another is named:

- **Coral is `#FF7955`,** chosen among four. The first was `#FF8A6B`, which is the way back if the text on
  the button cannot be read. A lighter one, `#FEA88E`, and one toward orange, `#FE8448`, were not chosen.
- **Coral is never text.** `--brand-text` is the text colour. Coral that can be read is almost `--danger`.
- **The app uses Apple's own things as far as possible:** San Francisco, and the system's glass buttons with
  coral as tint. `coordination` took from this that pages, groups and text have Apple's colours too.
- **How the main button is made,** from `adviser-apple` and `adviser-accessibility`: `.glassProminent`, one
  on a page. The app sets the label to `backrow/on-brand` when it is enabled, since the system probably
  makes it white, 2.6:1. The label needs 4.5:1 in glass and 7:1 on the flat colour.
- **Coral alone never shows a state.** It needs a second sign with 3:1, such as a checkmark.

## Open

- **The coral on a real screen.** It is final only then. The first build of Backrow gives pictures of the
  main button in light and dark: normal, pressed, disabled, Increase Contrast, Reduce Transparency, and with
  a black poster behind it. Measure where the fill is darkest beside the letters. By a simple mix, and not
  Apple's, the glass must keep 78 % of the coral over black.
- **Increase Contrast is the most likely to fail.** If the fill turns black, give the label back to the
  system there. Apple also asks for variants of the colour for it, and the catalog has none.
- **If an app finds `backrow/brand` by name.** The package builds on a Mac, and no test looks a name up.
- **The mark of Backrow** is in https://github.com/olejorgenbakken/ojb/issues/148. Put it beside Stabel's in
  `packages/tokens` when more than the icon draws it.

## How to check

- `pnpm generate:tokens` after a change to a source, and never edit what is generated.
- `pnpm generate:check`, `check:taste`, `format:check`, `lint`, `typecheck` and `test`.
- `voice.test.ts` measures the brand of every voice, and `stabel.test.ts` all of Stabel's colours. For a new
  colour, use `contrastRatio` and `isInGamut` in `src/oklch`, and draw the options on a private page.
- A change to how a product looks is shown to its owner first, and `quality` tries it.
- What is published has a changeset.

## Traps

- **Push first, and mark a pull request ready some 15 seconds later.** In the same second, GitHub cancels the
  checks. Start them again with `rerun-failed-jobs`.
- **The taste check reads `.css`, `.ts` and `.tsx` only,** one line at a time. `Taste.swift` says that the check
  requires `tasteRoot()`, which is not so. The dot and the dash are caught in `.tsx` only.
- **A hex colour in a test breaks the taste check.** Compare with `r`, `g` and `b`.
- **`tasteRoot()` and `step()` set Instrument Sans,** so Backrow's new pages do not use them.
- **Wording is not checked by a tool.** `adviser-writing` found no dots or dashes in Stabel's Swift, so a check
  there was not worth building.
