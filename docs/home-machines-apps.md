# Home machines — apps & Homebrew (primary vs secondary)

Canonical **inventory and parity** notes for primary and secondary.

> **Public repo:** no real email addresses, vault names, or absolute home paths. Personal inventory belongs in a private notes vault.

| Host | Role | Chip | Homebrew prefix | Host-only notes |
|------|------|------|-----------------|-----------------|
| **primary** | Primary | Apple Silicon (`arm64`) | `/opt/homebrew` | [primary.md](./primary.md) |
| **secondary** | Secondary | Intel (`x86_64`) | `/usr/local` | [secondary.md](./secondary.md) |

**Doc map (do not duplicate)**

| Topic | Where |
|-------|--------|
| Primary-only ops (shell, topgrade habits) | [primary.md](./primary.md) |
| Secondary-only ops (Syncthing, Intel, SSH) | [secondary.md](./secondary.md) |
| App / cask / formula **tables** (this file) | sections below |
| AeroSpace keybindings | [aerospace/](./aerospace/) |
| Stream Deck MK.2 + MCP Deck | [stream-deck.md](./stream-deck.md) |
| Bartender 6 (menu bar) | [bartender.md](./bartender.md) |
| Automation | [../ansible/README.md](../ansible/README.md) |
| Himalaya CLI/TUI + Mail.app extra IMAP | [himalaya.md](./himalaya.md) |

**Shared SoT**

| What | File / path |
|------|-------------|
| Shared packages | [`brewfile.home.machines`](../brewfile.home.machines) |
| Secondary-only packages | [`brewfile.secondary.extra`](../brewfile.secondary.extra) (Syncthing) |
| Apply (Ansible) | `cd ansible && ansible-playbook setup-macos.yml --limit primary` (or `secondary`) |
| Apply packages (manual) | `brew bundle --file="$(chezmoi source-path)/brewfile.home.machines"` |
| Topgrade | [`dot_config/topgrade.toml`](../dot_config/topgrade.toml) |
| AeroSpace | [`dot_config/aerospace/aerospace.toml.tmpl`](../dot_config/aerospace/aerospace.toml.tmpl) |
| Stream Deck | [`scripts/streamdeck-apply.sh`](../scripts/streamdeck-apply.sh) · [stream-deck.md](./stream-deck.md) |
| Bartender 6 | `cask "bartender"` · [bartender.md](./bartender.md) (license stays off git) |
| pass-cli wrapper | [`scripts/pass-cli-chezmoi.sh`](../scripts/pass-cli-chezmoi.sh) · workflow: [primary.md](./primary.md) / [secondary.md](./secondary.md) |

Inventory date for tables below: **2026-08-27** (primary live vs brewfile; re-check with the commands at the end when things drift).

---

## 1. Expected parity

Both machines should share:

1. Everything listed in **`brewfile.home.machines`** (casks + formulae + `mas`).
2. Manual apps that exist for **both architectures** (SYSTM with the correct DMG, Blackmagic ATEM, Backdrop, etc.).
3. Docker via **OrbStack only** (not Colima).

They will **not** share:

- Apple Silicon–only iOS-on-Mac apps (Protect, iOS WiFiman, Romm).
- Install **method** for Parallels (brew on Silicon, vendor installer on Intel).
- Optional primary-only extras — prefer documenting in local `machine-<host>.md`.
- **Syncthing — secondary only** (see §10). Do **not** install, start, or propose on **primary**.

---

## 2. Parallels Desktop (different install paths)

Same product on both Macs; **different package managers**.

