#!/usr/bin/env bash
# Shape classification checks for keyaudit.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN="$ROOT/bin/keyaudit"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PROFILE="$WORK/shapes.sh"
cat > "$PROFILE" <<'PROFILE'
export EMPTY_SECRET=""
export INDIRECT_TOKEN="$FROM_KEYRING"
export SHORT_PASSWORD=abc
export LONG_CREDENTIAL=abcdefghijklmnopqrstuvwxyz
PROFILE

fails=0

expect_shape() {
  local name="$1" shape="$2" line
  line=$("$BIN" --path "$PROFILE" | grep -F " $name " || true)
  case "$line" in
    *"($shape)")
      printf 'ok   %s -> %s\n' "$name" "$shape"
      ;;
    *)
      fails=$((fails + 1))
      printf 'FAIL %s expected %s, got: %s\n' "$name" "$shape" "$line"
      ;;
  esac
}

expect_shape EMPTY_SECRET empty
expect_shape INDIRECT_TOKEN indirect
expect_shape SHORT_PASSWORD literal-short
expect_shape LONG_CREDENTIAL literal-long

if ((fails > 0)); then
  exit 1
fi
printf 'all shape checks passed\n'
