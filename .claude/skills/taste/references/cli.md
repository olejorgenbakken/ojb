# CLI

A terminal tool is held to the same rules as a UI: subtract first, colour only
where it means something, and assume a competent reader.

## Stated

- **Human-readable text by default, `--json` for machines.** Box-drawing tables
  were offered and rejected — they break piping. JSON-first was also rejected —
  it costs too much interactively.
- **Help text is dense and man-page-like.** Compressed and complete. Assumes a
  competent reader, exactly as `language.md` requires everywhere else.
- **Semantic colour only.** Colour appears solely where it carries meaning —
  error, warning, success — never for decoration or branding.
- **Progress is numbers.** `42/128`, a percentage. No spinner, no bar made of
  block characters.

Note that `success` may carry colour here, while the web UI has no success
colour at all. That is not an inconsistency to correct: he answered the two
questions separately, and in the terminal colour is established convention and
cheap to read.

## How to implement

**Default output is plain lines, no box drawing.** Columns aligned with spaces
so `awk` and `cut` still work. One record per line wherever the data allows it.

```
invoice  2026-11-02  12400  sent
invoice  2026-11-14   8200  overdue
```

**Respect the environment before emitting colour.** Three conditions, all of
them:

```
colour is permitted when:
  stdout is a TTY
  AND NO_COLOR is unset
  AND TERM is not "dumb"
```

Honour `FORCE_COLOR` to override, and `--json` must never emit colour or
progress at all — machine output stays clean.

**Streams:** data on stdout, everything else on stderr. Progress, warnings and
logs go to stderr so that `tool > out.json` is always valid. This is an
engineering rule, not his words, but it is required for the stated `--json`
behaviour to work.

**Exit codes:** `0` success, `1` expected failure, `2` usage error. Beyond that,
map to the typed error union from `code.md` so the exit code and the message
enumerate the same failures.

**Error output** follows `language.md` exactly: plain words first, and the exact
cause and where below:

```
No access to invoices.
403: role 'viewer' lacks 'invoices:read' (GET /api/invoices)
```

## Help text

Dense, in this order, with no decorative separators:

```
USAGE
  invoices list [--status <status>] [--json]

DESCRIPTION
  List invoices for the active tenant. Output is one record per line;
  --json emits an array on stdout with no colour or progress.

OPTIONS
  --status <status>  Filter by status: draft, sent, paid, overdue
  --json             Machine-readable output
  --no-color         Disable colour (NO_COLOR is also honoured)

EXIT
  0  success
  1  request failed
  2  usage error
```

No examples section unless an invocation is genuinely non-obvious — he chose
dense over examples-first. No ASCII art, no banner, no version string in the
help output.

## Judgement calls this leaves open

- **Interactive prompts were never discussed.** Prefer flags and arguments; if a
  prompt seems necessary, ask him before adding one. A tool that blocks on
  stdin cannot be scripted.
- **`--json` must be stable**, because strict semver (`api.md`) applies to the
  output shape as much as to a function signature. Changing a key is a breaking
  change.
- **Dense help has a floor:** if the tool has more than about fifteen flags,
  the density is hiding a structural problem — split it into subcommands rather
  than compressing further.
