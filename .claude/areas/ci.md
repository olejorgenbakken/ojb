# CI/CD and hosting

What decides when something is built, tested and deployed, how fast and how cheaply: `.github/`, the
`vercel.json` files, and what is used of the free plans at GitHub, Vercel, Cloudflare and Supabase.
The tests themselves, and whether a change is good enough, belong to `quality`, and merging to
`coordination`. It changes no settings at a service without a yes from the repo owner, and starts no
macOS run. It cannot read a bill or a budget. It also runs the daily crash job, `stabel-crashes.yml`, and owns its
script, `scripts/stabel-crashes.mjs`.

Session: `session_01Y4CEwZbCTUgvgbNDHCVCLw`

## What to watch

| What                     | Limit                                              | Where                                    |
| ------------------------ | -------------------------------------------------- | ---------------------------------------- |
| GitHub Actions           | 12 dollars a month. macOS is 0.062 a minute        | <https://github.com/settings/billing>    |
| Files kept by a workflow | 500 MB in all                                      | The run that made them                   |
| Vercel, until it is left | 100 deployments a day, for the whole account       | A red `Vercel` status                    |
| Token for Cloudflare     | Made on 2026-12-28 to last a year                  | `Websites` turns red, and the sites stay |
| Xcode Cloud              | 25 hours a month. The repo owner is to turn it off | Checks named "OJBTokens" on `main`       |

- **Tell `coordination` when half of the month's 12 dollars is used,** and keep enough for two uploads of
  Stabel, about 2 dollars. Count the minutes of the jobs in the API, each rounded up. That is only this
  repo: on 2026-12-28 it had used about 8 when the 12 were gone, so the real number is higher.
- **When GitHub's amount is used up,** no job starts before the first of the next month at 00:00 UTC. The
  check is red with no steps under it, and says nothing about the code. It happened on 2026-12-28.
- **After the next upload of Stabel:** how many macOS minutes the Swift tests added, and that
  `stabel-dsyms` is there and how large it is. Tell `quality` and `coordination`.
- **Moving the websites:** <https://github.com/olejorgenbakken/ojb/issues/186>.

## The crash job

- **It must be off before anyone else tests Stabel:** <https://github.com/olejorgenbakken/ojb/issues/191>.
- A run that fails says which step and the status. "Not the one in `parse`" means that Apple changed the
  log. 401 or 403 is the key or its role: ask `adviser-security`, never use the Admin key, and leave
  `scope` in.
- "More wait for the next run" is normal, since a run makes 5 issues at most.
- A title that begins with `sS` is a name from the compiler. `quality` has a fix in #200.
- No issue does not mean no crash. Those on the watch can be missing.
