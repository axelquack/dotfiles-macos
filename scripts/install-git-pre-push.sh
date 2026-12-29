#!/usr/bin/env bash
# Install the global gitleaks pre-push hook into repositories whose local
# core.hooksPath points at their own hooks directory (for example .githooks).
# Those repositories never consult the global core.hooksPath, so a small
# wrapper is placed at <local hooks dir>/pre-push. The wrapper calls
# ~/.config/git/hooks/pre-push and is listed in the repository's
# .git/info/exclude, so it stays untracked and is never committed.
#
# Existing pre-push hooks that are not our wrapper are left untouched and
# reported; the global hook chains to a wrapper, and a foreign hook keeps
# running as before (without the gitleaks scan) until it is integrated.
#
# Usage: scripts/install-git-pre-push.sh [repo ...]
# Default: every git repository directly under ~/Developer/Projects.

set -uo pipefail

marker="chezmoi-global-pre-push-wrapper"
global_hook="$HOME/.config/git/hooks/pre-push"

repos=("$@")
if [ "${#repos[@]}" -eq 0 ]; then
  for d in "$HOME"/Developer/Projects/*/; do
    repos+=("${d%/}")
  done
fi

write_wrapper() {
  cat <<'EOF'
#!/usr/bin/env bash
# chezmoi-global-pre-push-wrapper (managed by dotfiles-macos scripts/install-git-pre-push.sh)
# Local core.hooksPath shadows the global hooks directory, so this wrapper
# hands the push to the global gitleaks pre-push hook.
global_hook="$HOME/.config/git/hooks/pre-push"
if [ ! -x "$global_hook" ]; then
  echo "pre-push: global hook $global_hook missing; refusing to push without a secret scan." >&2
  exit 1
fi
export GLOBAL_PRE_PUSH_REPO_HOOKS_DIR="$(cd "$(dirname "$0")" && pwd)"
exec "$global_hook" "$@"
EOF
}

for repo in "${repos[@]}"; do
  git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || continue
  local_hp="$(git -C "$repo" config --local --get core.hooksPath || true)"
  wt_hp="$(git -C "$repo" config --worktree --get core.hooksPath 2>/dev/null || true)"
  hp="${wt_hp:-$local_hp}"
  name="$(basename "$repo")"
  if [ -z "$hp" ]; then
    echo "$name: no local core.hooksPath; uses global hook directly"
    continue
  fi
  case "$hp" in
    /*) dir="$hp" ;;
    "~/"*) dir="$HOME/${hp#~/}" ;;
    *) dir="$(git -C "$repo" rev-parse --show-toplevel)/$hp" ;;
  esac
  if [ "$dir" = "$HOME/.config/git/hooks" ]; then
    echo "$name: local core.hooksPath already is the global hooks dir"
    continue
  fi
  target="$dir/pre-push"
  if [ -e "$target" ] && ! head -n 5 "$target" 2>/dev/null | grep -q "$marker"; then
    # Keep the repository's own hook; the global hook runs it after the scan.
    if [ -e "$dir/pre-push.repo-hook" ]; then
      echo "$name: $hp/pre-push.repo-hook already exists; left $hp/pre-push untouched"
      continue
    fi
    rel_target="${target#"$(git -C "$repo" rev-parse --show-toplevel)"/}"
    if git -C "$repo" ls-files --error-unmatch -- "$rel_target" >/dev/null 2>&1; then
      echo "$name: $hp/pre-push is tracked by git; left untouched (integrate it by hand)"
      continue
    fi
    mv "$target" "$dir/pre-push.repo-hook"
    echo "$name: moved existing $hp/pre-push to $hp/pre-push.repo-hook (chained after gitleaks)"
  fi
  mkdir -p "$dir"
  write_wrapper > "$target"
  chmod +x "$target"
  rel="${target#"$(git -C "$repo" rev-parse --show-toplevel)"/}"
  if ! git -C "$repo" ls-files --error-unmatch -- "$rel" >/dev/null 2>&1; then
    excl="$(git -C "$repo" rev-parse --git-path info/exclude)"
    case "$excl" in /*) ;; *) excl="$repo/$excl" ;; esac
    mkdir -p "$(dirname "$excl")"
    grep -qxF "/$rel" "$excl" 2>/dev/null || printf '/%s\n' "$rel" >> "$excl"
    if [ -e "$dir/pre-push.repo-hook" ] && ! git -C "$repo" ls-files --error-unmatch -- "$rel.repo-hook" >/dev/null 2>&1; then
      grep -qxF "/$rel.repo-hook" "$excl" 2>/dev/null || printf '/%s\n' "$rel.repo-hook" >> "$excl"
    fi
  fi
  echo "$name: wrapper installed at $hp/pre-push"
done

if [ ! -x "$global_hook" ]; then
  echo "warning: $global_hook is not installed yet (run chezmoi apply on that path)" >&2
fi
