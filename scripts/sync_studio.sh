#!/bin/sh
# Point both Studios (Rojo serves ../Outbreak-studio on port 34872) at origin/main + the given pushed branches, merged
# locally, so parallel agents test their work together (skill dawn-lead-overnight). Never edit Outbreak-studio by hand.
# Usage: sh scripts/sync_studio.sh lead/zombie-ai lead/map2-polish     (no args = plain origin/main)
# Doc conflicts (vault/, assets/, *.md) take the branch side; a code conflict aborts with exit 2: tell the lead.
cd "$(dirname "$0")/../../Outbreak-studio" || exit 1
git fetch -q origin
git checkout -q --detach --force origin/main
for b in "$@"; do
  git rev-parse -q --verify "refs/remotes/origin/$b" >/dev/null || { echo "skip $b (not pushed)"; continue; }
  if ! git -c user.name=lead -c user.email=lead@local merge -q --no-edit "origin/$b" >/dev/null 2>&1; then
    for f in $(git diff --name-only --diff-filter=U); do
      case "$f" in
        vault/*|assets/*|*.md) git checkout -q --theirs "$f"; git add "$f" ;;
        *) echo "CONFLICT $f (code) in $b"; git merge --abort; exit 2 ;;
      esac
    done
    git -c user.name=lead -c user.email=lead@local commit -qm "local studio merge $b" || exit 3
  fi
done
git log --oneline -1
