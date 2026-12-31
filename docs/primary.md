# primary — primary host notes

**Role:** daily-driver Mac · Apple Silicon · Homebrew `/opt/homebrew`  
**Audience:** public (no accounts, vault IDs, or absolute home paths)  
**Last updated:** 2026-11-15  

## Doc map (avoid duplication)

| Topic | Canonical doc |
|-------|----------------|
| App / brew / MAS parity with secondary | [home-machines-apps.md](./home-machines-apps.md) |
| Secondary host quirks | [secondary.md](./secondary.md) |
| AeroSpace shortcuts & workspaces | [aerospace/](./aerospace/) |
| Idempotent apply (brew, chezmoi, himalaya, …) | [../ansible/README.md](../ansible/README.md) |
| Himalaya + Mail.app extra IMAP | [himalaya.md](./himalaya.md) |
| Shared package list | [../brewfile.home.machines](../brewfile.home.machines) |
| **Private** reinstall brief (models, serial, IPs) | `machine-<host>.md` (gitignored) — start from [../machine.md.example](../machine.md.example) |

This file only covers **primary-specific** behaviour and pointers. Do not copy inventory tables here.
Do **not** put API keys, model defaults, or serial numbers in this public file — use local `machine-<host>.md`.

---

## Chezmoi drift (2026-11-14, still current on 2026-11-15)

