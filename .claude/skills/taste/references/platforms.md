# Platforms

This repo is not a web repo. It holds web, iOS, macOS, Android, TUI and CLI
targets, grouped per product — `products/notes/{web,ios,android,tui,cli}` —
because everything belonging to one thing belongs together. The rejected
alternative, a top-level `ios/` and `android/`, splits one product across five
directories.

Law 3 says the platform's defaults are the root. Six platforms means six sets of
defaults, and they do not agree with each other or, in places, with this skill.
This file is the only place in the skill where an absolute is **scoped** rather
than universal.

## The split: form follows the platform, everything else follows the taste

Stated. When the taste collides with a platform convention:

| Dimension                                                              | Who wins     |
| ---------------------------------------------------------------------- | ------------ |
| Corners and radius                                                     | The platform |
| Shadows and elevation                                                  | The platform |
| The look of a native control — switch, picker, sheet, tab bar, nav bar | The platform |
| Glass and materials in bars and buttons                                | The platform |
| Typeface, weights, type scale, measure, leading                        | The taste    |
| Colour, modes, the absence of an accent                                | The taste    |
| Spacing scale and density                                              | The taste    |
| Authored animation                                                     | The taste    |
| Language, voice, error text, empty states                              | The taste    |
| Icons and imagery                                                      | The taste    |
| Accessibility targets                                                  | The taste    |

So an iOS app has iOS corners and iOS sheets, and it has Instrument Sans,
a greyscale palette, airy spacing and impersonal English. It is recognisably
his without fighting the platform it runs on.

Offered and not chosen: the taste winning everywhere, which would put sharp
corners on Android and contradict what he said about designing with the
platform; and the platform winning outright on native, which would leave the
taste applying only to web, TUI and CLI, and then it would not be one taste.

## Navigation

Stated. **Each platform navigates the way it is good at.**

