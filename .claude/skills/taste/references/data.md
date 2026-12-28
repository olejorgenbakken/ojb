# Data

Where data lives, who owns the logic, and what reaches a client.

## Stated

- **The logic lives in Postgres.** Views, row-level security and RPC. A total is
  a view, not a sum computed in two languages.
- **There is no hand-written translation layer.** The web's types are generated
  from the schema. Swift needs none, because it reads every list through
  `read_list`, which describes its own columns.
- **The schema is the vocabulary.** Columns are named the way the code should
  read, so nothing is named twice and there is nothing to map.
- **Supabase** is the host. Postgres, PostgREST and RLS are the platform.
- **Money is stored in the currency it is billed in, and shown in NOK**, at the
  current rate from a public API.
- **Norges Bank** is that API — `data.norges-bank.no`, no key and no account.
- **The rate refresh runs in Postgres**, on `pg_cron` with `pg_net`.
- **A total always carries the date of the rate it used.**
- **An app shows the database as it is now.** A change appears without a reload
  or a restart, on every platform.
- **Sign-in is Apple, Google, GitHub, passkey and magic link**, for one user.
  GitHub and Google come first; the other three follow.
- **Subscriptions are not in the media app**: no section, no page, nothing in the
  log or in notifications. The table and its views are deleted too, which he
  confirmed on 2026-12-28.
- **Every other table with content is shown in the apps, read only.** What can be
  changed is his settings and his services, below. An empty table is
  hidden until it has rows, and a lookup table is shown only through the rows
  that use it.
- **The database describes the screens.** A list is a view with the columns
  worth seeing, in reading order, and a row in `section_lists`, which can also
  name views for its sums, notes and choices. Each app has one general screen
  that draws whatever `read_list` answers, so a new list is a migration and no
  app code. No list is written by hand. How a value is drawn is in
  `platforms.md`.
- **Everything has a page, and names lead to it.** A row in `record_types` gives
  a kind of thing its view, and `record_lists` the lists that belong to it.
  `read_record` answers with all of it, so the page is general too.
- **Every picture a table has is shown.** `read_shelves` answers with the first
  rows of each list in a section, for the overview. How a picture is drawn is in
  `icons-and-imagery.md`.
- **Contacts, accounts and health are locked to his own user**, not to anyone
  who is signed in.
- **Music counts plays, not hours**: the ten most played artists and tracks, for
  the last 30 days, all time and each year, opening on the last 30 days.
- **RLS is on for every table, with one policy: signed in means you see
  everything.** Settings and services are the exception: they are his own user's,
  checked by `is_owner()`. True while there is one user; the day there is a second, the fix
  is a user column, not a wider policy.
- **Secrets live in `.env.local`**, git-ignored, with a valueless
  `.env.example` committed as the documentation.
- **The migrations live in `supabase/` at the repo root**, not under a product:
  one database serves every product, so Law 4 puts it at the highest level that
  can hold it. An Edge Function changed from here lives in
  `supabase/functions/`, with what can be tested in a file without Deno in it.
- **A change to the database is shown to him first, and the session that owns the
  database runs it after his yes.** Not by hand in the SQL editor.
- **The prices of the wishlist are read twice a day**, from Steam and the App
  Store, in Postgres like the rates. A snapshot is written only when a price has
  changed. The App Store does not say what a game costs otherwise, so its full
  price is the highest one kept, until the price is back.
- **An import saves how far it came, also when it fails.** One that only counts
  when it is finished falls behind for good once there is too much for one run.

## The database that already exists

This is not a greenfield schema. A hosted Supabase project already holds **72
tables** covering accounts, games, media, orders,
clothing, health and more, counted on 2026-12-28. Anything written here describes how to work _with_
it, and the schema outranks this file on its own vocabulary: where the two
disagree, the schema is right and this file is out of date.

What the schema already establishes, read from it rather than chosen:

- **Table names are plural** — `accounts`, `categories`.
- **Money is `numeric` with a `text` currency code beside it**, both usually
  nullable, because the data was gathered rather than entered.
- **A closed set is a `text` column with a `check`**, not a Postgres enum —
  `billing_period`, `status`, `category`.
- **Shared vocabularies are tables with an `_id` foreign key**: `categories`,
  `companies`, `brands`, `retailers`, `platforms`.
