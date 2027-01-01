# ojb

Two apps, a game, and the websites that belong to them, made by one person with Claude Code. Everything
is in one repository: the code, the design, the texts, the 3D models and the rules they are made by.

None of the apps is in the App Store yet. They are tried in TestFlight first.

## The apps

### <img src="products/stabel/web/public/apple-touch-icon.png" width="28" alt=""> Stabel

Strength, food and recovery, for iPhone and Apple Watch.

- Plans each session, chooses the weights and says why something changes
- Shows most exercises on a body in 3D
- Fits the exercises to the equipment at home, at a hotel or at the gym
- Counts repetitions on Apple Watch from how the wrist moves
- Logs food by search or barcode, and shows how rested each muscle is

What is logged stays on the devices and in Health. There is no account. The website is
[stabel.app](https://stabel.app), and the code is in [`products/stabel`](products/stabel).

### <img src="products/backrow/web/public/icon.svg" width="28" alt=""> Backrow

Films and series that are seen, and what to see next, for iPhone, iPad and Mac.

- Starts with a grid of posters. One tap means seen
- Suggests films and series from what was liked, with the reason
- Every person, genre, decade and place leads on to more titles
- Finds a title from a description, on the device
- Takes links, texts and pictures that are shared from other apps

The library stays on the device. There is no account. The code is in
[`products/backrow`](products/backrow), and in the parts it shares, [`products/subscriptions`](products/subscriptions).

## The game

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="products/klippe/ios/App/Assets.xcassets/logo.imageset/logo.svg">
  <img src="products/klippe/ios/App/Assets.xcassets/logo.imageset/logo-light.svg" width="280" alt="Klippe">
</picture>

A small homemade car, a road in pieces and a long way down, for iPhone, iPad and Mac.

- One thumb steers, and the other jumps and glides
- The road forks, and signs say what each way has
- Nuts from the road buy upgrades that are seen on the car
- A lost landing costs a part. When no parts are left, the run is over
- Six places, from a canyon to the roofs of a town, and never the same road twice

The world, the shapes and the sound are made in code, with Swift and Metal. The code is in
[`products/klippe`](products/klippe).

## The rest

| Path                                           | What                                                               |
| ---------------------------------------------- | ------------------------------------------------------------------ |
| [`products/stabel/web`](products/stabel/web)   | The website of Stabel                                              |
| [`products/backrow/web`](products/backrow/web) | The privacy page of Backrow                                        |
| [`products/home/web`](products/home/web)       | A personal website, [lmfaole.party](https://lmfaole.party)         |
| [`packages/tokens`](packages/tokens)           | Colour, type and space as code, for the web, Apple and Android     |
| [`.claude/skills/taste`](.claude/skills/taste) | Every design and technical decision, as it was stated              |
| [`.claude/areas`](.claude/areas)               | What is decided and learnt in each part, and what the advisers say |
| [`CLAUDE.md`](CLAUDE.md)                       | How the work is done, by several sessions at once                  |
| [`AGENTS.md`](AGENTS.md)                       | What Grok Build loads, and where the rest of the rules are         |

## How it is made

One person decides, and Claude writes the code. Each change is a pull request, tried by a session that did
not write it. What is decided is written down in the same change, and is held by tokens, lint, a
[check of its own](scripts/taste) and hooks. What is left to do is in the
[issues](https://github.com/olejorgenbakken/ojb/issues), sorted by
[when it comes](https://github.com/olejorgenbakken/ojb/milestones).

The apps are Swift and SwiftUI. They are built and uploaded in GitHub Actions and Xcode Cloud. The websites are HTML, CSS and
TypeScript.

## Working in it

Node 24 or newer and pnpm 12:

```sh
pnpm install   # also points core.hooksPath at .githooks/
```

| Command            | Does                                      |
| ------------------ | ----------------------------------------- |
| `pnpm lint`        | oxlint, with types and JSX accessibility  |
| `pnpm check:taste` | CSS and conventions no linter can see     |
| `pnpm typecheck`   | `tsc --build` across the workspace        |
| `pnpm test`        | The tests of the packages and the scripts |
| `pnpm test:e2e`    | The websites, in a browser                |
| `pnpm format`      | Prettier, write                           |

`check:taste` takes paths too. Its exit codes are `0` clean, `1` violations and `2` usage error.

The apps need a Mac with Xcode 27. [Stabel](products/stabel/README.md) and [Klippe](products/klippe/README.md)
say how in their own READMEs.

`.claude/settings.json` holds the hook that checks each edit against the taste. Claude cannot write that file, so it is
changed by hand or with `/hooks`. [`.github/hooks`](.github/hooks) has the same hook for GitHub Copilot, and
[`.github/copilot-instructions.md`](.github/copilot-instructions.md) says what else is different there.
[`.cursor/hooks.json`](.cursor/hooks.json) has the same hook for Grok Build, and
[`.github/grok-instructions.md`](.github/grok-instructions.md) says what else is different there.
[`.cursor/environment.json`](.cursor/environment.json) describes that Mac. The saved environment uses the dashboard fields Platform, Xcode version, and Install script. The `environment.json` block on that page is a readout. Set Platform to macOS, Xcode version to 27.2, and Install script to `pnpm install --frozen-lockfile`.

## Licence

The repository can be read by anyone, but it is not open source. [`LICENSE`](LICENSE) says what applies,
and names the parts with a licence of their own, such as the exercises in Stabel, which are CC BY-SA 4.0.