**Backrow has Home, Library and Search**, in the system's own tab bar on iPhone. Its
pages are in [its own issue](https://github.com/olejorgenbakken/ojb/issues/211).

The rest of this section is about the old media app, called Media, until Backrow has
replaced it. It has three places, the same on every platform:

| Place   | What is there                                                                        |
| ------- | ------------------------------------------------------------------------------------ |
| Home    | The latest, and then one shelf for each kind of media                                |
| Updates | What has changed, and what needs a decision                                          |
| Profile | Himself, how many services need him, what he has of each kind, and his game profiles |

| Where               | How                                                                                                               |
| ------------------- | ----------------------------------------------------------------------------------------------------------------- |
| iPhone              | A tab bar with the three places. In a kind of media it splits: the kind stands alone and its lists come beside it |
| iPad                | The system's tabs at the top, and the lists of a kind in a bar at the bottom                                      |
| Mac                 | A sidebar with the places and every kind of media, which open to show their lists. ⌘1 to ⌘3 for the places        |
| Web, 60em and wider | The same sidebar, and the lists of the kind that is open in a second column beside it                             |
| Web, narrower       | One line over the page: a menu button and where the reader is. The button opens the whole sidebar over the page   |

**The bar on an iPhone stands still while the pages slide**, and changes when the
reader has arrived. It is as wide as what is in it, and nothing ends up behind it at
the end of a page. The system's own bar cannot split, so it is drawn with the
system's glass. A name has 12 points of air on each side.

**A narrow web page has no bar at the bottom, and never two lines of menu.** Stated.
The iPhone's bar does not work in a browser, and two lines that scroll sideways hide
half of what is in them. In a list, the name in the line is the way back to its
section.

**A kind of media has at most three lists**, each with a name of one short word where
that is possible. More than that is a choice inside a list.

**Home has one shelf for each kind of media, and the page of a kind has one for each
of its lists.** A list without pictures shows its sums. A list itself is rows with a
small picture. The reader can choose pictures instead, and the choice is remembered
for each list.

**Profile starts with his picture and his name, and has no heading of its own.**
Stated. Under it is one row of pictures for each kind of media, without names, with
what he has of it beside the heading. Each number leads to what it counts.

**A table on the web fills the width of the page.**

The web uses the browser's own elements and no component package: links that
sort, `<select>`, `<input type="search">`. What is searched, sorted and chosen is
in the address, so back, reload and bookmarks work.

## Where actions go

Stated: the newest conventions of each platform, and each action where that
platform keeps it.

| Action                        | iPhone                  | Mac                              | Web                 |
| ----------------------------- | ----------------------- | -------------------------------- | ------------------- |
| Search                        | At the top              | End of the toolbar, ⌘F           | Row under the title |
| Choose what the list is about | At the top              | Toolbar                          | Row under the title |
| List or pictures, sorting     | View options at the top | Toolbar, and the headings        | Row under the title |
| More about one row            | Tap it                  | Inspector, double-click for more | Follow it           |
| Open the site, share          | Top of the page         | Toolbar                          | On the page         |
| Sign out                      | In Settings             | Application menu, Settings       | In Settings         |
| Settings                      | Top of Profile          | Settings window, ⌘,              | Top of Profile      |

**A page about one thing on a Mac is made of Mac parts.** Stated: it must not look
like a web page. Each fact is a muted label with its value right beside it, as in
Get Info, never at the far end of a wide row. The name is on the page and not in
the title bar as well. The lists are the same `Table` as on their own page, with selection,
sorting, a context menu and double-click. The page scrolls, not the table. A link
is a value with an arrow, not underlined text.

**On a Mac, a line that stands alone has the typeface's own height.** The leading
of running text puts its air under the line, so rows, menus and buttons look
too high. `tasteRoot()` sets only the typeface there, and running text asks for
`step(.base)`.

## The same data looks the same way for a reason

Stated. **What a value is decides how it is drawn, on every platform.** The
database gives each column a kind and each list a shape. `@ojb/tokens/data` says
what a kind and a shape mean, once, and the Swift rules are generated from it.
Each platform then draws that with its own controls.

| Decided once                                       | Decided by the platform             |
| -------------------------------------------------- | ----------------------------------- |
| How a number, date, percent or price is written    | Table, list row or stacked cells    |
| Which column is the name, and which is the amount  | Where search and sorting are placed |
| Where a value leads, and which picture a row has   | How a page is opened and left       |
| What sorting and searching find, and in what order | What a choice looks like            |

A kind the rules do not know fails the build. `examples.json` holds the expected
answers, and both the TypeScript and the Swift tests run against it. A missing
value is blank, never a word.

## Per platform

**Web, in the `soft` voice.** Stated: it must look as modern as the apps.

- The menu and the space around the page are `--surface`. The page lies on it as one
  panel in `--bg` with round corners. On a phone the page fills the screen.
- A shelf is one row on every width, out to the edge of the panel. With a pointer it
  has buttons that turn it, at the end of the heading.
- Search, choices, sorting, the number of rows and the view are in one row under
  the title.
- A page about one thing has a large picture beside its name and facts.
- **A picture moves from the list to the page about it**, with the browser's own view
  transition and its own timing. The picture and the name are there at once, and the
  rest follows. Not with reduced motion.

**Web, in the `quiet` voice.** The stated rules stand in full, including `--radius: 0`. This is not
an exception to the split: Law 3's test asks whether a stated rule _differs_
from the default, and radius 0 is exactly such a rule, named in the absolutes
table and enforced by `no-radius`. `base.css` therefore overrides the browser's
corners, and leaves alone every default nothing disagrees with — `::backdrop`,
`:disabled`, selection, box-sizing, image overflow. (**Reading, not his words:**
the collision question was asked about Material and iOS. That "form follows the
platform" does not reach back and reopen radius on the web is the reading taken
here, because the web rules were stated directly and in detail. One sentence
reverses it.)

**iOS and macOS.** SwiftUI's own corner radii, materials and control
appearances. Dynamic Type must keep working, so the type scale maps onto text
styles rather than replacing them with fixed sizes. A `List` looks like a
`List`.

**An app looks as native as possible, always.** Stated, about the buttons in Backrow: they
are the system's own, with Liquid Glass, and not drawn to look like something else. So a
control is the one SwiftUI gives, a brand's colour is its tint, and one of our own is made
only when the system has none. Backrow has San Francisco, for the same reason: its own
branding is made whole, and in the app Apple's things are used as far as they go. So its pages, groups and text have
Apple's own colours too, as in Stabel, and only the coral is from the voice. Second text is
darker than Apple's, since text needs AAA (`accessibility.md`). The drawing of an app on the
web says that it cannot show this.

Glass is the system's own, and only for controls and navigation. Cards, rows and text
never stand on it. That is
[Apple's rule](https://developer.apple.com/design/human-interface-guidelines/materials),
and so is a standard material where content needs a layer over a picture or the 3D body.
Text on such a layer still has the solid plate from `accessibility.md`, and blur on the
picture itself follows `form-space-motion.md`. The limits in this paragraph are from
`adviser-apple`, not the owner's own words.

**Android.** Material's elevation and shape scale. The greyscale palette goes
in as a `ColorScheme` built from the generated colour resources; the shape scale
does not get zeroed.

**TUI.** The terminal is the platform: its colours, its box-drawing, its
conventions. No radius exists to argue about. The greyscale palette collapses
to the terminal's own foreground and background wherever it can, so a user's
theme is respected rather than overridden.

**CLI.** `cli.md` governs, and it already agrees with Law 3: stdout and stderr
are the interface, progress is numbers, and no part of it draws a box it was
not asked to draw.

## How a token reaches each platform

Law 3 answers this, and the answer is the same every time: **whatever the
platform already uses to hold a colour that changes with the appearance.** No
target gets a generated API, because on all three the platform resolves the
mode itself and generated code would resolve it once, at the wrong time.

| Platform    | What is generated                                | How it is read               |
| ----------- | ------------------------------------------------ | ---------------------------- |
| Web         | `colour.css`, derivation intact                  | `var(--fg-muted)`            |
| iOS / macOS | `Colours.xcassets/<name>.colorset/Contents.json` | `Color("fg-muted", bundle:)` |
| Android     | `values/colors.xml`, `values-night/colors.xml`   | `@color/fg_muted`            |
| TUI         | nothing yet — see the open points                | —                            |

Two consequences worth stating, because both look like omissions:

- **There is no `enum Colour` and no `Colour.kt`.** A generated Swift enum would
  be a second name for every token and a file to keep in step, replacing a
  lookup the platform does for free. The asset catalog carries both appearances
  in one file; that is the whole mechanism.
  `stabel` is the named exception, and `voices.md` says why.
- **The hyphen becomes an underscore on Android**, because resource names take
  no hyphens. That is the only name translation in the system, and it happens in
  the emitter, not in the source.

Only the web keeps the derivation live, as `calc()` and `oklch(from …)`. The
others cannot evaluate either, so they get numbers resolved per mode — which is
why a seed change needs `pnpm generate:tokens` in the same commit.

## Platform-provided motion is not authored animation

The voice decides about animation **you write**, and `quiet` has none. A navigation push on iOS, a
Material ripple, a `<dialog>` opening — those are how the platform behaves, not
styles anyone chose, and Law 3 says leave them. Do not disable them, and do not
add to them.

A page that grows out of the picture that was tapped is the iPhone's own push, so it
is used there.

_Derived from Law 3's test rather than stated. Flagged as such._

## Swift tests

**Stated:** Linux and Mac, at each change in the app, since Macs are free while
the repo is public. If it is made private again, all of it runs on a Mac only
before an upload. A test that cannot pass on Linux is named in the workflow that
leaves it out, and still runs on the Mac.

## Open points

- **Which platform a product starts on** is decided per product, and nothing
  here says one is primary.
- **Tokens reach these platforms by generation** from a single source — see
  `global-first.md`. CSS, `Colours.xcassets` and `values/` + `values-night/`
  are generated today; the ANSI output for the TUI is not, because a terminal
  answers none of the questions the other three do — it has no appearance query
  and no alpha channel.
- **Lint per platform, and tests in Kotlin** are undecided. The taste check reads CSS
  and TypeScript only; it has nothing to say about Swift or Kotlin.
- **Which TUI and CLI language** — `stack.md` names Rust and Go both, without
  splitting them by use.
