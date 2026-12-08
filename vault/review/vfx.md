# Review checklist: VFX (effects, emitters, beams, VFX lights). Lessons: vault/lessons/vfx.md

Numbers first (time every capture from the effect's own start attr, e.g. the machine's StartAt):
- V1 Timeline reads: one capture per phase key time (anticipation, mid build, climax, release, linger). Each phase visibly stronger than the last; nothing pops on/off (fades >= 0.15 s) except the hit flash.
- V2 Layers: at the climax list what is on screen: core, body, glow, secondary (arcs / swirl / sparks), atmosphere (fog / motes), light on the room. A missing layer or one flat sprite = FAIL.
- V3 Colour: the element hue survives on the body (sampled saturation >= 0.3), no white blob (pixels at 250+ inside the effect's box < ~15 %), energy not tinted by the room lamps (LightInfluence <= 0.2).
- V4 Room lights: log every touched light's Brightness / Color / Range before and after; all back to their start values, none left dark or tinted.
- V5 Budget at the climax: live particles (sum Rate x Lifetime), Beams, dynamic Lights in the area (<= ~1500 / <= 3), frame time p95 climax vs idle.
- V6 Cleanup: ClientFX descendant count before == after the effect; no Sound left playing.
- V7 Readability: the gameplay object (gun, door, prompt, screen text) stays readable through the climax; camera tremble only near and <= ~0.7 deg.
- V8 Late join / walk-in: a client arriving mid-effect (or from beyond the cull distance) shows the right phase; nothing stuck on.
- V9 Variants: capture every variant (element / rarity) at the climax side by side; each must read as its own theme (pattern, secondary layer, atmosphere, room light), not one effect recoloured.
- V10 Sound + alarm: at the climax >= 2 theme sounds layered with the event hits (report's sound list), nothing looping after Idle; one alarm beacon, one klaxon blast.
- V11 Secondary read: sparks / bolts / flakes read as separate pieces with gaps across the room, never a dense blob at the machine.
- V13 Wall fixtures (beacons, lamps, signs) sit ON the wall: base flush on a plate/bracket, axis = wall normal; side capture of each.
- V12 Theme hue over time: brightness-weighted lamp R/B logged through climax AND release (not one frame); a cold theme stays R/B < 1 while any lamp is above base.
- V14 Status on bodies (burn / frost / freeze) reads from the player's distance at night: emitted over the body surface, not hidden inside it; own-shot trails visible from first person (start at the muzzle).
- V15 Rapid-fire effects: every per-shot layer (trail, muzzle bit, sound) checked at full fire rate: trail gone in <= ~0.2 s, nothing stacking into a smear or drone, no black squares on particles.
- V16 Impacts: freeze-frame captures at ~0.1 / 0.25 s (emitter TimeScale 0): each layer animates (flipbook frames change), size fits the weapon (bullet hit ~1 stud), photographic not toon, nothing dark on a body.
- V17 Multi-round guns (burst, shotgun, full-auto): count tracers per trigger pull = 1, on the crosshair line.
- V18 Gun element dressing: tools/review/dress_float.luau = 0 floating (stacked icicles / drips count as attached); each element distinct on the same gun at tier III in first person; nothing darker than the gun body; dress pieces ride their moving part (mag drops on reload, pump, cylinder).
- V19 Every added look says WHY it is there (frost grows on metal, flames burn at the hot spots, arcs jump between metal edges). Coloured strips / blobs glued on a gun = FAIL.
- V20 Effects on a held gun: run + turn in first person; particles stay on the gun (slight lag ok), arcs visible at normal FOV.
- V21 Dress on EVERY gun after the real Vault Cell flow (picked while stowed, then equipped): 3+ guns incl. a long gun and one with a skin on, dress pieces within reach of the gun (0 off), skin still on the gun, not on the dress.
- V22 Own tracers: fire, strafe 1.5 studs mid-tracer: start back on the muzzle next frame; shoot the FLOOR 5-6 studs ahead while strafing at walk speed: the end stays within ~60 px of the crosshair over the tracer's life; the tracer reads in the element colour.
- V23 Tier step-up: capture the tier II effect with the tier I look still on the body (frost / flames / arcs show under it), and a wide shot: the screen outside the effect radius keeps its normal colour (no light wash).
- V24 Floor graphics: measure disc / ring height over the floor at 4 radii on uneven ground (within +-0.2), from a player's own position too; first-person capture of anything born at our muzzle (no band across the hand); idle 10 s after the action: no effect still running.
- V25 Knockback perks: measure the target's distance before / 0.5 s after the hit with the round NOT frozen (a frozen bench anchors zombies): it must move the configured studs (Juggernaut ~4, Static ~7, Phoenix ~13), never through a wall.
- V26 Own-view perks: capture every effect that can start on our own player / gun from the real FP camera at 0, 0.1, 0.45 s: pale pixels < 3 % (count them), nothing on the crosshair after 0.2 s, HUD readable.
