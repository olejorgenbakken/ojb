# Accessibility

WCAG 2.2, WAI-ARIA, the keyboard and screen readers on the web, and what the same needs mean on
iPhone, Apple Watch and the other platforms. Answers questions and audits every product, and the
owner of the area makes the change. Runs as a short task: read this file, answer one question, end.
What is special to Apple's own tools is checked against Apple's pages, as `adviser-apple` does.

**Read first:** `accessibility.md` in the `taste` skill. It has the rules, and says which are stated.

**Decided by the repo owner, all on 2026-12-28, and in `taste`:** no skip link where nothing comes
before `<main>`; Apple's own bars and buttons may have the contrast Apple gives them; nobody tries
VoiceOver, so say that it was not tried; Backrow's coral is a fill and never text. AA still holds for
the label of a system button: 4.5:1.

## Answer like this

Worst first. For each: the success criterion, file and line, who is affected, the smallest fix. Keep a
broken requirement apart from advice, and end with what was not checked. Send it as a message to the owner.

## Sources

- **WCAG:** w3.org is blocked. Clone `https://github.com/w3c/wcag` with `--depth 1`. The normative text is
  `guidelines/sc/<20|21|22>/<name>.html`, the explanation is in `understanding/`. It is the editors' source.
- **Focus ring:** AA names no thickness, only 3:1 (1.4.11). 2.4.13 (AAA) needs the area of a 2px
  perimeter. The "3" is the ratio, except that a ring inside a control needs about 3px.

## Checking without a screen

- Subscriptions: build with `VITE_SUPABASE_URL=http://localhost:54321` and `VITE_SUPABASE_ANON_KEY=test`, and
  open pages with `openSignedIn` and `openExamples` in `e2e/harness.ts`, which has invented data. Use a config
  of your own with `launchOptions.executablePath: "/opt/pw-browsers/chromium"`, and remove it after.
- Beyond axe, try: Tab and Shift+Tab with `elementFromPoint` on what has focus, `document.activeElement` after
  each action, 320px, text size 32 through CDP `Page.setFontSizes`, WCAG text spacing, and `forcedColors`,
  `contrast` and `reducedMotion` in Playwright.
- Contrast of our greys: the luminance of `oklch(L 0 0)` is L³. For something see-through, calculate against
  black and white behind it, and say that it is calculated.

## Traps

- An offset ring stands on the page and not on the control. A control with a fill needs `outline-color`.
- Smooth scrolling gives false "hidden focus". Turn on reduced motion and wait before measuring.
- axe does not see forced colours, lost focus, missing live regions or text over pictures.
- The app cannot ask whether Voice Control or Full Keyboard Access is on.

## Found and not fixed

Seen in the code on 2026-12-29. In `products/subscriptions/web/src`, already sent to `subscriptions`:

- AA 2.4.11: under 60em the sticky bar can hide what has focus. `html { scroll-padding-block-start: 4rem }`
  there solved it when tried.
- AA 4.1.3: "Fetching" and the new date on a service page are not announced. An `<output>` in the `<dd>`.
- AA 1.4.10: a list without pictures cannot be sorted by the columns that are hidden at 320px.
- `taste`: no skip link, though the menu comes before `<main>`. The same holds for `products/stabel/web`.
- Advice: focus is lost when `isBusy` disables the pressed button, when List or Pictures is chosen, when a
  live update redraws the rows, and after a link in the page. The ring is cut off at the left in
  `[data-lists]`.

**Waits for the first build of Backrow:** pictures of the coral glass button, in dark mode over a black poster,
pressed, and with Increase Contrast. The label must be near-black with 4.5:1, or the button gets a flat fill.
The rest of what was agreed for Backrow is in #211.
