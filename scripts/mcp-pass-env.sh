#!/bin/zsh
# mcp-pass-env.sh - per-process MCP/API secrets from Proton Pass CLI (pass-cli).
# Added 2026-12-31 (Axel approved 16:30 CET: "Yes, Mara ports items 5-7 to pass-cli").
#
# Usage: mcp-pass-env.sh <command> [args...]
#
# 1. Gap names with no matching Proton Pass item are read, per process only, from
#    the legacy plaintext files (mode 600). Only these names are exported:
#      RAINDROP_MCP_TOKEN AGENTZERO_MCP_TOKEN OPENCODE_GO_API_KEY
#      MCP_PLAYWRIGHT_AUTH_TOKEN PLAYWRIGHT_MCP_TOKEN PENPOT_OLARES_MCP_TOKEN
#    ~/.config/opencode/.env is read first, then ~/.grok/.env (same order as the
#    old launch-acp-with-env.sh, so ~/.grok/.env wins).
# 2. Covered names come from pass:// references in ~/.config/pass-cli/mcp-refs.env
#    (no plaintext) through "pass-cli run", and override anything inherited:
#      HOMEASSISTANT_MCP_TOKEN CONTEXT7_API_KEY MCP_SEARXNG_AUTH_TOKEN
#      SEARXNG_MCP_TOKEN PENPOT_MCP_TOKEN MCP_TWENTY_AUTH_TOKEN
# 3. If pass-cli is missing or fails (for example a logged-out session), the
#    covered names fall back to the legacy plaintext files for this process, with
#    a warning on stderr. Secret values are never printed.
emulate -L zsh
setopt no_unset pipe_fail

typeset -a GAP_NAMES=(RAINDROP_MCP_TOKEN AGENTZERO_MCP_TOKEN OPENCODE_GO_API_KEY MCP_PLAYWRIGHT_AUTH_TOKEN PLAYWRIGHT_MCP_TOKEN PENPOT_OLARES_MCP_TOKEN)
typeset -a COVERED_NAMES=(HOMEASSISTANT_MCP_TOKEN CONTEXT7_API_KEY MCP_SEARXNG_AUTH_TOKEN SEARXNG_MCP_TOKEN PENPOT_MCP_TOKEN MCP_TWENTY_AUTH_TOKEN)
typeset -a LEGACY_FILES=("${HOME}/.config/opencode/.env" "${HOME}/.grok/.env")
REFS="${MCP_PASS_REFS:-${HOME}/.config/pass-cli/mcp-refs.env}"

if (( $# == 0 )); then
  print -u2 'usage: mcp-pass-env.sh <command> [args...]'
  exit 2
fi

# Read NAME=value from a dotenv file without executing it. Prints the value.
_mcp_read_var() {
  local file="$1" want="$2" line name val
  [[ -r "$file" ]] || return 1
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" =~ '^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$' ]] || continue
    name="${match[2]}"
    [[ "$name" == "$want" ]] || continue
    val="${match[3]}"
    val="${val%$'\r'}"
    if [[ "$val" == \"*\" && ${#val} -ge 2 ]]; then val="${val[2,-2]}"
    elif [[ "$val" == \'*\' && ${#val} -ge 2 ]]; then val="${val[2,-2]}"
    fi
    print -r -- "$val"
    return 0
  done < "$file"
  return 1
}

_mcp_load_legacy() {
  local n f v
  for n in "$@"; do
    for f in "${LEGACY_FILES[@]}"; do
      if v="$(_mcp_read_var "$f" "$n")"; then
        export "$n=$v"
      fi
    done
  done
  unset v
}

_mcp_load_legacy "${GAP_NAMES[@]}"

export PATH="/opt/homebrew/bin:${PATH}"
if [[ -r "$REFS" ]] && command -v pass-cli >/dev/null 2>&1; then
  if pass-cli run --env-file "$REFS" -- /usr/bin/true >/dev/null 2>&1; then
    exec pass-cli run --env-file "$REFS" -- "$@"
  fi
fi
print -u2 'mcp-pass-env: pass-cli unavailable or failed; using legacy plaintext files for this process'
_mcp_load_legacy "${COVERED_NAMES[@]}"
exec "$@"
