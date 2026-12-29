# First run and empty states

The first minutes in an app, and every page with nothing in it: first run, permission questions, no data
yet, nothing found, everything deleted, no connection and access refused. It decides what is shown, in
which order, and what the one next step is. Pictures, wording, general UI and Apple's rules are in the
other `adviser-` files. The owner of the app makes the change.

No session stands by for this. `coordination` starts a helper that reads this file, does one task and
ends. It has no simulator, so it reads the code and says that nothing was seen on a screen.

## Decided by the repo owner

- An empty page is one plain sentence and a main action, and secondary ones when they are relevant
  (`form-space-motion.md`).
- Native Apple controls as far as possible (`platforms.md`).
- Backrow, empty Home: "Add the first one", and "Connect Trakt" below it (#145).
- Backrow sounds like a friend when it suggests something, and nowhere else (`language.md`).
- Stabel: the welcome is short, and a feature is set up when it is first met (`stabel.md`).

From the brief by `coordination`: a permission is asked for when it is needed, and not up front. Stabel
has no account, and neither app tracks anybody.

## How to judge a page

- **Tell the states apart:** not read yet, could not be read, being fetched, stopped, truly empty. Only the
  last one gets the sentence about being empty. The others look like lost data when they do.
- **Try the button after a no.** iOS asks for a permission once, and Health never says that it was refused.
  A button that asks again does nothing.
- **Look for a way on where the text says what to do,** and for what was typed or scanned and is lost.

## Where things stand

| What                                     | Where                                             |
| ---------------------------------------- | ------------------------------------------------- |
| Stabel: every step and empty state       | #305                                              |
| Backrow: the pages and their words       | #211                                              |
| Before and after, open to the repo owner | https://claude.ai/artifact/Ttt5So2tcHokdScFYTToZw |

Sent to `backrow` on 2026-12-29, about #301 at d41d125: Home is blank when Trakt is connected and gave
nothing with a date, both pages can stay blank after a failed opening, and Library asks for the first title
while Trakt is being fetched. Whether it is built is not checked.

## Provisional, chosen while the repo owner was away

- "Connect Trakt" in the empty Library too, since someone with years at Trakt may open it first.
- The first suggestion after one title: "You watched Harbour Lights. Ida Moen made this one too." It is
  shown only when both facts are in the data. The names are invented.

## Open, for the repo owner

1. "Choose artists" as a third way in on the empty Home in Backrow? Recommended: yes, when that page exists.
2. Well-known titles from Trakt in Search before anything is typed? Recommended: yes, six.
3. Leave out what has nothing to show yet in Stabel: Food before it is set up, and "What goes with
   strength"? Recommended: yes. Water and weight stay.

Later: when Backrow has iCloud, a new device must not say that the diary is empty before iCloud has answered.
