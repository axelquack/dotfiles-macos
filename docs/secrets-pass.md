# Secrets: Proton Pass + chezmoi (public-repo guide)

This repository is **public**. It documents **patterns and scripts**, not your private inventory.

**Goal:** Proton Pass is the only vault. Chezmoi and scripts **materialize** secrets onto disk.  
CLI name: **`pass-cli`** (not `proton-cli`).

---

## Architecture

```text
Proton Pass (your vault — never committed)
  ├── SSH Host Config (note)     ──chezmoi──►  ~/.ssh/config.local
  ├── Git Identity (login)       ──chezmoi──►  ~/.gitconfig name/email
  ├── SSH key items (ssh_key)    ──bootstrap──► ~/.ssh/id_*
  ├── API logins                 ──script──►   ~/.zshrc.local
  ├── IMAP app passwords         ──script──►   ~/.config/himalaya/config.toml
  └── Fritz Box (SIP, <host>)    ──GUI only──► Telephone Keychain
                                               (cache; app cannot read Pass)

Local only (never git)
  ├── pass-cli login session
  ├── ~/.config/chezmoi/chezmoi.toml   (vault + item IDs; mode 600)
  ├── scripts/pass-ssh-key-map.local   (basename → Pass title)
  ├── scripts/pass-env-map.local       (Pass title → ENV var)
  ├── scripts/himalaya-accounts.local  (addresses + Pass titles, no passwords)
  ├── scripts/hue.local                (optional Hue room / host / token)
  ├── ~/.config/himalaya/config.toml
  └── generated Mail.app .mobileconfig (passwords; delete after install)
```

Disk files after bootstrap are a **cache**. Re-run scripts after reinstall.

---

## What this public repo must not contain

| Forbidden in git | Where it belongs |
|------------------|------------------|
| Private keys, full public key lines | Pass + `~/.ssh/` |
| Vault / share / item **IDs** | `~/.config/chezmoi/chezmoi.toml` |
| LAN IPs, MACs, full host inventories | Private notes / `machine-*.md` / `machine-ssh-hosts.md` (gitignored) |
| Your Pass item title inventory with IPs | `pass-ssh-key-map.local` (gitignored) |
| Generated `~/.zshrc.local` | Home directory only |
| Himalaya `config.toml` / Mail.app `.mobileconfig` | Home directory / `~/.cache` only; never `password.raw` in git |
| Filled `himalaya-accounts.local` | gitignored (addresses + Pass titles) |
| Grok LAN MCP URLs | Local `chezmoi.toml` data (`grok_homeassistant_mcp_url`, `grok_twenty_mcp_url`) — optional; omit on hosts without those services |
| UniFi NAS SMB IPs | gitignored `scripts/smb-hosts.local` (example committed) |
| Hue bridge host / username | We Love Lights on the Mac, or gitignored `scripts/hue.local` (`hue.example` committed) |

Committed **examples** use placeholders only (`pass-ssh-key-map.example`, `pass-env-map.example`, `himalaya-accounts.example`).

---

## Pass item conventions (patterns, not your list)

Suggested naming (customize privately):

| Pattern | Type | Purpose |
|---------|------|---------|
| **SSH Host Config** | note | chezmoi → `config.local` |
| **Git Identity** | login | git name/email fields |
| **SSH Key — \<label\>** | ssh_key | import via `pass-cli item create ssh-key import` |
| API service logins | login | fields → env via `pass-env-map.local` |
| `{addr} (INWX Froxlor)` | login | hosted IMAP password; himalaya `password.command` |
| **Himalaya (Apple)** | login | iCloud app-specific password |
| **Himalaya (Google Mail)** | login | Gmail app password (not the Google account login) |
| **Fritz Box (SIP, \<host\>)** | login | Fritz LAN/WLAN IP-phone password for App Store **Telefon**. SoT is Pass; extra fields `intern` / `registrar`. Telephone Keychain (service `SIP: {registrar}`) is a local cache — paste in the app GUI so **Telephone** writes it. Never `security add-generic-password` (`-A` or `-T`; `apple-tool` partition → 401). Username is not the intern number. Private host facts: gitignored `machine-*.md` |

