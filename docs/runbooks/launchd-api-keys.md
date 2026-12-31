# Primary Mac: LLM API keys out of the launchd GUI environment

Status: applied on 2026-12-31 (approved by Axel at 16:09 Europe/Berlin, "Approve Sven's steps 1–3").
This is a public repository. Only variable names, file paths and launchd labels are recorded here, never values.

## Before

- LaunchAgent `com.axelquack.zed-api-keys` ran `~/.config/zed/load-api-keys-into-gui-env.sh` at login.
- That script read `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `MISTRAL_API_KEY` and `OPENROUTER_API_KEY` from Keychain (Internet Password, `server=<api_url>`, `account=Bearer`) and called `launchctl setenv`. It also tried `DEEPSEEK_API_KEY`, which has no Keychain item. It then sourced `~/.zshrc.local` and set `ANTHROPIC_API_KEY`, `OPENAI_API_KEY` and `OPENROUTER_API_KEY` again from there.
- Result: every GUI app started by launchd inherited the four keys.
- `~/.local/bin/zed-with-keys` is a symlink to `~/.config/zed/launch-zed-with-keys.sh`, which sourced the plaintext file `~/.config/zed/api-keys.env`.

## After

- `com.axelquack.zed-api-keys` is booted out and disabled. The plist stays in place, with a copy at `~/Library/LaunchAgents/com.axelquack.zed-api-keys.plist.disabled-20261231` (the plist holds no values).
- The four names, and `DEEPSEEK_API_KEY`, are unset in the launchd GUI environment.
- `~/.config/zed/launch-zed-with-keys.sh` reads the four keys from Keychain at runtime and exports them only to the Zed process it starts. It no longer reads `api-keys.env`. It keeps a value the caller already exported, and exits 1 if Keychain returns none of the four.
- `~/.config/codex/launch-acp-with-env.sh` and `~/.config/mistral-vibe/launch-acp-with-env.sh` already read Keychain when `OPENAI_API_KEY` or `MISTRAL_API_KEY` is unset. No change was needed.
- `~/.zshrc.local`: removed the `OPENROUTER_API_KEY` and `ANTHROPIC_API_KEY` lines. `ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN` stay.
- Deleted: `~/.config/zed/api-keys.env` and `~/.config/zed/api-keys.env.bak-before-restore`. `~/.zshenv` no longer sources `api-keys.env` (changed separately the same day).
- `~/Library/LaunchAgents/local.haumea.serif-sdb-bounce.plist` was left as it is.
- Keychain is the only store. No key was rotated or created.

## Start Zed

```bash
zed-with-keys
```

Zed started from the Dock does not get the keys from launchd any more. Zed also reads provider keys from Keychain itself, and it imports the login shell environment, which no longer exports these keys.

For one command in a shell, use `with-ai-key VAR command [args...]` from `~/.zshrc`.

## Checks (names only)

```bash
launchctl print-disabled gui/$(id -u) | grep zed-api
launchctl print gui/$(id -u) | grep -oE '^[[:space:]]*(ANTHROPIC|OPENAI|MISTRAL|OPENROUTER|DEEPSEEK)_API_KEY =>'
for n in ANTHROPIC_API_KEY OPENAI_API_KEY MISTRAL_API_KEY OPENROUTER_API_KEY; do printf '%s %s\n' "$n" "$(launchctl getenv "$n" | wc -c)"; done
```

Expected: the label is disabled, the grep prints nothing, and each byte count is 0.

## Rollback

```bash
launchctl enable gui/$(id -u)/com.axelquack.zed-api-keys
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.axelquack.zed-api-keys.plist
```

The loader sets the launchd variables again when it runs, or at the next login. The old Zed launcher is kept at `~/.config/zed/launch-zed-with-keys.sh.bak-20261231-sven`; it needs `~/.config/zed/api-keys.env`, which was deleted, so the Keychain-based launcher is the one to keep. The deleted plaintext files and the removed `~/.zshrc.local` lines are not restored by this rollback; Keychain still holds the keys.
