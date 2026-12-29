# CI/CD and hosting

What decides when something is built, tested and deployed, how fast and how cheaply: `.github/`, the
`vercel.json` files, and what is used of the free plans at GitHub, Vercel, Cloudflare and Supabase.
The tests themselves, and whether a change is good enough, belong to `quality`, and merging to
`coordination`. It also owns both websites, and `websites.md` has what is decided there. It changes no settings at a service without a yes from the repo owner, and starts
`stabel.yml` only when asked. It cannot read a bill or a budget. It also runs the daily crash job, `stabel-crashes.yml`, and owns its
script, `scripts/stabel-crashes.mjs`.

Session: `session_01Y4CEwZbCTUgvgbNDHCVCLw`

## What to watch

| What                     | Limit                                              | Where                                    |
| ------------------------ | -------------------------------------------------- | ---------------------------------------- |
| GitHub Actions           | Free on standard machines while the repo is public | <https://github.com/settings/billing>    |
| Files kept by a workflow | 500 MB in all                                      | The run that made them                   |
| Token for Cloudflare     | Made on 2026-12-28 to last a year                  | `Websites` turns red, and the sites stay |
| Xcode Cloud              | 25 hours a month. The repo owner is to turn it off | Checks named "OJBTokens" on `main`       |

- **If the repo is made private again,** the job `app` in `swift.yml` and the Mac in
  `subscriptions-core.yml` go first. 12 dollars a month are free then, and macOS is 0.062 a minute. Tell
  `coordination` when half is used, and keep about 2 for two uploads of Stabel. Count the minutes of the
  jobs in the API, each rounded up. The real number is higher, since that is only this repo.
- **When that amount is used up,** no job starts before the first of the next month at 00:00 UTC. The
  check is red with no steps under it, and says nothing about the code. It happened on 2026-12-28.
- **A Mac job that ends with no steps after about 15 minutes** never got a machine, and says nothing about
  the code, so `app` is not a required check. `restart-macs.yml` starts it again, six attempts in all, for the newest commit of an open pull request.
  It leaves alone a run where something else is red too, and an upload. Start those by hand:
  `gh api -X POST repos/olejorgenbakken/ojb/actions/runs/<run>/rerun-failed-jobs`. If the repo is made
  private, delete the workflow, since it waits on a Linux machine. Others have seen dropped jobs since 22 December 2026: <https://github.com/Spoken-Margins/spoken-margins-native/issues/7074>.
- **A green Mac build counts until something it reads changes.** What it reads is under `paths` in `swift.yml`
  and `subscriptions-core.yml`. GitHub looks at the whole pull request, so a new commit with only text starts a Mac
  again. To see the newest green commit, and what it has not seen, here for Stabel:

  ```sh
  gh api 'repos/olejorgenbakken/ojb/actions/workflows/swift.yml/runs?branch=<branch>&status=success' \
    --jq '[.workflow_runs[] | select(.head_repository.full_name == "olejorgenbakken/ojb")][0].head_sha'
  git diff --stat <commit> HEAD -- products/stabel packages/tokens .github/workflows/swift.yml
  ```

  When all that is left is outside `paths`, the build counts, and the new run may be cancelled. `main` merged in
  counts as a change when it brings something inside `paths`.

- **The release build is made only before an upload,** in `stabel.yml`. Code that only fails there is found then,
  and nothing is uploaded. `archive` tries it without a key.
- **GitHub reads a required check only in the newest run of its workflow on a commit.** A push and "ready" in the
  same second can make the runs in the other order. So `check` runs on a draft too, and is never skipped.
  Seen on #205 on 2026-12-29: it was green, and the merge was refused.
- **When GitHub refuses a green one** with `check` "expected", make it a draft and then ready again. That gives
  a new run on the same commit. `convert_to_draft` and `ready_for_review` are under `pulls/<number>/ccr/` in
  `gh api`. Cancel the new Mac run only when `app` and `test` are green on that same commit. It worked on #205.
- **Push first, and mark it ready some seconds later.** The newest `app` on the commit can
  be the skipped one from the draft, and the real one is then in the run from "ready".
- **Anyone can download what a run keeps** while the repo is public. `stabel-simulator` is the only one,
  for a day.
- **What is left at Vercel:** <https://github.com/olejorgenbakken/ojb/issues/186>. It builds nothing from
  this repo since #278.

## The crash job

- **It must be off before anyone else tests Stabel:** <https://github.com/olejorgenbakken/ojb/issues/191>.
- A run that fails says which step and the status. "Not the one in `parse`" means that Apple changed the
  log. 401 or 403 is the key or its role: ask `adviser-security`, never use the Admin key, and leave
  `scope` in.
- "More wait for the next run" is normal, since a run makes 5 issues at most.
- A title that begins with `sS` is a name from the compiler. `quality` has a fix in #200.
- No issue does not mean no crash. Those on the watch can be missing.
