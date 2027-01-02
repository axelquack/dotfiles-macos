# Changelog

This file is published with a public repository.

It must never contain IP addresses, hostnames, MAC addresses, internal paths, usernames, email addresses, vault IDs, credentials, or pane IDs.

Detailed private notes may go into `CHANGELOG.private.md`. That file is gitignored in a public repository. Do not commit it.

Newest first.

The format is inspired by [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/).
Dates are Europe/Berlin, `YYYY-MM-DD`. This repository does not use Semantic Versioning.
Group bullets under the categories that apply: Added, Changed, Deprecated, Removed, Fixed, Security. Omit empty categories.


Use one heading per change: `## YYYY-MM-DD — title`. Under it, keep only the subsections that have items. End with a Why line.

## 2027-01-02 — Keep the terminal when a fresh Grok loads Pass secrets

### Fixed

- `scripts/mcp-pass-env.sh` loads the Pass references in a short `pass-cli run` child, then execs the real command in the original process. A fresh `grok` keeps its terminal. Starting the TUI as the `pass-cli run` child left standard input as a pipe, so the pane stayed blank and the process waited on `read`.
- The Grok CLI is exec'd with argv0 `grok`, including when the binary is the saved pre-wrapper symlink, so a new pane is still classified as Grok.
- `XAI_API_KEY` from the local reference file is still exported only for `opencode`. Recorded as [BF-005](BUGFIXES.md).

**Why:** After the 2026-12-31 wrapper, a new tab that started `grok` never drew the TUI. Sessions that were already running kept the terminal they had from before the wrapper.

## 2027-01-02 — Load the OpenCode xAI API key from Proton Pass

### Added

- The per-process Proton Pass loader supplies XAI_API_KEY to OpenCode only. Grok CLI, Grok Build and other commands launched through the same loader do not receive it.

### Fixed

- Switched OpenCode's xAI provider to that API key after removing stale xAI OAuth credentials, with local backups.

Why: OpenCode's stale xAI OAuth login fails with invalid_grant, while Grok CLI and Grok Build must keep using SuperGrok OAuth.

## 2027-01-01 — Replace retired OpenCode Go models in Goose and Grok CLI

### Changed

- Goose provider oc_go and Grok CLI: replaced glm-5.2 and kimi-k2.7-code with glm-5.3 and kimi-k3.1-pro. Updated the Goose context limits to those reported by OpenCode Go.
- Renamed the Grok CLI aliases to oc-go-glm-5-3 and oc-go-kimi-k3-1-pro.
- Documented the replacement in docs/secrets-pass.md. The x-opencode-session header settings are unchanged.

**Why:** OpenCode Go no longer offers glm-5.2 or kimi-k2.7-code. A one-shot call through each app succeeded for both replacement models.

## 2027-01-01 — Load OpenAI and Mistral from Proton Pass per process

### Changed

- The per-process loader unsets OPENAI_API_KEY and MISTRAL_API_KEY and loads both from Proton Pass references.
- Zed, Codex and Mistral launchers prefer Proton Pass over an inherited environment value.
- Documented the xAI API key stored in Proton Pass for per-process use. It is not injected into the Grok wrapper.

### Fixed

- OpenCode ACP, started through the loader, receives the current OpenAI and Mistral keys even when the parent process still has revoked values.
- Documented the live OpenCode config change that replaces the removed OpenCode Go models glm-5.2 and kimi-k2.7-code with glm-5.3 and kimi-k3.1-pro.
- Documented live Zed and Obsidian Agent Client changes, including the Grok Build ACP agent.

**Why:** Axel asked to fix the model and key setup for OpenCode, Zed and Obsidian, including Grok.

## 2027-01-01 — Terminate restored SSH keys with a newline

### Fixed

- scripts/bootstrap-secrets-from-pass.sh now writes restored SSH private keys (still mode 600) and public keys with exactly one trailing newline.
- Fixed restoring keys from Proton Pass items that contain no public key, so the script generates the public key from the private key.
- Updated docs/secrets-pass.md with the re-run guidance for previously restored keys.

**Why:** Command substitution stripped the final newline, causing OpenSSH to reject restored private keys as invalid.

## 2026-12-31 — Document Goose CLI upgrade to 1.63.0

### Changed