Prefer **labels without LAN IPs** in Pass titles when possible (e.g. `SSH Key — github`, not `SSH Key — host (192.168…)`). Existing IP-suffixed titles still work if listed only in your local map.

### SSH Host Config body (dual alias + IP)

Every fleet host in the Pass note should use **short name + `.local`** (and site FQDNs if any) **and** a reserved **`HostName` IPv4**. Do not rely on mDNS alone — travel-router / cross-subnet admin breaks `*.local` while unicast still works.

Public pattern and test recipe: **[ssh-hosts.md](./ssh-hosts.md)**.  
Private filled inventory (this Mac only): **`machine-ssh-hosts.md`** (gitignored; start from `machine-ssh-hosts.md.example`).

---

## One-time setup on a primary Mac

```bash
pass-cli login
cp scripts/pass-ssh-key-map.example scripts/pass-ssh-key-map.local
# Edit pass-ssh-key-map.local: map each ~/.ssh/id_* basename to a Pass title

./scripts/pass-import-ssh-keys.sh --dry-run
./scripts/pass-import-ssh-keys.sh
```

Import uses:

```bash
pass-cli item create ssh-key import \
  --vault-name Personal \
  --title "SSH Key — github" \
  --from-private-key ~/.ssh/id_ed25519_github
```

If a key file is passphrase-encrypted, re-import with `--password` if pass-cli warns the key was stored locked.

---

## New machine / reinstall

```bash
brew install pass-cli chezmoi
pass-cli login

# README Step 4: create ~/.config/chezmoi/chezmoi.toml (IDs from pass-cli list)
# and chmod 600 it (the file holds vault IDs and optional private data keys)
cp scripts/pass-ssh-key-map.example scripts/pass-ssh-key-map.local
# edit map to match your Pass titles

./scripts/bootstrap-secrets-from-pass.sh --agent-load --with-zshrc-local
```

**Keys only:**

```bash
./scripts/bootstrap-secrets-from-pass.sh --keys-only
```

Restored SSH private and public keys end with exactly one newline, so OpenSSH can read them. Private keys keep mode 600. If an earlier bootstrap restored keys without that newline, re-run the keys-only command with the fixed version.

**Shell API keys:**

`scripts/pass-write-zshrc-local.sh` is retired. It used to write Pass values into `~/.zshrc.local`. It now exits with an error and writes nothing. Use the opt-in function `with-ai-key VAR command ...`, which reads `pass-cli` first through the gitignored `scripts/pass-env-map.local` and falls back to the macOS Keychain.

---

## Day-to-day

| Task | Command |
|------|---------|
| Edit SSH hosts | Edit Pass **SSH Host Config** → `chezmoi apply` → refresh private `machine-ssh-hosts.md` if needed |
| Ensure SSH agent (preferred) | `./scripts/ensure-ssh-agent.sh` — idempotent; uses `pass-cli ssh-agent load` when empty |
| Agent load keys (manual) | `pass-cli ssh-agent load --vault-name Personal` |
| Before topgrade / cold session | `pass-cli login` in a **GUI** Terminal if needed, then ensure-ssh-agent |
| SSH alias policy | [ssh-hosts.md](./ssh-hosts.md) (public) · `machine-ssh-hosts.md` (private IPs) |

**Session lifetime:** `pass-cli login` and agent load are **not** permanent. Same login session usually keeps working; after reboot / logout / empty `ssh-add -l`, re-login (if needed) and run `ensure-ssh-agent.sh`. Do not install a LaunchAgent that auto-unlocks Pass (keeps intentional GUI unlock). See [AGENTS.md](../AGENTS.md) § Pass session + SSH agent.