| | **primary** (arm64) | **secondary** (x86_64) |
|--|--------------------|-------------------|
| App path | `/Applications/Parallels Desktop.app` | same |
| Bundle ID | `com.parallels.desktop.console` | same |
| App Store | No | No |
| **Install method** | **Optional Homebrew cask** `parallels` | **Manual only** from [parallels.com](https://www.parallels.com/products/desktop/) |
| Shared brewfile | **Does not** list `parallels` (would break Intel `brew bundle`) | same |
| Caskroom | often under `/opt/homebrew/Caskroom/parallels/` if brew-installed | **none** (vendor install) |
| CLI | via cask / app | vendor paths under `/usr/local/bin` (e.g. `prlctl`) |
| AeroSpace | workspace `vm` (`com.parallels.desktop.console`) | same |
| Per-host versions | record in local **`machine-<host>.md`** (gitignored) | same |

### Why the shared brewfile does not enable Parallels

The Homebrew cask runs Parallels’ `inittool` during install. On **Intel** that fails with an **inittool preinitialization error**. On **Apple Silicon** the cask usually works, but putting it in the **shared** brewfile would still make secondary’s `brew bundle` fail.

```text
# brewfile.home.machines (comment only)
# arm64:  brew install --cask parallels   # optional on primary
# Intel:  manual from parallels.com/download only
```

| Host | Practical rule |
|------|----------------|
| **primary** | `brew install --cask parallels` / `brew upgrade --cask parallels` is fine; may show in `brew list --cask` |
| **secondary** | Install/upgrade **only** via Parallels installer or in-app update — **not** `brew install --cask parallels` |

Inventory will often show **`parallels` cask only on primary** while the **app exists on both**. That is expected, not a missing install on secondary.

### Upgrades

- **primary:** Homebrew and/or Parallels auto-update.
- **secondary:** Parallels auto-update / re-download; version may lag primary slightly.

---

## 3. Docker runtime: OrbStack only (no Colima)

| Component | SoT | primary | secondary |
|-----------|-----|--------|------|
| Engine / UI | `cask "orbstack"` | Yes | Yes |
| CLI | `brew "docker"`, `brew "docker-compose"` | Yes | Yes |
| **Colima** | **Do not use** | Absent | **Removed 2026-08-04** (was leftover, not running) |
| **Lima** | Only ever as Colima dep | Absent | **Autoremoved** with Colima |

Topgrade:

```toml
# dot_config/topgrade.toml
disable = [..., "colima", "hermes_agent"]
# colima: OrbStack is the runtime; colima update fails when not running.
# hermes_agent: ~/Developer/bin/hermes execs into the hermes-stack container.
#   `hermes update` exits 1 (no git checkout). Upgrade: just hermes-upgrade
#   in ~/Developer/Projects/hermes-stack.
```

After removing Colima on secondary, optional leftover config:

```bash
rm -rf ~/.colima   # only if you do not need old Colima VM data
```

Do **not** add `colima` to the brewfile.

---

## 4. WiFiman: two different apps

| | **WiFiman** (iOS-on-Mac) | **WiFiman Desktop** (optional) |
|--|-------------------------|--------------------------------|
| Display name | WiFiman | WiFiman Desktop |
| Bundle ID | `com.ubnt.wifiman` | `ui.wifiman.desktop` |
| Install | MAS / iOS-on-Mac (`1385561119`) | `brew install --cask wifiman` |
| Arch | **Silicon only** | Intel **and** Silicon |
| Typical host | **primary** (installed) | **secondary** if you want a native Intel client; **not** in the shared brewfile |
| AeroSpace float | `com.ubnt.wifiman` | `ui.wifiman.desktop` |

**Policy (2026-08-27):** primary uses the **iOS-on-Mac** app. Desktop is optional for Intel; do not treat a missing `wifiman` cask on primary as drift. Never treat MAS `1385561119` as a secondary requirement.

---

## 5. UniFi Protect

| | |
|--|--|
| primary | `/Applications/Protect.app` — `com.ubnt.protect` (iOS-on-Mac, arm64) |
| secondary | **No native app** — use web UI (console / [unifi.ui.com](https://unifi.ui.com)) |
| AeroSpace | Float `com.ubnt.protect` (primary) |

No reliable Intel desktop package from Ubiquiti for Protect.

---

## 6. Riverside Studio (Apple Silicon only)

| | |
|--|--|
| **App** | Riverside Studio (`RVS-Riverside.fm-Mac`) |
| **Binary** | **arm64 only** — no Intel build in the official DMG |
| **primary** | OK — `cask "riverside-studio" if Hardware::CPU.arm?` in the shared brewfile |
| **secondary** | **No desktop app** — arm64 vendor binary; use the web app |
| **Intel alternative** | **Web app** in Chrome/Edge: [riverside.fm](https://riverside.fm) / [riverside.com](https://riverside.com) |
| **brewfile** | Guarded with `Hardware::CPU.arm?` so Intel `brew bundle` does not try to install it |

There is **no** separate Riverside desktop build for Intel Macs. Mobile: App Store “Riverside Podcast Video Studio”.

AeroSpace still maps `RVS-Riverside.fm-Mac` → workspace `media` (primary only).

---

## 7. SYSTM (Wahoo)

| | |
|--|--|
| Install | **Manual** vendor DMG (not MAS, no brew cask) |
| Intel | https://systm-download.wahoofitness.com/download/osx |
| Apple Silicon | https://systm-download.wahoofitness.com/download/osx_arm64 |
| Bundle ID | `com.WahooFitness.SYSTM.desktop` |
| Status | Installed on **both** (versions may differ; update from Wahoo) |

---

## 8. Other apps (source + host)

| App | Source | primary | secondary | Notes |
|-----|--------|--------|------|--------|
| **DevPod** | `cask "devpod"` | Yes | Yes | Bundle `sh.loft.devpod`; float in AeroSpace |
| **Marked 2** | `mas "Marked 2", id: 890031187` | Yes | Yes | Float `com.brettterpstra.marked2` |
| **Telefon** (Telephone) | `mas "Telefon", id: 406825478` | Yes | Yes | App Store [Telefon](https://apps.apple.com/de/app/telefon/id406825478?mt=12); bundle `com.tlphn.Telephone`. SIP client for Fritz intern **621** (primary) / **622** (secondary). Pass **Fritz Box (SIP, \<host\>)** is SoT; Keychain is a local cache. Paste in Einstellungen → Accounts so Telephone writes Keychain; never `security add-generic-password`. Float + `comms`. |
| **Romm** | TestFlight / iOS wrapper | Yes | No | arm64 only |
| **Pocket Sync** | GitHub [neil-morrison44/pocket-sync](https://github.com/neil-morrison44/pocket-sync) | Yes | Optional | Universal `.dmg` |
| **8BitDo Firmware Updater** | Manual (support.8bitdo.com) | Yes | Optional | Not a brew cask; float `com.8bitdo.firmwareupdater` |
| **Cursor** | `cask "cursor"` | Yes | Optional | Workspace `code` (`com.todesktop.230313mzl4w4u92`) |
| **Grok Bot** | `cask "grok-bot"` | Yes | Optional | Workspace `code` (`com.anysphere.sand`). Homebrew cask, not a vendor-only install. See the adopt note in §10. |
| **Riverside Studio** | brew cask (Silicon only) | Yes | **No** — use web | arm64 binary only; see §6 |
| **ATEM / Blackmagic** | Blackmagic site | Both | Both | Manual |
| **Backdrop** | cindori.com | Both | Both | Manual |
| **Proton Drive / Pass / VPN** | brewfile casks | Both | Both | |
| **Elgato Stream Deck** | `cask "elgato-stream-deck"` | Yes | Yes | Companion app; profiles via `scripts/streamdeck-apply.sh`. Key icons need `librsvg` + `swiftc` — [stream-deck.md](./stream-deck.md) |
| **Bartender 6** | `cask "bartender"` | Yes | Yes | Menu bar on Sequoia + Tahoe. License off git — [bartender.md](./bartender.md) |
| **Proton Mail Bridge** | — | — | **Removed** | Not in brewfile; do not reinstall for SoT |

---

## 9. Snapshot: remaining host diffs (apps)

### Mainly / only primary

- UniFi Protect (iOS-on-Mac)
- WiFiman iOS-on-Mac
- **Riverside Studio** (arm64 desktop; secondary uses browser)
- Romm, Pocket Sync, 8BitDo updater
- Parallels **via brew cask** (app still on secondary via vendor)
- Cursor / Grok Bot (installed here; optional on secondary)

### Mainly / only secondary

- WiFiman **Desktop** if you want a native Intel client (not required on primary)
- Parallels **vendor-only** install path
- **Syncthing** — intentional secondary-only service (not a primary gap; see §10)

### Explicitly not on secondary

- **Riverside Studio** — uninstalled; Silicon-only (use web on Intel)
- **Proton Mail Bridge** — uninstalled; not in brewfile

### Should match (brewfile + mas + manual SYSTM)

DevPod, Marked 2, Telefon (Telephone, mas 406825478), OrbStack, Claude, Proton Drive/Pass/VPN, Office, iWork, SYSTM, etc.

---

## 10. Homebrew: formulae, casks, services

### Policy

| Align | How |
|-------|-----|
| Shared packages | `brewfile.home.machines` + `brew bundle` |
| Docker | OrbStack + docker/docker-compose formulae |
| Machine-local tools | Allowed; document extras below |

### Terraform

The shared brewfile installs Terraform from the official HashiCorp tap (`tap "hashicorp/tap"` and `brew "hashicorp/tap/terraform"`). homebrew-core no longer ships current Terraform after the Business Source License change. The inwx repository's `just validate` needs this `terraform` binary. Do not replace the line with an unscoped `terraform` formula.

### Grok Bot

The shared brewfile installs the Homebrew cask `grok-bot` (app `Grok Bot.app`). `brew info --cask grok-bot` confirms the token. The cask version checked on 2026-11-14 is 1.1.0.

The primary Mac already has Grok Bot 1.1.0 in `/Applications`. `brew list --cask grok-bot` reports that the cask is not installed, so Homebrew does not own that copy. A plain `brew bundle` stops on the existing app. This change does not adopt it and does not run `brew install`, `brew bundle`, or `chezmoi apply`.

When the brewfile is next applied:

- If the app matches the cask artifact, run `brew install --cask --adopt grok-bot`. `--adopt` keeps identical files. It cannot be combined with `--force`.
- If Homebrew reports that the files differ, run `brew install --cask --force grok-bot`. That overwrites the app. `brew bundle install --file=brewfile.home.machines --force` passes `--force` for every entry in the file, not only this cask.

### Formulae snapshot (2026-08-27, primary)

| | primary |
|--|-------:|
| All formulae | 147 |
| Leaves | 41 |
| Casks | 49 (incl. `cursor`, `parallels`, `ledger-live`) |

`deno` and `ripgrep` are in the brewfile **and** installed (also pulled in as deps of `yt-dlp` / `opencode`).

#### Extra formulae on primary (not in brewfile)

| Formula | Role |
|---------|------|
| `fclones` | Fast dup finder |
| `jdupes` | Dup finder |
| `go` | Go toolchain |
| `lego` | ACME / Let's Encrypt client |
| `libopenmpt` | Module playback (demoscene sidecar) |
| `node` | Extra leaf (`fnm` is the version-manager SoT) |
| `sshpass` | Non-interactive SSH passwords |

#### Syncthing — **secondary only** (intentional)

| Host | Policy |
|------|--------|
| **secondary** | Install + `brew services start syncthing` as desired |
| **primary** | **Do not install. Do not start. Do not propose.** |

Absence of Syncthing on primary is **by design**, not drift. Shared `brewfile.home.machines` does **not** include `syncthing`. Install on secondary only via `brewfile.secondary.extra` (Ansible does this when `--limit secondary`).

#### In brewfile (were listed as extras in older snapshots)

`butane`, `just`, `p7zip`, `unar`, `wakeonlan`, `czkawka` — already in `brewfile.home.machines`.

### Casks vs brewfile (primary 2026-08-27)

| Situation | Packages |
|-----------|----------|
| Live, not in shared brewfile | `parallels` (optional Silicon; see §2), `ledger-live` (app is Ledger Live; brewfile token is `ledger-wallet`) |
| Added to brewfile this pass | `cursor` |
| Manual (not brew) | 8BitDo Firmware Updater, Pocket Sync, Protect, SYSTM, ATEM, Backdrop, DisplayLink Manager, **ComicTagger 1.6.0b10** (official arm64 DMG; Homebrew cask `comictagger` is Gatekeeper-disabled — do not brew-install). Grok Bot left this list on 2026-11-14 (`cask "grok-bot"`). |
| Removed from SoT | Perplexity (MAS), **Adobe Acrobat** (uninstalled) |
| Silicon-only in brewfile | `riverside-studio`, `mistral-vibe` (`Hardware::CPU.arm?` — no Intel bottles / Tier 3) |
| Intel bottles gone (secondary: **pin**; optional `--build-from-source`) | Homebrew ships **no x86_64 bottles** as of 2026-09. Topgrade precheck pins outdated formulae on Intel so they are not compiled. See [secondary.md](./secondary.md). |

Do **not** `brew install --cask wifiman` or `8bitdo-firmware-updater` as a primary catch-up.

### brew services (typical)

| Service | primary | secondary |
|---------|--------|------|
| `atuin` | started | started |
| `syncthing` | **never** (secondary-only) | **started** |
| `colima` | — | **removed** |

---

## 11. Mail (personal account — keep details private)

### How it is set up on primary

| | |
|--|--|
| **Client** | Apple **Mail** (Internet Accounts) |
| **Account type** | **Microsoft Exchange / Microsoft 365** (not legacy-registrar IMAP) |
| **Email** | `you@example.com` |
| **Display name** | Your Name |
| **EWS** | `https://outlook.office365.com/EWS/Exchange.asmx` |
| **Auth** | Microsoft OAuth (`login.microsoftonline.com`) |
| **Aliases seen on primary** | includes example-mail-provider / example.capital / example.ventures addresses on the same identity |

Pass item title: use a private vault item (password + TOTP). Do not publish item titles.

Related Pass items (different products — do not confuse):

- `Google (you@example.com)` — Google account for that address if used elsewhere  
- `hosteurope.de` — KIS login (domain panel), not the Mail Exchange config  

primary also has an MDM/profile identifier mentioning Proton for this address; **Proton Mail Bridge is not** the active path for this mailbox on primary (Bridge app not installed).

### secondary (2026-08-04)

| Before | After goal |
|--------|------------|
| Address only under `mdmclient` (no Mail account) | Same **Exchange** account as primary in Mail |

**Cannot be fully automated** (Microsoft OAuth needs interactive sign-in). On secondary:

1. **System Settings → Internet Accounts** → **Microsoft Exchange** (or **Mail → Add Account… → Microsoft Exchange**).
2. Name: `Your Name` · Email: `you@example.com`
3. Sign in with Microsoft when prompted (Pass: legacy-registrar-titled item for password/TOTP if needed).
4. Enable **Mail** (+ Contacts/Calendars if desired).

Verify: Mail sidebar shows the account and can send/receive.

### Himalaya + extra IMAP (both Macs)

CLI (Homebrew `himalaya`) + TUI (cargo, not bottled) + optional unsigned Mail.app IMAP profile for extra `mail@` boxes. **No addresses, passwords, or profiles in this public repo.**

| Piece | How |
|-------|-----|
| Apply | `ansible-playbook setup-macos.yml --limit primary --tags himalaya` (or `secondary`) |
| Account map | gitignored `scripts/himalaya-accounts.local` (copy the example) |
| Config | `~/.config/himalaya/config.toml` — `password.command` → pass-cli titles |
| Mail.app extra IMAP | `--tags mailapp` in a GUI Terminal; System Settings → Device Management; then `rm -P` the profile |

Canonical steps: [himalaya.md](./himalaya.md). Mailbox inventory stays in a private ops repo.

---

## 12. OpenCode (CLI + desktop)

**Install (SoT):** brew formula `anomalyco/tap/opencode-v2` (OpenCode 2.x CLI) + cask `opencode-desktop` in `brewfile.home.machines`. Keep the CLI and the desktop app on the same major version.

**Upgrading from 1.x (2026-11-18):**

- Swap the formula: `brew unlink anomalyco/tap/opencode && brew install anomalyco/tap/opencode-v2`. The two formulas conflict because both install `opencode`.
- Rollback: `brew unlink opencode-v2 && brew link anomalyco/tap/opencode`, as long as the old keg is still installed.
- 2.x still reads the 1.x `opencode.jsonc` (legacy keys are translated). Check with `opencode debug config`, `opencode plugin list` and `opencode mcp list`.
- 2.x keeps credentials in its own store (`opencode auth list` / `opencode auth switch`), not in `auth.json`. It imports `auth.json` once. Later 1.x logins or key rotations do not reach it, so stale keys show up as *API key has expired* or xAI `invalid_grant`. Fix with `opencode auth login`, or import fresh credentials with `opencode auth import` and switch to them.
- The legacy per-provider `whitelist` has no 2.x equivalent, so the model picker lists every model of an enabled provider. `enabled_providers` still applies.
- `scripts/sync-goose-from-opencode.sh` still reads `auth.json`, which 2.x no longer updates. Re-check it before the next Goose re-import.

| Piece | Typical location | In this git repo? |
|-------|------------------|-------------------|
| CLI / desktop | Homebrew prefix | package names only |
| App config / themes | under `~/.config/opencode/` | **no** |
| Auth / OAuth / API keys | under `~/.local/share/opencode/` and env files | **no** — mode `600`, never commit |
| PATH helper | managed `~/.zshrc` (optional `$HOME/.opencode/bin`) | yes |

**Do not publish:** provider lists, default model IDs, env file contents, or auth JSON. Prefer app UI login on each machine.

**Syncing machines:** copy non-secret preferences only if needed; re-authenticate OAuth providers on the second machine (tokens are often device-bound). Do not commit or paste secrets into git or public docs. Avoid copying large session DBs unless you intentionally migrate chat history.

**Ghost project paths:** do not open missing folders in the desktop app; use a real project directory (e.g. under `~/Developer/Projects`). Host-specific habits: [primary.md](./primary.md).

---

## 12b. Goose (CLI + desktop)

**Install (SoT):** brew cask `block-goose` in `brewfile.home.machines`.

| Piece | Typical location | In this git repo? |
|-------|------------------|-------------------|
| CLI / desktop | Homebrew cask + `~/.local/bin/goose` | package name only |
| App config / extensions | `~/.config/goose/config.yaml` | **no** (app-managed) |
| Custom providers (no keys) | `~/.config/goose/custom_providers/` | yes — `dot_config/goose/custom_providers/` |
| SuperGrok OAuth tokens (only if imported) | `~/.config/goose/xai_oauth/tokens.json` — separate from Goose's API key stores | **no** — mode `600` |
| API keys | Proton Pass for `COHERE_API_KEY` and `OPENCODE_GO_API_KEY`; Goose keyring (`service=goose`) / `secrets.yaml` for `OPENCODE_API_KEY` and `OPENCODE_ZEN_API_KEY` | **no** |

**Auth rule:** default provider is Goose’s built-in **`xai_oauth`** (SuperGrok / X Premium+ subscription). Do **not** set Goose to the built-in `xai` provider (`XAI_API_KEY` — console API billing).

- `COHERE_API_KEY` and `OPENCODE_GO_API_KEY` come from Proton Pass through `scripts/goose-with-pass.sh` and the gitignored `scripts/pass-env-map.local`. Both were removed from `~/.config/goose/secrets.yaml` and the Goose Keychain item (`service=goose`, `account=secrets`).
- `OPENCODE_API_KEY` and `OPENCODE_ZEN_API_KEY` are still in Goose's own store (`secrets.yaml`, mode 600, and the Goose Keychain item) and are pending migration to Pass.
- Neither of those Goose stores held SuperGrok OAuth tokens.
- The previous HTTP 400 issue with OpenCode Go no longer occurs on Goose 1.63.0.

`scripts/sync-goose-from-opencode.sh` reads OpenCode's legacy `auth.json`. If that file contains an xAI OAuth credential with both access and refresh tokens, the script copies them into the separate file `~/.config/goose/xai_oauth/tokens.json` (mode 600), tries to refresh them, and saves refreshed tokens back to that file and to OpenCode `auth.json`. Otherwise it warns and skips the import. It no longer copies or writes API keys to `secrets.yaml` or the Goose Keychain item; it only warns that it skipped them. To try this import after an OpenCode re-login (`/connect xai`):

```bash
./scripts/sync-goose-from-opencode.sh
```

**Versions (2026-12-31):** Goose CLI `~/.local/bin/goose` is 1.63.0, upgraded from 1.45.0 using the official Goose GitHub release. Goose Desktop is also 1.63.0. The previous CLI binary is backed up outside this repository at `~/.local/bin/goose.1.45.0.bak`.

Goose 1.45.0 got HTTP 400 from OpenCode Go because the `x-opencode-session` header was missing. On Goose 1.63.0, the custom providers `oc_go` and `oc_go_qwen` send the current session ID as `x-opencode-session` through `"session_id_header_override": "x-opencode-session"` (supported since 1.51.0). Without `session_id_header_override`, a custom provider does not send `x-opencode-session`; upgrading alone does not add it. The static fallback was removed because both the CLI and Desktop run 1.63.0. Keep `session_id_header_override`. One-shot tests through `scripts/goose-with-pass.sh` succeeded for `oc_go`, `oc_go_qwen` and `cohere_oai`. Isolated tests of `oc_go` and `oc_go_qwen` also succeeded without the static header. Live chezmoi-managed provider files lose that header on the next `chezmoi apply` after this change is merged.

#### OpenCode Go session header

The custom providers `oc_go` (OpenAI-compatible) and `oc_go_qwen` (Anthropic Messages) must send `x-opencode-session`. OpenCode Go rejects requests without it with HTTP 400 and asks for a stable ID per conversation for routing and prompt caching.

- Goose 1.51.0 and later: `"session_id_header_override": "x-opencode-session"` sends the current Goose session ID. Goose 1.53.0 and later also preserve the session context across the reply lifecycle.
- Older Goose versions, including 1.45.0: ignore `session_id_header_override`. They previously sent a static fallback from `headers`, which shared one ID across every conversation using that provider. That fallback has been removed, so these providers require Goose 1.51.0 or later.
- Both the CLI and Desktop are on 1.63.0. The static `x-opencode-session` entry in `headers` was removed; `session_id_header_override` remains.
- Upgrading alone fixes only Goose's built-in `opencode_go` provider; the custom providers still need `session_id_header_override`. Existing Goose processes must be restarted to load changed provider config.

#### Desktop “Configuration Error” / missing provider

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| Goose Desktop: *“Configuration Error — please configure an API provider”* | Missing or stale `~/.config/goose/xai_oauth/tokens.json` while `config.yaml` still says `GOOSE_PROVIDER=xai_oauth` | Ensure OpenCode `xai` OAuth works, then `./scripts/sync-goose-from-opencode.sh`; relaunch Goose.app |
| CLI works after sync, Desktop still errors | App launched before tokens existed | Quit + reopen Goose.app |
| Sync prints refresh / `invalid_grant` | SuperGrok refresh revoked | OpenCode `/connect xai` (or `opencode auth login`), then re-run sync |

Smoke (CLI):

```bash
goose run -t "reply with only the word: pong"
# expect session line: xai_oauth + default model, then pong
```

**Do not publish:** model IDs, env file contents, or token JSON. Host-specific catalog: local `machine-*.md`.

---

## 13. Obsidian + Agent Client (ACP)

### Vault layout (2026-08-04) — one vault, Obsidian Sync only

**Problem:** multiple local trees (`Documents/YourVault`, `Documents/YourVault-Secondary`, `~/...`) plus iCloud Desktop & Documents made dual-sync risk with **Obsidian Sync**.

**Policy:**

| | |
|--|--|
| **Working path (both Macs)** | **`~/Obsidian/YourVault`** |
| **Multi-machine sync** | **Obsidian Sync only** (one remote vault) |
| **Avoid** | Editing iCloud-backed *and* Sync-backed copies of the same tree; opening old `Documents/YourVault*` paths for daily work |
| **Why `~/Obsidian/`** | Outside the confusing multi-folder Documents layout; one clear path per Mac |

**Backups (zip, before move):**

| Host | Location |
|------|----------|
| primary | `~/Documents/Backups/obsidian-20260804-204426/` |
| secondary | `~/Documents/Backups/obsidian-20260804-204427/` |

**Archived paths:** old folders left in place with `ZZZ-READ-ME-DO-NOT-EDIT-archived.txt` (safe leftovers; do not open as primary).

**Your job once per Mac after setup:**

1. Quit Obsidian (⌘Q) and reopen.  
2. Open **`~/Obsidian/YourVault`**.  
3. **Settings → Sync** → same Obsidian account + same remote Sync vault as the other machine.  
4. Wait until Sync is idle before heavy edits on the second Mac.

README on each Mac: `~/Obsidian/README.md`.

### Required npm / brew tools (Obsidian Agent Client)

Install via:

```bash
eval "$(fnm env)"
fnm install 24 && fnm default 24
"$(chezmoi source-path)/scripts/install-npm-acp-agents.sh"
"$(chezmoi source-path)/scripts/install-npm-cli-tools.sh"   # optional leftover CLIs; not used by Agent Client
brew install anomalyco/tap/opencode-v2   # OpenCode ACP: opencode acp
brew install --cask antigravity-cli   # agy TUI — not ACP / not Obsidian
```

| Tool | Package | Role |
|------|---------|------|
| **OpenCode** (default agent) | brew `anomalyco/tap/opencode-v2` | `opencode acp` — uses local OpenCode config + auth (never commit) |
| **Claude Code ACP** | `@agentclientprotocol/claude-agent-acp@0.68.0` | Agent Client “Claude Code” |
| **Codex ACP** | `@agentclientprotocol/codex-acp@1.3.0` | Agent Client “Codex” |
| **Antigravity CLI** | brew cask `antigravity-cli` → `/opt/homebrew/bin/agy` | Gemini successor. **Not in Agent Client** (no ACP). Use Terminal or Antigravity 2.0. |
| **Mistral Vibe** | brew `mistral-vibe` → `vibe-acp` (**arm64 only** in brewfile) | Agent Client via `~/.config/mistral-vibe/launch-acp-with-env.sh`; Intel secondary: skip / use web or primary |
| **Kiro CLI** | brew cask `kiro-cli` → `kiro-cli acp` | Agent Client via `~/.config/kiro/launch-acp-with-env.sh` |

**Critical:** Agent Client must **not** store ephemeral `fnm_multishells/...` paths. Use stable:

`~/.local/share/fnm/node-versions/v24.x.x/installation/bin/{node,claude-agent-acp,codex-acp}`

and `/usr/local/bin/opencode` (Intel) or `/opt/homebrew/bin/opencode` (Silicon).

### Agent Client plugin settings (primary)

Vault: `~/Obsidian/YourVault` · plugin `agent-client` · file  
`…/plugins/agent-client/data.json`

| Setting | Value |
|---------|--------|
| **Default agent** | OpenCode |
| **OpenCode command** | `~/.config/opencode/launch-acp-with-env.sh` |
| **OpenCode args** | `["acp"]` (plugin default; wrapper is **idempotent** — will not run `acp` twice) |
| **Codex command** | `~/.config/codex/launch-acp-with-env.sh` |
| **Gemini CLI** | **off** (`enabled: false`) |
| **Mistral Vibe** | `~/.config/mistral-vibe/launch-acp-with-env.sh` (`vibe-acp`; `MISTRAL_API_KEY` from `pass-cli` first, Keychain fallback) |
| **Kiro** | `~/.config/kiro/launch-acp-with-env.sh` (`kiro-cli acp`; one-time `kiro-cli login`) |
| **Grok Build** | `~/.config/grok/launch-acp-with-env.sh` (`grok agent stdio`; SuperGrok OAuth via `grok login`) |
| **nodePath** | stable fnm Node `…/installation/bin/node` |

TUI policy (`~/.grok/config.toml`) is chezmoi-managed — see [`dot_grok/config.toml.tmpl`](../dot_grok/config.toml.tmpl) and [secrets-pass.md](./secrets-pass.md). Default model is `grok-4.7` and default reasoning effort is `medium`. Zapier, Penpot, Agent Zero and Elgato MCP servers are not in the template. Do not export `XAI_API_KEY` into interactive shells. Do not `chezmoi apply` the dest until the owner says so. Cursor's `~/.cursor/mcp.json` is not chezmoi-managed; the Penpot server was removed from the live file on the primary Mac on 2026-11-15. Do not regenerate it with `grok-bot-stack/scripts/sync-cursor-mcp.sh` until that script no longer writes a Penpot server.

**Removed providers (2026-11-15):** OpenCode Zen (`OPENCODE_ZEN_API_KEY`, OpenCode provider id `opencode`) and Cohere (`COHERE_API_KEY`) are gone from `dot_grok/config.toml.tmpl` and from the local OpenCode config, env files, and OpenCode auth on the primary Mac. No running agent used them. OpenCode Go and native xAI stay. The OpenCode `small_model` now uses `opencode-go/deepseek-v4.1-flash`. Do not re-add either key without Axel.

**Pitfall (2026-08-06):** Old wrapper always ran `opencode acp "$@"`. Agent Client also passes `acp` (and **re-injects** it if `args` is empty) → `opencode acp acp` → *ACP connection closed*, or stuck **Connecting…** after partial fix.  
Wrapper now: if `$1 == acp` then `exec opencode "$@"` else `exec opencode acp "$@"`.  
Same for **Kiro**: `kiro-cli acp acp` exits immediately (`unexpected argument 'acp'`). Wrapper is idempotent; plugin `args` is `["acp"]`.  
Details: `hermes-stack/docs/guides/hermes-opencode-acp-editors.md`.

**Pitfall (2026-11-02, primary):** Plugin **0.13.0** kept a dead `opencode acp` process marked connected. The next send failed with *ACP connection closed* and did not start a new process. **Restart agent** clears the chat before it reconnects. The primary vault `main.js` is patched so exit drops that connection and the next send reconnects. Backup next to `main.js`: `main.js.bak-pre-acp-reconnect-20261102`. A plugin update replaces `main.js` and drops the patch. The vault is not a git repo. Do not upgrade the plugin until this behavior is upstream. Brew OpenCode on primary moved to **2.3.2** on 2026-11-18; the wrapper still completes the ACP `initialize` and `session/new` handshake.

### Agent Client plugin settings (secondary, after fix)

- **Default agent:** OpenCode  
- **OpenCode command:** `~/.config/opencode/launch-acp-with-env.sh`  
- **OpenCode args:** `["acp"]` (wrapper is **idempotent**, same as primary — 2026-08-06)
- **nodePath:** stable fnm Node `…/installation/bin/node` (e.g. v24.19.0 on secondary)
- **Binary:** brew `/usr/local/bin/opencode` (Intel) on PATH inside the wrapper  
- Hermes agent dropped if `~/bin/hermes` is missing  

**2026-08-06:** same double-`acp` fix as primary applied on secondary (wrapper + `agent-client` data.json).

### Plugin list (enabled community plugins on YourVault)

`dataview`, `obsidian-tasks-plugin`, `templater-obsidian`, `day-planner-og`, `obsidian-kanban`, `obsidian-local-rest-api`, `obsidian42-brat`, `ai-tagger-universe`, `terminal`, `obsidian-excalidraw-plugin`, `show-whitespace-cm6`, **`agent-client`**

Also present on disk (not all always enabled): `opencode-obsidian`, raindrop, textgenerator, etc.

### After changes

1. Fully quit Obsidian on secondary (⌘Q) and reopen.
2. Open vault **YourVault** under `~/Documents/YourVault`.  
3. Enable **Agent Client** if needed (Community plugins).  
4. New chat → agent **OpenCode** → pick a model you have configured locally (do not publish model IDs).

---

## 14. MacWhisper (primary + secondary) — full setup

**Last full audit:** 2026-08-05. Bundle ID: `com.goodsnooze.MacWhisper`. AeroSpace workspace: **media**.

MacWhisper is **not** an agent like OpenCode or Obsidian Agent Client. It does:

1. **Speech-to-text** (local engines and/or cloud STT)  
2. Optional **LLM on the transcript** (summary, Q&A, cleanup)

| Concern | OpenCode / Obsidian Agent | MacWhisper |
|---------|---------------------------|------------|
| Role | coding / vault agent | STT + enhance **transcripts** |
| Auth | App OAuth / login | API keys in macOS Keychain (app-managed) |
| Default LLM | Whatever you configure in each app | Keep keys out of git |
| Audio / STT models | **Not** in OpenCode model picker | Local engines + **cloud STT** (cloud STT, OpenRouter Whisper, …) |

Do **not** add Grok STT / Cohere Transcribe to `opencode.jsonc` — wire them only in MacWhisper (or separate CLIs).

### Inventory (2026-08-05)

| | **primary** | **secondary** |
|--|------------|----------|
| CPU | Apple Silicon (arm64) | Intel (x86_64) |
| macOS (audit) | **26.6** | **15.7** |
| MacWhisper app | **14.6** | **14.6** |
| Pro license (Gumroad) | yes | yes |
| Argmax / WhisperKit Pro tokens | yes | not required for cloud; Pro engines Silicon-only |

Prefs domain: `com.goodsnooze.MacWhisper`  
Support dir: `~/Library/Application Support/MacWhisper/`  
CLI: `/Applications/MacWhisper.app/Contents/MacOS/mw`  
- `mw models list` — downloaded models  
- `mw models select <engine:id>` — select only (**download is in-app**)  
- `mw transcribe …` — file transcription  

### Architecture limits (critical)

| Feature | primary (Silicon) | secondary (Intel) |
|---------|------------------|--------------|
| **WhisperKit** (Large v3 Turbo, etc.) | Yes | **No** — [docs: WhisperKit is M‑series only](https://docs.macwhisper.com/article/29-switching-to-a-whisperkit-model) |
| **Parakeet Pro** | Yes | **No** (Silicon / GPU-class stack) |
| **Whisper C++** (classic ggml) | Available | **Yes — primary local path** |
| **Apple Speech** language packs | Yes if **macOS 26+** | **No** on 15.x — “native speech requires macOS 26+” |
| **Apple Foundation Model** (LLM) | macOS 26+ | Not on 15.x |
| **Cloud STT** (xAI, OpenRouter, ElevenLabs, OpenAI, …) | Yes | **Yes — preferred for quality** |
| **Transcript LLM** (cloud provider) | Yes | Yes (API key in keychain) |

**Pro license ≠ Pro Silicon engines.** Gumroad Pro unlocks features; WhisperKit/Parakeet still need Apple Silicon.

### Local models — recommendations

#### primary (Apple Silicon) — verified `mw models list`

| ID | UI name | Use |
|----|---------|-----|
| `whisperkit:openai_whisper-large-v3-v20240930` ▸ | **Large v3 Turbo** | **Default** files + dictation |
| `parakeet-pro:nvidia_parakeet-v3` | Parakeet v3 | **Live** captions / meetings |
| `whisperkit:openai_whisper-small` | Small | Drafts only |
| `apple:de-DE` | Deutsch (Deutschland) | Apple Speech pack (macOS 26+) |

Prefs:

- `selectedRunnerConfig` / `dictationRunnerConfig` → WhisperKit large-v3, language **`en`**
- `liveTranscriptionRunnerConfig` → Parakeet v3, language **`en`**

Do **not** prefer **Large v2** over Large v3 Turbo on Silicon — v2 is older.

Apple Speech packs: **Einstellungen → Lokale Modelle → Empfohlene Modelle → Apple Speech** (only on macOS 26+). Only downloaded packs appear under “Heruntergeladen”.

#### secondary (Intel) — Whisper C++

WhisperKit UI names (**Large v3 Turbo** under WhisperKit) **do not apply**. Local catalog is **Whisper C++**, e.g.:

| ID (example) | UI name | Recommendation |
|--------------|---------|----------------|
| `whisper-cpp:ggml-model-whisper-turbo` | **Turbo** (~1.6 GB) | **Prefer** — faster, newer turbo line |
| `whisper-cpp:ggml-model-whisper-large` | **Large (V2)** (~3 GB) | Avoid as default — older large-v2, slower |

**On Intel prefer Turbo over Large V2.** For best quality, use **cloud STT** (cloud STT / OpenRouter Whisper) instead of local.

Never copy `~/Library/Application Support/MacWhisper/models` from arm64 → x86.

### Cloud speech-to-text (both machines)

Prefs: `configuredCloudTranscriptionProviders` includes  
`custom` · `openAI` · `elevenlabs` · `openRouter` · **`xAI`**

| Provider | In-app | Keychain account | Notes |
|----------|--------|------------------|--------|
| **Cloud STT** | Cloud models → vendor | `(app keychain account — local only)` | STT model IDs are local; API key often separate from chat subscription OAuth. |
| **OpenRouter** Whisper Large V3 | OpenRouter row | `openRouterAPIKeyForCloudTranscription_Key` | OpenAI-compatible Whisper via OpenRouter |
| **ElevenLabs** Scribe | ElevenLabs | `elevenLabsAPIKeyForCloudTranscription_Key` | |
| **OpenAI** Whisper | OpenAI | `chatGPTAPIKey_Key` | Region pref: **`eu`** (`openAICloudTranscriptionRegion`) |
| **Custom OpenAI Whisper** | Custom form | custom key slots | Base URL + **`/v1/audio/transcriptions` only** — chat LLM bases (Grok chat, Cohere OAI) **will not work** |
| **Cohere Transcribe** | — | — | **Not native.** API is `POST /v2/audio/transcriptions` (`cohere-transcribe-03-2026`) |

**Custom form** is for self-hosted Whisper / true OpenAI-compatible STT hosts — not OpenCode’s chat providers.

UI: **Einstellungen → Transkription → Cloud-Modelle → xAI / OpenRouter → Konfigurieren**.

### LLM / AI assistant (post-transcript)

Prefs: `configuredAIServices_15july2025`, `selectedAIServiceID`, `selectedAISummarizationProviderID`

| Service | Model | Selected |
|---------|--------|----------|
| Apple Foundation Model | system | no (needs macOS 26+) |
| **Cloud LLM A** | model id local | yes (chat + summarization) — UUID local |
| **OpenRouter** (optional) | model id local | alternate — UUID local |
| Ollama | empty @ `http://localhost:11434` | optional local |

**Summary behaviour (both):**

| Pref | Value |
|------|--------|
| `customSummaryPrompt` | `more in-depth, with names mentioned` |
| Bullet points | on |
| Key points / action items | off |
| Speakers in AI prompt | on |
| Timestamps in AI prompt | off |
| Auto-export AI summary | off |

If a model errors: Settings → AI services → try another model id the app accepts.

### Export, dictation, meetings, Obsidian

| Setting | Value |
|---------|--------|
| Default batch export | **Segments .md** — speakers **on**, timestamps **on**, multi-line, max 140 chars |
| Watch-folder MD template | leaner segments (speakers off) when a watch folder is enabled |
| Translation | **Apple**, side-by-side **on** |
| Dictation | **on**; recordings saved to history |
| Meetings observed | Zoom (`us.zoom.xos`), Teams (`com.microsoft.teams2`) |
| Global show shortcut | **⌥⌘K** (US; carbon keyCode 40 + option+cmd) |
| Mic priority (template) | Continuity iPhone first, then built-in |
| Obsidian folder | `/Transcripts` |
| Watch folder | primary: `/Volumes/media/podcasts/Example Podcast/` (when mounted); **secondary: none** (volume not mounted) |

### Keychain inventory (names only — never commit secrets)

Service: `com.goodsnooze.MacWhisper` unless noted.

| Account | Purpose |
|---------|---------|
| `gumroadLicenseKey_Key` | App Pro license |
| `aiservice-…` (local keychain) | LLM provider entry |
| `aiservice-openrouter-A1B2C3D4-…` | LLM OpenRouter |
| `(app keychain account — local only)` | **Cloud STT** Grok STT |
| `openRouterAPIKeyForCloudTranscription_Key` | Cloud STT OpenRouter Whisper |
| `elevenLabsAPIKeyForCloudTranscription_Key` | Cloud STT ElevenLabs |
| `chatGPTAPIKey_Key` | OpenAI Whisper / legacy |
| `obsidianIPAddress_Key` / `obsidianPort_Key` / `obsidianAPIToken_Key` | Local Obsidian API |
| `com.goodsnooze.MacWhisper.Argmax.*` | Argmax / Pro model auth (primary) |

**Key sources:**

| Secret | Source of truth |
|--------|-----------------|
| OpenRouter | `OPENROUTER_API_KEY` in `~/.zshrc.local` / Pass **OpenRouter** |
| Cloud STT/LLM API | Vendor API key in Keychain (often separate from chat subscription OAuth) |
| Extra LLM providers | OpenCode env/keychain only — **not** necessarily MacWhisper STT |

### Chat subscription vs API STT vs OpenCode

| Product | Exists? | Use where? |
|---------|---------|------------|
| cloud STT (`POST /v1/stt`, model stt-model-id) | Yes | **MacWhisper cloud xAI** |
| Provider chat (subscription OAuth) | Optional | Configure in OpenCode UI only |
| Cohere Transcribe | Yes (`/v2/audio/transcriptions`) | External / future; **not** MacWhisper native |
| Cohere North / Command | Yes | **Not wired** since 2026-11-15 (Cohere provider and key removed from OpenCode and Grok TUI) |

A chat subscription is not the same as unlimited API STT. STT is usually API-billed when using console API keys.

### How to use day-to-day

**primary (local-first):**

1. Transcribe with **Large v3 Turbo** (WhisperKit).  
2. Live / meetings → **Parakeet v3**.  
3. Open transcript → **AI → xAI** → summary / custom prompt.  
4. Optional: cloud STT for messy audio (cloud STT / OpenRouter / ElevenLabs).

**secondary (Intel — cloud-first for quality):**

1. Local fallback: Whisper C++ **Turbo** (not Large V2).  
2. Prefer **Cloud-Modelle → xAI (Grok STT)** or OpenRouter Whisper Large V3.  
3. Same AI service you configured for chat summaries.  
4. No Apple Speech packs until macOS 26+; no WhisperKit/Parakeet.

### Parity / ops notes

Functional prefs + Keychain were mirrored **primary → secondary** (2026-08-05).

| Topic | Rule |
|-------|------|
| Keychain over SSH | secondary fails with `-25308` (“User interaction is not allowed”) — use **GUI Terminal** or `open -a Terminal /path/to/install-script.sh` |
| Model files | Download in-app per machine; never copy arm64 CoreML to Intel |
| Prefs write | `defaults export/import` + `plistlib` for complex arrays; provider list elements look like `'"xAI"'` (quoted strings) |
| Watch folder | Only enable when `/Volumes/media/podcasts/...` is mounted |

### Verify

```bash
# Models
/Applications/MacWhisper.app/Contents/MacOS/mw models list

# Selected engines / AI / cloud list
defaults read com.goodsnooze.MacWhisper selectedRunnerConfig
defaults read com.goodsnooze.MacWhisper liveTranscriptionRunnerConfig
defaults read com.goodsnooze.MacWhisper selectedAIServiceID
defaults read com.goodsnooze.MacWhisper configuredCloudTranscriptionProviders

# Key presence (no secret printed)
for a in \
  xAIAPIKeyForCloudTranscription_Key \
  openRouterAPIKeyForCloudTranscription_Key \
  elevenLabsAPIKeyForCloudTranscription_Key \
  aiservice-PROVIDER-UUID \
  aiservice-openrouter-xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
do
  security find-generic-password -s com.goodsnooze.MacWhisper -a "$a" >/dev/null 2>&1 \
    && echo "OK $a" || echo "MISS $a"
done
```

### External docs

- [Switching to WhisperKit](https://docs.macwhisper.com/article/29-switching-to-a-whisperkit-model) (Silicon only)  
- [ChatGPT / AI in MacWhisper](https://docs.macwhisper.com/article/7-how-to-use-chatgpt-in-macwhisper)  
- [MDM AI services](https://docs.macwhisper.com/article/27-deploying-macwhisper-with-mdm)  
- [xAI Voice / STT API](https://docs.x.ai/developers/rest-api-reference/inference/voice) (`POST /v1/stt`)  
- [Cohere Transcribe API](https://docs.cohere.com/reference/create-audio-transcription) (not wired here)

---

## 15. pass-cli / chezmoi (multi-machine)

Not app inventory, but required for `chezmoi apply` / topgrade templates on both hosts:

| Topic | Rule |
|-------|------|
| Session probe | `pass-cli info` (pass-cli 2.2.4+ removed `test`) |
| GUI vs SSH | Keyring unlock needs **GUI Terminal**; SSH hits `-25308` |
| PAT | Optional optional local PAT file under `~/.config/pass-cli/` (mode 600, never commit) (mode 600); grant vault **viewer** for PAT |
| PAT + `pass://` vault id | PAT share id ≠ user vault id → **422**; use [`scripts/pass-cli-chezmoi.sh`](../scripts/pass-cli-chezmoi.sh) as `[protonPass] command` |
| Precheck | `scripts/topgrade-precheck.sh` (pass-cli session + SSH agent; Keychain `-25308` over SSH → warn/continue; wired as topgrade `[pre_commands]`). The GUI agent is `launchctl getenv SSH_AUTH_SOCK`, then the `/var/run` and `/private/tmp` launchd listener sockets. Intel also pins outdated formulae. |
| MAS over SSH | Skip via `scripts/topgrade-wrap.sh` (zsh `topgrade`). Do not put Apple ID password in `~/.config/topgrade.env`. GUI Terminal still runs `mas`. |
| Cursor extensions | `cursor --update-extensions` may print Node `[DEP0169]` (`url.parse()`). Cosmetic. `No extension to update` means the step finished with nothing to install. |

Details: [primary.md](./primary.md) (primary) · [secondary.md](./secondary.md) (secondary, soft Pass over SSH).

---

## 16. Zed editor (primary + secondary)

**Last sync:** 2026-08-05. Bundle ID: `dev.zed.Zed`. AeroSpace workspace: **code** (+ force-tile script for macOS native fullscreen — see [aerospace/README.md](./aerospace/README.md)).

Brew SoT: `cask "zed"` in `brewfile.home.machines`.

### Inventory

| | primary | secondary |
|--|--------|------|
| App | Zed **1.13.1** (arm64) | Zed **1.13.2** (x86_64) |
| Config | `~/.config/zed/settings.json` | same path, **md5-matched** after sync |
| Font | Hack Nerd Font (`Hack NF`) | installed via `font-hack-nerd-font` cask |
| Extensions | dockerfile, html, solarized, toml, xml | **same** (synced from primary `extensions/installed`) |
| CLI agent | brew `opencode` → `opencode acp` | same (`/usr/local/bin/opencode` on Intel) |
| ACP helpers | claude-agent-acp, codex-acp | same npm pins as Obsidian Agent Client |

### settings.json (shared behaviour)

Do **not** commit this file (contains LiteLLM / GPU-host tokens). Copy primary → secondary only over SSH.

| Area | Value |
|------|--------|
| Theme | **Solarized Dark** (needs **solarized** extension) |
| Font | **Hack NF** 16 / UI 16 |
| Keymap | VSCode |
| Panels | project / outline / collab / git → **right**; agent → **left** |
| Default agent model | configure providers in the UI / keychain; do not commit model IDs or keys |
| Agent servers | `claude-acp`, `gemini`, `codex-acp` (registry); **`opencode`** custom → `opencode acp` |
| Language models | Ollama + OpenAI-compatible LiteLLM (GPU host URLs) |
| Context server | `litellm-mcp` (GPU host MCP URL + bearer) |
| **Edit predictions** | **Codestral** (`edit_predictions.codestral` → `https://codestral.mistral.ai`, model `codestral-latest`) |
| Telemetry | diagnostics **off**, metrics **off** |
| Session | `trust_all_worktrees: true` |

### LLM providers in `settings.json` (required structure)

Zed does **not** store API keys in `settings.json` (keychain + env vars only). But providers must be listed under `language_models` with correct `api_url`s. **Do not** point built-in `"openai"` at LiteLLM — that hijacks the OpenAI provider. Use `openai_compatible` instead:

| Provider key | `api_url` | Env var (GUI) |
|--------------|-----------|----------------|
| `anthropic` | `https://api.anthropic.com` | `ANTHROPIC_API_KEY` |
| `openai` | `https://api.openai.com/v1` | `OPENAI_API_KEY` |
| `x_ai` | `https://api.x.ai/v1` | `XAI_API_KEY` |
| `deepseek` | `https://api.deepseek.com/v1` | `DEEPSEEK_API_KEY` |
| `mistral` | `https://api.mistral.ai/v1` | `MISTRAL_API_KEY` |
| `open_router` | `https://openrouter.ai/api/v1` | `OPENROUTER_API_KEY` |
| `openai_compatible.LiteLLM` | GPU host LiteLLM `/v1` | (key in URL headers / proxy) |
| `ollama` | GPU host Ollama | — |

**Keys (stable Zed does not auto-load a config `.env` for LLM providers):**

| File / tool | Role |
|-------------|------|
| `~/.config/zed/api-keys.env` | removed on 2026-12-31; keys now come from Keychain only |
| `~/.config/zed/launch-zed-with-keys.sh` → `~/.local/bin/zed-with-keys` | reads the keys from Keychain at runtime, exports them only to the Zed process, then runs `/Applications/Zed.app/Contents/MacOS/zed` |
| Keychain | Internet password `server=<api_url>`, `account=Bearer` (what the Settings UI writes) |
| `with-ai-key` in `dot_zshrc` | Opt-in shell function. `with-ai-key OPENAI_API_KEY command ...` reads Proton Pass first, using the gitignored `scripts/pass-env-map.local` map, and sets the named variable only for that command. The macOS Keychain is the fallback when `pass-cli` is missing, fails, or has no mapping. It exports nothing into the shell. `ANTHROPIC_AUTH_TOKEN` uses the OpenRouter map entry. |

Since 2026-12-31 the LaunchAgent `com.axelquack.zed-api-keys` is disabled, so Dock/`open -a Zed` gets no keys from the launchd environment. See [runbooks/launchd-api-keys.md](runbooks/launchd-api-keys.md). Prefer:

```bash
zed-with-keys
```

Or paste keys once in **Settings → AI → LLM Providers** so Keychain is owned by Zed.

The Obsidian Agent Client plugin calls `~/.config/codex/launch-acp-with-env.sh` and `~/.config/mistral-vibe/launch-acp-with-env.sh`. Both already load the key with `pass-cli` first, using the gitignored `scripts/pass-env-map.local`, and fall back to the Keychain. They are not chezmoi-managed, so they are not copied into this repo. Zed's `agent_servers` does not call either launcher.

`scripts/goose-with-pass.sh` starts Goose with `COHERE_API_KEY` and `OPENCODE_GO_API_KEY` from `pass-cli`, for that process only. Goose reads provider environment variables before its own store. `OPENCODE_API_KEY` and `OPENCODE_ZEN_API_KEY` remain in `~/.config/goose/secrets.yaml` and the `goose` Keychain item, pending migration to Pass. Neither of those stores held SuperGrok OAuth tokens. Goose 1.45.0 got HTTP 400 from OpenCode Go because the `x-opencode-session` header was missing; Goose 1.63.0 sends it through `session_id_header_override`. If OpenCode's legacy `auth.json` has an xAI OAuth credential, `scripts/sync-goose-from-opencode.sh` copies it to `~/.config/goose/xai_oauth/tokens.json` and tries to refresh it; otherwise it skips the import. The script no longer writes API keys to Goose's `secrets.yaml` or Keychain item.

`~/.zshenv` does not load `~/.config/zed/api-keys.env`. That file must not be sourced from global shell startup. A command that still needs one of these variables should use `with-ai-key`.

**Agent model IDs must exist in this Zed build** — use IDs the current Zed release accepts (mismatch → “provider not configured or does not support the configured model”).

### Dependencies on secondary (after install)

```bash
# already done 2026-08-05 if brew/fnm present
brew install --cask zed font-hack-nerd-font
# ACP agents (same as scripts/install-npm-acp-agents.sh)
eval "$(fnm env)"; fnm default 24
npm install -g @agentclientprotocol/claude-agent-acp@0.68.0 \
  @agentclientprotocol/codex-acp@1.3.0
```

OpenCode on the secondary host: see **§12**. Re-authenticate providers in each app after setup; do not copy auth files into git.

### Re-sync from primary

```bash
# settings
scp ~/.config/zed/settings.json secondary.local:~/.config/zed/settings.json

# extensions (tar; rsync path-with-spaces is flaky on some hosts)
tar -C "$HOME/Library/Application Support/Zed/extensions" -cf - installed index.json \
  | ssh secondary.local 'tar -C "$HOME/Library/Application Support/Zed/extensions" -xf -'
```

### First launch on secondary

1. Quit Zed fully if open (⌘Q).  
2. Open Zed — confirm **Solarized Dark** + **Hack NF**.  
3. Agent panel: preferred local agents available after sign-in.  
4. If theme missing: Extensions → install **Solarized**.  
5. Prefer quit **windowed** so AeroSpace force-tile is less needed next open.

### Verify

```bash
ssh secondary.local 'python3 - <<"PY"
import json
from pathlib import Path
d=json.loads(Path.home().joinpath(".config/zed/settings.json").read_text())
assert d["theme"]=="Solarized Dark"
assert d["buffer_font_family"]=="Hack NF"
assert d["agent"]["default_model"]["provider"]=="x_ai"
print("OK", list(Path.home().joinpath("Library/Application Support/Zed/extensions/installed").iterdir()))
PY'
```

---

## 17. How to re-compare

```bash
# Applications
ls -1 /Applications | sed 's/\.app$//' | sort -f

# Homebrew
brew list --cask | sort
brew list --formula | sort
brew leaves | sort
brew services list

# Mac App Store
mas list

# Parallels specifically
brew list --cask parallels 2>/dev/null || echo "parallels cask: not installed"
ls -ld "/Applications/Parallels Desktop.app"
prlctl --version 2>/dev/null || true
mdls -name kMDItemVersion -name kMDItemCFBundleIdentifier "/Applications/Parallels Desktop.app"
```

Normalize when diffing names: `JDownloader2` ≡ `JDownloader 2`, `Protect` ≡ UniFi Protect.

Install missing SoT packages:

```bash
brew bundle --file="$(chezmoi source-path)/brewfile.home.machines"
```

Optional cleanups / catch-up:

```bash
# secondary — Syncthing (secondary only; never on primary)
brew install syncthing && brew services start syncthing

# secondary — drop old Colima data if unused
rm -rf ~/.colima
```

---

## Related docs

- [primary.md](./primary.md) — primary host notes
- [secondary.md](./secondary.md) — secondary host notes
- [aerospace/WORKSPACES.md](./aerospace/WORKSPACES.md) — workspace / float map
- [../brewfile.home.machines](../brewfile.home.machines) — package SoT
- [../dot_config/topgrade.toml](../dot_config/topgrade.toml) — disabled steps (Colima, containers, Hermes Agent, …)
- [../README.md](../README.md) — setup overview
