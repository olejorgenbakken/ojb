# Form, space and motion

Whitespace is the only separator. Removing borders and shadows means spacing
stops being adjustment and becomes structure — if a layout is unclear, the
spacing is wrong, and there is nothing else to blame.

The units here, `em`, `ch`, `lh` and never px, are for the web. Apple's platforms
measure in points.

## Stated

- **Spacing is relative to text** — `em`, `ch` and `lh`, never px. Air tracks
  font size automatically.
- **No borders and no shadows by default.** Air alone separates content.
- **Blur has a job**: to hold back what is not chosen, or to carry the mood of a
  picture. Never decoration. Stated. Text over it stands on a solid plate; see
  `accessibility.md`. A whole layer has one blur, not each thing its own.
- **A gradient has a job**: a picture or a scene fades out at its edge, or text
  on a picture is kept readable. Never decoration. Stated. On the web `check:taste`
  still stops it, so a line with that job says `taste-allow` and which job it is.
- **A surface is one flat colour** from the token
  set, floating layers included. The one exception is `[data-tone]` in
  `@ojb/tokens/tone.css`, the colour of a picture behind the page about it, in
  `soft`. The text stands on one even tone and not on the picture.
  On iPhone and Mac a wide picture also fades at its top edge, under the clock and
  the buttons; see `icons-and-imagery.md`.
- **Density is airy**, in apps as well as on websites.
- **`prefers-reduced-motion`** disables all non-essential motion, in every voice.
- **Radius and motion are the voice's**, not this file's — see `voices.md`. They
  are `0` and "nothing moves" in `quiet`, which is the stated taste and the
  default reading of every rule below. A product that has picked `soft` or
  `playful` gets rounder corners and may move. What `soft` does differently on
  this page is said where it applies.

### The three border exceptions

Borders are forbidden except in exactly these places. This list is closed.

1. **Floating layers** — modal, menu, popover. A hairline border, and _no_
   shadow. This is the only place layering is marked. `::backdrop` is left to
   the browser (stated): its own dimming stands, because a transparent backdrop
   fails to say "modal" and a tint is a shadow by another name.
2. **Form fields.** They get a border even though nothing else does.
   Usability wins over the rule here, explicitly. In `soft` a field is a
   filled `--surface-2` instead, with an icon and a word in it, so it is known
   without its edge.
3. **Tables.** A line around the whole table, so its limits are clear, and
   one between rows, _and_ faint zebra striping. Every line is the faint
   `--line`: a strong outline was tried and rejected. The column headers stand
   out by weight, and a total goes in a `tfoot`, not in text above.
   In `soft` only the lines between rows are left, and a row gets `--surface`
   when it is pointed at. The headers are small and muted. The text in a table
   starts where the heading over it does.

Anything else asking for a border is asking for more space instead. That
includes the coloured stripe along one edge of a card or an alert: the taste
check rejects any border on a single inline side.

## How to implement

```css
:root {
  /* Text-relative spacing. The numbers are ratios to the current font size,
     so a component in smaller type gets proportionally tighter air for free. */
  --space-2xs: 0.25em;
  --space-xs: 0.5em;
  --space-sm: 0.75em;
  --space-md: 1.25em;
  --space-lg: 2em;
  --space-xl: 3.25em;

  /* Vertical rhythm between blocks of prose follows the line box, not the em. */
  --space-stack: 1lh;

  --hairline: 1px;
}

/* --radius and --radius-control are declared by the voice, not here. One
   blanket selector replaces every corner the browser rounds; a control may be
   rounder than the surface under it. Both are 0 in the quiet voice. */
* {
  border-radius: var(--radius);
}
:where(button, input, select, textarea, [role="button"]) {
  border-radius: var(--radius-control);
}

/* 1 — floating layers: border, never shadow */
dialog,
[popover] {
  border: var(--hairline) solid var(--line);
  box-shadow: none;
  padding: var(--space-lg);
}

/* 2 — form fields */
input,
textarea,
select {
  border: var(--hairline) solid var(--line);
  padding: var(--space-xs) var(--space-sm);
  field-sizing: content;
}

/* 3 — tables: outline, row rule AND zebra */
table {
  border: var(--hairline) solid var(--line);
  /* Not collapsed: WebKit paints a translucent collapsed line twice. */
  border-spacing: 0;
}
/* The column headers and the total are the only emphasis in the table. */
tfoot {
  font-weight: var(--weight-emphasis);
}
tbody th {
  font-weight: var(--weight-normal);
}
:is(thead, tbody) :is(th, td) {
  border-block-end: var(--hairline) solid var(--line);
}
tbody tr:nth-child(even) {
  background: var(--surface);
}
td,
th {
  padding: var(--space-sm) var(--space-md);
}
```

