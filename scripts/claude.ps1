# Start a Claude for one lane in its own worktree + branch.
#   .\scripts\claude.ps1 -Lane A -Task infection   (main account)
#   .\scripts\claude.ps1 -Lane B -Task hud         (second account)
# Lane B uses its own login folder (~\.claude-b), so the two accounts never clash.
param(
    [Parameter(Mandatory)][ValidateSet('A', 'B')][string]$Lane,
    [Parameter(Mandatory)][string]$Task,
    [switch]$Auto
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$tree = Join-Path (Split-Path $repo -Parent) "Outbreak-$Lane"
$branch = "claude-$($Lane.ToLower())/$Task"

git -C $repo fetch origin -q
if (-not (Test-Path $tree)) {
    git -C $repo worktree add --no-track $tree -b $branch origin/main
} else {
    # Reuse the lane's folder; start the new task from the latest main
    if (git -C $tree status --porcelain) { throw "Outbreak-$Lane has uncommitted changes. Finish or commit them first." }
    git -C $tree switch --no-track -c $branch origin/main
}

if ($Lane -eq 'B') { $env:CLAUDE_CONFIG_DIR = Join-Path $HOME '.claude-b' }
$port = if ($Lane -eq 'A') { 34872 } else { 34873 }
Write-Host "Lane $Lane on $branch in $tree  (rojo serve --port $port)" -ForegroundColor Cyan
Set-Location $tree
if ($Auto) { claude --permission-mode bypassPermissions } else { claude }
