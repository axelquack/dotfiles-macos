#!/usr/bin/env bash
# Retired 2026-12-31. This script used to write Proton Pass values into ~/.zshrc.local.
# Shell commands that need a key should use the opt-in function with-ai-key,
# which reads pass-cli first and falls back to the macOS Keychain.
echo "pass-write-zshrc-local.sh is retired and writes nothing." >&2
echo "Use: with-ai-key VAR command ..." >&2
exit 1
