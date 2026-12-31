#!/bin/zsh
# grok-build-with-pass (2026-12-31): start the Grok Build desktop app with MCP
# secrets loaded per process from Proton Pass CLI (pass-cli).
# ~/.cursor/mcp.json uses env refs for HOMEASSISTANT_MCP_TOKEN,
# MCP_SEARXNG_AUTH_TOKEN and MCP_TWENTY_AUTH_TOKEN; a Dock launch does not get them.
# Quit Grok Build first: if it is already running, macOS just focuses the old
# instance, which keeps its old environment.
emulate -L zsh
if pgrep -f '/Applications/Grok Build.app/Contents/MacOS/Cursor' >/dev/null 2>&1; then
  print -u2 'grok-build-with-pass: Grok Build is already running. Quit it (Cmd-Q) and start it again with this launcher.'
  exit 1
fi
exec "${HOME}/.local/libexec/mcp-pass-env.sh" "/Applications/Grok Build.app/Contents/MacOS/Cursor" "$@"
