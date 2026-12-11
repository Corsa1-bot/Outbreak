---
name: dawn-ship
description: The DAWN change-to-merge flow (worktree, edit, compile check, Studio test, lessons, PR, squash merge, Studio reset). Use for every code change in this repo.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# DAWN ship flow

Repo: `C:\Users\yaq\RobloxProjects\Outbreak` (GitHub Corsa1-bot/Outbreak, private). Game renamed DAWN 2026-12-02.
gh: `"$HOME/.tools/bin/gh"`.

1. Worktree: `cd ../Outbreak && git fetch -q && git worktree add -q -B <branch> ../Outbreak-<short> origin/main`.
2. Edit files in `src/` (never scripts inside Studio; Rojo syncs from `../Outbreak-studio`).
   For multi-line edits use a Python script with `assert a in s` per replacement (tab indentation matters).
   Heredocs containing quotes can break bash: write the script with Write, run it.
3. Compile: `lune run tools/anim/luaucheck.luau <files>`. Vault budget: `python tools/vault/size.py` (condense anything it flags in this PR).
4. Test with the `dawn-studio-test` skill. State the numbers you measured.
5. Lessons: one terse line per non-obvious lesson in its `vault/lessons/<topic>.md` (rule + key name/number, no story;
   cross-task rules in the core `vault/lessons.md`). A user complaint a reviewer could have caught: also a line in
   `vault/review/<area>.md` + `vault/review/log.md`. A flow you had to work out: add/update a `.claude/skills/dawn-*` skill.
   Last slice of a feature: condense that feature's lines in its topic file (keep every live rule).
6. Commit with trailer `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`; push; `gh pr create` with a body
   listing what changed, what was checked in Studio, what was NOT checked, ending
   `🤖 Generated with [Claude Code](https://claude.com/claude-code)`. Long bodies: `--body-file`.
7. `gh pr merge <branch> --squash --match-head-commit $(git rev-parse HEAD)`.
8. `git -C ../Outbreak-studio fetch -q && git -C ../Outbreak-studio checkout -q --detach --force origin/main`;
   then in Edit confirm a changed line is in the Studio script's Source (`string.find(<module>.Source, ...)`), and only
   then `workspace:SetAttribute("TestLock", nil)`. Skipping this means the user's publish ships the OLD code.

Report to the user in plain words: what changed, what was checked, what wasn't. Publishing the live game is theirs.
Maps: use `roblox-map-builder` + `vault/map-building.md` + `vault/preship.md` (offline checks before any upload).
