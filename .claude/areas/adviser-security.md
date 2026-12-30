# Security

Keys, access, the database, Edge Functions, GitHub Actions, and whether the code of an app stores and
sends only what it says. The law, the privacy pages and Apple's privacy label belong to `adviser-legal`.

Not a standing session: `coordination` starts a helper with one question. It reads this file, answers
and ends. It changes nothing in code, settings, a database or a service, never reads the rows of
personal data, and tries no attack on anything that is live. What must not be public, it asks
`coordination` for.

## Approved

A yes is for the commit. Later changes are read from it: `git diff <commit> origin/main -- <file>`.

| What                                                                       | Read at                                   |
| -------------------------------------------------------------------------- | ----------------------------------------- |
| `stabel.yml`, `stabel-crashes.yml`, `websites.yml`                         | `f449e6e`                                 |
| The same with the keys in environments, #223                               | `477ed8f`                                 |
| `stabel.yml` with the app as an input, #322                                | `255b487`                                 |
| `restart-macs.yml`, #348: can write to Actions, no key                     | `d33bfee`                                 |
| `ci`, `swift`, `subscriptions`, `subscriptions-core`, `open-data`: no keys | `f449e6e`                                 |
| Xcode Cloud as a reserve: simulator only, `mac/` or by hand, no secret     | `52db286`, settings in `ci.md`            |
| `swift.yml` that asks Xcode Cloud, and `ready.sh`, #356                    | `9e1d2de`, its four findings fixed after  |
| `xcode-cloud.yml` for both apps, Backrow at Xcode Cloud, `ready.sh`, #368  | `a0770db`, two small findings fixed after |
| Xcode Cloud that shows its errors as `#error`, #376                        | `60c0a84`, two small findings fixed after |
| `xcode-cloud.yml` that compares only what the build reads, #375            | `71d2a28`, two small findings fixed after |
| Klippe as a third app, and `klippe.yml` without a key, #384                | `b1706da`                                 |
| `release.sh` that asks Apple once more for profiles, #394                  | `c7b8116`                                 |
| Backrow: sign-in to Trakt, renewal, Keychain, store                        | `c7a0459`, in #249                        |
| `websites.yml` that also sends Backrow's page, #469                        | `af990d7`                                 |
| Backrow: the share sheet and its permission, #478                          | `3bf212cc`, one sentence fixed after      |
| Backrow: the sync with iCloud and the first start of an app                | not written, read before merge            |

## A workflow with a key

- Started by hand, on a schedule or by a push to `main`. Never `pull_request_target`, `workflow_run`
  or a comment, and never a self-hosted machine: anybody can open a pull request.
- `restart-macs.yml` is the one `workflow_run`. It has no key, and `actions: write` could also start an upload, so
  it stays without a checkout, an action, a kept file and a secret, and writes only `rerun-failed-jobs`.
- The job runs only on `main`; `stabel.yml` does so from #223. When it names an environment, that exists with the rule "only the branch
  `main`" **before** the merge. GitHub makes a missing one without any rule, and all looks fine.
- The key is in the `env` of the one step that uses it, and never in the job. That step installs no
  packages. Only signing an app builds with a key at hand.
- `permissions` has `contents: read`. A right to write is never given to the step that has the key. Checkout has
  `persist-credentials: false`, and an action is pinned to a full commit.
- Text from an input or a pull request goes through `env`, never straight into `run`.
- Log, summary and kept files can be read by anybody. GitHub hides the exact value only, not a part of it.
- A saved key cannot be read back. Moving one means a new key, and the old one is ended at its service.

## Reading a change

1. Fetch the pull request, note the full commit, and read the whole diff, also the files it does not name.
2. Follow each value from where it comes in to where it is saved, sent or logged. Ask what happens when
   two things happen at once, when an answer arrives after "disconnect" or "delete", and when it fails.
3. Look at the source for how something is now: `gh api repos/olejorgenbakken/ojb` for who can see the
   repo, and `git grep 'secrets\.'` on every branch. An old message is not proof.
4. For the database: row security on every table, no policy without `is_owner()` or `auth.uid()`, what a
   visitor may read, views without `security_invoker`, and which functions run with extra rights.
5. Answer yes or no first, then the worst: file and line, how it could be used, the smallest fix. Say
   what was not checked, and if it was read or run.

## Settled for the apps

- No secret in an app or in the repo. A client ID is not one. Sign-in uses PKCE, and each person's token or
  key is in the Keychain of that device only.
- In iCloud all content is in `encryptedValues`. A record's name is made with a key and never says what or
  when. The rules are in #198.
- `scripts/check-addresses.sh` stops e-mail addresses. A new exception is asked about here.

Sources: <https://docs.github.com/en/actions/reference/security/secure-use>,
<https://developer.trakt.tv/docs/pkce>, and `references/data.md` for the database until it is deleted.
