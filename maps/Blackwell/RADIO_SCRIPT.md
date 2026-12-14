# Blackwell radio script (Evac Command)

The calls that walk a Blackwell run from spawn to the vault (user 2026-12-14). Source of truth: `src/shared/Config/Radio.luau` (keep this copy in step). Same radio man and chain as Last Stop's round-1 call (`tools/vo/radio.py`, edge-tts en-US-GuyNeural -8Hz). One call at a time (a queue), each once a match, walkie panel + "Radio:" subtitle.

| # | Trigger | Call | Voice | Asset |
|---|---|---|---|---|
| 1 | Round 1 intro (instead of "Last until dawn") | "Evac Command. Blackwell's power is dead, find three fuses. The Warden's Key opens the vault... it's your way out." | 6.9 s | RadioBwIntro 94428707917280 |
| 2 | 3rd fuse picked up (skipped if the power is already on) | "That's all three fuses. Get down to the generator room and throw the switch." | 4.4 s | RadioBwFuses 108598561600196 |
| 3 | Power switch thrown | "Power's back, and the Warden's office is open. His seal's on the desk. The rest of his key, the big ones carry." | 6.9 s | RadioBwPower 114421707436463 |
| 4 | Round 5 boss (Orderly) drops the Key Blade | "The Orderly's down, and he dropped a key blade. Grab it, then hold out for the next one." | 5.1 s | RadioBwBlade 124550064451298 |
| 5 | Warden's Seal picked up (1st or 2nd part) | "That's the Warden's seal. One more piece of his key." | 3.4 s | RadioBwSeal 107196031846710 |
| 6 | Round 10 boss (Head Doctor) drops the Keycard Chip | "Head Doctor's finished. Grab the keycard chip, and dig in. Worse is coming." | 5.3 s | RadioBwChip 93028305283744 |
| 7 | 3 of 4 parts, core missing (the usual run) | "Three of four. Only the core is left, and the Warden keeps it on him. Make him give it up." | 5.7 s | RadioBwLastCore 134198107391995 |
| 7b | 3 of 4, seal missing | "Three of four. The last piece is the Warden's seal, still on the desk in his office." | 4.9 s | RadioBwLastSeal 83454063580996 |
| 7c | 3 of 4, blade or chip still lying | "Three of four. The last piece is still lying out there. Go and get it." | 4.7 s | RadioBwLast 99868195224960 |
| 8 | Round 15 boss (Patient) dies: Sub-Level B seal grinds open | "Hear that? The Patient's gone, and the seal under the morgue gave way. Sub-Level B is open. The vault's down there." | 7.3 s | RadioBwSubB 114939849167979 |
| 9 | Round 20 boss (Warden) drops the Key Core | "The Warden's down! Take the key core off him. That finishes it." | 4.3 s | RadioBwCore 102448827974428 |
| 10 | 4th part picked up (the vault cutscene starts under it) | "That's the whole key! The vault's opening. That's your way out!" | 4.2 s | RadioBwWhole 88306166987664 |

Rules: a 3/4 or 4/4 pickup plays that call instead of the Seal one; a call that waited over 16 s in the queue is dropped; the boss calls wait ~3.5 s for the death to land. Studio: workspace attr `DevRadio = "<key>"` plays one now.