- Documented Goose CLI 1.63.0, upgraded from 1.45.0, and Goose Desktop 1.63.0.
- Documented that Goose 1.63.0 sends x-opencode-session for oc_go and oc_go_qwen through session_id_header_override.
- dot_config/goose/custom_providers/oc_go.json and oc_go_qwen.json: removed the static x-opencode-session fallback and kept session_id_header_override, after one-shot tests of both providers succeeded without the static header.
- Moved the entry for PR #32 (Send OpenCode Go session header from Goose) above the entries for PR #31 to restore newest-first order.

**Why:** Keep the documentation consistent with the installed Goose versions and the verified session header behavior.

## 2026-12-31 — Anthropic and OpenCode keys read from Proton Pass

### Security

- ANTHROPIC_API_KEY now comes from a dedicated field in Proton Pass instead of falling back to Keychain.
- OPENCODE_API_KEY and OPENCODE_ZEN_API_KEY are mapped to an existing Proton Pass field for the Goose wrapper. The previous Goose copies remain until a separate deletion is approved.
- Updated docs/runbooks/launchd-api-keys.md.

**Why:** Axel approved fixing the remaining items from the review on 2026-12-31 at 20:32.

## 2026-12-31 — Read-only command allowlist for Grok CLI

### Added

- [`dot_grok/config.toml.tmpl`](dot_grok/config.toml.tmpl): `[permission] allow` list of read-only commands (file listing and reading, search, git and gh reads) so read-only inspection never prompts in ask or auto mode. Deny rules and the global hook still win.
- [`docs/grok-permissions.md`](docs/grok-permissions.md): how deny, allow and the protected-path hold interact, and why always-approve panes can still block.

**Why:** stack review Phase 1 item 3; Axel asked on 2026-12-31 to fix everything left from the review.

## 2026-12-31 — All MCP secrets loaded from Proton Pass

### Security

- Axel approved storing the remaining six MCP and API secret names in Proton Pass. All twelve names now load per process through `pass-cli run`.
- Renamed the former plaintext env files to `.pre-passcli-2026-12-31` (mode 600) and removed the loader's plaintext fallback. The remaining two `~/.cursor/mcp.json` literal headers now use env references.
- Extended `scripts/mcp-refs.env.example` with placeholder references.

**Why:** Keep plaintext MCP tokens out of every launch path.

## 2026-12-31 — pass-cli per-process MCP secrets

### Changed

- Added `scripts/mcp-pass-env.sh`, which loads covered MCP tokens per process from Proton Pass through `pass-cli run` and a local references file. Gap names without a Pass item are still read per process from the legacy mode-600 env files.
- Added `scripts/grok-pass-wrapper.sh`, `scripts/grok-build-with-pass.sh`, `scripts/opencode-launch-acp-with-env.sh` and `scripts/mcp-refs.env.example`.
- `dot_zshenv` no longer sources `~/.config/opencode/.env` into every shell. This builds on the branch of PR #30.
- Documented the setup in `docs/secrets-pass.md`.

**Why:** Plaintext MCP tokens were loaded into every shell. Per-process loading keeps them out of the global environment.
## 2026-12-31 — Document Goose keys moved to Proton Pass

### Changed

- Documented that COHERE_API_KEY and OPENCODE_GO_API_KEY come from Proton Pass through scripts/goose-with-pass.sh. OPENCODE_API_KEY and OPENCODE_ZEN_API_KEY remain in Goose's store, pending migration.
- Corrected outdated descriptions of scripts/sync-goose-from-opencode.sh: it imports and refreshes xAI OAuth into the separate ~/.config/goose/xai_oauth/tokens.json only when OpenCode auth.json contains that credential. Neither Goose API key store held SuperGrok OAuth tokens.
- Noted a known issue unrelated to the switch: Goose 1.45.0 gets HTTP 400 from OpenCode Go because the x-opencode-session header is missing.

**Why:** Keep the documentation consistent with the current key sources and the actual behavior of the sync script.

## 2026-12-31 — Pass-cli lookups for shell keys, retired zshrc.local writer, Goose runtime keys

### Changed

- dot_zshenv now keeps the live OpenCode block that loads the local OpenCode env file, so a later chezmoi apply does not drop it.
- dot_zshrc keeps the opt-in with-ai-key helper and the topgrade wrapper.
- scripts/pass-write-zshrc-local.sh is retired. It exits with an error and writes nothing.
- scripts/sync-goose-from-opencode.sh no longer writes API keys to Goose secrets.yaml or the goose Keychain item.
- Added scripts/goose-with-pass.sh, which injects mapped Goose provider keys from pass-cli for one process.

