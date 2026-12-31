#!/usr/bin/env bash
# Run Goose with provider keys from Proton Pass for this process only.
# Looks up OPENCODE_GO_API_KEY, OPENCODE_ZEN_API_KEY, OPENCODE_API_KEY and
# COHERE_API_KEY in the gitignored scripts/pass-env-map.local.
# If a variable is not mapped, Goose keeps its existing local store.
# Does not write secrets.yaml or the goose Keychain item.
set -euo pipefail

REAL="${GOOSE_BIN:-$HOME/.local/bin/goose}"
MAP="${PASS_ENV_MAP:-$HOME/Developer/Projects/dotfiles-macos/scripts/pass-env-map.local}"
VAULT="${PASS_VAULT:-Personal}"

urlencode() {
  local s="$1" out="" c i hex
  for (( i = 0; i < ${#s}; i++ )); do
    c="${s:i:1}"
    case "$c" in
      [a-zA-Z0-9.~_-]) out+="$c" ;;
      *) printf -v hex '%%%02X' "'$c"; out+="$hex" ;;
    esac
  done
  printf '%s' "$out"
}

lookup_ref() {
  local env_name="$1" line title fields field
  [[ -r "$MAP" ]] || return 1
  line="$(grep -v '^[[:space:]]*#' "$MAP" | awk -F'|' -v v="$env_name" '$2 == v { print; exit }')"
  [[ -n "$line" ]] || return 1
  title="${line%%|*}"
  fields="${line#*|}"
  fields="${fields#*|}"
  field="${fields%%|*}"
  [[ -n "$title" && -n "$field" ]] || return 1
  printf 'pass://%s/%s/%s' "$VAULT" "$(urlencode "$title")" "$(urlencode "$field")"
}

if [[ ! -x "$REAL" ]]; then
  echo "goose-with-pass: goose binary not found" >&2
  exit 1
fi

declare -a envs=()
mapped=0
for name in OPENCODE_GO_API_KEY OPENCODE_ZEN_API_KEY OPENCODE_API_KEY COHERE_API_KEY; do
  if ref="$(lookup_ref "$name")"; then
    envs+=("$name=$ref")
    mapped=$((mapped + 1))
  fi
done

if (( mapped == 0 )) || ! command -v pass-cli >/dev/null 2>&1; then
  echo "goose-with-pass: no Pass mapping for Goose provider keys; using Goose's existing store" >&2
  exec "$REAL" "$@"
fi

exec /usr/bin/env "${envs[@]}" pass-cli run -- "$REAL" "$@"
