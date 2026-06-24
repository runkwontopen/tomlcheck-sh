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

strip_comment() {
  local text=$1
  local out=""
  local quote=""
  local ch=""
  local i=0

  while (( i < ${#text} )); do
    ch=${text:i:1}
    if [[ -n $quote ]]; then
      out+=$ch
      if [[ $ch == "$quote" ]]; then
        quote=""
      fi
    else
      case $ch in
        '"'|"'")
          quote=$ch
          out+=$ch
          ;;
        '#')
          break
          ;;
        *)
          out+=$ch
          ;;
      esac
    fi
    i=$((i + 1))
  done
  printf '%s' "$out"
}

validate_key() {
  local key=$1
  if [[ $key =~ ^[A-Za-z0-9_-]+$ ]]; then
    return 0
  fi
  if [[ $key == '"'*'"' && ${#key} -ge 2 ]]; then
    return 0
  fi
  if [[ $key == "'"*"'" && ${#key} -ge 2 ]]; then
    return 0
  fi
  return 1
}

validate_value() {
  local value=$1
  if [[ $value == '"'* && $value != *'"' ]]; then
    return 1
  fi
  if [[ $value == "'"* && $value != *"'" ]]; then
    return 1
  fi
  if [[ $value == '['* && $value != *']' ]]; then
    return 1
  fi
  if [[ $value == '{'* && $value != *'}' ]]; then
    return 1
  fi
  return 0
}

validate_file() {
  local file=$1
  local line=""
  local clean=""
  local table="(root)"
  local context="(root)"
  local name=""
  local key=""
  local value=""
  local full_key=""
  local line_no=0
  local -A seen_keys=()
  local -A seen_tables=()
  local -A array_index=()

  if [[ ! -f $file ]]; then
    error "$file: not a regular file"
    return
  fi

  while IFS= read -r line || [[ -n $line ]]; do
    line_no=$((line_no + 1))
    clean=$(strip_comment "$line")
    clean=$(trim "$clean")
    if [[ -z $clean ]]; then
      continue
    fi

    if [[ $clean == '[['*']]' ]]; then
      name=${clean:2:${#clean}-4}
      name=$(trim "$name")
      if [[ -z $name ]]; then
        error "$file:$line_no: empty array table name"
        continue
      fi
      array_index[$name]=$(( ${array_index[$name]:-0} + 1 ))
      table=$name
      context="${name}#${array_index[$name]}"
      continue
    fi

    if [[ $clean == '['*']' ]]; then
      name=${clean:1:${#clean}-2}
      name=$(trim "$name")
      if [[ -z $name ]]; then
        error "$file:$line_no: empty table name"
        continue
      fi
      if [[ -n ${seen_tables[$name]+x} ]]; then
        error "$file:$line_no: duplicate table '$name' (first at line ${seen_tables[$name]})"
      else
        seen_tables[$name]=$line_no
      fi
      table=$name
      context=$name
      continue
    fi

    if [[ $clean == *=* ]]; then
      key=$(trim "${clean%%=*}")
      value=$(trim "${clean#*=}")
      if [[ -z $key ]]; then
        error "$file:$line_no: missing key before '='"
        continue
      fi
      if ! validate_key "$key"; then
        error "$file:$line_no: invalid key '$key'"
      fi
      if [[ -z $value ]]; then
        error "$file:$line_no: missing value for key '$key'"
        continue
      fi
      if ! validate_value "$value"; then
        error "$file:$line_no: unterminated value for key '$key'"
      fi
      full_key="${context}|${key}"
      if [[ -n ${seen_keys[$full_key]+x} ]]; then
        error "$file:$line_no: duplicate key '$key' in $table (first at line ${seen_keys[$full_key]})"
      else
        seen_keys[$full_key]=$line_no
      fi
      continue
    fi

    error "$file:$line_no: expected key = value or table header"
  done < "$file"
}
