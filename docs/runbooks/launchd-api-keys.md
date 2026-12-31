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
- `~/.config/zed/launch-zed-with-keys.sh` reads the four keys at runtime and exports them only to the Zed process it starts. It no longer reads `api-keys.env`. Since 16:26 the same day, Proton Pass is tried first (see below).
- `~/.config/codex/launch-acp-with-env.sh` and `~/.config/mistral-vibe/launch-acp-with-env.sh` read Keychain when `OPENAI_API_KEY` or `MISTRAL_API_KEY` is unset. Since 16:26 they try Proton Pass first.
- `~/.zshrc.local`: removed the `OPENROUTER_API_KEY` and `ANTHROPIC_API_KEY` lines. `ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN` stay.
- Deleted: `~/.config/zed/api-keys.env` and `~/.config/zed/api-keys.env.bak-before-restore`. `~/.zshenv` no longer sources `api-keys.env` (changed separately the same day).
- `~/Library/LaunchAgents/local.haumea.serif-sdb-bounce.plist` was left as it is.
- No key was rotated or created. Later the same day Axel made Proton Pass the primary store, with Keychain as fallback.

## Proton Pass primary, Keychain fallback (2026-12-31, Axel 16:18)

Axel: "keep in mind i use pass cli primarily". The three launchers try Proton Pass CLI first and use the Keychain lookup only if pass-cli fails, the variable is unmapped, or the mapped field is empty or not a single bare token.

- Launchers: `~/.config/zed/launch-zed-with-keys.sh` (`~/.local/bin/zed-with-keys`), `~/.config/codex/launch-acp-with-env.sh`, `~/.config/mistral-vibe/launch-acp-with-env.sh`.
- Backups from before this change: `*.bak-20261231-pass` next to each launcher. They hold no values.
- Mapping file: `scripts/pass-env-map.local` (gitignored, local only). Format `Pass_item_title|ENV_VAR|field1[|field2|...]`. Vault Personal. Adding a mapping is one line in that file.
- Lookup: `pass-cli item view --vault-name Personal --item-title <title> --field <field>`, captured into a variable. A value that already exists in the caller environment is kept.
- Debug: set `KEY_SOURCE_DEBUG=1` to print only `NAME source=pass|keychain|inherited|none len=N`.

| Variable | Proton Pass item | Field | Source used |
|----------|------------------|-------|-------------|
| `OPENROUTER_API_KEY` | OpenRouter | API Key (LiteLLM) | pass-cli |
| `OPENAI_API_KEY` | OpenAI (Google Login) | API Key (Zed) | pass-cli |
| `MISTRAL_API_KEY` | Codestral (Mistral) | Zed (Keys) | pass-cli |
| `ANTHROPIC_API_KEY` | Zed (Claude key) | API Key | pass-cli |
| `COHERE_API_KEY` | Cohere | password | pass-cli |
| `OPENCODE_GO_API_KEY` | OpenCode | OpenCode Go API Key | pass-cli |
| `OPENCODE_API_KEY` | OpenCode | OpenCode Go API Key | pass-cli |
| `OPENCODE_ZEN_API_KEY` | OpenCode | OpenCode Go API Key | pass-cli |

`ANTHROPIC_API_KEY`: on 2026-12-31 evening the bare key was copied from the item's note into a new field `API Key`; the note is unchanged.

Fallback test: with a wrong item title, or a vault name that does not exist, every key falls back to Keychain. A PATH without pass-cli does not simulate this, because each launcher prepends /opt/homebrew/bin.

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

## Related permission fixes (2026-12-31, 16:31-16:33)

Done separately on the primary Mac under Axel's 16:30 approval of Sven's quick fixes. Recorded here by name only.

- Set mode 600 on `anydoc-stack/deploy/compose/.env`, `romm-demoscene-stack/deploy/compose-fork/.env` and `dotfiles-macos/scripts/pass-env-map.local`.
- Deleted `hermes-stack/.env.bak.20260810153930`.
- Removed the four empty API key entries (`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `MISTRAL_API_KEY`, `OPENROUTER_API_KEY`) from `~/Library/LaunchAgents/local.haumea.serif-sdb-bounce.plist`. Backup: `~/Library/LaunchAgents/local.haumea.serif-sdb-bounce.plist.bak-20261231-sven`. The job was not loaded before and was left unloaded.
- `~/.grok/.env.env.bak-dedupe-20260728` was deleted later on 2026-12-31.

## Goose and remaining provider keys (2026-12-31 evening)

- `scripts/goose-with-pass.sh` reads `COHERE_API_KEY`, `OPENCODE_GO_API_KEY`, `OPENCODE_API_KEY` and `OPENCODE_ZEN_API_KEY` from Proton Pass using the same local mapping file.
- `OPENCODE_API_KEY` and `OPENCODE_ZEN_API_KEY` reuse the existing field `OpenCode Go API Key`, which holds the same value.
- `COHERE_API_KEY` and `OPENCODE_GO_API_KEY` were removed from `~/.config/goose/secrets.yaml` and the Keychain item `goose` after a successful test. `OPENCODE_API_KEY` and `OPENCODE_ZEN_API_KEY` remain in both stores until a separate deletion is approved.
