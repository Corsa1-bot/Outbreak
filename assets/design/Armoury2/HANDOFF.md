# Armoury II: moving to another Claude Design account

Claude Design projects belong to one account, so a new account starts empty. To get the same results, seed a new project with these files (they carry the whole rule set):

| Project file | From here | Why |
|---|---|---|
| `RULES.md` | RULES.md | format, art bar, the set and its state |
| `armoury2-base.js` | base.js (the BASE block in tools/design/armoury2_briefs.py) | PAL + tools every kit copies |
| `tsukiyo-kit.js` | tsukiyo-kit.js | melee quality reference |
| `vandal-kit.js` | vandal-kit.js | pistol-scale gun reference |
| `sovereign-kit.js`, `hawk-kit.js` | same names | first passes to fix |
| `brief-*.md`, `fix-*.md` | same names | the messages to send |

Copying: the page API `POST /design/anthropic.omelette.api.v1alpha.OmeletteService/WriteFiles` with `{projectId, files:[{path, data, encoding}]}` (same origin, cookies), or paste the file through the chat ("create <file> with exactly this content").

Then send ONE message per weapon, always starting "Read RULES.md first.":
1. brief-09-firebreak.md
2. brief-10-ripsaw.md
3. fix-11-sovereign.md
4. fix-07-hawk.md

Pull each result with `GetFile {projectId, path}` (base64), save as `<key>-kit.js` here, convert with `tools/design/kit_to_parts.mjs`, render with `tools/design/gun_sheet.py` (ORTHO=2.9 guns, 3.6 melee for same-scale lineups).

Pacing: 4 builds in parallel used the 5-hour limit in ~2 h and ~16% of the weekly limit. Start a new chat when the project offers to (saves context = usage).

## 2026-11-27: second account (done)
Projects on the second Claude Design account: "Outbreak Armoury II" d4b73ebd-95f4-46eb-a5ce-8e08646c1b1f (Firebreak) and "Outbreak Armoury II Guns" 46b2aa66-4c5f-4376-953d-91ec616cd653 (Sovereign fix, Hawk polish, Ripsaw). Seeding worked by serving this folder on 127.0.0.1 with CORS (scratchpad cors_serve.py: GET files, POST /save/<name>) and calling WriteFiles / GetFile from the claude.ai page; a synthetic Ctrl+V paste and window.open popups do not work in the browser pane.
My Blender preview shows dark slivers on tilted pieces (blade ends, edge segments) that Claude Design's own viewer renders clean: check the viewer before sending a fix for them.
