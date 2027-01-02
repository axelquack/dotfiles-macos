# My macOS Dotfiles

Personal dotfiles and setup scripts for macOS, available at [github.com/axelquack/dotfiles-macos](https://github.com/axelquack/dotfiles-macos). Covers Zsh, Starship, AeroSpace, development tools, and system preferences — aimed at a productive, reproducible command-line environment.

## Status

2026-11-12, Europe/Berlin: public repository on the repo standard. The license is PolyForm Noncommercial 1.0.0. Versions published before this commit remain available under Apache-2.0.

## Start here

1. `AGENTS.md` (`CLAUDE.md` is a symlink to it)
2. This file
3. `BUGFIXES.md` and `SECURITY.md`
4. `HANDOFF.md`, the last three entries in `CHANGELOG.md`, and `git log -5`. `HANDOFF.md` is gitignored in this public repository.
5. The current ticket, or else `TODO.md` and `ROADMAP.md`
6. `docs/README.md`

`just` lists the recipes. `just setup` points this clone at `.githooks`. The recipe in `just/dotfiles.just` is preview only. Do not apply dotfiles from it.

## Overview

| Tool | Purpose | Config |
|------|---------|--------|
| Zsh | Shell | `dot_zshrc`, `dot_zshenv` |
| [Starship](https://starship.rs) | Prompt | `dot_config/starship.toml` |
| [AeroSpace](https://github.com/nikitabobko/AeroSpace) | Tiling window manager | `dot_config/aerospace/aerospace.toml.tmpl` · [shortcuts](docs/aerospace/SHORTCUTS.md) · [workspaces](docs/aerospace/WORKSPACES.md) |
| [Stream Deck](https://www.elgato.com/stream-deck) | 15-key MK.2 + MCP Deck | `elgato-stream-deck` cask · `dot_config/streamdeck/bin/` · [docs/stream-deck.md](docs/stream-deck.md) |
| [Ansible](https://docs.ansible.com/) | Idempotent host setup | [`ansible/`](ansible/) (primary is local, secondary is SSH) |
| [Atuin](https://github.com/atuinsh/atuin) | Shell history | `dot_zshrc` |
| [Homebrew](https://brew.sh) | Package manager | `brewfile.home.machines` |
| [Topgrade](https://github.com/topgrade-rs/topgrade) | Update everything | `dot_config/topgrade.toml` |
| [chezmoi](https://chezmoi.io) | Dotfile manager | `chezmoi apply` |
| [pyenv](https://github.com/pyenv/pyenv) + [uv](https://github.com/astral-sh/uv) | Python version management | `dot_zshrc` |
| [rbenv](https://github.com/rbenv/rbenv) + [ruby-build](https://github.com/rbenv/ruby-build) | Ruby version management | `dot_zshrc` |
| [fnm](https://github.com/Schniz/fnm) | Node.js version management | `dot_zshrc` |
| [rustup](https://rustup.rs) | Rust toolchain management | `dot_zshrc`, `dot_zshenv` |
| [OrbStack](https://orbstack.dev) | Docker / VM runtime | — |
| [pass-cli](https://protonpass.github.io/pass-cli/) | Proton Pass CLI — **secret vault** (SSH keys, host config, API keys) | [`docs/secrets-pass.md`](docs/secrets-pass.md) · local `chezmoi.toml` IDs only |
| [Himalaya](https://github.com/pimalaya/himalaya) | CLI + TUI email (IMAP/SMTP) | [`docs/himalaya.md`](docs/himalaya.md) · config generated locally from Pass titles · `just <domain>` opens a mailbox from any directory |
| [Deno](https://deno.com) | JavaScript / TypeScript runtime | brew formula |
| [OpenCode](https://opencode.ai) | AI coding agent (CLI + desktop) | brew `anomalyco/tap/opencode-v2` + `opencode-desktop`; secrets **local only** |
| Grok Build TUI | xAI coding agent (`~/.grok/bin/grok`) | `dot_grok/config.toml.tmpl`; OAuth via `grok login`; tokens local |

*(Neovim/Vim config is managed in a separate repository.)*

### AI & agent apps (via Homebrew)

Installed by `brewfile.home.machines`. This repo does **not** manage their API keys or auth files.

| Package | Purpose | Config in this repo |
|---------|---------|---------------------|
| `anomalyco/tap/opencode-v2` + `opencode-desktop` | OpenCode 2.x CLI + GUI | PATH helpers in `dot_zshrc` only |
| `claude` + `claude-code` | Anthropic desktop + CLI | — (app-managed) |
| `block-goose` | Goose agentic assistant | custom provider JSON (no keys) in `dot_config/goose/custom_providers/`; SuperGrok OAuth optionally imported locally via `scripts/sync-goose-from-opencode.sh` |
| `aionui` | GUI for CLI AI agents | — (app-managed) |
| `block-buzz` | Buzz AI workspace | — (app-managed) |
| `antigravity-cli` (`agy`) | Google Antigravity CLI — replaces Gemini CLI for consumer accounts | — (app-managed login) |
| `zed` | AI-native editor | — (do not commit settings with keys) |
| `cursor` | AI-native IDE | brew cask; AeroSpace workspace `code` |
| `grok-bot` | Grok Bot desktop app | brew cask; AeroSpace workspace `code`. A vendor copy already in `/Applications` must be adopted or installed with `--force` before `brew bundle`. See [home-machines-apps](docs/home-machines-apps.md) |
| `devpod` | Dev environments as code | — |
| npm ACP agents | Obsidian Agent Client bridges | pinned versions in `scripts/install-npm-*.sh` |
| Grok Build TUI (`~/.grok/bin/grok`) | xAI Grok coding agent | `dot_grok/config.toml.tmpl` (policy only; `grok login` OAuth + `~/.grok/.env` tokens stay local) |

**This repository is public.** Agents: start with [`AGENTS.md`](AGENTS.md) · [`SECURITY.md`](SECURITY.md).  
**Secrets policy:** Proton Pass is SoT (`pass-cli`). Chezmoi + [`scripts/bootstrap-secrets-from-pass.sh`](scripts/bootstrap-secrets-from-pass.sh) materialize keys onto disk. Host inventories and Pass title maps live in **gitignored** `scripts/pass-*-map.local` (see examples). Never commit private keys, vault IDs, or `~/.zshrc.local`. Guide: [docs/secrets-pass.md](docs/secrets-pass.md). Pre-push: `./scripts/check-secrets.sh`.

---

## Fresh Machine Setup

### Step 1 — Install Homebrew

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Add Homebrew to your PATH for the current session (detects architecture automatically):

```bash
eval "$($([ "$(uname -m)" = "arm64" ] && echo /opt/homebrew || echo /usr/local)/bin/brew shellenv)"
```

### Step 2 — Install chezmoi and clone dotfiles

Preferred: clone under **local disk** (not iCloud Documents), then point chezmoi at it:

```bash
brew install chezmoi
mkdir -p ~/Developer/Projects
git clone git@github.com:axelquack/dotfiles-macos.git ~/Developer/Projects/dotfiles-macos
# or: gh repo clone axelquack/dotfiles-macos ~/Developer/Projects/dotfiles-macos
```

Alternatively, chezmoi can own the clone:

```bash
chezmoi init axelquack/dotfiles-macos
# default source: ~/.local/share/chezmoi — fine, or set sourceDir in Step 4 to Developer/Projects/…
```

No SSH keys required to **read** the public repo over HTTPS.
### Step 3 — Install all packages

Sign into the Mac App Store first — required for MAS apps.

**Option A — Ansible (preferred, same pattern as the other private machine repos):**

```bash
brew install ansible
cd /path/to/dotfiles-macos/ansible
ansible-playbook setup-macos.yml --limit <primary-alias> --tags brew
# secondary: also installs the extra brewfile (Syncthing)
# ansible-playbook setup-macos.yml --limit <secondary-alias> --tags brew
```

**Option B — manual brew bundle:**

```bash
brew bundle --file=~/.local/share/chezmoi/brewfile.home.machines
# secondary Mac only: the extra brewfile in the repo root
```

This also installs `pass-cli` (Proton Pass CLI), needed in the next step.

### Step 4 — Configure Proton Pass for chezmoi

Git identity (name, email) is fetched from Proton Pass at apply time. This file is **never committed** — it stays on your machine only.

**4a — Log in to Proton Pass:**
```bash
pass-cli login
```

**4b — Create a "Git Identity" login item in your Personal vault** with:
- Username: your full name
- Email: your git email

**4c — Get the vault and item IDs:**
```bash
pass-cli vault list          # copy your Personal vault ID
pass-cli item list Personal  # find your Git Identity item ID
```

**4d — Create the local chezmoi config:**
```bash
mkdir -p ~/.config/chezmoi
cat > ~/.config/chezmoi/chezmoi.toml << 'EOF'
# Prefer Developer clone (local disk). Or: ~/.local/share/chezmoi after `chezmoi init`
sourceDir = "~/Developer/Projects/dotfiles-macos"

[protonPass]
    command = "pass-cli"

[data]
    proton_vault_id         = "YOUR_VAULT_ID"
    proton_git_item_id      = "YOUR_ITEM_ID"
    proton_ssh_host_item_id = "YOUR_SSH_HOST_ITEM_ID"
    # Optional Grok TUI LAN MCP URL (omit on hosts without Home Assistant)
    grok_homeassistant_mcp_url = "http://HOMEASSISTANT_HOST/api/mcp"
EOF
```

Then lock the file down. It holds vault IDs and, if you use Step 4e, private data keys:

```bash
chmod 600 ~/.config/chezmoi/chezmoi.toml
```

**4e — Private label and host keys (optional, local only):** the templates read these extra `[data]` keys from the same untracked `chezmoi.toml`. Without them, generic labels are rendered and no private SSH host block is added. Keep the values out of git. This file must stay mode 600.

- `ssh_private_hosts`: extra `~/.ssh/config` host blocks, rendered verbatim (see [docs/ssh-hosts.md](docs/ssh-hosts.md)).
- `private_aerospace_comment_title`, `private_aerospace_comment_comms`: AeroSpace header comments.
- `private_grok_search_name`, `private_grok_search_description`, `private_grok_browser_name`, `private_grok_browser_description`: Grok MCP server names and descriptions for the local search and browser servers.
- `private_sd_ansible_comment`: Stream Deck Ansible action header.

Every Mac that runs `chezmoi apply` needs the same keys as the primary, or its rendered files differ. Check with `chezmoi diff` first.

Get `proton_ssh_host_item_id` by looking up the **"SSH Host Config"** note in your Personal vault:
```bash
pass-cli item list Personal | grep "SSH Host Config"
```

That note should use **dual aliases** (`host` + `host.local`) and a reserved LAN **`HostName` IP** for every fleet machine — see [docs/ssh-hosts.md](docs/ssh-hosts.md).
### Step 5 — Secrets from Pass + apply dotfiles

```bash
# Private maps (not committed — copy examples and edit):
cp scripts/pass-ssh-key-map.example scripts/pass-ssh-key-map.local
cp scripts/pass-env-map.example scripts/pass-env-map.local

# Import local-only SSH keys into Pass once (primary machine):
# ./scripts/pass-import-ssh-keys.sh

# Materialize SSH keys from Pass + chezmoi apply
./scripts/bootstrap-secrets-from-pass.sh --agent-load --with-zshrc-local

# Ansible for packages/templates only:
# cd ansible && ansible-playbook setup-macos.yml --limit <primary-alias> --tags chezmoi
```

Details: [docs/secrets-pass.md](docs/secrets-pass.md). **Do not** commit `pass-*-map.local`.

### Step 6 — Apply macOS system settings

```bash
# manual
sudo ./macOS.sh

# or Ansible
cd ansible && ansible-playbook setup-macos.yml --limit <primary-alias> --tags macos_defaults --ask-become-pass
```

Some changes (e.g. Dock, Finder) take effect after logout/restart.

### Step 7 — Install npm tools

```bash
./scripts/install-npm-acp-agents.sh
./scripts/install-npm-cli-tools.sh

# or: ansible-playbook setup-macos.yml --limit <primary-alias> --tags npm
```

### Step 8 — Restart terminal

Open a new terminal window for all PATH changes and tool initializations to take effect.

---

## Existing Machine

### Sync dotfiles after pulling changes

```bash
chezmoi diff        # Preview what would change
chezmoi apply       # Apply source → home directory
```

### Update packages after brewfile changes

```bash
brew bundle --file=$(chezmoi source-path)/brewfile.home.machines
```

### Re-apply macOS settings after changes

```bash
$(chezmoi source-path)/macOS.sh
```

### Day-to-day chezmoi commands

| Task | Command |
|------|---------|
| Preview changes | `chezmoi diff` |
| Apply source to live | `chezmoi apply` |
| Pull a live edit back to source | `chezmoi re-add ~/.zshrc` |
| Open the source directory | `chezmoi cd` |
| List managed files | `chezmoi managed` |

---

## Documentation

| File | Description |
|------|-------------|
| [Ansible setup](ansible/README.md) | Idempotent brew + chezmoi + optional macOS defaults / npm / himalaya |
| [Himalaya + Mail.app IMAP](docs/himalaya.md) | CLI/TUI install; config + unsigned Mail.app profile generated locally (no secrets in git). `just <domain>` opens a mailbox from any directory (zsh wrapper falls back to the global justfile) |
| [Home machines apps](docs/home-machines-apps.md) | Shared inventory and parity. No host-only prose |
| [Host habit pages](docs/README.md) | Primary and secondary ops. The docs index links them |
| [machine.md.example](machine.md.example) | Template for private gitignored `machine-*.md` files |
| [machine-ssh-hosts.md.example](machine-ssh-hosts.md.example) | Template for private fleet SSH inventory (gitignored `machine-ssh-hosts.md`) |
| [Secrets: Pass + chezmoi](docs/secrets-pass.md) | Replicate keys/API env from Pass (no private inventory in git) |
| [Obsidian vault restic backup](docs/runbooks/obsidian-vault-backup.md) | Set up, verify and restore the encrypted vault backup |
| [Home layout](docs/home-layout.md) | `$HOME` vs `~/.config` vs `~/Developer`; what chezmoi owns |
| [SSH hosts policy](docs/ssh-hosts.md) | Dual alias + `HostName` IP pattern (no LAN inventory) |
| [AGENTS.md](AGENTS.md) · [SECURITY.md](SECURITY.md) | Public agent + security policy |
| [AeroSpace Shortcuts](docs/aerospace/SHORTCUTS.md) | All keybindings for focus, move, layout, resize and workspaces |
| [AeroSpace Workspaces](docs/aerospace/WORKSPACES.md) | App-to-workspace assignments and float rules |
| [Stream Deck](docs/stream-deck.md) | MK.2 15-key layout (AeroSpace / chezmoi / Pass / git) + MCP Deck for Grok |
| [Bartender 6](docs/bartender.md) | Shared menu-bar manager (Sequoia + Tahoe). License stays off git |

---

## Repository Contents

### Dotfiles (managed by chezmoi)

Files prefixed with `dot_` map to dotfiles in `~/`. Files in `dot_config/` map to `~/.config/`.

| File in repo | Deploys to | Purpose |
|---|---|---|
| `dot_zshrc` | `~/.zshrc` | Interactive Zsh config: PATH, version managers, aliases; optional Kiro/Grok hooks; sources `~/.zshrc.local` if present |
| `dot_zprofile` | `~/.zprofile` | Login-shell brew + OrbStack + optional Kiro hooks (no secrets) |
| *(not managed)* | `~/.zshrc.local` | Machine-local secrets and overrides (API keys, Grok env) — create per machine, never commit |
| `dot_zshenv` | `~/.zshenv` | All-session env vars: `$EDITOR`, `$PAGER`, Cargo |
| `dot_gitconfig.tmpl` | `~/.gitconfig` | Git identity and global settings (chezmoi template) |
| `dot_gitignore_global` | `~/.gitignore_global` | Global gitignore for all repos |
| `dot_gemrc` | `~/.gemrc` | RubyGems config (disables doc install) |
| `dot_wgetrc` | `~/.wgetrc` | wget defaults |
| `dot_config/starship.toml` | `~/.config/starship.toml` | Starship prompt config |
| `dot_config/topgrade.toml` | `~/.config/topgrade.toml` | Topgrade updater config |
| `dot_config/aerospace/aerospace.toml.tmpl` | `~/.config/aerospace/aerospace.toml` | AeroSpace WM (chezmoi template; homeDir for helper scripts) |
| `dot_config/aerospace/scripts/` | `~/.config/aerospace/scripts/` | WM helpers (Stream Deck float-center) |
| `dot_config/streamdeck/bin/` | `~/.config/streamdeck/bin/` | Stream Deck `.command` actions (chezmoi apply + `scripts/streamdeck-apply.sh`) |
| `dot_config/goose/custom_providers/` | `~/.config/goose/custom_providers/` | Goose model catalogs (no keys). SuperGrok OAuth stays local via `scripts/sync-goose-from-opencode.sh` |
| `private_dot_ssh/config` | `~/.ssh/config` | SSH base config: OrbStack include, GitHub host entry |
| `private_dot_ssh/config.local.tmpl` | `~/.ssh/config.local` | Machine-specific SSH host entries — populated from Proton Pass at apply time, never committed |
| `dot_grok/config.toml.tmpl` | `~/.grok/config.toml` | Grok TUI policy (models, MCP, session compact). Tokens in unmanaged `~/.grok/.env`. Optional LAN MCP URLs from local chezmoi data. TUI-written `[privacy]` is re-injected from the destination so apply does not fight `privacy_banner_acked` |

### Setup scripts & packages

| Path | Purpose |
|------|---------|
| `ansible/setup-macos.yml` | Idempotent setup (brew, chezmoi, optional defaults/npm/himalaya/mailapp) |
| `macOS.sh` | Applies macOS system preferences via `defaults write` |
| `scripts/install-npm-acp-agents.sh` | ACP agent servers for [Obsidian Agent Client](https://rait-09.github.io/obsidian-agent-client/agent-setup/) |
| `scripts/install-npm-cli-tools.sh` | Standalone AI CLI tools (`gemini-cli` and ACP agents — pinned versions) |
| `scripts/audit-security.sh` | Security audit: `shellcheck` + OSV.dev for pinned npm packages |
| `scripts/topgrade-precheck.sh` | Topgrade `[pre_commands]`: pass-cli session + SSH agent; on Intel also pin outdated formulae (no x86_64 bottles) |
| `scripts/topgrade-wrap.sh` | Zsh `topgrade` function: skip Mac App Store over SSH (Apple ID password cannot be env-supplied). Flags: `~/.config/topgrade.env` |
| `scripts/ensure-ssh-agent.sh` | Idempotent SSH agent load via `pass-cli ssh-agent load` (no-op if keys already present) |
| `scripts/check-secrets.sh` | Pre-push public-repo scan (gitleaks + no LAN IPs / key material in git) |
| `scripts/pass-cli-chezmoi.sh` | Proton Pass wrapper for chezmoi when PAT share IDs differ |
| `scripts/bootstrap-secrets-from-pass.sh` | Materialize SSH keys / apply secrets plumbing from Pass |
| `scripts/sync-goose-from-opencode.sh` | Conditionally import and refresh OpenCode SuperGrok OAuth into Goose's separate token file; does not write API keys (never prints secrets) |
| `scripts/mcp-pass-env.sh` | Load the Pass reference file for one process, then exec that process on its original terminal. `scripts/grok-pass-wrapper.sh` is the `grok` entry point |
| `scripts/mount-unifi-smb.sh` | Mount UniFi NAS SMB shares by reserved IP (inventory in gitignored `smb-hosts.local`) |
| `scripts/obsidian-vault-backup.sh` | Encrypted scheduled Obsidian vault restic backup and restore test ([runbook](docs/runbooks/obsidian-vault-backup.md)) |
| `scripts/himalaya-setup.sh` | himalaya-tui (cargo) + `~/.config/himalaya/config.toml` from gitignored account map; optional Mail.app profile |
| `scripts/streamdeck-apply.sh` | Quit Stream Deck app, compile `streamdeck-icon`, write MK.2 + MCP profiles from `streamdeck_profile.py`, relaunch |
| `brewfile.home.machines` | Shared Homebrew casks, formulae, and MAS apps (includes `pass-cli`, `gitleaks`, `himalaya`, Terraform from `hashicorp/tap`, Grok Bot cask `grok-bot`, …). homebrew-core no longer ships current Terraform (BSL); the inwx repo's `just validate` needs the tap formula. |
| extra brewfile in the repo root | Secondary host only (Syncthing). Do not install it on the primary Mac |

---

## Updating

Run `topgrade` regularly — it updates Homebrew formulae and casks, MAS apps, macOS system updates, rustup toolchain, Claude Code, and GitHub CLI extensions. A security audit runs automatically at the end via `scripts/audit-security.sh`.

The following are intentionally excluded from topgrade (see `dot_config/topgrade.toml`):

| Excluded | Reason | How to update manually |
|----------|--------|------------------------|
| `node` (npm global) | Prevents silent unpinning of versioned packages | Edit version in install scripts → run `scripts/audit-security.sh` → re-run install script |
| `yarn` / `pnpm` | No global packages; globals use npm + pinned install scripts (same policy as `node`) | N/A — install project deps with yarn/pnpm in the project; do not use global yarn/pnpm |
| `containers` | Dockerfile-based stacks need rebuild; pulling images without restarting containers gives false confidence | `docker-compose build --pull && docker-compose up -d` (hermes-stack) · `docker-compose pull && docker-compose up -d` (mcp-stack) |
| `uv` | Managed by Homebrew; `uv self update` fails for brew-managed installs | Updated automatically via Homebrew step |
| `colima` | OrbStack is the Docker runtime; `colima update` fails when Colima is not running | N/A — use OrbStack |
| `hermes_agent` | Host `hermes` execs into the hermes-stack container; `hermes update` exits 1 (no git checkout) | `cd ~/Developer/Projects/hermes-stack && just hermes-upgrade` |
| `mas` over SSH | App Store asks for Apple ID password; `mas` cannot take it from an env file | GUI Terminal on that Mac, or `mas upgrade` there. SSH `topgrade` skips `mas` via `scripts/topgrade-wrap.sh` |

**Cursor extensions noise:** the topgrade step runs `cursor --update-extensions`. Cursor's bundled Node prints `[DEP0169]` about `url.parse()`. That check still finishes. `No extension to update` means every installed extension was already current. Node does not issue CVEs for `url.parse()`. The same line shows up in the VS Code CLI. Leave it. `NODE_OPTIONS=--no-deprecation` does not hide it, because the `cursor` wrapper clears `NODE_OPTIONS`. `NODE_NO_WARNINGS=1` does pass through if you want a quiet run.

**Before `topgrade`:** the config runs [`scripts/topgrade-precheck.sh`](scripts/topgrade-precheck.sh) (pass-cli session + SSH agent). pass-cli 2.5.0 requires `~/Library/Application Support/proton-pass-cli/.session` to be mode `700`; a looser directory makes the precheck say pass-cli is not logged in. On Intel it also **pins** outdated formulae so Homebrew does not compile for hours (no x86_64 bottles as of 2026-09 — the secondary host notes are indexed under `docs/`). Over SSH the zsh `topgrade` function skips Mac App Store (`mas`) — do not put an Apple ID password in `~/.config/topgrade.env`. Prefer Pass SoT: in a GUI Terminal run `pass-cli login` if needed, then [`scripts/ensure-ssh-agent.sh`](scripts/ensure-ssh-agent.sh) (`pass-cli ssh-agent load` when the agent is empty). Session is not permanent across reboot — see [AGENTS.md](AGENTS.md).

**Avoid chezmoi “has changed since last wrote” prompts:**
- Put secrets and host-only shell config in `~/.zshrc.local` (sourced by `~/.zshrc`), not in the managed `~/.zshrc`.
- Keep machine SSH hosts in the Proton Pass **"SSH Host Config"** note (source of truth for `~/.ssh/config.local`). Each host: **short name + `.local`** (and site FQDN if any) **and** reserved IP `HostName` — [docs/ssh-hosts.md](docs/ssh-hosts.md). Edit the note, then `chezmoi apply` — do not hand-edit `config.local` long-term.
- Keep SSH **private keys** as Pass **ssh_key** items. Map basenames → titles in **gitignored** `pass-ssh-key-map.local`. Import: `./scripts/pass-import-ssh-keys.sh`; reinstall: `./scripts/bootstrap-secrets-from-pass.sh`.
- Private filled host table: gitignored `machine-ssh-hosts.md` (from `machine-ssh-hosts.md.example`).
- Before push: `./scripts/check-secrets.sh` (public repo — no LAN IPs or key material).

Language runtimes managed by version managers are updated manually:

```bash
pyenv install 3.x.y
rbenv install 3.x.x
fnm install --lts
```

---

## Manual Installs

The following require manual download/installation outside of Homebrew or the App Store:

- **AutoMounter Helper** — install from AutoMounter app preferences after installing the MAS app
- **Parallels Desktop** — **arch-dependent:** Apple Silicon may use `brew install --cask parallels`; **Intel must use** parallels.com/download (brew cask fails on inittool). Not in shared brewfile.
- **ATEM Software Control** — Blackmagic Design website
- **Backdrop** — cindori.com/backdrop
- **8BitDo Firmware Updater** — support.8bitdo.com
- **Pocket Sync** — pocket-sync.com
- **Protect** (Ubiquiti) — ui.com/download/protect
- **Romm** — TestFlight (self-hosted ROM manager)
- **SYSTM** (Wahoo) — systmapp.com
- **DisplayLink Manager** — for docks (vendor installer)

Retired from this setup (not installed by brewfile/Ansible):

- **ZimaSpace Client** — Zima OS hardware uses separate repos (e.g. `dotfiles-zimaos`), not this Mac brewfile
- **Adobe Acrobat** — uninstalled on the primary Mac; not in brewfile
- **Perplexity** — MAS app removed from SoT

---

## License

PolyForm Noncommercial 1.0.0. See `LICENSE`.

Versions published before this commit remain available under Apache-2.0.

## Feedback

Open an issue on the [GitHub repository](https://github.com/axelquack/dotfiles-macos) or contact the repository owner.

## Global gitleaks pre-push hook

- ~/.config/git/hooks is the global hooks directory (core.hooksPath in ~/.gitconfig). pre-push runs gitleaks on the commits being pushed and blocks the push when gitleaks reports a leak or is not installed. Output is redacted.
- Other hook names in that directory are symlinks to dispatch, which forwards to the repository's own hook under .git/hooks.
- Many repositories set core.hooksPath = .githooks locally, which overrides the global setting. scripts/install-git-pre-push.sh adds an untracked wrapper .githooks/pre-push (excluded through .git/info/exclude) that calls the global hook. Run it again after cloning a repository or after just setup if the wrapper is missing.
- Apply only these targets: chezmoi apply ~/.gitconfig ~/.config/git/hooks.

