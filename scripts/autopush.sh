#!/usr/bin/env bash
# Stop hook (Mac/Linux twin of autopush.ps1): commit and push the current branch
# at the end of a Claude turn. Skips main so lanes only ever meet through PRs.
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
if [ -z "$branch" ] || [ "$branch" = "HEAD" ] || [ "$branch" = "main" ]; then exit 0; fi
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
  git add -A
  git commit -q -m "wip: auto-save ($branch)"
fi
git push -u origin "$branch" -q 2>/dev/null
exit 0
