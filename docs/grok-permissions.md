# Grok CLI permissions

The global Grok config (`dot_grok/config.toml.tmpl`, rendered to `~/.grok/config.toml`) runs agents in `always-approve`. Three layers decide what still stops for a person:

1. **Deny**: the global `PreToolUse` hook (`dot_grok/hooks/pre-tool-guard.json`, script in grok-bot-stack) blocks power actions, force-pushes and `.env` reads. Deny always wins.
2. **Allow**: a read-only command allowlist in `[permission] allow` (added 2026-12-31): `ls`, `pwd`, `cat`, `head`, `tail`, `wc`, `rg`, `grep`, `stat`, `file`, `which`, `git status/log/diff/show/branch/remote -v/rev-parse`, and `gh` reads (`issue view/list`, `pr view/list/diff/checks`, `run list/view`, `repo view`, `label list`). No `gh api`, because it can write.
3. **Held for a person**: even in always-approve, Grok holds a shell command when it cannot tell which file a write goes to (for example `cd dir && ... > "$(basename "$f")"`), because the target might be a protected path such as hooks, `.git/config`, shell startup files, `.ssh`, `/etc` or MCP config. An allow rule cannot lift that. The rulebook therefore asks agents to write scratch files only to literal paths.

What the allowlist changes: in always-approve these commands already run without a prompt. The allowlist matters when a session runs in `ask` or `auto` mode (for example after Shift+Tab), so read-only inspection never stalls a pane there.

Rules are read when a session starts; running sessions pick them up on their next restart. Do not `chezmoi apply` this file while the template and the live file differ in other sections (Grok rewrites the live file). The block was added to the live file directly on 2026-12-31.