**Spacing in `ch` for horizontal measures** that relate to text length, `em` for
padding that should scale with the component's own type, and `lh` for the gaps
between stacked prose blocks. Reaching for px means the value does not belong to
the text — which usually means it belongs to a border width, and there are only
three of those.

## What a screen carries

Stated on 2026-12-31, as an instruction to every agent that makes or changes UI (#652).

- **Start from the screen somebody comes from.** What it already said, and how the two belong together, decides what
  this one shows.
- **When many actions and much text gather on one screen, ask the repo owner if it should be split.**
- **The same for a screen with several long lists.** They make it hard to discover a feature, and annoying to get back
  to it later.

Not decided: how much is too much.

## Motion

A duration is never written into a component. It comes from the voice, which is
what makes "nothing moves" enforceable rather than merely stated: in `quiet`
both tokens resolve to `0s linear`, so the same component is still in one product
and animated in another without a line of difference.

```css
/* A state change. Instant in quiet, 150ms in soft and playful. */
summary {
  transition: color var(--motion);
}

/* A moment worth marking. Nothing at all in quiet and soft, and the one place a voice is
   allowed to overshoot. */
@keyframes correct {
  from {
    scale: 0.96;
  }
}
[data-answer="correct"] {
  animation: correct var(--motion-celebration);
}
```

**A picture that can be opened lifts a little when it is pointed at**, in `soft`.
On iPhone, which has no pointer, pictures shrink slightly at the edge of a shelf,
and the large one on top follows the finger. A name never fades, because it would
lose its contrast. None of it with reduced motion.

The generated voice stylesheet sets both tokens to `0s linear` under
`prefers-reduced-motion`, so a component never asks and never forgets.

`@starting-style`, the native popover API and CSS anchor positioning are wanted
for their **functionality** — native behaviour, top-layer management,
positioning without a library — not for animating anything in. Use
`@starting-style` to define a correct initial state, not to fade something onto
the screen.

## Haptics

Stated on 2026-12-29. Haptics are for the central moments in an app, and the repo owner chooses each one. A new one is
asked about first.

| App     | What is felt                                                                                |
| ------- | ------------------------------------------------------------------------------------------- |
| Stabel  | A rest that is about to end, a food that is found, a session that starts                    |
| Backrow | A poster that lets go, like and dislike as two different ones, a round of ten that is done  |
| Klippe  | A purchase, a track that is chosen, something legendary in the shop, the edge as an upgrade |

- **Every app has its own switch**, on from the start, with the same word in all of them. It covers all of the app's
  haptics, those from before too.
- **What is felt is also seen.** Nothing is told by touch alone, also when it is bought in a game.

Chosen against: the end of a hold, the planned repetitions, a muscle that is found, a surprising link, and in Klippe the
landing, a lost part and the wind. What Stabel had before stays: a set that is logged, a session that is done, a choice.

Provisional: one feeling has one meaning in an app, and the system's own patterns are used only with the meaning Apple
gives them.

## States

There is no spinner, in any voice, with one exception in Stabel: a short wait of
unknown length, such as looking up a barcode, uses the system's own. Stated. Both states below were answered
directly and are closed.

**A page that has not arrived is still shapes** in `--surface`, the size and place
of what will come, so nothing jumps when it does. They do not pulse or shimmer.
`data.md` says when they are seen, which is only the first time.

**Work that is counted is progress in numbers** — `42/128`, or a percentage. Not
the word `Loading`, not a bar. This follows the technical voice in `language.md`:
a count is information, a spinner is reassurance.

```tsx
<p>
  {loaded}/{total}
</p>
```

When a total is genuinely unknowable, report what is known — `Fetched 42` — and
do not invent an indeterminate indicator to fill the gap.

**Empty is one plain sentence, the main action, and secondary ones when they are relevant.**

```tsx
<p>No invoices</p>
<button command="show-modal" commandfor="create-invoice">Create</button>
```

Any page may have secondary actions when they are relevant. This replaces the rule of one
action only: he finds it much better to use (2026-12-28). It must still be clear which
action is the main one, and an action nobody needs there is left out. The empty Backrow has
"Add the first one", and "Connect Trakt" below it.

No illustration — see `icons-and-imagery.md`. No
explanatory paragraph about what invoices are. If there is no relevant action,
the sentence stands alone.

## Judgement calls this leaves open

- **Grouping without borders** is done with `--space-lg` between groups and
  `--space-sm` within them. The ratio between those two numbers _is_ the
  grouping; keep it at least 2:1 or the groups stop reading as groups.
- **Airy plus dense data** is a real tension in dashboards. Resolve it by
  showing fewer columns, not by tightening padding below `--space-sm`.
- **A group is padded whitespace in `quiet`.** In Backrow and Stabel it may lie on
  a flat `--surface` with the voice's corners. Stated. It has no border and no
  shadow. The bento cards on the Stabel homepage are such groups. An Apple product image in them is
  always complete and uncropped. See `stabel-website.md`.
