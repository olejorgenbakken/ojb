# Solving the right problem, with the least code

Stated: **the goal is to write as little code as possible, to do as much as
possible.** Not the least code that compiles — the least code that delivers the
capability. A line not written is a line that cannot rot, cannot be wrong, and
cannot be in the way of the next change.

This is not the same as Law 1. Subtraction over addition is about the design:
fewer weights, no accent, no shadows. This is about the implementation: fewer
files, fewer abstractions, fewer lines standing between the problem and its
answer.

## The gate: three questions, answered out loud, before the first file

Stated. The mechanism is a question, not a check — offered and not chosen were
a measured code-to-capability ratio and a dead-code gate, both of which only
report after the code exists. The cost of over-building is paid at the moment of
deciding to build, so that is where the gate sits.

Before creating a new file, module, exported name, generator or script, answer
these **in the conversation, where he can read them** — not in a comment
afterwards, and not silently:

1. **What breaks if this is not built, and who notices?** If the answer is "a
   future consumer that does not exist yet", that is not a breakage. It is a
   forecast, and forecasts are what premature abstractions are made of.
2. **What already does this?** The platform (Law 3), a dependency already in the
   repo, or a tool already in the pipeline. Reimplementing any of the three is
   the most common way this rule is broken, and the easiest to catch.
3. **What is the smallest thing that stops the breakage?** Not the smallest
   thing that is architecturally complete. If the answer is smaller than what is
   about to be written, write the smaller thing.

Answering out loud is the whole mechanism. A silent answer is indistinguishable
from no answer, and the failure this prevents is not bad judgement — it is
plausible judgement nobody got to see.

## What this looked like in practice

Every item below is from one day's work, and is why the rule exists.

| Built                              | Lines | What it bought                                                               |
| ---------------------------------- | ----- | ---------------------------------------------------------------------------- |
| `oklch/` colour maths              | ~190  | Catches the one error class that actually occurred. Earns its place          |
| `colour/contrast.test.ts`          | ~130  | 41 assertions; verified to catch the exact bug that shipped. Earns its place |
| `colour/source.ts`                 | ~190  | One source, which the static platforms need. Earns its place                 |
| An indenter inside `emit/css.ts`   | ~40   | Nothing. **Prettier already formats CSS.** Deleted                           |
| A `var()` lookup map in TS         | ~30   | Nothing. Nothing imported it, and inline styles are forbidden. Deleted       |
| Three typed `var()` maps in TS     | ~90   | Nothing. Nothing imported them, and inline styles are forbidden. Deleted     |
| `emit/apple.ts`, `emit/android.ts` | ~140  | Two platforms' colours, and the proof that the source is platform-neutral    |
| A generated `enum Colour`          | 0     | Not written. The asset catalog is the platform's own answer                  |

Three entries were pure loss, all written while believing they were necessary.
Note the shape they share: each reimplemented something that already existed — a
formatter, and a reference to a custom property that CSS makes by hand far more
cheaply.

The last two rows are the rule working rather than catching. Question 1 had a
weak answer for the Apple and Android emitters — no app exists to break — and
the honest version was said out loud before they were written: what they buy
today is the test of a claim `source.ts` had been making unverified, that a new
platform costs an emitter and no change to the source. Question 2 is what kept
them small. The platform holds a mode-dependent colour already, on both, so the
emitters write the platform's own file format and there is no API to design. The
row that cost nothing is the one that matters most.

## The specific traps, named

- **Rebuilding a tool that is already a dependency.** The indenter is the clean
  example. Before writing a formatter, a parser, a glob, a diff, an argument
  parser or a colour conversion, check `package.json` and check the platform.
- **Building for a consumer that does not exist.** A public export nothing
  imports is not infrastructure, it is a guess about the future. Export it when
  the first caller arrives; the compiler will say where.
- **Generating something that was already correct.** Generation earns its place
  when one source must reach several targets, and not before. With one target,
  the generator is a slower way to write the file.
- **The architecturally complete version.** Four emitters when one platform
  exists; an interface with one implementation; a plugin registry for two
  plugins. `code-structure`'s rule of three already covers abstractions — this
  extends it to files, scripts, and generated artefacts.
- **Code that compensates for a platform default.** Covered by Law 3, and it is
  also the largest single source of lines: `base.css` lost more than half its
  length to it.

## The rule of three still holds, and this does not weaken it

For logic and abstractions, wait for the third occurrence (`code-structure`).
For values, names and rules, go up immediately (Law 4, `global-first.md`). This
file adds a third axis and does not touch either: **for the artefact itself —
the file, the module, the generator — ask whether the problem is real before
asking how to structure the answer.**

A well-structured solution to a problem nobody has is still the most expensive
code in the repo, because it looks like it belongs.

## Open points

- **No check enforces this**, by choice: the two mechanical options both fire
  after the code exists. That makes it the only rule in the skill with no layer
  behind it, which Law 2 would normally forbid. The exception is deliberate and
  is named here rather than hidden.
- **"Out loud" has no definition** beyond "in the conversation". What that means
  for a commit made without a conversation is undecided.
