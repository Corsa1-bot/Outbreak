---
name: dawn-lead-overnight
description: Run a big DAWN job as the lead with parallel background agents (e.g. overnight "full control": map polish + zombie AI at once) - split by files, one worktree + branch each, one shared Studio sync, TestLock hand-off, verify each PR yourself, merge order, conflict fixes, Studio reset, morning report. Use when the user hands over a multi-part list or goes away and says decide/merge yourself.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# Lead with parallel agents (worked out 2026-12-11: #568 zombie AI + #569 Blackwell polish)

## 1. Split
- One agent per independent slice with **no shared code files**. Docs that both touch (vault/review/log.md, lessons) are fine: they conflict, and the conflict is trivial.
- Worktree + branch each: `git worktree add -B lead/<task> ../Outbreak-<short> origin/main`.
- Brief each agent with:
  - the user's list, quoted
  - its Studio (id + place) and its gates
  - "open a PR, do NOT merge"
  - "set TestLock to your name, clear it when done, stop only Plays you started"
  - "add or update a dawn-* skill for any flow you work out"
- Every brief carries the check budget (user 2026-12-12): small = one quick check, the user checks manually; big/map-wide = gates + one reviewer pass; no loops. Map work: record the result in maps/<Map>/REVIEW.md.
- `request_keep_awake` until the session is idle.

## 2. One Studio code path
- Rojo serves `../Outbreak-studio` to BOTH Studios.
- After any agent pushes, run `sh scripts/sync_studio.sh lead/<a> lead/<b>`. It merges origin/main plus the pushed branches; a code conflict exits with 2.
- So each agent's Play runs the other's code too. Say so in the briefs, because a reviewer's crowd numbers then cover both.
- 6+ agents on one Studio (2026-12-13): agents raced each other's syncs. Only the lock holder syncs, listing EVERY live
  branch (the script resets to main + the listed ones). Never merge/abort in Outbreak-studio by hand: Rojo synced an
  aborted merge's conflict markers into Boss.luau and no match could start.
- 2026-12-14 (5 agents, 1 Last Stop Studio): most of the wall time was agents queued on TestLock, and three resets to
  plain main wiped other agents' code mid-test. Run at most 2-3 agents that need the SAME Studio at once (spread the
  rest over the other map's Studio or offline work), and every brief carries the release rule from vault/lessons.md
  (no bare sync while TestNext or other lead/* work is there). Budget checks per brief: pure logic = an offline Lune
  check, UI = one capture, the user checks the rest in game.
- A reset that deletes files can crash Rojo 7.7.1 serve (change_processor NotFound) and the Studio plugin stays
  disconnected until someone clicks Connect. Overnight nobody can: agents push their own changed files with
  `python tools/studio/push.py <worktree> <src files>` (exact repo Source via execute_luau, Edit), skip files >~50 KB
  (test with stand-ins), and the morning sync to main overwrites everything. Ask for computer-use access to Studio
  BEFORE the user sleeps if you may need to click Connect.
- Lock queue: set the order in the briefs (or by message) and have holders release with workspace attr TestNext = the
  next name; ~30 min per hold, batched. A second Studio (Last Stop) runs anything that doesn't need the map.

## 3. While they run
- Don't poll output files. Wait for the notification.
- An agent that "finishes" while waiting on its own reviewer has stopped. Check `ListAgents`: if a reviewer is still running, wait for it; otherwise SendMessage the agent to resume.
- Reviewer FAIL with "look call, ask the user": when the user said decide yourself and asked for more detail, send it back to fix. Also send the reviewer's "seen, not reopened" items that match a user complaint (e.g. lamps in benches).
- Studio held by another lane (TestLock set): wait. Never take it over. If the user closes or opens a place, stop using that Studio.

## 4. Verify each PR yourself before merging
- Read the diff, every code file. Look for loop `return` vs `continue` bugs and sign/rotation maths, and check that the claimed numbers exist.
- Any change to a shared gate (`maps/_gate/*`) gets a named reason and is called out to the user.
- Run any test the agent couldn't run. Zombie or stair tests: `tools/review/crowd_test.luau` (skill dawn-studio-test). Post the numbers as a PR comment.

## 5. Merge (squash, keep the branch)
1. In the branch's worktree: `git fetch && git merge origin/main`. Resolve doc conflicts by keeping BOTH sides' lines.
   Then `grep -rn '^<<<<<<<\|^>>>>>>>' src vault .claude` must be empty: an agent pushed a merge with markers left in
   BuildBlackwell (luaucheck catches it only if the file is in the check list). Keep `screens/` out of commits.
2. Check nothing of main's was dropped: `git diff --stat origin/main HEAD -- <the other PR's files>` must be empty.
3. Run `python tools/vault/size.py`, push, then `gh pr merge <n> --squash`.
4. Next PR: repeat from step 1, since main moved.
5. `git -C ../Outbreak pull --ff-only`, then `sh scripts/sync_studio.sh` with no args, so Studio equals main. `git diff --stat origin/main HEAD` in Outbreak-studio must be empty.
6. Clear TestLock and DevAI in every Studio.

## 6. Morning report
Plain words. Answer each item of the user's list with its number:
- before/after tables
- trade-offs
- what was NOT tested (Studio only, a live server not tried)
- left-overs
- what's theirs (publish)
