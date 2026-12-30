# Icons, imagery and brand

Everything non-textual on screen. In a system with no accent colour and no
ornament, these are the only places visual interest can enter — which is exactly
why each is tightly fenced.

## Stated

- **An icon replaces a word where it says the same with less.** Search, filter,
  sort, view, notifications and sign-out are icons, and so are a duration, a
  number of views,
  "Watched", "Listened to" and everything else that happens to a thing. A word whose icon would have to be
  explained stays a word. **Never decoration beside a label.** A button reading
  `Save` does not get a disk icon.
- **A section and a list have one icon each**, beside the name in the menu and in
  the heading over it. It is found again faster than the name is read. It is the
  same icon everywhere, and the one exception on the web to never beside a label.
- **A field to search, choose or sort with has its icon inside it.** An error has
  one before its text, so the colour is not alone in saying it.
- **Which icon a section, a list, a column or a value has is in
  `packages/tokens/src/data/source.ts`**, as a Lucide name and the SF Symbol that
  means the same. A platform never chooses its own.
- **A table keeps its words**, in headings and cells. It has room for them, and
  they are what the reader sorts by. The icons are for rows and captions without
  columns.
- **Library: Lucide.** Consistent stroke, neutral, broad coverage.
- **SF Symbols on iPhone and Mac.** Stated. The system draws them to
  match its own buttons, and people know them. Lucide stays on the web, and in the
  app icon of a product without a logo. A symbol in a toolbar always has a label, which is its name to
  VoiceOver and its help text on a Mac.
- **Icons and not emoji, in every app** (the repo owner, 2026-12-30). Foods in Stabel, and genres and subgenres in
  Backrow, get one each. The repo owner named the tool <https://sfgiant.app/> for it. Nothing is taken from there before
  its licence is read. Until then Stabel keeps Apple's food emoji, and Backrow the SF Symbols it has.
- **Each platform puts icons where its own apps do.** On Apple's, menus have a
  symbol beside every action, in the menu bar too, and that is an exception
  to never beside a label. An iPhone row is swiped for its actions. On the web an
  icon button has a `title`, because nothing else explains it to a pointer.
- **A picture of a thing is in full colour**, on every platform. It is there so
  the thing is recognised, and a cover without its colours is a worse cover.
- **In the network of Backrow, only the chosen node and its connection are in
  colour and in focus.** Stated. All the rest is in black and white and blurred,
  covers too, and has no names. With Increase Contrast or Reduce Transparency it
  has an outline and no blur.
- **Greyscale at rest and colour on hover is for editorial pages only**, where a
  picture sets a mood. No product here has one yet, so it is not in `base.css`.
- **Lists are rows with a small picture. Home and the page of a section are made
  of pictures**, in shelves to go through sideways.
- **Never illustrations.** No mascots, no spot illustrations, no decorative
  graphics, no empty-state artwork. The 3D body in Stabel is the one exception,
  in `stabel-body.md`.
