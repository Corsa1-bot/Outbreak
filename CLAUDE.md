# Outbreak (Roblox, co-op zombie wave survival)

## Vault
- **Read `vault/lessons.md` first, every task** (the core rules + a task table), then ONLY the `vault/lessons/<topic>.md` files your task's row names. Then `TASKS.md` (## Merge gate, ## Process) before any Studio work or PR.
- Every user correction: one line in the right `vault/lessons/<topic>.md` (cross-task rules in the core file) AND, if a reviewer could have caught it, a checklist line in `vault/review/<area>.md` + a line in `vault/review/log.md`, in the same turn. Subagents (playtest-reviewer, tester, builder…) read the core + their topics too.
- Keep the vault lean: `python tools/vault/size.py` before every PR; condense whatever it flags in the same PR (see the core file).
- A multi-step flow you had to work out (or did twice) becomes or updates a `.claude/skills/dawn-*` skill in the same PR, so the next task follows steps instead of rediscovering them.
- `vault/MEMORY.md` indexes the build vault. Read `vault/rules.md` before your first task, then ONLY the topic file the task needs.
- When you learn a lesson or the user decides something, add one terse line to the right vault file (UI ideas → `vault/ui.md` ideas log, decisions → `vault/game.md`, new asset ids → `assets/ids.md`). Commit it with your branch.

- Maps: build with the Blender skill `roblox-map-builder` (installed locally, never copy its files into this repo); Outbreak rules in `vault/map-building.md`.
- Map builds pass the pre-ship gate (`vault/preship.md`) before any upload or Play review; fix findings by class, map-wide.
- Map/visual work is done only after the `playtest-reviewer` agent PASSes it in Play (numbers first, then first-person captures of the changed area; `vault/review.md`). Add each new user complaint to `vault/review/log.md` + the matching checklist.

## Split agents (save tokens)
- You (Opus) = lead: design, architecture, tricky systems, reviewing, talking to the user.
- Delegate to Haiku agents in `.claude/agents/`:
  - `researcher`: web/API research, finding things in repo/vault, sound/asset searches.
  - `builder`: fully specified simple scripts, config tables, renames/moves, asset batches.
  - `tester`: Studio play tests + console checks.
- Delegate only self-contained work worth >~5 tool calls; give an exact spec (files, names, behaviour). Review what comes back before reporting done. Tiny edits: do them yourself.

## Code reaches Studio through Rojo
- `src/server` → ServerScriptService.Server, `src/client` → StarterPlayer.StarterPlayerScripts.Client, `src/shared` → ReplicatedStorage.Shared.
- `*.server.luau` Script, `*.client.luau` LocalScript, `*.luau` ModuleScript, `init.luau` folder-as-script.
- Map, models, UI instances live in the Team Create place (placeId 133933929729161). Never write scripts in Studio.

## Machines
- Two machines: the Windows PC and the Mac laptop. Only one runs Claude at a time (two Rojo serves / Studios / lane sets would fight). Before switching, merge lanes to main; on the other machine `git pull` first.
- Lane launcher: `scripts/claude.ps1 -Lane A -Task x` on PC, `scripts/claude.sh A x` on Mac. Tools on PC in `~\.tools\bin` (`rojo.exe`), on Mac in `~/.tools/bin`.

## One account, two lanes (since 2026-11-21)
- Only the main account (desktop app) is in use; the 2nd account is out of usage. The lane split stays as the file-ownership map.
- Big work: split it into a Lane A slice and a Lane B slice and run them as parallel desktop sessions, each in its own worktree on `lane-a/<task>` / `claude-b/<task>`. Small work: one session may touch both lanes; claim the other lane's files in TASKS.md first.
- Each lane works in its own worktree + branch, never on `main`. Before a task: `git fetch origin && git merge origin/main`.
- Lanes in `TASKS.md`: A = server/data/rules (`src/server`), B = client/UI/effects (`src/client`). Claim shared files in TASKS.md before editing.
- Done → `gh pr create --fill`, squash merge. Stop hook auto-pushes your branch each turn (`scripts/autopush.ps1` on Windows, `scripts/autopush.sh` on Mac).
- Rojo: Studio is connected to the MAIN checkout (port 34872): PC `C:\Users\yaq\RobloxProjects\Outbreak`, Mac `~/RobloxProjects/Outbreak`. Your code reaches Studio only after it's merged to main.
- Ship in small slices: finish a working piece → `git merge origin/main` → `gh pr create --fill` → `gh pr merge --squash --delete-branch` → `git -C <main checkout> pull --ff-only` (never edit that checkout) → test in Studio → next slice on a fresh branch from origin/main.
- Only one lane plays/tests in Studio at a time: set Workspace attr `TestLock` = "A"/"B" before Play, clear it after; if the other lane holds it, wait and retry.