- **Every table carries `created_at`, most carry `updated_at`**, and many carry
  `notes`, `source`, `first_seen` and `last_seen` — a record of where a row came
  from, which is what a gathered dataset needs and an entered one does not.
- **The original schema has no views.** They arrive with the migrations in
  `supabase/`.
- **Only six of the 72 tables have a `user_id`** — the five profile tables and
  `settings`.
- **The contacts are gone.** `contacts`, `gift_givers` and the 11 tables around
  them were deleted on 2026-12-27, which he confirmed on 2026-12-28.

_Whether each of these is a decision or an accident has not been asked. They are
recorded as facts about the schema, not promoted to rules._

## The database is the application

A client renders. It does not decide. The test: if a number shown on screen
required arithmetic, that arithmetic belongs in a view — otherwise web, iOS and
macOS each implement it, and the day they disagree is the day you find out they
were ever different.

This is the same shape as `@ojb/tokens`: one source, one generator per platform,
a `--check` that fails when an output has drifted. It is Law 4 applied to data
instead of to values.

**Vendor exposure, named rather than hidden.** Postgres, PostgREST and RLS are
standards that outlive Supabase; its SDKs and its Edge Functions are not. The
more that sits in the database, the less the host matters — which is why
`pg_cron` beat an Edge Function for the rate job, and why that choice also kept a
fourth language runtime out of the repo (`least-code.md`).

## No translation layer, because nothing is named twice

The layer only exists if a column and a field have different names. They do not:
the schema is written in the vocabulary the code wants to read.

One command generates them, verified against the installed CLI (3.8.0):

```sh
supabase gen types --remote="<db-url>" --lang typescript
```

`--lang` accepts `typescript`, `go`, `python`, `swift`, `dart`, `csharp` and
`json`, so every platform this repo targets is covered by the same tool reading
the same schema. `--remote=<url>` takes a full Postgres connection string, so
type generation needs neither `supabase login` nor the management API.

Generated types are committed (stated). `pnpm generate:types` rewrites them, and
the git diff is the drift. It needs a Supabase login, so it is not in the hook.

The Swift types were generated too, until the app stopped naming tables. Only the
project reference works as `--remote` on the work network: it re-signs direct
Postgres connections with a certificate that must not be trusted.

**The cost, stated:** the schema is a public API across three clients, so
renaming a column is a breaking change in all of them at once. `api.md`'s semver
rules apply to the database, not only to packages.

### Naming rules for columns in a list

The name also says what the value is, so `read_list` can give it a kind: `_nok`
is money, `_pct` is a percentage, `_on` is a date and `_year` is text. The first
column names the row, and the last is its amount.

Some columns are not shown as values. `<column>_link` is where the value in
`<column>` leads: `film/<id>` for a page, or an `https://` address for another
site. `poster_image`, `square_image` and `wide_image` are the address of a
picture and say its proportions. `description` is the text on a page.

### Naming rules for columns

The same rules `code-structure` states for identifiers, because these names
_are_ the identifiers:

- **The unit is in the name.** `price_nok`, not `price`, when the number has
  already been converted. `rate_nok`, not `rate`. The bug this prevents — a
  figure read in the wrong currency — is silent and expensive.
- **`snake_case`**, because that is what Postgres does without quoting. The
  generators carry it through unchanged; a camelCase alias would be a second
  spelling, which is the layer this whole section exists to avoid.
- **Timestamps say their frame:** `_at` is `timestamptz`, `_on` is a `date`.
- **No abbreviations, and no `data`, `info`, `value` or `meta`.**

## Money

Stored as **`numeric` in major units, plus a `text` ISO 4217 code** — never a
float, and never a formatted string. This is what the existing database already
does, in more than twenty tables: `price numeric` beside
`currency text check (currency ~ '^[A-Z]{3}$')`.

`numeric` is exact, so there is no rounding argument against it; the one thing
it permits that integer minor units would not is a fractional øre, which a
`check` can forbid where it matters.

**An amount already converted to NOK is suffixed `_nok`** — `price_nok`, the
name the schema uses in `game_price_snapshots` and `finn_watchlist_matches`. A
bare `price` is in whatever `currency` says beside it.

_An earlier version of this file said integer minor units. That was written
before the schema was known, and it was wrong: the database is the authority on
its own vocabulary._