- **A product is encouraged to have a logo and a brand.** It is whole and checked
  before it ships, never only a wordmark. See [Brand](#brand).

## Icons

```tsx
/* Information-bearing: the status is the icon's job, text would cost a column */
<TriangleAlert aria-label="Overdue" />

/* Decoration: forbidden. The word already says it. */
<Save aria-hidden /> Save
```

**An icon beside text is as high as its capital letters.** Stated. At `1em` it is
taller than the text and takes over. A Lucide glyph fills 20 of the 24 units it is
drawn in, so the box is a little larger than the letters, never in px:

```css
svg {
  inline-size: 1.2cap;
  block-size: 1.2cap;
  vertical-align: -0.1cap;
}
```

An icon alone in a button is `1em`, because there is no text to match. At these
sizes Lucide's own stroke of 2 is as heavy as the text. On iPhone and Mac an icon
beside text has `imageScale(.small)`, set on the image itself in a sidebar or a
list, which otherwise decide the size. The menu bar and toolbars are the system's.

In a line of details the words come first and the icons after them. On the page
about one thing, what has an icon is said in one line under the name, and the rest
is said with a label each.

Icons inherit `currentColor` always. An icon never carries `--danger` on its
own — it carries it because the text it sits with does.

**Accessibility:** an icon instead of a word needs `aria-label`, with that word.
`aria-hidden` is only for an icon whose name is already said beside it: a
section or a list in the menu, or a button that has the label itself.

## Imagery

The database names the picture of a row after its proportions, `poster_image`,
`square_image` or `wide_image`, and `PICTURES` in `packages/tokens/src/data` is
the frame it gets.

- **One format in a row.** Tall for films, series, books, games and a mix of
  things, square for music, podcasts and channels, wide for videos. Every
  picture fills its frame, so a shelf and a list are even. Stated.
- **A list may have a form of its own**, from `LIST_LOOKS` in tokens. Books stand
  on a board in their own proportions, videos are large, and updates are under
  the day they came. Stated.
- **A ranking has its position as a large number**, and a share of a whole is a
  ring beside its number. In a shelf the ring is on the picture, with the number
  as its label.
- **Home opens with what is newest, close together**: one picture as large as
  four, and small ones around it. Stated: a single large picture did not look
  good. The name is under the picture, never on it, because contrast on a picture
  cannot be promised. What happened is an icon in the corner, on the page's
  colour.
- **A row for several things shows up to four of their pictures** in one frame.
- **Find the right format before cropping.** A game has a tall `cover_url`
  beside the art from the store. What only exists in another shape is cropped
  from the middle.
- **A page about one thing shows the whole picture.** There is nothing beside it
  to be even with. A wide picture without a name in it, `backdrop_link`, is over
  the top of the page, and the cover stands half on it. On iPhone and Mac it goes
  under the clock and the buttons, so its top edge fades towards the page's
  colour. It is the one gradient there is, because they must be readable on any
  picture. The repo owner chose the wide picture for the page of a title in Backrow on
  2026-12-29, a third of the screen high. The fade is derived.
- **A person is a round picture.** Everything else has the corners of its voice.
  The button beside him on the web is round too. Stated.
- **A missing picture is the frame with the name in it**, so names stay in line.
  Stated. No drawn placeholder: that would be an illustration.
- **The name beside a picture is its text**, so its `alt` is empty. An `alt`
  would say the name twice.
- **A list gets the small version**, about 300 pixels, from `small_image` in the
  database. A page about one thing gets the original.
- The palette stays neutral around pictures. They are the only colour, and on
  the page about one thing they may colour what is behind it; see `colour.md`.

## Brand

Logos and branding are encouraged. This replaces the earlier rule of never a logo.
His condition: all of it is gone through and verified, with domain, app icon, favicon
and everything else that carries the brand, and is not only a wordmark, and not sloppy.

Go through the list with him before the brand ships. Write the result of each row, and
the date, under the product's name in its reference file. A row that is not checked is
written as open, never as done. He named the domain, the app icon and the favicon. The
other rows and the ways to check are derived from "everything".

| Part            | It is done when                                                                 |
| --------------- | ------------------------------------------------------------------------------- |
| Name            | No app or product in the same field has it, in every country it is sold in      |
| Trademark       | Name and logo are searched in the registers of those countries                  |
| Domain          | It is registered. That it was free one day is not enough                        |
| Logo            | One vector drawing that he approved, beside the nearest logos in the same field |
| Smallest size   | It is recognised at 16px, in one colour, on light and on dark                   |
| App icon        | Seen on a home screen: light, dark, tinted, and round on the watch              |
| Favicon         | Made from the same drawing, and seen in a tab in both modes                     |
| Name in the app | The same on the home screen, in permission texts, in the store and on the web   |
| Store and links | The listing, the screenshots and the picture shown when a link is shared        |

- **The domain is part of the name.** He calls it a pillar of the branding he likes to
  do. The top-level domain is one that means something for the product, and it is looked
  for together with the name, not after. It also makes room for a name that works
  internationally. `stabel.app` is one.
- **A name in a typeface is not a logo.** The mark works without the name beside it.
- **One drawing is the source of every size and format.** Nothing is redrawn by hand.
- **The colour of the logo is the colour of the product.** Stated for Stabel: it must
  work everywhere, and not only on the icon and in the store. It is `--brand` in the
  voice, a fill with near black on it at AAA. As text the brand is `--brand-text`; see
  `voices.md`. The icon uses `--brand`.
- **Until its brand is approved, a product has one Lucide glyph** as favicon and app
  icon. Subscriptions has `library`, which is stated. Do not make a quick logo to fill
  the gap.

```html
<link rel="icon" href="/favicon.svg" type="image/svg+xml" />
```

Use an SVG favicon with `currentColor` and a `prefers-color-scheme` rule inside
it, so the tab icon follows the OS mode like everything else. A logo with colours of
its own keeps them. Pick a glyph that reads at 16px — Lucide icons with interior detail
do not.

**All icons of Subscriptions come from one drawing**, `icon.svg` in the product's folder.
`pnpm generate:icons` makes the favicon, the home screen icons and the layered
icon for iPhone and Mac from it, and `pnpm generate:check` fails when they differ.

It can be edited in Figma: open the file, change it, choose Outline stroke, and
export it as a 24 by 24 SVG over the old one. It must be filled shapes, because
Apple's icon format does not draw strokes.

## Judgement calls this leaves open

- **Whether an icon is understood without its word is a judgement.** If you are
  unsure, it is not. Keep the word.
- **Empty states get no artwork** (`form-space-motion.md`): a sentence and its
  actions. The absence of illustration is not a gap to fill.
- **Icon-only buttons** need an accessible name, and are for actions with a glyph
  people know from other apps. The main action of a page, such as signing
  in, is a word.