Four targets on primary differ locally from the source and are **not** applied wholesale: `~/.zshrc`, `~/.zshenv`, `~/.config/aerospace/aerospace.toml`, `~/.grok/config.toml`. After the `just` fallback merge (PR #11) only `~/.config/just/` was applied; the wrapper hook lines were added to the live `.zshrc` / `.zshenv` by hand (they match the source). Do **not** run a full `chezmoi update` or `chezmoi apply` on primary until each drifted file is reconciled:

1. `chezmoi status` and `chezmoi diff <target>` to see the local change.
2. Owner decides: keep local (`chezmoi add <target>` or `chezmoi merge <target>`, then PR) or take the repo version (`chezmoi apply <target>`).
3. Apply only named targets until the list above is empty. Changes land in [../CHANGELOG.md](../CHANGELOG.md).

On 2026-11-15 the Grok template was aligned to the live file: default model `grok-4.7`, effort `medium`, and no Zapier, OpenCode Zen, Cohere, Penpot, Agent Zero or Elgato MCP entries (see [../CHANGELOG.md](../CHANGELOG.md)). The dest stays on this list until a targeted apply is approved; that apply should only rewrite formatting (inline vs expanded tables). Do **not** `chezmoi apply` it, and do **not** run a full apply, until the owner says so. `.zshrc`, `.zshenv` and `aerospace.toml` still have other local drift.

## Policies unique to primary

| Item | Policy |
|------|--------|
| **Syncthing** | **Never** on primary. Secondary only — [secondary.md](./secondary.md) + [../brewfile.secondary.extra](../brewfile.secondary.extra) |
| **Docker** | **OrbStack only** (no Colima) — details in [home-machines-apps.md §3](./home-machines-apps.md) |
| **Secrets** | **Proton Pass** SoT; materialize with `scripts/bootstrap-secrets-from-pass.sh` — see [secrets-pass.md](./secrets-pass.md). Local: `chezmoi.toml` IDs + generated cache files only |
| **NAS SMB** | Mount by reserved IPv4, not `*.local` — [smb-unifi-nas.md](./smb-unifi-nas.md). IPs in gitignored `scripts/smb-hosts.local` |

---

## Shell / chezmoi (primary)

- Prefer managed `dot_zshrc` with an **idempotent** `$HOME/.opencode/bin` PATH check (installers sometimes append a hard-coded absolute path).
- Machine secrets and API keys: do not write them into **`~/.zshrc.local`**. `scripts/pass-write-zshrc-local.sh` is retired. Use the opt-in `with-ai-key` function, which reads Pass through `pass-cli` first.
- Before `topgrade` or `chezmoi apply` that needs Pass templates:

```bash
pass-cli login   # GUI Terminal (Keychain)
ssh-add --apple-use-keychain ~/.ssh/id_ed25519_github
# or let topgrade's precheck load it:
#   ./scripts/topgrade-precheck.sh
```

- **pass-cli session mode:** pass-cli 2.5.0 errors when `~/Library/Application Support/proton-pass-cli/.session` is not mode `700` ("Session directory is accessible by group or others"). The topgrade precheck then says pass-cli is not logged in. On 2026-10-20 the directory was `755` (umask `022`). `chmod 700` that directory and `600` the secret files inside it (`pass-cli.db`, `passphrases.enc`, `session.json`). The precheck does not chmod this itself. Login still needs a GUI Terminal.
- **topgrade skips `hermes_agent` and `colima`.** Docker is OrbStack. `~/Developer/bin/hermes` execs into the hermes-stack container, so `hermes update` exits 1 (not a git checkout). Upgrade that image in `~/Developer/Projects/hermes-stack` with `just hermes-upgrade`. Model and auth notes stay in gitignored `machine-<host>.md` and in the hermes-stack repo.
- **Cursor extensions `[DEP0169]`:** topgrade's Cursor extensions step (`cursor --update-extensions`) prints a Node `url.parse()` deprecation, then `No extension to update`. The step succeeded. Seen on primary 2026-10-20 at 08:55:56. Same warning in current Cursor and VS Code CLIs. Do not treat it as a failed update.

- PAT / `pass://` share-id mismatch (HTTP 422): use [../scripts/pass-cli-chezmoi.sh](../scripts/pass-cli-chezmoi.sh) as chezmoi `[protonPass] command`. Full policy table: [home-machines-apps.md §15](./home-machines-apps.md) (high level) — **no vault IDs in git**.

---

## Desktop / WM notes (primary)

- **AeroSpace:** live file `~/.config/aerospace/aerospace.toml` (from `dot_config/aerospace/aerospace.toml.tmpl`). Cheatsheet: [aerospace/SHORTCUTS.md](./aerospace/SHORTCUTS.md).
- **Stream Deck:** cask + `~/.config/streamdeck/bin` via chezmoi; write live profiles with `./scripts/streamdeck-apply.sh` on the Mac the deck is plugged into — [stream-deck.md](./stream-deck.md).
- **Bartender 6:** shared cask `bartender`; register the license on this Mac (not git) — [bartender.md](./bartender.md).
- **Terminal:** Tokyo Night is the default and startup profile (storm `#24283b`, same background as Grok Build). Tabs in one window = one tile; new windows get separate tiles. Herdr uses that same storm panel (`tokyo-night`, auto-switch off). The live Terminal and Herdr files stay on this Mac.
- **Marked 2** (optional): good for Markdown print; float in AeroSpace.
- **OpenCode desktop:** avoid ghost project paths that no longer exist; open a real folder under `~/Developer/Projects` (prefer local disk, not iCloud Desktop & Documents).
- **Grok Build TUI:** `~/.grok/config.toml` is chezmoi-managed (`dot_grok/config.toml.tmpl`). OAuth via `grok login`; MCP tokens in unmanaged `~/.grok/.env`. Do not export `XAI_API_KEY` into interactive shells.
- **Grok Bot + Cursor (iPhone):** Grok Bot desktop **Execution on this computer** = **Always allow**; egress off. Cursor Remote Control **Connected** as **primary**; keep-awake on; **iPhone paired** with this computer. SoT: `~/Developer/Projects/grok-bot-stack/docs/grok-bot-cursor.md` (not secondary-omarchy). Do not Disconnect that iPhone, Unregister All, dump pairing codes, or `curl | bash` vendor installers.
- **Cursor Agents local repos:** each child of `~/Developer/Projects` is its own **Repositories** sidebar row (not one parent “Projects” folder). Click the repo, then New Chat — composer + Files follow that folder. Do not File → Open Folder on the parent. Do not grant Cursor GitHub **All**. SoT: `~/Developer/Projects/grok-bot-stack/docs/cursor-projects.md`.
- **MCP split:** Cursor on this Mac uses `~/.cursor/mcp.json`. That file is **not** chezmoi-managed and is not a symlink into this repo. Grok Bot does **not** read it — Connect apps / Plugins, cloud computer only. **Context7** (plugin `406`) and **Raindrop** (`npx mcp-remote` + secret `RAINDROP_TOKEN`) are connected there. SoT: `~/Developer/Projects/grok-bot-stack/docs/mcp.md`. Do not tunnel localhost MCP or enable Grok Bot desktop egress. On 2026-11-15 the Penpot MCP server was removed from the live file after a local backup (see [../CHANGELOG.md](../CHANGELOG.md)). Do not add it back. The file can be regenerated by `grok-bot-stack/scripts/sync-cursor-mcp.sh`; do not run that script on primary until it no longer writes a Penpot server, or it will restore the entry.
- **Goose Desktop:** default is SuperGrok **`xai_oauth`**. If the app shows *Configuration Error* / “configure an API provider”, re-import from OpenCode (`./scripts/sync-goose-from-opencode.sh`) then relaunch Goose — see [home-machines-apps.md §12b](./home-machines-apps.md).
- Obsidian Agent Client / cloud models usually **do not** need the OpenCode GUI running. If the panel says **ACP connection closed** after the agent process has died, the primary vault copy of plugin **0.13.0** `main.js` is patched so the next send starts a new process. **Restart agent** clears the chat. A plugin update overwrites that patch. Backup: `main.js.bak-pre-acp-reconnect-20261102`. The vault is not a git repo. Details: [home-machines-apps.md §13](./home-machines-apps.md).

---

## Apply / health (primary)

```bash
# Preferred
cd "$(git -C ~/Developer/Projects/dotfiles-macos rev-parse --show-toplevel 2>/dev/null || chezmoi source-path)/ansible"
ansible-playbook setup-macos.yml --limit primary --tags brew,chezmoi

# Checks
aerospace --version
command -v opencode && opencode --version
command -v himalaya && himalaya --version
command -v himalaya-tui && himalaya-tui --version
# syncthing must NOT be installed:
brew list --formula syncthing 2>/dev/null && echo "UNEXPECTED on primary" || echo "syncthing absent (ok)"
```

---

## See also

- [secondary.md](./secondary.md) — secondary host
- [home-machines-apps.md](./home-machines-apps.md) — shared inventory & drift  
- [../README.md](../README.md) — setup from scratch  
