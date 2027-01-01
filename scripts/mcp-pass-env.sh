#!/bin/zsh
# mcp-pass-env.sh - per-process MCP/API secrets from Proton Pass CLI (pass-cli).
# Usage: mcp-pass-env.sh <command> [args...]
# All twelve values come from pass:// references in ~/.config/pass-cli/mcp-refs.env
# (no plaintext) through "pass-cli run". There is no plaintext fallback.
emulate -L zsh
setopt no_unset pipe_fail

if (( $# == 0 )); then
  print -u2 'usage: mcp-pass-env.sh <command> [args...]'
  exit 2
fi

unset OPENAI_API_KEY MISTRAL_API_KEY OPENCODE_GO_API_KEY RAINDROP_MCP_TOKEN HOMEASSISTANT_MCP_TOKEN AGENTZERO_MCP_TOKEN CONTEXT7_API_KEY MCP_SEARXNG_AUTH_TOKEN MCP_PLAYWRIGHT_AUTH_TOKEN PENPOT_MCP_TOKEN SEARXNG_MCP_TOKEN PLAYWRIGHT_MCP_TOKEN PENPOT_OLARES_MCP_TOKEN MCP_TWENTY_AUTH_TOKEN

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
exec pass-cli run --env-file "$REFS" -- "$@"