**Do not** hand-edit `~/.ssh/config.local` long-term — chezmoi overwrites it.

### Grok TUI (`~/.grok/config.toml`)

Policy file is chezmoi-managed (`dot_grok/config.toml.tmpl`). Default model is `grok-4.7` and default reasoning effort is `medium`. MCP **tokens** are loaded per process from Proton Pass (see below; never git). The optional Home Assistant MCP URL belongs in **local** `~/.config/chezmoi/chezmoi.toml` `[data]`:

```toml
grok_homeassistant_mcp_url = "http://HOMEASSISTANT_HOST/api/mcp"
grok_twenty_mcp_url        = "http://TWENTY_HOST:3000/mcp"
```

Omit a key on a machine that does not use that server.

**Twenty CRM MCP (added 2026-11-17).** The template renders `[mcp_servers.twenty]` only when `grok_twenty_mcp_url` is set. It sends `Authorization = "Bearer ${MCP_TWENTY_AUTH_TOKEN}"`. The token is a Twenty API key bound to a custom read-only role (read all records; no update, delete, settings, tools, or user/agent assignment). It is created server-side, never in the browser, and stored in Pass as a login item (key in the password field). Map it locally in `scripts/pass-env-map.local` as `<Pass title>|MCP_TWENTY_AUTH_TOKEN|password` . The key expires after 90 days; when Axel rotates it, update Pass. Grok and Cursor read it from there.

**Cursor (`~/.cursor/mcp.json`) is not chezmoi-managed.** Cursor supports `${env:NAME}` in `url` and `headers`, but `envFile` works only for stdio servers, and a Dock-launched Cursor does not inherit the zsh environment. Until 2026-12-31 remote MCP entries in the local `mcp.json` held the bearer value directly (see the pass-cli section below for the current setup); keep that file at mode 600 and never copy it into this repo. Fill it from Pass without printing the token, e.g. `TW=$(pass-cli item view --vault-name VAULT --item-title "TITLE" --field password) jq '.mcpServers.twenty = {url: "http://TWENTY_HOST:3000/mcp", headers: {Authorization: ("Bearer " + env.TW)}}'` into a temp file, then replace `mcp.json`. Check with `cursor-agent mcp list`. Auth for Grok itself is `grok login` (OAuth), not `XAI_API_KEY`. The template does not include Zapier, Penpot, Agent Zero or Elgato MCP servers.

### pass-cli per-process MCP secrets (2026-12-31)

Approved by Axel at 16:30 CET: "Yes, Mara ports items 5-7 to pass-cli". Covered MCP tokens are loaded per process from Proton Pass CLI instead of from global shell startup. Names only below.

**Loader.** `scripts/mcp-pass-env.sh` is installed as `~/.local/libexec/mcp-pass-env.sh`. Usage: `mcp-pass-env.sh <command> [args...]`.

