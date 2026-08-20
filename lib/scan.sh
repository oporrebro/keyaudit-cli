#!/usr/bin/env bash
# Shared helpers for keyaudit. Source this file, do not execute it.

KA_SECRET_PATTERN='(KEY|TOKEN|SECRET|PASSWD|PASSWORD|CREDENTIAL|APIKEY|PRIVATE)'

ka_trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

ka_is_secret_name() {
  local name="$1"
  local upper
  upper=$(printf '%s' "$name" | tr '[:lower:]' '[:upper:]')
  [[ $upper =~ $KA_SECRET_PATTERN ]]
}

ka_should_ignore() {
  local name="$1"
  local entry
  if ((${#KA_ALLOWLIST[@]} == 0)); then
    return 1
  fi
  for entry in "${KA_ALLOWLIST[@]}"; do
    if [[ $name == "$entry" ]]; then
      return 0
    fi
  done
  return 1
}

# Reduces a value to a shape name so the report never carries the value.
ka_shape() {
  local line="$1"
  local value="${line#*=}"
  value=$(ka_trim "$value")
  value="${value%\"}"
  value="${value#\"}"
  value="${value%\'}"
  value="${value#\'}"
  if [[ -z $value ]]; then
    printf 'empty'
  elif [[ $value == *'$'* ]]; then
    printf 'indirect'
  elif ((${#value} >= 16)); then
    printf 'literal-long'
  else
    printf 'literal-short'
  fi
}

# Prints tab-separated records: path, line, name, shape.
ka_scan_file() {
  local path="$1"
  local lineno=0
  local line
  local name
  [[ -r $path ]] || return 0
  while IFS= read -r line || [[ -n $line ]]; do
    lineno=$((lineno + 1))
    [[ $line =~ ^[[:space:]]*export[[:space:]]+([A-Za-z_][A-Za-z0-9_]*)= ]] || continue
    name="${BASH_REMATCH[1]}"
    ka_is_secret_name "$name" || continue
    if ka_should_ignore "$name"; then
      continue
    fi
    printf '%s\t%s\t%s\t%s\n' "$path" "$lineno" "$name" "$(ka_shape "$line")"
  done < "$path"
}
