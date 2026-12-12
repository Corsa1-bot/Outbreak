# Outbreak (Roblox, co-op zombie wave survival)

## Vault
- **Read `vault/lessons.md` first, every task**: core rules + ONE routing table (lessons topics, skill, review checklist, handoff per area). Every agent, session and skill follows the same row, builders and reviewers alike, so quality is the same in maps, UI, guns and everything else. Then `TASKS.md` (## Merge gate, ## Process) before any Studio work or PR.
- Every user correction: one line in the right `vault/lessons/<topic>.md` (cross-task rules in the core file) AND, if a reviewer could have caught it, a checklist line in `vault/review/<area>.md` + a line in `vault/review/log.md`, in the same turn. Subagents (playtest-reviewer, tester, builder…) read the core + their topics too.
- Keep the vault lean: `python tools/vault/size.py` before every PR; condense whatever it flags in the same PR (see the core file).
- A multi-step flow you had to work out (or did twice) becomes or updates a `.claude/skills/dawn-*` skill in the same PR, so the next task follows steps instead of rediscovering them.
- `vault/MEMORY.md` indexes the build vault. Read `vault/rules.md` before your first task, then ONLY the topic file the task needs.
- When you learn a lesson or the user decides something, add one terse line to the right vault file (UI ideas → `vault/ui.md` ideas log, decisions → `vault/game.md`, new asset ids → `assets/ids.md`). Commit it with your branch.

- Every map / prop / station build or fix follows the ONE building skill `.claude/skills/dawn-build` (think-sheet, rules.md, recipes, gates); it models with the Blender skill `roblox-map-builder` (installed locally, never copy its files into this repo); Outbreak map rules in `vault/map-building.md`.
- Map builds pass the pre-ship gate (`vault/preship.md`) before any upload or Play review; fix findings by class, map-wide.
- Check budget by size (user 2026-12-12, said 3x, "eats so much usage"): SMALL work (an effect, a prop, a station, a tweak) = ONE quick check (one Play capture or number) + fixes, then the user checks it manually; no playtest-reviewer. BIG / map-wide work = build gates + one `playtest-reviewer` pass. Never review loops, full walks or Play-after-Play. Add each new user complaint to `vault/review/log.md` + the matching checklist.

## Agents, sessions, skills (quality first, then cost; user 2026-12-11)
- You (Opus) = lead: design, architecture, tricky systems, reviewing every result, talking to the user.
- Pick the helper in this order, the first that can do it WELL:
  1. The linked session that built that area (`list_sessions {linked:true}`; handoffs in `vault/sessions/`): shop/menu, gunsmith, bunker/power, anim-lab, smoke checks. Message it with SendMessage.
  2. A named agent in `.claude/agents/`: `researcher` (code/vault/web/asset lookups), `tester` (Studio Play runs, captures, numbers), `builder` (fully specified edits, data, batches), `roblox-builder` (Studio building), `playtest-reviewer` / `build-reviewer` (map + visual review), `gun-designer` (guns).
  3. A general-purpose agent only for design-heavy multi-step work none of those does well (say why in the brief); it must still hand side jobs to the named agents.
- A named agent's result not good enough: rerun with a sharper spec or a stronger agent. Quality beats saving tokens.
- Delegate only self-contained work worth >~5 tool calls; give an exact spec (files, names, behaviour). Tiny edits: do them yourself.
- Keep everything current, every task: lessons + review lines (Vault above), skills for every worked-out flow, agent files when an agent needed extra steering, and `vault/sessions/<name>.md` when a session's area changes. Old sessions: compact into their handoff, then archive.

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
