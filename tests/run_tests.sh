#!/usr/bin/env bash
# Regression tests for keyaudit. Run with: bash tests/run_tests.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN="$ROOT/bin/keyaudit"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

passes=0
fails=0

check() {
  local label="$1" expected="$2" actual="$3"
  if [[ $expected == "$actual" ]]; then
    passes=$((passes + 1))
    printf 'ok   %s\n' "$label"
  else
    fails=$((fails + 1))
    printf 'FAIL %s (expected %s, got %s)\n' "$label" "$expected" "$actual"
  fi
}

CONFIG="$WORK/keyaudit.json"
cat > "$CONFIG" <<'JSON'
{
  "paths": [],
  "allowlist": ["NPM_TOKEN"],
  "strict": false
}
JSON

PROFILE="$WORK/profile.sh"
cat > "$PROFILE" <<'PROFILE'
export PATH="$HOME/bin:$PATH"
export NPM_TOKEN="$NPM_TOKEN_FROM_KEYRING"
export API_KEY=""
export STRIPE_SECRET="$VAULT_STRIPE"
export DB_PASSWORD=short
export EDITOR=vim
PROFILE

CLEAN="$WORK/clean.sh"
cat > "$CLEAN" <<'PROFILE'
export PATH="$HOME/bin:$PATH"
export EDITOR=vim
export WORKSPACE_ROOT="$HOME/work"
PROFILE

out=$("$BIN" --path "$CLEAN" --config "$CONFIG")
check "clean profile exits zero" "0" "$?"

out=$("$BIN" --path "$PROFILE" --config "$CONFIG")
check "findings exit code" "3" "$?"
check "finding count line" "3 finding(s)" "$(printf '%s\n' "$out" | tail -n 1)"
check "allowlisted name suppressed" "0" "$(printf '%s\n' "$out" | grep -c 'NPM_TOKEN' || true)"

out=$("$BIN" --path "$PROFILE" --config "$CONFIG" --strict)
check "strict exit code" "1" "$?"

out=$("$BIN" --path "$PROFILE" --config "$CONFIG" --json)
count=$(printf '%s' "$out" | python3 -c 'import json,sys; print(json.load(sys.stdin)["count"])')
check "json count" "3" "$count"

out=$("$BIN" --bogus 2>/dev/null)
check "unknown option exits two" "2" "$?"

printf '\n%d passed, %d failed\n' "$passes" "$fails"
if ((fails > 0)); then
  exit 1
fi