**Why:** The remaining key loading should use pass-cli, stay per process, and avoid writing new plaintext secrets.

## 2026-12-31 — Stop loading LLM API keys from global zsh startup

### Security

- dot_zshenv does not source the local Zed API key file. The chezmoi source already omitted that block; the live file on the primary Mac still sourced it and was edited by hand.
- Added opt-in with-ai-key in dot_zshrc. It reads Proton Pass first through pass-cli and the gitignored scripts/pass-env-map.local, and falls back to the macOS Keychain when pass-cli is missing, fails, or has no mapping. It sets the variable only for that command and does not export it into the shell.

### Changed

- docs/home-machines-apps.md and SECURITY.md describe the opt-in Keychain lookup and name variables only.

**Why:** Global startup was putting OPENAI_API_KEY, MISTRAL_API_KEY and OPENROUTER_API_KEY into every zsh and its child processes.

## 2026-12-31 — Send OpenCode Go session header from Goose

### Fixed

- dot_config/goose/custom_providers/oc_go.json and oc_go_qwen.json: added the required x-opencode-session header. Goose 1.51.0 and later send the current Goose session ID through session_id_header_override; older versions ignore that field and send the static fallback in headers.
- docs/home-machines-apps.md: documented the transitional configuration and cleanup after upgrading.

**Why:** OpenCode Go rejects requests without x-opencode-session with HTTP 400. Upgrading Goose alone fixes only its built-in opencode_go provider.

## 2026-12-31 — Related secret-file permission fixes

### Security

- Mode 600 set on three local secret files, including the local Proton Pass mapping file.
- One old env backup deleted. Four empty API key entries removed from the serif-sdb-bounce LaunchAgent plist, with a backup kept; the job stayed unloaded.
- One more env backup is still to be deleted.

**Why:** Sven's quick fixes, approved by Axel at 16:30 on 2026-12-31.

## 2026-12-31 — Launchers read LLM API keys from Proton Pass first

### Changed

- The Zed, Codex ACP and Mistral Vibe ACP launchers try Proton Pass CLI first and fall back to Keychain. `OPENAI_API_KEY`, `MISTRAL_API_KEY` and `OPENROUTER_API_KEY` come from Proton Pass. `ANTHROPIC_API_KEY` stays on Keychain because its mapped field is empty.
- Documented in docs/runbooks/launchd-api-keys.md.

**Why:** Axel made Proton Pass CLI the primary store for these keys on 2026-12-31, with Keychain as fallback.

## 2026-12-31 — LLM API keys removed from the launchd GUI environment

### Security

- Disabled LaunchAgent `com.axelquack.zed-api-keys` (plist kept, plus a backup copy) and unset `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `MISTRAL_API_KEY` and `OPENROUTER_API_KEY` in the launchd GUI environment.
- `zed-with-keys` now reads those keys from Keychain at runtime and exports them only to the Zed process it starts.
- Removed the plaintext key files used by the old launcher and the two key lines in the machine-local shell file. Keychain is the only store.
- Documented in docs/runbooks/launchd-api-keys.md, with rollback.

**Why:** GUI apps started by launchd inherited the keys. Approved by Axel on 2026-12-31.

## 2026-12-31 — Scheduled encrypted Obsidian vault backup

### Added

- scripts/obsidian-vault-backup.sh, templates/de.axelquack.obsidian-vault-backup.plist, templates/obsidian-vault-backup.json.example and docs/runbooks/obsidian-vault-backup.md: daily restic backup of the Obsidian vault to a NAS SMB share, with retention, integrity checks and a private restore test.

**Why:** Obsidian Sync does not replace a versioned backup, and Axel approved a scheduled encrypted backup on 2026-12-31.

## 2026-12-29 — Global gitleaks pre-push hook

### Added

- dot_config/git/hooks/executable_pre-push: global git pre-push hook that runs gitleaks (redacted output) on the commits being pushed and blocks the push on findings or when gitleaks is missing. It then chains to the repository's own pre-push hook, if one exists.
- dot_config/git/hooks/executable_dispatch and symlink_<hook> entries: every other hook name forwards to the repository's own hook in the git common dir, so the global core.hooksPath does not hide existing .git/hooks hooks.
- scripts/install-git-pre-push.sh: for repositories whose local core.hooksPath points at their own hooks directory (for example .githooks), installs an untracked wrapper at <hooks dir>/pre-push that calls the global hook. The wrapper is listed in .git/info/exclude. An existing untracked pre-push is kept as pre-push.repo-hook and runs after the scan. A tracked pre-push is left untouched and reported.

### Changed

- dot_gitconfig.tmpl: core.hooksPath = ~/.config/git/hooks.

**Why:** Axel approved a global pre-push gitleaks hook via chezmoi on 2026-12-29.

## 2026-12-29 — Round 2: generated Role block, global hook migration, and agent-task form

### Added

- [`.github/ISSUE_TEMPLATE/agent-task.yml`](.github/ISSUE_TEMPLATE/agent-task.yml): structured `exec:` queue issue form.

### Changed

- [`AGENTS.md`](AGENTS.md): switched `## Role` + `### Routing` to generated markers sourced from `grok-bot-stack/docs/herdr-space-map.md`.

