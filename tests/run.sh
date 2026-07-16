#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
CHECK="$ROOT_DIR/bin/tomlcheck"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

pass=0
fail=0

expect_ok() {
  local name=$1
  shift
  if "$CHECK" "$@" >"$TMP_DIR/stdout" 2>"$TMP_DIR/stderr"; then
    pass=$((pass + 1))
    printf 'ok - %s\n' "$name"
  else
    fail=$((fail + 1))
    printf 'not ok - %s\n' "$name"
    sed 's/^/  /' "$TMP_DIR/stderr" >&2
  fi
}

expect_fail() {
  local name=$1
  shift
  if "$CHECK" "$@" >"$TMP_DIR/stdout" 2>"$TMP_DIR/stderr"; then
    fail=$((fail + 1))
    printf 'not ok - %s\n' "$name"
  else
    pass=$((pass + 1))
    printf 'ok - %s\n' "$name"
  fi
}

expect_ok "valid fixture" "$ROOT_DIR/tests/fixtures/valid.toml"

cat > "$TMP_DIR/duplicate.toml" <<'EOF'
[job]
name = "backup"
name = "duplicate"
EOF
expect_fail "duplicate key" "$TMP_DIR/duplicate.toml"
if ! grep -q 'duplicate key' "$TMP_DIR/stderr"; then
  fail=$((fail + 1))
  printf 'not ok - duplicate message\n'
else
  pass=$((pass + 1))
  printf 'ok - duplicate message\n'
fi

cat > "$TMP_DIR/missing-value.toml" <<'EOF'
[job]
schedule =
EOF
expect_fail "missing value" "$TMP_DIR/missing-value.toml"

cat > "$TMP_DIR/duplicate-table.toml" <<'EOF'
[job]
name = "backup"
[job]
name = "prune"
EOF
expect_fail "duplicate table" "$TMP_DIR/duplicate-table.toml"

expect_fail "missing file" "$TMP_DIR/nope.toml"

if (( fail > 0 )); then
  printf '%d passed, %d failed\n' "$pass" "$fail" >&2
  exit 1
fi
printf '%d passed\n' "$pass"
