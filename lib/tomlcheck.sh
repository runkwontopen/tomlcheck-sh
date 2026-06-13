# shellcheck shell=bash
# Small TOML checker for duplicate keys and obvious syntax errors.

TOMLCHECK_ERRORS=${TOMLCHECK_ERRORS:-0}
TOMLCHECK_QUIET=${TOMLCHECK_QUIET:-0}

usage() {
  cat <<'EOF'
Usage: tomlcheck [--quiet] FILE...
Validate TOML files and report duplicate keys.

Options:
  -q, --quiet   suppress individual problem messages
  -h, --help    show this help
EOF
}

error() {
  TOMLCHECK_ERRORS=$((TOMLCHECK_ERRORS + 1))
  if [[ $TOMLCHECK_QUIET -eq 0 ]]; then
    printf '%s\n' "$*" >&2
  fi
}

trim() {
  local value=$1
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}
