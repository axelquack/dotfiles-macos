#!/bin/zsh
# Launch OpenCode ACP with MCP tokens (editors often do not load ~/.config/opencode/.env).
#
# Idempotent about the acp subcommand:
# - Zed / bare call:  launch-acp-with-env.sh          ->  opencode acp
# - Agent Client:     launch-acp-with-env.sh acp      ->  opencode acp   (plugin defaultArgs)
# Never: opencode acp acp  (exits immediately -> "ACP connection closed")
#
# 2026-12-31: secrets are loaded per process by ~/.local/libexec/mcp-pass-env.sh.
# All values come from Proton Pass via pass-cli.
# Previous version: launch-acp-with-env.sh.pre-passcli-2026-12-31
set -euo pipefail
# Prefer Homebrew (brewfile SoT). ~/.opencode/bin may be a stale installer copy.
export PATH="/opt/homebrew/bin:${HOME}/.opencode/bin:${PATH}"

if [[ "${1:-}" == "acp" ]]; then
  exec "${HOME}/.local/libexec/mcp-pass-env.sh" opencode "$@"
else
  exec "${HOME}/.local/libexec/mcp-pass-env.sh" opencode acp "$@"
fi
