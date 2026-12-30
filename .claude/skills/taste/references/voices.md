# Voices — what a product owns

A quiz should not look like a dashboard. That is his words, and it is the one
place where "the taste is the same everywhere" was wrong: a product does own part
of the decision.

A **voice** is that part, and only that part. Everything else in the skill is
universal and no product may touch it.

## The rule

**A product picks a voice. A product does not pick values.**

The set of voices is closed and lives here. A product writes one import and
nothing else:

```css
@import "@ojb/tokens/playful.css"; /* the voice: every token, this one's values */
@import "@ojb/tokens/base.css"; /* optional, and restyles the document */
```

There is no runtime switch and no `data-` attribute. The voice is settled at
build time, so there is nothing to get wrong later and nothing to ship twice.

## What a voice owns

Four axes, and he named all four:

| Axis    | What varies                                                   |
| ------- | ------------------------------------------------------------- |
| Colour  | How saturated the palette is, and which hue it turns toward   |
| Corners | `--radius` for surfaces, `--radius-control` for controls      |
| Motion  | `--motion` for state changes, `--motion-celebration` for wins |
| Type    | One display font, or an extra weight                          |

A voice without a hue is grey, and its `--brand` is the text colour. A component
can therefore ask for `--brand`, `--on-brand` and `--font-display` in every
voice. Today `stabel`, `backrow` and `klippe` have colours of their own, and only `klippe` has a display
font. A product with a brand gets a voice with its colours, made here and tested like
the others. Stated.

## What a voice never owns

Everything that a voice changing would make the skill meaningless, or make a
product worse for someone:

- **The contrast floors.** AAA for text, 3:1 for non-text, measured in tests
  against every surface, in both modes. `accessibility.md`.
- **The type scale and the measure.** Five steps, 68ch. A voice may add a display
  font; it may not restate the scale.
- **The space ratios.** Text-relative, and the 2:1 grouping ratio.
- **Reduced motion.** A voice says how it moves when movement is welcome. A
  stated preference outranks it, and the generated stylesheet enforces that in
  one media query so no component has to remember.
- **Language, prose, error messages, CLI and API surface.** None of that is a
  matter of how colourful a product is.

## The voices

**`quiet`** — the stated taste, unchanged. Radius 0, nothing moves. A dashboard,
a tool, anything whose job is to be read rather than enjoyed. This voice invents
nothing: it is the values that were already there, given a name.

**`soft`** — an app that is opened every day and is mostly pictures and lists.
Stated: the web should look as modern as the apps on the other platforms. As grey
as `quiet`, with the corners one and two steps of the space scale (`--space-xs`,
`--space-sm`), and 150ms on state changes. It has no celebration. What a page is
made of in this voice is in `platforms.md`.

A picture may colour the page behind it in this voice, and only in this one.

The media app uses it on the web, by his choice.

**`playful`** — a quiz, a game, anything that should feel pleased to see you.
Rounder, and allowed to move. Corners are one and two steps of the space scale
(`--space-2xs`, `--space-xs`) rather than two new numbers, because a radius that
tracks the type size is the same commitment the space scale already makes, and a
control set in small type is then not over-rounded. Motion is 150ms on state
changes, and a 420ms overshoot for a correct answer.

**`stabel`** — Stabel, the app for building muscle, everywhere it is seen: iPhone,
watch, icon, website and App Store. See the next section.

**`backrow`** — `soft` with coral, `#FF7955`, stated, and final when it is checked on a real screen. Outside the app coral is only in the icon, and the typeface is Instrument Sans, stated on 2026-12-28. Coral is a fill, the same in light
and dark, with near black on it. `--brand-text` is the text colour, day and night, stated:
coral that can be read is too close to the red of `--danger`. The app reads it as `Color("backrow/brand", bundle: .tokens)`.

**`klippe`** — the game Klippe: deep water `#2C2440`, pale stone `#F3E7D6`, evening `#F0C3AE` and lichen
`#C9D24A`, with Dela Gothic One as its display font, stated on 2026-12-29. Lichen is the car and the main button.
`products/klippe/BRAND.md` has the rules. It moves and has pictures in 3D, as games do. Two exceptions, for this voice only:

- **Its menus follow the hour in the game**, light by day and dark by night, and not the mode of the system.
  Stated on 2026-12-29.
- **Its colours are in `Sources/World/Brand.swift`**, and not in `@ojb/tokens`, while only the game uses them. When
  something else needs them, such as a website, they move to `@ojb/tokens` first, so that no value is written twice.

The floors hold in both the light and the dark menus: AAA for text, and 3:1 for the ring and the edge that show what is
selected. `WorldTests` measures the pairs. Corners are 12 points and not the system's own, because cards, pictures of tracks and
buttons are drawn by the game and should look cut from the same slab. Provisional.

_The radius-from-space-scale reading and the two durations are derived from his
answers rather than stated as numbers: he chose "one step", "two steps", "short
and functional" and "celebration with overshoot". Flagged as such. Any of the
four is one sentence to change._

## Stabel, the whole system

Stated: a complete design system from the brief and its colour, used on every
surface. The brief gave copper and sand, and he turned them down on
2026-12-28: "The brown doesn't work well. It should be yellow or yellow ish maybe?
Kinda like Apple Fitness+? Change every aspect of the brand to that". The source is
`packages/tokens/src/voice/stabel.ts`, and nothing below is written by hand
anywhere else.

