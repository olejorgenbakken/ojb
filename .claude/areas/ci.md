# CI/CD and hosting

What decides when something is built, tested and deployed, how fast and how cheaply: `.github/`, the
`vercel.json` files, and what is used of the free plans at GitHub, Vercel, Cloudflare and Supabase.
The tests themselves, and whether a change is good enough, belong to `quality`, and merging to
`coordination`. It also owns the websites, and `websites.md` has what is decided there. Whoever works here changes no settings at a service without a yes from the repo owner, and starts
`stabel.yml` only when asked. No session can read a bill or a budget. The area also has the
crash job, `stabel-crashes.yml` and `scripts/stabel-crashes.mjs`, which is turned off.

## A Mac build, step by step

A session in Claude Code or Copilot has no Mac. A Grok Build session on macOS has one, and GitHub's
Mac build is still the gate into `main`. Whoever makes a change to an app sends its own build, and
reads the answer.

1. **Get the whole diff read by somebody who did not write it.** It runs inside the Apple account. They look for network,
   programs that are started, files outside the app, keys, build scripts and new packages.
2. **Final build of Stabel or Backrow,** after the yes from `quality` on that commit and a green `check`. In a worktree of the
   branch, with nothing uncommitted: `scripts/ready.sh <number>`. It merges `main`, sends the files and marks the pull request ready.
   Push nothing to the branch while it builds.
3. **A first try, while it is a draft.** Klippe: `scripts/try-klippe.sh <commit>`, which also prints the answer. Stabel and
   Backrow have no script for it. This sends the files and marks nothing ready:

   ```sh
   commit=$(git commit-tree "HEAD^{tree}" -p origin/main -m "test: the files of pull request <number>, for xcode cloud")
   git push origin "$commit:refs/heads/mac/<number>-draft"
   ```

   When nothing shows in step 4 after 75 seconds, Xcode Cloud dropped it. Make a new commit in the same way with `-p $commit`, and push again.

4. **Read the answer** after some 5 minutes, on the newest commit of the branch under `mac/`:

   ```sh
   commit=$(git ls-remote -q origin refs/heads/mac/<number> | cut -f1)
   gh api "repos/olejorgenbakken/ojb/commits/$commit/check-runs" --jq '.check_runs[] | .status, .conclusion, .output.text'
   ```

   `success` is green. `action_required` is red, and the text has the lines that do not compile. Klippe is always red, and there
   `[0]` before a line means that it went well. Five warnings are in each build and mean nothing: `Package.swift:175`, and "not stripping
   binary".

5. **Green:** wait for `check`, `app` and `test` on the pull request too, and tell `coordination`, who merges. Say the commit, which
   answers from advisers were not seen, and that nobody has seen it on a screen. **Red, or a fault after "ready":** make it a draft
   again, fix it, and start at 1 with what is new.

A later commit with only text or files under `store/` needs no new build and no new yes, unless the app shows the text, as
`privacy.md`. Neither does `main` merged in without a conflict, unless it has something new that the build reads. An upload is started
by `coordination`, after a yes from the repo owner.

## What to watch

| What                     | Limit                                                | Where                                    |
| ------------------------ | ---------------------------------------------------- | ---------------------------------------- |
| GitHub Actions           | Free on standard machines while the repo is public   | <https://github.com/settings/billing>    |
| Files kept by a workflow | 500 MB in all                                        | The run that made them                   |
| Token for Cloudflare     | Made on 2026-12-28 to last a year                    | `Websites` turns red, and the sites stay |
| Xcode Cloud              | 25 hours a month, for all three apps. Keep 6 of them | App Store Connect, the tab Xcode Cloud   |

- **If the repo is made private again,** the job `app` in `swift.yml` and the Mac in
  `subscriptions-core.yml` go first. 12 dollars a month are free then, and macOS is 0.062 a minute. Tell
  `coordination` when half is used, and keep about 2 for two uploads of Stabel. Count the minutes of the
  jobs in the API, each rounded up. The real number is higher, since that is only this repo.
- **When that amount is used up,** no job starts before the first of the next month at 00:00 UTC. The
  check is red with no steps under it, and says nothing about the code. It happened on 2026-12-28.