### Removed

- `.grok/config.toml`: superseded by the verified global `PreToolUse` hook (`~/.grok/hooks/pre-tool-guard.json` -> `grok-bot-stack/hooks/pre-tool-guard.sh`).

**Why:** Axel approved Round 2 of the agent setup unification on 2026-12-29.

## 2026-12-29 — Add global Grok PreToolUse hard-limit hook

### Added

- [`dot_grok/hooks/pre-tool-guard.json`](dot_grok/hooks/pre-tool-guard.json): global Grok `PreToolUse` hook (`failClosed: true`) invoking `grok-bot-stack/hooks/pre-tool-guard.sh` across all repos.

**Why:** Axel approved replacing 52 copied per-repo `.grok/config.toml` deny blocks with one shared hook on 2026-12-29.

## 2026-12-29 — Disable Grok CLI auto-update for pinned 1.0.116

### Changed

- [`dot_grok/config.toml.tmpl`](dot_grok/config.toml.tmpl): set `[cli] auto_update = false` so Herdr panes stay pinned on Grok CLI `1.0.116` (`grok-4.7` default model and all other settings unchanged).

**Why:** Axel approved pinning one Grok CLI version across Herdr panes on 2026-12-29 (coordination with Shepherd).

## 2026-12-29 — Shared agent rulebook and permission guard

### Added

- [`.grok/config.toml`](.grok/config.toml): `[permission] deny` rules mirroring the shared hard limits (power actions, smart plugs, force-push, and reading `.env`).

### Changed