| Surface       | What it reads                                                   |
| ------------- | --------------------------------------------------------------- |
| Website       | `@ojb/tokens/stabel.css`                                        |
| Mark, favicon | `@ojb/tokens/stabel-mark.svg` and `@ojb/tokens/stabel-icon.svg` |
| iPhone, watch | `products/stabel/brand/Stabel.swift`: the colours and `Logo`    |
| App icon      | `icon.json` and `icon.svg` in `products/stabel/watch/icons`     |

| Colour                    | Means                                               | In Swift     |
| ------------------------- | --------------------------------------------------- | ------------ |
| Yellow, `--brand`         | Training, progress, and what can be pressed. A fill | `.brand`     |
| `--brand-text`            | The brand as text, a symbol or a line               | `.brandText` |
| Green, `--area-food`      | Food                                                | `.food`      |
| Violet, `--area-recovery` | Sleep and rest                                      | `.recovery`  |
| Rose, `--area-heart`      | Pulse and what is burned                            | `.heart`     |
| Blue, `--area-weight`     | Body weight                                         | `.weight`    |
| Orange, `--near`          | Not there yet, with a symbol as well. A fill        | `.near`      |
| Red, `--danger`           | Pain, and what deletes                              | `.danger`    |
| `--on-brand`              | What stands on yellow and orange                    | `.onBrand`   |
| `--on-area`               | What stands on the other five                       | `.onArea`    |

- **One yellow, the same in light and dark, for the icon, the app and the website.**
  Stated: the colour must work everywhere.
- **Yellow is a fill and never text on a light page.** It cannot be read on white,
  and darkened until it can, it is brown again. Text, symbols and lines use
  `--brand-text`: near black by day, and the yellow by night. What stands on the
  yellow is near black in both modes. Tests measure every pair.
- **Everything around it is plain.** The website has near white and near black
  pages, the apps have the pages of the system, and the room around the 3D body
  follows the mode and the time of day (`stabel-body.md`). A warm grey beside the yellow is seen as brown.
- **The 3D body is always lit with the yellow itself**, by day too.
- **The mark is three plates: training on top, food in the middle, recovery
  below.** It is never turned, outlined, shaded or filled with a gradient, and
  its gaps stay open. Room around it is at least one gap. Offset shapes are for
  comparing or for order, and never decoration on every card.
- **Calm motion.** 150ms, and 420ms when something is finished. Nothing bounces.
- **Copy is precise and never a verdict**: "Not logged today" and not "Missed".
  There is no score that adds the three together.

Derived, and not confirmed by him: the exact yellow, `--brand-text`,
orange for not there yet so that it is not taken for the brand,
food in green, the exact hues of the other areas, corners as in `soft`, and the two durations. He turned
down Bricolage Grotesque, and the website's headings are Instrument Sans like the rest.

## Why a closed set, and not a range

The rejected alternative was per-axis ranges — chroma 0–0.12, radius 0–16px —
with the checker enforcing the bounds and each product choosing inside them. Two
reasons it lost:

1. **A closed set can be tested exhaustively.** Every voice, against every
   contrast target, in both modes. A range cannot: there is no finite list of
   values to check, so the contrast guarantee weakens to a hope.
2. **A range means nobody ever agreed to the look a product lands on.** Twelve
   products choosing twelve legal numbers is twelve unreviewed decisions. A voice
   is one decision, written here, readable in full.

The cost is real and worth naming: a product that needs something no voice
offers has to add a voice rather than tweak a value. That is the intended
friction — adding a voice is a decision, and it comes here to be made.

## Enforcement

Three rules in `scripts/taste/rules.mjs`, all three negatively tested:

| Rule                         | Catches                                             |
| ---------------------------- | --------------------------------------------------- |
| `raw-radius`                 | A radius that is not `0` or a `--radius*` token     |
| `raw-duration`               | A duration written into a transition or animation   |
| `voice-values-are-generated` | Anyone outside `@ojb/tokens` declaring these values |

`raw-duration` replaced `no-animation` and `no-transition-duration`, which said
"nothing animates" outright. `@keyframes` is no longer flagged, and it does not
need to be: **a quiet product cannot move whatever its CSS says, because its
`--motion` resolves to `0s`.** That is a stronger guarantee than the old rule
ever gave, and it is the reason motion is a token rather than a prohibition.

## Open points

- **The playful voice's hue** is not decided. The question was asked wrongly the
  first time — as though each app picked a colour — and the answer was that a
  voice carries the colour language and an app does not choose. So the hue is one decision belonging here, and it has not been made. Until it is, the voices
  share one palette, except `stabel` and `backrow`.
- **The display font** for the playful voice, likewise. The axis is decided; no
  font has been named, and this skill does not name fonts he has not chosen.

- **The native targets emit `quiet` colour, and Backrow's coral on Apple.** Radius and motion belong to
  the platform on iOS and Android (`platforms.md`), and the grey voices
  share a palette, so a per-voice asset catalog would be a byte-identical copy.
  It stops being a copy the day the hue is decided.
  Stabel is the exception: `emit/stabel.ts` writes Swift, because the watch is
  always dark, the 3D body takes a colour and not a name, and the script that
  takes its pictures has no asset catalog.
