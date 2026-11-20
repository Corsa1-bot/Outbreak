# Outbreak — Roblox game

## How code reaches Studio
- Scripts live as files under `src/` and Rojo syncs them into Studio (`rojo serve`, then Connect in the Rojo plugin).
  - `src/server` → ServerScriptService.Server
  - `src/client` → StarterPlayer.StarterPlayerScripts.Client
  - `src/shared` → ReplicatedStorage.Shared
- Map, models, UI layout and anything that isn't a script live in the **Team Create place**, not in Git. Never put scripts there directly: write them in `src/`.
- Naming: `*.server.luau` = Script, `*.client.luau` = LocalScript, `*.luau` = ModuleScript, `init.luau` = a folder becomes that script.

## Two Claudes working at once
- Each Claude works in its **own git worktree on its own branch** (never directly on `main`).
- Before starting a task: `git fetch origin && git merge origin/main` so you build on the other Claude's merged work.
- Check `TASKS.md` before editing: only edit folders your lane owns. Shared files (`src/shared/Config.luau`, `src/shared/Remotes.luau`) need a claim line in TASKS.md first.
- When a task is done: push the branch and open a PR to `main` (`gh pr create --fill`). Merge with squash.
- A Stop hook (`scripts/autopush.ps1`) auto-commits and pushes your branch at the end of each turn. It never pushes `main`.
- Testing: Rojo uses port 34872 by default. If both worktrees serve at once, the second runs `rojo serve --port 34873`, and Studio connects to one at a time.

## Style
- Short scripts, one job per module. Server checks everything the client asks for.
