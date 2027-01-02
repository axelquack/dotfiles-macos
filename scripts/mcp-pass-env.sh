#!/bin/zsh
# mcp-pass-env.sh - per-process MCP/API secrets from Proton Pass CLI (pass-cli).
# Usage: mcp-pass-env.sh <command> [args...]
#
# pass-cli run replaces the child's standard input and output with pipes.
# A TUI started as that child never sees a terminal and blocks in read.
# Ask pass-cli to inject the references into a short child, store the values
# in a mode-600 file, export them in this process, and exec the command on
# the terminal this script inherited. There is no plaintext fallback.
emulate -L zsh
setopt no_unset pipe_fail

if (( $# == 0 )); then
  print -u2 'usage: mcp-pass-env.sh <command> [args...]'
  exit 2
fi

unset OPENAI_API_KEY MISTRAL_API_KEY OPENCODE_GO_API_KEY RAINDROP_MCP_TOKEN \
  HOMEASSISTANT_MCP_TOKEN AGENTZERO_MCP_TOKEN CONTEXT7_API_KEY \
  MCP_SEARXNG_AUTH_TOKEN MCP_PLAYWRIGHT_AUTH_TOKEN PENPOT_MCP_TOKEN \
  SEARXNG_MCP_TOKEN PLAYWRIGHT_MCP_TOKEN PENPOT_OLARES_MCP_TOKEN \
  MCP_TWENTY_AUTH_TOKEN XAI_API_KEY

REFS="${MCP_PASS_REFS:-${HOME}/.config/pass-cli/mcp-refs.env}"
export PATH="/opt/homebrew/bin:${PATH}"
if [[ ! -r "$REFS" ]]; then
  print -u2 'mcp-pass-env: Pass reference file is not readable'
  exit 1
fi
if ! command -v pass-cli >/dev/null 2>&1; then
  print -u2 'mcp-pass-env: pass-cli not found'
  exit 1
fi

refs_file="$REFS"
filtered=""
dump=""
cleanup() {
  [[ -n "$filtered" ]] && rm -f -- "$filtered"
  [[ -n "$dump" ]] && rm -f -- "$dump"
}
trap cleanup EXIT

target_base="${1:t}"
if [[ "$target_base" != "opencode" ]] && grep -q '^XAI_API_KEY=' "$REFS"; then
  filtered="$(umask 077; mktemp "${TMPDIR:-/tmp}/mcp-pass-refs.XXXXXX")" || exit 1
  if ! grep -v '^XAI_API_KEY=' "$REFS" > "$filtered"; then
    rc=$?
    if (( rc > 1 )); then
      exit 1
    fi
  fi
  refs_file="$filtered"
fi

names=()
while IFS= read -r line || [[ -n "${line:-}" ]]; do
  [[ -z "$line" || "$line" == \#* ]] && continue
  name="${line%%=*}"
  [[ "$name" == [A-Z_][A-Z0-9_]* ]] || continue
  names+=("$name")
done < "$refs_file"

if (( ${#names[@]} == 0 )); then
  print -u2 'mcp-pass-env: reference file has no names'
  exit 1
fi

dump="$(umask 077; mktemp "${TMPDIR:-/tmp}/mcp-pass-env.XXXXXX")" || exit 1

# stdin from /dev/null so pass-cli does not consume keystrokes meant for the command.
pass-cli run --env-file "$refs_file" -- /bin/zsh -c '
emulate -L zsh
setopt no_unset
out="$1"
shift
umask 077
{
  for name in "$@"; do
    [[ "$name" == [A-Z_][A-Z0-9_]* ]] || continue
    [[ -v "$name" ]] || continue
    val="${(P)name}"
    print -rn -- "$name"
    printf "\\0"
    print -rn -- "$val"
    printf "\\0"
  done
} > "$out"
chmod 600 "$out"
' mcp-pass-env "$dump" "${names[@]}" < /dev/null
rc=$?
if (( rc != 0 )); then
  print -u2 'mcp-pass-env: pass-cli run failed'
  exit "$rc"
fi

loaded=0
masked=0
while IFS= read -r -d '' key; do
  if ! IFS= read -r -d '' val; then
    print -u2 'mcp-pass-env: truncated secret dump'
    exit 1
  fi
  [[ "$key" == [A-Z_][A-Z0-9_]* ]] || continue
  if [[ -z "$val" ]]; then
    continue
  fi
  if [[ "$val" != *[^'*']* ]]; then
    masked=$((masked + 1))
    continue
  fi
  export "${key}=${val}"
  loaded=$((loaded + 1))
done < "$dump"

rm -f -- "$dump"
dump=""
if [[ -n "$filtered" ]]; then
  rm -f -- "$filtered"
  filtered=""
fi

if (( masked > 0 )); then
  print -u2 'mcp-pass-env: pass-cli masked secret values'
  exit 1
fi
if (( loaded == 0 )); then
  print -u2 'mcp-pass-env: pass-cli returned no secret values'
  exit 1
fi

if [[ "$target_base" != "opencode" ]]; then
  unset XAI_API_KEY
fi

trap - EXIT

# Herdr classifies a pane as Grok when the process name is grok.
if [[ "$target_base" == "grok" || "$target_base" == grok.symlink-pre-passcli-* ]]; then
  exec -a grok "$@"
fi
exec "$@"