- The covered names come from `pass://` references in the local `~/.config/pass-cli/mcp-refs.env` (mode 600, references only): `HOMEASSISTANT_MCP_TOKEN`, `CONTEXT7_API_KEY`, `MCP_SEARXNG_AUTH_TOKEN`, `SEARXNG_MCP_TOKEN`, `PENPOT_MCP_TOKEN`, `MCP_TWENTY_AUTH_TOKEN`, `RAINDROP_MCP_TOKEN`, `AGENTZERO_MCP_TOKEN`, `OPENCODE_GO_API_KEY`, `MCP_PLAYWRIGHT_AUTH_TOKEN`, `PLAYWRIGHT_MCP_TOKEN`, `PENPOT_OLARES_MCP_TOKEN`. See `scripts/mcp-refs.env.example`. The same new mappings are recorded in the gitignored `scripts/pass-env-map.local`. A local reference file may also name other keys. The loader exports the names that file lists.
- `pass-cli run` replaces the child command's standard input and output with pipes, and it masks secrets on those streams. The loader therefore uses `pass-cli run` only as a short child that writes the injected values to a mode-600 temporary file. It then exports those values in the original process, deletes the file, and replaces itself with the command. The command keeps the terminal it was started on. A fresh Grok TUI started as the `pass-cli run` child drew nothing and waited on `read`.
- `XAI_API_KEY` is exported only when the command name is `opencode`. Grok uses SuperGrok OAuth. When the command is the Grok CLI, or the saved symlink `grok.symlink-pre-passcli-*`, the loader execs it with argv0 `grok`, so Herdr still classifies the pane as Grok.
- On 2026-12-31 at 17:46 CET, Axel gave a one-time approval to store the six previously missing names in Proton Pass. An existing matching OpenCode field is reused for `OPENCODE_GO_API_KEY`; the others are hidden fields in a new custom item, and the two Playwright names share one field.
- The former plaintext files were renamed to `~/.grok/.env.pre-passcli-2026-12-31` and `~/.config/opencode/.env.pre-passcli-2026-12-31` (mode 600). They are not loaded. Delete them only after Axel confirms.
- The loader has no plaintext fallback. If `pass-cli` is missing or fails (for example a logged-out session), the launch fails. Axel signs in to Pass again if needed.

**Callers.**

- `~/.grok/bin/grok` is a wrapper (`scripts/grok-pass-wrapper.sh`) around the original symlink, kept as `~/.grok/bin/grok.symlink-pre-passcli-2026-12-31`. Herdr panes start `grok` from `~/.grok/bin`, so new pane launches use the wrapper. A Grok update may replace the wrapper with a symlink again; reinstall it with `cp scripts/grok-pass-wrapper.sh ~/.grok/bin/grok`. Running panes keep their old environment until restarted.
- `~/.config/opencode/launch-acp-with-env.sh` (`scripts/opencode-launch-acp-with-env.sh`) calls the loader instead of sourcing the legacy files.
- Grok Build desktop (the Cursor-based app, `~/.cursor/mcp.json`): `homeassistant`, `searxng-haumea`, `twenty`, `raindroptest` and `playwright-haumea` all use `Bearer ` env references. Start the app with `~/.local/bin/grok-build-with-pass` (`scripts/grok-build-with-pass.sh`) after quitting it; a Dock launch does not get the variables, and those five servers then fail to connect. `cursor-agent` from a terminal needs `~/.local/libexec/mcp-pass-env.sh cursor-agent ...`.

**Global startup.** `~/.zshenv` no longer sources `~/.config/opencode/.env`, and `~/.zshrc.local` (not chezmoi-managed) no longer sources `~/.grok/.env`. Fresh shells no longer carry these variables. Tools that relied on the global variables and have no wrapper, such as a bare `opencode` or Goose started from a shell, no longer see them.

### OpenAI, Mistral and xAI keys (2027-01-01)

Approved by Axel at 17:27 CET: "Fix Everything". Names only.

- The per-process loader now also unsets OPENAI_API_KEY and MISTRAL_API_KEY, then loads them from Proton Pass references in the local refs file. OpenAI uses the working Zed field. Mistral uses the Codestral Zed field. This replaces revoked values that long-running GUI processes can still inherit. A clean login shell does not export those revoked values.
- XAI_API_KEY is stored in a dedicated Proton Pass item, field XAI_API_KEY, copied from the macOS Keychain. It is mapped in the gitignored scripts/pass-env-map.local. On 2027-01-01 it was not added to the shared loader refs, because the grok wrapper uses that loader and Grok uses SuperGrok OAuth. Since 2027-01-02 the shared loader loads it only for OpenCode (see below). ~/.zshrc.local still unsets XAI_API_KEY.
- Zed, Codex and Mistral launchers now ignore an inherited value and load Proton Pass first, then Keychain. The Zed launcher also loads XAI_API_KEY for the Zed process only.
- The Pass field API Key (OpenCode) was not referenced by the local maps or wrappers, so nothing was repointed. No Pass item or field was deleted.

