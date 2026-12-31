#!/bin/zsh
# grok wrapper (2026-12-31): loads MCP/API secrets per process from Proton Pass CLI.
# The original symlink is kept as ~/.grok/bin/grok.symlink-pre-passcli-2026-12-31.
# If a Grok update replaces this file with a symlink again, reinstall it (see
# dotfiles-macos docs/secrets-pass.md, "pass-cli per-process MCP secrets").
emulate -L zsh
real="${HOME}/.grok/bin/grok.symlink-pre-passcli-2026-12-31"
if [[ ! -e "$real" ]]; then
  real="$(readlink "${HOME}/.local/bin/grok" 2>/dev/null || true)"
  [[ -x "$real" ]] || real="${HOME}/.grok/downloads/grok-macos-aarch64"
fi
exec "${HOME}/.local/libexec/mcp-pass-env.sh" "$real" "$@"