- **There is no queue for a Mac at GitHub.** A job looks for one when it is created, after 5 minutes and after 10, and is
  dropped after 15. Macs come in periods, so starting one again more often does not help.
- **From 15 to 18 UTC a job finds a Mac least often:** in 8 % of the times it looked, against 18 to 26 % the rest of the day,
  best from 21 to 03. Counted on all 315 Mac jobs from 28 to 30 December 2026. An upload that can wait starts after 18. GitHub
  said on the 30th that they look into it: <https://github.com/actions/runner-images/issues/15616>.
- **A Mac job that ends with no steps after about 15 minutes** never got a machine, and says nothing about
  the code, so `app` is not a required check. `restart-macs.yml` starts it again, six attempts in all, for the newest commit of an open pull request.
  It leaves alone a run where something else is red too, and an upload. Start those by hand:
  `gh api -X POST repos/olejorgenbakken/ojb/actions/runs/<run>/rerun-failed-jobs`. If the repo is made
  private, delete the workflow, since it waits on a Linux machine.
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
- **No foreign package goes into Stabel, Backrow or Klippe before the build is cut from the keys.** `release.sh` has the
  key to App Store Connect in its environment while it builds, and a plug-in in a package can read it. Today only our own
  code runs there. Before the first package, the archive is built in a step without the key, and signed and uploaded in a
  later step of the same job. The archive is never an artifact (`adviser-security`, 2026-12-30).
- **GitHub reads a required check only in the newest run of its workflow on a commit.** A push and "ready" in the
  same second can make the runs in the other order. So `check` runs on a draft too, and is never skipped.
  Seen on #205 on 2026-12-29: it was green, and the merge was refused.
- **`check` on `main` counts only from GitHub Actions,** since the repo owner chose that source on 2026-12-29. Before,
  any app that may write checks here could have made it green.
- **When GitHub refuses a green one** with `check` "expected", make it a draft and then ready again. That gives
  a new run on the same commit. `gh pr ready <number> --undo` and `gh pr ready <number>` do it. In a session from
  Claude they are `convert_to_draft` and `ready_for_review` under `pulls/<number>/ccr/` in `gh api`. Cancel the new Mac run only when `app` and `test` are green on that same commit. It worked on #205.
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

## Xcode Cloud

The first choice for `app` of Stabel and Backrow, by the choice of the repo owner on 2026-12-29, with GitHub's Macs when it does not
answer. It works: a branch with a test
that fails on purpose got red, and `main` got green in 4 minutes with Xcode 27.3 and the same tests as `swift.yml`. It started
10 to 15 seconds after the push. `adviser-security` said yes to the settings below.

- **It is only for building and testing.** No archive, upload, variable or secret, and no more hours are bought. Apple
  does not say what happens when the 25 are used. More hours are a plan that the Account Holder buys.
- **No start for pull requests,** since Apple does not say what it does with a fork.
- **`products/stabel/ci_scripts/ci_post_clone.sh`** runs before the build. It tests Stabel, and tests and builds Backrow,
  whichever is changed. The tests of `products/stabel/core` run when the core, the library, `reps` or the script is changed
  against `main`, by the choice of `quality`, since Linux runs all but four of them each time. Only one such folder in the repo is recognised, so Backrow cannot have its own, and a change to
  Backrow alone builds Stabel too. All that is under `paths` in `swift.yml` and `subscriptions-core.yml` must be in it: what
  is only in one of them gets green without being built.
- **It uploads nothing.** Apple's own way needs a product for each app, and the first setup is only made in Xcode, on a Mac with
  administrator rights. The work for it rests in #386. A way without that Mac was found on 2026-12-30, and `coordination`
  decided the same day to wait. It has what was found. Two ways around were looked at on 2026-12-29 and left: Apple's API makes a
  workflow only for a product that exists, and building there and signing on Linux needs a tool that was last released
  in 2024, with nothing found that shows it works for an app with a watch app and widgets.