Displayed in **NOK everywhere**, line items included, converted in a view
against the rate table. The billing currency stays in the database because it is
the truth of what is charged; it does not reach the screen.

- **An answer that is slow to work out is stored.** A read that goes through a
  large table gets a table with the answer, filled by a job as often as its
  source changes. The music rankings are counted four times a day, because the
  plays arrive once a day. The job writes only the rows that changed, so an app
  that watches the table does not read the same answer again.
- **A job runs as often as there is work for it**, not every minute by default.
  All jobs and all screens share one small database.

Formatting is `Intl.NumberFormat` on the client — not a column, not a view, and
not a dependency. A formatted string in a row is presentation in the data layer,
which `code-structure` forbids for exactly the reason this repo will hit: three
front ends.

### The rate, and its age

**The rates are deleted**, with their two jobs and two functions, on his yes on
2026-12-28. Only the total of the subscriptions used them. What follows is how
they worked, and how a rate is read if one is needed again.

`pg_cron` calls Norges Bank with `pg_net` and writes a row per currency per
quoted date. Nothing is overwritten, so a total can always be recomputed as it
was.

**Every total shows the date of the rate behind it** — `12 480 kr · rate 24
December`. Not a tooltip, not only when stale: always. The reason is the one
`cli.md` already gives for error text — state the exact thing rather than smooth
it over — and the alternative required inventing a threshold for "too old",
which is a decision nobody had made.

Norges Bank publishes once per business day, so "always correct" has a precise
meaning: the latest published rate. It cannot be fresher than its source, and the
date on screen says so honestly.

**The response shape, verified against a real call** on 2026-12-26 for
`B.USD.NOK.SP`. SDMX-JSON stores almost nothing where it is used:

| What         | Where                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------- |
| The rate     | `data.dataSets[0].series["0:0:0:0"].observations["0"][0]`, a **string**                     |
| The date     | `data.structure.dimensions.observation[0].values[n].id`                                     |
| The currency | `data.structure.dimensions.series[1].values[n].id`, looked up by position in the series key |

The series key `"0:0:0:0"` is four dimension _indices_ — `FREQ`, `BASE_CUR`,
`QUOTE_CUR`, `TENOR` — so nothing in a row says which currency it is. One call
can therefore fetch every currency at once (`B.USD+EUR+SEK.NOK.SP`), and the
ingestion must resolve each key through `structure` or it will write one
currency's rate under another's name.

**`UNIT_MULT` is a power of ten to divide by**, verified against live data on
2026-12-26: JPY and SEK carry 2, so they are quoted per 100 units; USD and EUR carry
zero. Reading it wrong makes a JPY price wrong by a factor of 100 while looking
entirely plausible. The ingestion divides, so `rate_nok` is always per one unit.

**NOK has no rate date.** Its rate of 1 is a definition, so `rate_quoted_on` is
null for a NOK row, and for a total that needed no conversion.

## What may reach a browser

- **The anon key may.** It is designed to be published, and it is useless on its
  own: **RLS is the security boundary, not the key.** A table without RLS enabled
  is a public table, whatever the client code does.
- **The service-role key may not**, ever — not in a client, not in the repo, not
  in a build log. It bypasses RLS entirely.
- **Every table has RLS enabled in the same migration that creates it.** Not a
  later migration, and not a checklist item: the `create table` and the `enable
row level security` belong in one statement block, because the gap between them
  is the whole vulnerability.
- **A table reached through PostgREST without RLS is a public table.** The anon
  key sits in the browser, so "nobody knows the URL" is not a control. Checked
  against the live database on 2026-12-26: all 78 tables have RLS enabled, and
  the anon key can read none of them.
- **A policy without a grant gives nothing.** Every table gets the read policy,
  but a signed-in client also needs `grant select`, given per table when an app
  needs it.
- **Sign-up is closed.** "Signed in means you see everything" includes anyone who
  can make an account, so new sign-ups and anonymous sign-ins must be off in the
  dashboard. No migration can set or check that.
- **Grants are written out.** Supabase no longer exposes new tables to the API by
  default, so a migration that creates a table or view also grants `select` to
  `authenticated`, and a function no client calls has `execute` revoked.
- **No personal data in the repo.** No email address, no user id, no project
  reference. Those are environment, and the environment is not version
  controlled.

## Loading, and data that has not arrived

`form-space-motion.md` already forbids a spinner and asks for progress in
numbers. For a list that has not arrived:

- **Show what was there last time, at once**, and fetch the new answer behind it.
  See "Kept on the device" below.
- **The first time, show still shapes** the size and place of what will arrive,
  in `--surface`. Nothing moves. Stated, and it replaces an earlier ban.
- **What is happening is still said in one line**, `Fetched 0 rows`, for a reader
  who cannot see the shapes.
- **An error states the cause**, as `cli.md` requires: the status and the
  operation, not "something went wrong".

## Live data

A change is a signal to fetch, not data to merge. The client watches the tables
behind a view and reads the view again, so the total is still worked out in one
place. Merging the changed row on the client would need the arithmetic the view
exists to hold.

- **A view cannot be watched.** Watch every table it reads, exchange rates
  included, or the total goes stale while the list does not.
- **A table is watched only once a migration adds it to `supabase_realtime`.**
  The read policy and the grant still decide who receives anything.
- **Fetch again on every subscribe, not only the first.** Changes made while
  disconnected are never sent.
- **The first change is read at once, and those that follow at most every ten
  seconds.** An import changes one row at a time, and each used to be a read of
  the whole section.
- **What is on screen stays until the new answer arrives.** No fallback on a
  refetch.
- **A failed read keeps what is on screen** and states the error above it.
- **A lost connection is stated as an error**, because the numbers may be old.

## Services and settings

Stated. **A connection to a service belongs to his user, not to a device.** He
connects once, on any platform, and it works on all of them, also after signing
out and in again.

- **Keys and tokens are in Supabase Vault.** A client can save one and never read
  one. Signing in to a service goes through the Edge Functions
  `service-sign-in` and `service-callback`, so no secret reaches a client.
- **He signs in wherever a service allows it**, and pastes a key only where it
  does not.
- **Off means two things**: nothing is fetched from the service, and the extra
  details that came from it are hidden. The history and the collections stay.
- **Fetching adds what is missing.** What he has written himself is not replaced.
- **Gmail is not a service.** Its import was retired on 2026-12-27, which he
  confirmed on 2026-12-28.
- **`services()` says how each one goes**: Working, On, Off, Failing or Not
  connected. Working is never written on a page, only what differs from it.
- **The profile page says only how many need him**, and nothing when none do.
  The page of services has those first, each with the button that solves it, and
  then one row for each kind of media. The switch, the account and the fetching
  are on the page of each service. Stated.
- **Settings follow him** in the table `settings`. Only what is about one device
  stays on it: its notifications, its appearance and what it has stored.
- **A page is filled in with what the database already has**, through
  `record_extras`. He can turn that off, and the fetching of what is missing.

## Kept on the device

Stated. **The last answer to every question is kept where it was read**, so an app
opens on what it showed last and works without a network.

- **It is deleted at sign-out**, on every platform. It is personal data.
- **An old answer says how old it is** once fetching a new one has failed. While
  the new one is on its way nothing is said.
- **The answer is kept as it arrived**, not as a model, so there is no second
  format to migrate. One that can no longer be read is thrown away.
- On Apple platforms it is a protected file in the caches folder. In a browser it
  is the Cache API.

**The session is in the keychain**, except in a development build on a Mac. That
one has no certificate, so the keychain asks for the password after every build.
It keeps the session in a file in its own container that only the user can read.

## What is new

Stated. **Everything new goes in one log**, the view `updates`, on every platform.
The database decides what is in it and what is urgent.

- **Something urgent is said at once**, while it is less than a day old. The rest
  is one summary a day, at 18:00 unless he chooses another hour or none. He can
  turn off each urgent kind.
- **Notifications are off until they are turned on**, on the Mac and on the web.
  What is there at that moment is old news.
- **A notification leads to what it is about**, and a summary to the log.
- They need the app to be running, or the page to be open. There is no server
  that sends them.

## Open points

- **Where the environment lives is decided**: `.env.local`, git-ignored, with a
  valueless `.env.example` committed beside it as the documentation. What is
  still open is where the values come from for a _deployed_ build.
- **The migration history.** The database has the entries of
  `supabase/migrations/`, and 89 from outside this repo that have no file here,
  so `supabase db push` from here needs the history reconciled first. The CLI fails with "Transport error" behind a
  proxy that inspects TLS until `NODE_EXTRA_CA_CERTS` points at that proxy's CA
  bundle.