- [`AGENTS.md`](AGENTS.md): added `### Routing` under `## Role` with the network-reach split and link to [`grok-bot-stack/docs/agent-rules.md`](https://github.com/axelquack/grok-bot-stack/blob/master/docs/agent-rules.md).

**Why:** Axel approved unifying Grok Build, Grok Bot, and Herdr rules on 2026-12-29.

## 2026-11-24 - Changelog house style

### Changed

- Tightened the changelog header to the date-based Keep a Changelog 1.1.0 profile: Europe/Berlin dates, standard categories, and no Semantic Versioning.

**Why:** Axel approved this house style for the public, non-fork project repositories on 2026-11-24.

## 2026-11-18 — OpenCode CLI 2.x

### Changed

- `brewfile.home.machines` installs `anomalyco/tap/opencode-v2` (2.3.2) instead of the 1.x `opencode` formula, so the CLI matches the 2.x desktop app.
- `docs/home-machines-apps.md` and README name the new formula. They describe the swap, the rollback, the separate 2.x credential store, and the dropped per-provider model `whitelist`.

### Notes

- The existing 1.x config loads unchanged in 2.3.2. The local plugin and all enabled MCP servers loaded, and the ACP wrapper handshake works.
- The Goose sync script still reads the 1.x `auth.json`. That needs a follow-up.

Why: the desktop app was already on 2.3.2 while the CLI was on 1.19.5. The owner asked to upgrade and keep plugins working.

## 2026-11-17 — Grok template: optional Twenty CRM MCP

### Added

- `dot_grok/config.toml.tmpl` renders an optional `[mcp_servers.twenty]` block when the local chezmoi data key `grok_twenty_mcp_url` is set. The auth header uses `${MCP_TWENTY_AUTH_TOKEN}` from `~/.grok/.env`.
- `docs/secrets-pass.md` documents the new data key, the read-only Twenty API key, its Pass mapping, 90-day rotation, and why the local Cursor `mcp.json` holds remote MCP tokens directly (mode 600, not managed here).

### Notes

- Template placeholders only. No URL, host, token, or Pass ID is committed.
- Local, not versioned here: the live Grok config, `~/.grok/.env`, the local chezmoi data key, `scripts/pass-env-map.local`, and the Twenty entry in `~/.cursor/mcp.json` were set on the primary Mac.
- `grok-bot-stack/scripts/sync-cursor-mcp.sh` does not know the Twenty entry yet. Running it would drop Twenty from `~/.cursor/mcp.json`.

Why: Axel (2026-11-17, Europe/Berlin) approved Twenty's built-in MCP for Grok Build and for Cursor, LAN only, with a read-only key.

## 2026-11-15 — Drop Penpot from Cursor MCP on the primary Mac

### Changed

- `docs/primary.md` and `docs/home-machines-apps.md`: record that `~/.cursor/mcp.json` is not chezmoi-managed, and that the Penpot MCP server was removed from the live file on the primary Mac.

### Notes

- Local, not versioned here: the Penpot server entry was removed from `~/.cursor/mcp.json` on the primary Mac after a local backup. The JSON was re-validated. The file is not chezmoi-managed and is not a symlink into this repo.
- Regenerating that file with `grok-bot-stack/scripts/sync-cursor-mcp.sh` would write the Penpot entry again. Do not run it on primary until the script no longer includes Penpot.
- Already-open Cursor sessions may keep the old server list until Cursor is reloaded.

**Why:** Axel (2026-11-15, 06:42 Europe/Berlin): "Merge dotfiles-macos#18" and "Remove Penpot from ~/.cursor/mcp.json too".

## 2026-11-15 — Align Grok config template to the live file

### Changed

- `dot_grok/config.toml.tmpl`: `models.default` is now `grok-4.7` (it was `oc-go-qwen3-8-max`). `default_reasoning_effort` stays `medium`.
- README and `docs/secrets-pass.md`: the Agent Zero chezmoi data key is no longer in the Grok examples. The optional Home Assistant URL key stays.
- README: the private MCP label keys for Agent Zero, Penpot and Zapier are no longer read by the template. Search and browser label keys stay.
- `docs/stream-deck.md`: the Elgato MCP server is not in the Grok template (it was also absent from the live file). Hardware keys that launch the TUI are unchanged. Grok cannot trigger MCP Deck keys until that server is added back.
- `docs/primary.md` and `docs/home-machines-apps.md`: record the alignment. The Grok dest stays on the no-wholesale-apply list until a targeted apply is approved; a full `chezmoi apply` is still withheld because other dest files have local drift.

### Removed

- From the template: the Zapier MCP server, the Elgato MCP server, the Penpot MCP server, and the Agent Zero MCP block.

### Notes

- Local, not versioned here: the same Penpot and Agent Zero MCP entries, and the `disabled_mcp_servers` line that only named a Penpot server, were removed from the live `~/.grok/config.toml` on the primary Mac after a local backup. `chezmoi apply` was not run.
- Already-open Grok CLI sessions do not reload the config. A running TUI might rewrite the dest file.
- After this lands, a targeted `chezmoi apply ~/.grok/config.toml` should only rewrite formatting (inline tables vs expanded tables). Do not run it until the owner says so.

**Why:** Axel (2026-11-15, 06:35 Europe/Berlin): "Grok template: align to live (grok-4.7, medium, no Zapier/Zen/Cohere) and also drop Penpot and agentzero".

## 2026-11-15 — Remove OpenCode Zen and Cohere keys

### Removed

- `dot_grok/config.toml.tmpl`: the `opencode-zen` and `cohere` model providers and all `oc-zen-*` and `cohere-*` model entries. OpenCode Go models stay.

### Changed

- `docs/home-machines-apps.md`: note on the removed providers; Cohere North / Command marked as not wired.

### Notes

- Local, not versioned here: the OpenCode Zen and Cohere entries and key definitions were removed from the OpenCode config, both local env files, and OpenCode auth on the primary Mac. A timestamped local backup was kept outside any repository.
- Goose still has its own Zen and Cohere provider catalogs and local secrets. They were not changed here.
- No key value appears in this change. Revoking the keys at the providers is Axel's call.

**Why:** Axel decided on 2026-11-15 to remove both unused keys. No live agent used them.

## 2026-11-15 — Grok CLI default reasoning effort set to medium

### Changed

- In the chezmoi template for the Grok CLI config, `default_reasoning_effort` is now `medium` (it was `xhigh` in the template). Raise effort per task when a task needs more depth.
- The live config on the primary Mac was updated by hand to `medium` as well, after a local backup. A full `chezmoi apply` was **not** run: that file remains on the 2026-11-14 drift list, and applying it would overwrite other local settings.

### Notes

- Already-open Grok CLI sessions read this setting at startup, so they keep their current effort until they are restarted. No session was restarted from this change.

**Why:** Axel (2026-11-15, 05:39 Europe/Berlin): "4: yes, medium default".


## 2026-11-14 — Grok Bot from the Homebrew cask

### Changed

- `brewfile.home.machines` installs `cask "grok-bot"` for both Macs.
- README, `docs/home-machines-apps.md`, and the Ansible brew step no longer list Grok Bot as a vendor-only install.

### Notes

- Cask token checked with `brew info --cask grok-bot` (version 1.1.0, app `Grok Bot.app`).
- The primary Mac already has Grok Bot 1.1.0 in `/Applications`. Homebrew does not own it. The next `brew bundle` needs `brew install --cask --adopt grok-bot` when the app matches the cask, or `--force` when it does not. Neither was run from this change.

**Why:** Axel decided on 2026-11-14 to switch Grok Bot to the Homebrew cask.

## 2026-11-14 — Documentation rule

### Changed

- AGENTS.md: the Documentation, commit & push section now says changes are documented in this repo's own files (not memory notes or chat), staged by explicit path, and that force-pushes need Axel.

**Why:** standing rule from Axel (2026-11-14) for every Grok Bot and Herdr agent.

## 2026-11-14 — Primary Mac: no full `chezmoi update` after the `just` fallback merge

### Notes

- The `just` global fallback (PR #11) is merged. On the primary Mac only the `~/.config/just/` targets were applied, and the wrapper hook lines were patched by hand into the live `.zshrc` and `.zshenv`.
- A full `chezmoi update` / `chezmoi apply` was deliberately **not** run: four targets have local drift that is not in the source yet and would be overwritten: `.zshrc`, `.zshenv`, the AeroSpace config (`aerospace.toml`) and the Grok CLI config (`.grok/config.toml`).
- Next: the owner decides per file whether to fold the local change into the source (`chezmoi add` / `chezmoi merge`) or to take the repo version. Until then, apply only specific targets (`chezmoi apply <path>`), never the whole tree. Check with `chezmoi status` and `chezmoi diff <path>` first.

### Why

A full apply would have silently replaced unreviewed local edits; the targeted apply plus the manual hook gives the fix without touching them.

## 2026-11-14 — `just <domain>` works from any directory, in every zsh

### Changed

- The zsh `just` wrapper no longer lives only as an inline function in `.zshrc`. It is `~/.config/just/just-wrapper.zsh`, sourced from `.zshrc` (interactive) and `.zshenv` (every zsh, including `zsh -c`).
- Recipe detection moved to `~/.config/just/just-global-fallback.sh`. It finds the first recipe after just flags (so `just --dry-run <recipe>` and `just --show <recipe>` fall back too). Project recipes still always win. `just --list` still targets the local justfile.
- `scripts/lint.sh` also shellchecks `dot_config/just/*.sh`.

### Notes

- Applied on the primary Mac: only the new and updated files under `~/.config/just/` via `chezmoi apply` on those paths. `.zshrc` and `.zshenv` have unrelated local drift, so the wrapper hook was added to the source and the live files by hand and those two targets were not applied.

### Why

The previous wrapper was only loaded in interactive zsh and only looked at `$1`, so `just <domain>` failed inside a repo with its own justfile when the shell was non-interactive, and `just --dry-run <domain>` never fell back.

## 2026-11-13 — Global justfile: `just <domain>` opens a Himalaya mailbox

### Added

- `dot_config/just/justfile` (global justfile, `just -g`): `default`, `mail`, and an optional import of the local, generated `mail.just`.
- `dot_config/just/executable_himalaya-open.sh`: opens one Himalaya account (TUI with no args, otherwise `himalaya <args> -a <account>`).
- `scripts/just-mail-gen.py`: writes `~/.config/just/mail.just` (mode 600, never committed) from the local Himalaya config, one recipe per account plus one per domain, plus optional aliases from the local `~/.config/just/mail-aliases` (example: `scripts/just-mail-aliases.example`).
- `dot_zshrc`: zsh `just` wrapper that falls back to the global justfile only when the local justfile has no such recipe.
- `docs/himalaya.md`: section on the recipes and the shadowing tradeoff.

### Notes

- Applied on the primary Mac: only `~/.config/just/` via `chezmoi apply` on those paths. `~/.zshrc` has unrelated local drift, so the wrapper was added to the source and the target by hand (same text) and `.zshrc` was not applied.
- One more hosted mail domain was added to the local, gitignored Himalaya account map and config.

**Why:** Axel asked on 2026-11-13 for `just <domain>` recipes that start Himalaya on that domain's mailbox from any directory.

## 2026-11-13 — Tighten permissions on the local chezmoi config

### Changed

- README Step 4d now runs `chmod 600` on `~/.config/chezmoi/chezmoi.toml` after creating it. Step 4e, `docs/secondary.md`, and `docs/secrets-pass.md` say the same file must stay mode 600, because it holds vault IDs and private data keys.

### Notes

- On the primary Mac, the local `chezmoi.toml` is now mode 600. The leftover local backup of that file from the Developer-directory move was deleted. Neither the file nor the backup is tracked. Local dotfile drift was left as it is.

**Why:** Approved by Axel on 2026-11-13: "Yes, chmod 600 chezmoi.toml and delete the old backup."

## 2026-11-13 — Chezmoi follow-up after the host-name passes

### Changed

- `.chezmoiignore` skips the repo-standard files (`LICENSE`, `BUGFIXES.md`, `ROADMAP.md`, `TODO.md`, `HANDOFF.md`, `CHANGELOG.private.md`, `justfile`, `just/`). Before this, `chezmoi apply` would have copied them into the home directory.
- README Step 4e lists the local private data keys (`ssh_private_hosts` and the twelve `private_*` keys) by name. `docs/secondary.md` says the secondary Mac needs the same keys before any `chezmoi apply`.

### Removed

- On the primary Mac, the unused local chezmoi data key `vm_flatcar_ip` (no template reads it since the private overlay change) and the temporary local backup of the old `chezmoi.toml`. Neither was ever tracked.

### Notes

- On the primary Mac, `chezmoi diff` was the same before and after merging the two host-name passes, so the templates render with the local keys. The remaining diff is local drift in the AeroSpace, Grok, and zsh files that predates these changes. Nothing was applied; that is left for Axel.
- The secondary Mac was skipped because its macOS is not in use.

**Why:** Follow-up to the host-name passes, approved by Axel on 2026-11-13 (dotfiles-macos#4).

## 2026-11-13 — Remaining host names moved out of tracked files

### Changed

- The Mac notes are `docs/primary.md` and `docs/secondary.md`. The secondary bundle is `brewfile.secondary.extra`; the Ansible variable is `brewfile_secondary_extra`.
- Per-Mac Ansible vars moved from `host_vars/<alias>.yml` to `group_vars/primary.yml` and `group_vars/secondary.yml`. The real aliases stay in the gitignored `inventory.local.ini`, in the `primary` and `secondary` groups. `ansible-inventory --list` gives the same groups and host vars as before; only the renamed bundle variable differs.
- Docs, comments, `machine.md.example`, `.chezmoiignore`, the archived update log, and the scripts say "primary" and "secondary" (or `machine-<host>.md`) instead of real host names. The local model host is called the GPU host.
- Host labels in the Grok, AeroSpace, and Stream Deck templates come from local chezmoi data keys named `private_*`. Without them, generic labels are rendered. The Stream Deck action is now a template (`executable_ansible-brew.command.tmpl`) for that reason.
- On the primary Mac, every rendered file is byte-for-byte unchanged (`chezmoi archive` compared before and after; `chezmoi diff` output unchanged). Nothing was applied.

### Security

- Older commits still contain the previous names. History was not rewritten.

**Why:** This repository is public. Approved by Axel on 2026-11-13 as a second pass after the private overlay change.

## 2026-11-13 — Host names moved into the private overlays

### Changed

- `private_dot_ssh/config.tmpl` no longer names a host. The extra VM host block is rendered verbatim from the local chezmoi data key `ssh_private_hosts` in the untracked `chezmoi.toml`. The rendered `~/.ssh/config` on the primary Mac is byte-for-byte unchanged (checked with `chezmoi cat`).
- `ansible/ansible.cfg` reads the gitignored `ansible/inventory.local.ini`. The tracked `ansible/inventory.ini` is now a template with placeholder aliases. `ansible-inventory --list` resolves the same hosts and groups as before.
- `ansible/README.md` uses the group names `primary` and `secondary` in its commands and explains the private inventory.
- `docs/ssh-hosts.md` and `machine-ssh-hosts.md.example` use generic placeholders (`host1`, `node1.<site>.local`, `id_ed25519_<label>`) instead of real host names. `docs/ssh-hosts.md` documents the `ssh_private_hosts` key.

### Security

- `.gitignore` covers `inventory.local.ini`.
- Older commits still contain the previous host names. History was not rewritten.

**Why:** This repository is public. Real host names and the private inventory belong in the gitignored overlays, not in tracked files. Approved by Axel on 2026-11-13.

## 2026-11-13 — Work tracking rule

### Changed

- AGENTS.md has a Work tracking section: open work goes on the owner's GitHub Project board, not into new TODO.md items.

**Why:** one board for all open work (Axel, 2026-11-13).

## 2026-11-13 — Pin GitHub Actions and add Dependabot

### Added

- `.github/dependabot.yml` for the `github-actions` ecosystem on a weekly schedule, so action SHA pins can be updated through Dependabot pull requests.

### Changed

- The gitleaks workflow pins `actions/checkout` to commit `d23441a48e516b6c34aea4fa41551a30e30af803` (v6.1.0) and `gitleaks/gitleaks-action` to commit `e0c47f4f8be36e29cdc102c57e68cb5cbf0e8d1e` (v3.0.0). Both SHAs were taken from the upstream tags. Top-level `permissions` stay `contents: read` and `pull-requests: write`.

### Security

- Workflows no longer follow floating action tags. Dependabot opens weekly pull requests when those pins need a bump.

**Why:** Pinning actions to a commit SHA, and keeping those pins current, reduces the risk of a tagged action changing under this public workflow.

## 2026-11-13 — Terraform from the HashiCorp tap

### Added

- `brewfile.home.machines` taps `hashicorp/tap` and installs `hashicorp/tap/terraform` for both Macs.
- A note in `docs/home-machines-apps.md`, the README brewfile row, and the Ansible brew step.

**Why:** homebrew-core no longer ships current Terraform after the Business Source License change. The official HashiCorp tap does. The inwx repository's `just validate` needs that binary. The primary Mac already has Terraform v1.17.2 from this tap.

## 2026-11-12 — Public repo standard

### Added

- The repo-standard file set: `AGENTS.md` skeleton, `CLAUDE.md` symlink, this changelog, `ROADMAP.md`, `TODO.md`, `BUGFIXES.md`, `SECURITY.md`, `justfile`, `just/dotfiles.just`, `.githooks/pre-commit`, `scripts/check-secrets.sh`, `scripts/lint.sh`, `scripts/docs-index.sh`, `scripts/repo-audit.sh`, `.gitleaks.toml`, `.github/workflows/gitleaks.yml`, `.env.example` (names only), and `docs/README.md`.
- Public gitignore rules so `HANDOFF.md` and `CHANGELOG.private.md` stay untracked.

### Changed

- `LICENSE` is PolyForm Noncommercial 1.0.0. Versions published before this commit remain available under Apache-2.0. The previous Apache text was `LICENSE.md`.
- `README.md` follows the repo-standard status block and no longer repeats machine names.
- `AGENTS.md` follows the skeleton. The Herdr agent line is Ines (Dotfiles) · macOS dotfiles and setup.
- `CLAUDE.md` is a committed symlink to `AGENTS.md`. It is no longer a gitignored local stub.
- The dated update log moved from `docs/UPDATES.md` to `docs/archive/UPDATES.md`.
- This changelog starts here. Older private notes stay in gitignored `CHANGELOG.private.md` and are not copied into this file.

### Security

- `pre-commit` runs `scripts/check-secrets.sh --staged` after `just setup`.
- GitHub Actions runs gitleaks on push and pull_request.
- Branch protection on master (set by Shepherd on GitHub): pull request required (0 approvals, administrators included), force-push and deletion blocked. From now on changes reach the default branch through a pull request.

**Why:** This public repository needs one license, a secret check, and a file map before further edits. A private changelog must not be published.