Live changes on the primary Mac, outside chezmoi:

- OpenCode: the opencode-go whitelist replaces glm-5.2 and kimi-k2.7-code, which OpenCode Go no longer lists, with glm-5.3 and kimi-k3.1-pro.
- Zed: added agent_servers.grok-build, a custom ACP server that starts ~/.config/grok/launch-acp-with-env.sh (grok agent stdio, SuperGrok OAuth). The live settings file keeps no LiteLLM token. The litellm-mcp context server is disabled, and the unreachable LiteLLM and Ollama language-model entries were removed; the original file is backed up with mode 600.
- Obsidian Agent Client: the Grok Build preset now uses the absolute path of the same Grok launcher. Codex and Mistral start through their Pass launchers without an Obsidian secret ID. Claude Code starts through a new ~/.config/claude/launch-acp-with-env.sh, which loads ANTHROPIC_API_KEY from Proton Pass.
- Some running applications still carry the revoked OpenAI and Mistral values from before the launchd cleanup. No startup file sets them; restarting those applications clears them.

OpenCode Go models in Goose and Grok CLI (2027-01-01): the retired models glm-5.2 and kimi-k2.7-code are replaced by glm-5.3 and kimi-k3.1-pro in the Goose provider oc_go and in the Grok CLI. Goose context limits now match the limits reported by OpenCode Go: 1000000 for glm-5.3 and 1048576 for kimi-k3.1-pro. The corresponding Grok aliases are oc-go-glm-5-3 and oc-go-kimi-k3-1-pro. The x-opencode-session header settings are unchanged.

### OpenCode xAI API key (2027-01-02)

Covered by Axel's 2027-01-01 instruction at 17:27 CET: "Fix Everything".

- The local ~/.config/pass-cli/mcp-refs.env now contains XAI_API_KEY, pointing to the XAI_API_KEY field of the dedicated Proton Pass item. It is still references only and must not be committed.
- scripts/mcp-pass-env.sh loads XAI_API_KEY only when the launched command is named opencode. For every other command, including the Grok CLI and Grok Build wrappers, it omits that line from the references passed to the short `pass-cli run` child. Those commands keep using SuperGrok OAuth. The command itself is exec'd afterwards on the original terminal, so a fresh Grok tab is not left on a pipe.
- The live, unmanaged ~/.config/opencode/opencode.jsonc sets provider.xai.options.apiKey to {env:XAI_API_KEY}.
- The stale xAI OAuth credentials were removed from OpenCode's legacy ~/.local/share/opencode/auth.json and from the credential table in ~/.local/share/opencode/opencode.db, which OpenCode v2 uses. Both were backed up locally outside the repository. Other providers were left unchanged.
- The ACP launcher ~/.config/opencode/launch-acp-with-env.sh gets the key through this loader without changes. For the terminal CLI, use ~/.local/libexec/mcp-pass-env.sh opencode --standalone ...; a bare opencode still does not load Proton Pass secrets, and the shared background service keeps the environment it started with.
- ~/.zshrc.local is unchanged and still unsets XAI_API_KEY. Nothing exports it globally. Already running OpenCode ACP processes need to be restarted to pick up the key.
- Install only the changed loader manually: cp scripts/mcp-pass-env.sh ~/.local/libexec/mcp-pass-env.sh. This is already installed on the primary Mac.

### Goose

`scripts/goose-with-pass.sh` starts Goose with mapped provider keys for that process only. Goose reads provider environment variables before its own store.

