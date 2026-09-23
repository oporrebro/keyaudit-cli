# keyaudit-cli

Long-lived shell profiles collect `export` lines. A few of them hold
credentials that were meant to live in a keyring, and those lines outlast
the service they were written for. Key Audit walks the profiles listed in
a small JSON config and reports exported variables whose names look
secret-like. It never prints the value.

## Behaviour

- Reads only `export NAME=value` assignments; aliases and plain
  assignments are ignored.
- Name matching is case-insensitive against KEY, TOKEN, SECRET, PASSWD,
  PASSWORD, CREDENTIAL, APIKEY and PRIVATE.
- Values are reduced to a shape: `empty`, `indirect` (contains `$`),
  `literal-short` or `literal-long`. The raw value stays out of the report.
- A leading `~` in a configured path expands to `$HOME`.
- Unreadable paths are reported on stderr and skipped, not fatal.
- Names listed under `allowlist` in the config are never reported.

## Usage

    bin/keyaudit --config config/keyaudit.json

    bin/keyaudit --path examples/profile.sample --json

Text output is one line per finding:

    examples/profile.sample:14: DB_PASSWORD (literal-short)

The `--json` flag prints a single object with `version`, `findings` and
`count`.

## Exit codes

- `0` nothing found
- `1` findings, with `--strict`
- `2` bad arguments
- `3` findings, default mode

## Caveats

- Line-based matching, so multi-line `export` continuations are missed.
- An empty slot still counts as a finding.
- Only the paths you configure are read.

## Tests

    bash tests/run_tests.sh
