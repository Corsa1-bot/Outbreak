# Stop hook: commit and push the current branch at the end of a Claude turn.
# Skips main so the two Claudes only ever meet through PRs.
$ErrorActionPreference = 'SilentlyContinue'
$branch = git rev-parse --abbrev-ref HEAD
if (-not $branch -or $branch -eq 'HEAD' -or $branch -eq 'main') { exit 0 }
if (-not (git status --porcelain)) {
    # Nothing new, but push any commits Claude made itself
    git push -u origin $branch -q 2>$null
    exit 0
}
git add -A
git commit -q -m "wip: auto-save ($branch)"
git push -u origin $branch -q 2>$null
exit 0