- **It drops some pushes without a word,** and Apple does not write about it. From 11 to 14 UTC on 2026-12-29 it took none
  that came less than 7 minutes after the last one it took, and dropped 3 of 16 that came later. The reason is not known,
  and earlier that day it took them closer. So `ready.sh` sends the same files again until one is taken, at most 10 times
  in about 15 minutes. One that is taken shows itself at GitHub in less than a minute. Send nothing to `mac/` by hand.
- **A UI test runs there too,** in a simulator, from `ci_post_clone.sh`. `5c3030dd` on `mac/494-draft` has one for Backrow, with its target
  and scheme, and says what it saw as errors in the check. It takes about ten minutes, and never goes into `main`.
  `mac/512-draft` tries both apps, and sends small pictures of the screen as base64 in the same errors. Say it all in one error
  for each test, since the check has room for 65,000 characters and each error uses some 400 more.
- **A new scheme is not offered at once.** The workflow lists only names it has seen in a build, and none can be typed. `Stabel`
  came into the list after some builds under the old name `Subscriptions`, from a copy of the scheme.
- **Each push to `mac/` costs hours,** also one that is a mistake. The branch is `mac/<number of the pull request>`. The
  sessions cannot delete a branch at GitHub, so the repo owner does, when there are many.

The workflow is `Reserve`, under the product OJBTokens in App Store Connect: Restrict Editing on, the project
`products/stabel/Stabel.xcodeproj` by "Enter a Path", Xcode 27.3, one action that builds the scheme for the iOS
Simulator, and Branch Changes for branches beginning with `mac/`. No Post-Actions, and no variable, also none shared
with the product.

### How a change to Stabel or Backrow gets there

1. `scripts/ready.sh <number>` on the branch of the pull request. It merges `main`, sends the same files as a commit
   of their own to `mac/<number>`, and marks the pull request ready. Only our own code, after the
   whole diff is read: it runs inside the Apple account. After a later
   change to the app, run it again. It does not ask if `quality` has said yes, since that is not written at GitHub.
2. The job `cloud`, which is `xcode-cloud.yml`, waits for the answer when what the build reads is the same
   there. A later change to text only gets green on the same answer. **Green: `app` gets green on Linux at once,** and
   says that Xcode Cloud built it. No Mac at GitHub is used. #342 was the first, green 5 and a half minutes after "ready".
3. **`app` runs on a Mac at GitHub, as before, when** Xcode Cloud has not started within two minutes, is red, or takes more
   than 25 minutes, or when `main` has something new that the build reads. Xcode Cloud builds the commit alone, and GitHub
   together with `main`. What the build reads is `paths` in `swift.yml` and `subscriptions-core.yml`, and nowhere else.
4. **After a fix, run `ready.sh` again.** It makes the pull request a draft and ready again, since GitHub asks for the
   answer only then, and a push to one that is ready starts a Mac at once. When Xcode Cloud never took it, GitHub takes over.
5. An answer that comes after GitHub has started changes nothing in that run. The first green one counts, so the change
   can be merged on it when the pull request says so, with the link.
6. Only `success` counts. A red one is `action_required` at GitHub, and not `failure`. Its check has the lines that do not
   compile. When `ci_post_clone.sh` fails, the check would only say so, and the log is in App Store Connect, which only the
   repo owner can open. So the script puts its lines with `error:` or `✘` in `phone/App.swift` as `#error`, and the check
   shows those. `ci_post_xcodebuild.sh` makes it red also if the app compiles. A session reads them with
   `gh api repos/olejorgenbakken/ojb/commits/<commit>/check-runs --jq '.check_runs[].output.text'`, on the newest commit
   of `mac/<number>`.
7. It never counts for an upload. `stabel.yml` tests and builds again before that.

Two things it does not see. It is green also when the watch app is missing in the iPhone app, which `release.sh` finds
before an upload. And when `DEVELOPER_DIR` in the workflows gets a newer Xcode, the repo owner changes it in `Reserve` the same day.

Whoever reads a change looks for `swift.yml`, `subscriptions-core.yml`, `xcode-cloud.yml`, `release.sh`, `ci_post_clone.sh`
and the schemes in it. A change there can make `app` green
without a build.

A build takes about 4 minutes, so 25 hours are about 370 in a month, or 12 a day. When they are used up, GitHub builds it
all again without any change here. How Apple counts is seen in App Store Connect.
