# Drawings and decisions of Klippe, from 30 December

What the first session had outside git. This branch, `claude/kart-sketch`, is an archive: nothing here is merged into `main`.
Paths that start with `/tmp/claude-0/s/717211567707/scratchpad` were on a machine that is gone. The same file is often here.

- `decided.md`: all the repo owner has chosen, with the names of the boards
- `boards/`: the boards and films that were approved, made smaller
- `plates/`: the 79 number plates, to be built with Game Center. `plates.md` has the plan in Swift, `svg/` the drawings,
  and `try-it.html` shows how one opens
- `gamecenter-game-center.md`: achievements, the daily run and what Apple asks for. `gamecenter-measure/` counts how rare each is
- `boss/`: the forced tracks, not finished. `next.patch` is the trial, and was made on `6b6de803`
- `plat-curious.md`: the finds, with the rules for the crate, which is not built
- `car-car.md`, `hud-hud.md`, `motion-*.md`, `transitions-transitions.md`: how and why the rest is built, with measurements
- `films/`: a small program that draws the whole build as films and pictures. `films.sh` and `stills.sh` have the commands, `cut.sh`
  lays the drawn interface over the frames (`overlay.cjs`) and makes an mp4. Change the paths in them and in `Package.swift`
- `patches/`: a trial of nature in the first sketch, never used

Four branches are joined to this one without their files, so that their commits are kept:

| Commit     | What                                                                            |
| ---------- | ------------------------------------------------------------------------------- |
| `ec0a4f02` | Simulated players that play whole runs: `Player.swift` and `PlayTest.swift`     |
| `6b6de803` | The same players with the finds, and how the road was built from phrases        |
| `f21f182d` | The script and the page that make the App Store pictures. They show the old car |
| `66fb2c43` | The first plan for the upgrades as one system                                   |

`git show <commit>:<path>` reads a file from them.
