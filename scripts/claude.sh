#!/usr/bin/env bash
# Start a Claude for one lane in its own worktree + branch (Mac/Linux twin of claude.ps1).
#   scripts/claude.sh A infection
#   scripts/claude.sh B hud --auto
set -euo pipefail
lane="${1:-}"; task="${2:-}"; auto="${3:-}"
case "$lane" in A|B) ;; *) echo "usage: scripts/claude.sh A|B <task> [--auto]" >&2; exit 1;; esac
[ -n "$task" ] || { echo "usage: scripts/claude.sh A|B <task> [--auto]" >&2; exit 1; }

repo="$(cd "$(dirname "$0")/.." && pwd)"
tree="$(dirname "$repo")/Outbreak-$lane"
lower=$(echo "$lane" | tr 'A-Z' 'a-z')
branch="claude-$lower/$task"

git -C "$repo" fetch origin -q
if [ ! -d "$tree" ]; then
  git -C "$repo" worktree add --no-track "$tree" -b "$branch" origin/main
else
  # Reuse the lane's folder; start the new task from the latest main
  if [ -n "$(git -C "$tree" status --porcelain)" ]; then
    echo "Outbreak-$lane has uncommitted changes. Finish or commit them first." >&2; exit 1
  fi
  git -C "$tree" switch --no-track -c "$branch" origin/main
fi

if [ "$lane" = "B" ] && [ -d "$HOME/.claude-b" ]; then export CLAUDE_CONFIG_DIR="$HOME/.claude-b"; fi
port=$([ "$lane" = "A" ] && echo 34872 || echo 34873)
echo "Lane $lane on $branch in $tree  (rojo serve --port $port)"
cd "$tree"
if [ "$auto" = "--auto" ]; then exec claude --permission-mode bypassPermissions; else exec claude; fi
