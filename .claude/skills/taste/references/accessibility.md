# Accessibility

## Stated

- **WCAG 2.2 AA is the floor in every project**, including private ones.
- **AAA contrast on text**, because the greyscale palette makes AAA cheap to
  reach — so there is no excuse not to.
- **Three verification gates, all of them:**
  1. **axe in CI** on every commit
  2. **Keyboard walkthrough** — no flow counts as done until it completes
     without a mouse
  3. **Lint rules**, so failures surface while typing rather than in CI

  Trying the primary flows with VoiceOver was a fourth. The repo owner removed it on
  2026-12-28, since no session has a device and it was never done. What a screen reader
  needs in the code still applies. Say that it was not tried, and never that it was.

He was offered a pragmatic option and a semantics-only option, and chose the
formal level. It is not negotiable against delivery speed.

## What the rest of the taste already buys

The visual system was not designed for accessibility, but it lands there anyway,
and the overlap is worth knowing so it is not accidentally undone:

| Taste rule                               | Accessibility consequence                                         |
| ---------------------------------------- | ----------------------------------------------------------------- |
| Greyscale only                           | Contrast is a single lightness subtraction — trivially verifiable |
| Pattern and shape in charts              | Satisfies 1.4.1 Use of Colour outright                            |
| Red on text and icons only               | Colour is never the sole carrier of meaning                       |
| `currentColor` focus outline             | 2.4.7, 1.4.11 and 2.4.13 met, except on a fill with inverted text |
| Motion only from the voice               | 2.3.3 met, since reduced motion turns it off                      |
| Native popover, dialog, invoker commands | Focus trapping and `Esc` handled by the platform, correctly       |
| Airy density, 65–70ch measure            | 1.4.12 text spacing passes without adjustment                     |

The inverse is also true: **breaking a taste rule usually breaks an
accessibility rule too.** A red button fill reintroduces a colour-only signal; a
removed focus outline fails 2.4.7.

## Contrast targets

AAA means **7:1 for body text** and 4.5:1 for large text (≥24px, or ≥18.66px
bold). With chroma at 0, contrast is a function of lightness alone — compute it
from the OKLCH seeds rather than eyeballing hex pairs.

Every text token must be checked against the surface it actually sits on, in
**both modes** — `--bg`, `--surface` and `--surface-2` are three different
backgrounds, and the worst case is always `--surface-2`. Both `--fg` and
`--fg-muted` clear 7:1 everywhere; the worst case in the system is 7.24.

That is a result, not an accident. The tokens were first chosen by eye and three
of them missed the targets their own comments claimed. **Compute, do not
eyeball** — and when a token changes, recompute the whole table rather than the
one pair that changed.

**Text over a blur stands on a solid plate, and is measured against the plate.** What
is not text, such as a line, has 3:1 against the worst that can lie behind it: black in
light mode, white in dark. With less transparency, more contrast or forced colours there
is no blur, and an outline says the same. On Apple's platforms bars and buttons use the
system's own material, with the contrast Apple gives them, also where it is below 7:1.
Stated. Text of our own keeps 7:1.

Borders have a separate target: WCAG **1.4.11** asks 3:1 of any boundary that is
the only thing identifying a control. `--line` is 1.20:1 in light mode and is
decoration only; `--line-field` exists to satisfy 1.4.11 on form fields.

`--danger` is text and icons, so it is held to the same 7:1 as any other text,
not to 4.5:1. Since red may never be a fill, only the text contrast needs
checking — one of the places the colour rule simplifies the work. Meeting 7:1 in
dark mode costs chroma (0.17 → 0.128): sRGB has nothing more saturated at that
lightness, and the contrast floor outranks the saturation.

## Semantics before ARIA

Native elements first, always — this is also Law 3 from `SKILL.md`, so the two
reinforce each other. `<button>`, `<dialog>`, `<details>`, `popover`,
`command`/`commandfor`. ARIA only where the platform genuinely has no element,
and then with a note explaining which element was missing.

A `<div>` with a click handler is a defect. So is `role="button"` on anything
that could have been a `<button>`.

## The gates, operationally

- **axe in CI** — `@axe-core/playwright` in the e2e suite, failing the build on
  any violation. Not a report; a gate.
- **Keyboard walkthrough** — part of the e2e suite, driven by `Tab`, `Enter`,
  `Space` and `Esc` only. A flow that cannot be scripted without a mouse is the
  finding.
- **Lint rules** — see the open risk in `stack.md`. oxlint's a11y coverage may
  not be sufficient; the stated accessibility requirement outranks the linter
  preference, so if a choice is forced, keep the rules and change the linter.

### The person's own settings

Each page is looked at once with forced colours, more contrast, reduced motion and
double text size, because axe passes where these fail. What is chosen, on or focused must
still be seen. A state shown only by a background needs a border or a mark in forced
colours: on and off looked the same on the switches in Subscriptions.

## On iPhone, iPad, Mac and Watch

Contrast, colour alone, dark mode and motion are the same as elsewhere. This comes in
addition.

- **Headings** have the header trait where the system does not give it.
- **When something disappears,** focus goes to what took its place.
- **Text follows Dynamic Type** at every size on iPhone, iPad and Watch, and wraps instead
  of being cut off. The Mac has no Dynamic Type, so the system's text styles are used
  there. The system's tab bar does not grow, but shows a tab large when it is held. A bar
  of our own does the same.
- **What is drawn on a canvas** has a list that can do the same. A button to it is always
  there, and it opens first with VoiceOver on.
- **Never build on knowing which aid is in use.** An app cannot ask about Voice Control or
  Full Keyboard Access. VoiceOver may decide what opens first, never what can be reached.
- **A gesture has a button** that does the same.
- **The name of a control** starts with the word that is seen on it, so that it can be said
  to Voice Control. An icon alone has a name a person would guess.
- **What is chosen** has the selected trait, and a mark that is not only a shade of grey.
- **A touch area** is 44 x 44 points on iPhone, iPad and Watch, and 28 x 28 on the Mac. It is
  smaller only where there is no room, and never under 28, or 24 on the Mac. Apple allows
  20 there, but WCAG 2.5.8 asks for 24.
- **An Accessibility Nutrition Label** in the App Store is claimed only for what has been
  tried on every common task. VoiceOver is not tried here, so it is not claimed.

The sizes are from Apple's Human Interface Guidelines, read on 2026-12-28. This section and
the one above are not the repo owner's words. `coordination` agreed to them.

## Judgement calls this leaves open

- **Zebra striping**, and the row that is pointed at, must still clear contrast for
  the text on them — check `--fg` against `--surface`, not only against `--bg`.
- **Borderless form groups** rely on proximity, which screen readers do not
  perceive. Use `<fieldset>` and `<legend>`, even when the visual grouping is
  pure whitespace — otherwise the relationship exists for sighted users only.
- **Airy layouts increase scroll distance**, which costs screen-reader and
  switch users more than it costs mouse users. Landmarks and skip links are
  therefore mandatory, not optional polish. A page with no link or control before
  `<main>` needs no skip link, since there is nothing to skip (2026-12-28).