- `COHERE_API_KEY` and `OPENCODE_GO_API_KEY` come from Proton Pass through `scripts/goose-with-pass.sh` and the gitignored `scripts/pass-env-map.local`. Both were removed from `~/.config/goose/secrets.yaml` and the Goose Keychain item (`service=goose`, `account=secrets`).
- `OPENCODE_API_KEY` and `OPENCODE_ZEN_API_KEY` are still in Goose's own store (`secrets.yaml`, mode 600, and the Goose Keychain item) and are pending migration to Pass.
- Neither of those Goose stores held SuperGrok OAuth tokens.
- The previous HTTP 400 issue with OpenCode Go no longer occurs on Goose 1.63.0.

`scripts/sync-goose-from-opencode.sh` reads OpenCode's legacy `auth.json`. If that file contains an xAI OAuth credential with both access and refresh tokens, the script copies them into the separate file `~/.config/goose/xai_oauth/tokens.json` (mode 600), tries to refresh them, and saves refreshed tokens back to that file and to OpenCode `auth.json`. Otherwise it warns and skips the import. It no longer copies or writes API keys to `secrets.yaml` or the Goose Keychain item; it only warns that it skipped them.

**Versions (2026-12-31):** Goose CLI `~/.local/bin/goose` is 1.63.0, upgraded from 1.45.0 using the official Goose GitHub release. Goose Desktop is also 1.63.0. The previous CLI binary is backed up outside this repository at `~/.local/bin/goose.1.45.0.bak`.

Goose 1.45.0 got HTTP 400 from OpenCode Go because the `x-opencode-session` header was missing. On Goose 1.63.0, the custom providers `oc_go` and `oc_go_qwen` send the current session ID as `x-opencode-session` through `"session_id_header_override": "x-opencode-session"` (supported since 1.51.0). Without `session_id_header_override`, a custom provider does not send `x-opencode-session`; upgrading alone does not add it. The static fallback was removed because both the CLI and Desktop run 1.63.0. Keep `session_id_header_override`. One-shot tests through `scripts/goose-with-pass.sh` succeeded for `oc_go`, `oc_go_qwen` and `cohere_oai`. Isolated tests of `oc_go` and `oc_go_qwen` also succeeded without the static header. Live chezmoi-managed provider files lose that header on the next `chezmoi apply` after this change is merged.

### Optional `pass-cli inject`

```text
{{ pass://VaultName/ItemTitle/field }}
```

URL-encode awkward titles. Prefer the opt-in `with-ai-key` function + local map over committing personal inject templates. `pass-write-zshrc-local.sh` is retired.

---

## Scripts

| Script | Purpose |
|--------|---------|
| `pass-import-ssh-keys.sh` | Local `~/.ssh` → Pass (map file required) |
| `bootstrap-secrets-from-pass.sh` | Pass → disk keys + chezmoi |
| `goose-with-pass.sh` | Run Goose with mapped provider keys from Pass, for one process |
| `sync-goose-from-opencode.sh` | Conditionally import and refresh xAI OAuth into `~/.config/goose/xai_oauth/tokens.json`; does not write API keys |
| `pass-write-zshrc-local.sh` | Retired. Exits with an error and writes nothing. Use `with-ai-key` |
| `pass-cli-chezmoi.sh` | chezmoi wrapper when PAT share IDs differ |
| `ensure-ssh-agent.sh` | Idempotent `pass-cli ssh-agent load` when agent empty |
| `check-secrets.sh` | Pre-push scan for this public repo |
| `mount-unifi-smb.sh` | SMB mounts; IPs from gitignored `smb-hosts.local` |
| `himalaya-setup.sh` | himalaya-tui + config.toml from `himalaya-accounts.local`; optional Mail.app profile |

---

## Related

- [AGENTS.md](../AGENTS.md) — public agent instructions  
- [SECURITY.md](../SECURITY.md) — what never to commit  
- [machine.md.example](../machine.md.example) — private per-host brief (gitignored when filled)
- [himalaya.md](./himalaya.md) — Himalaya CLI/TUI + Mail.app extra IMAP (local generation)  
