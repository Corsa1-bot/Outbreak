# Last Stop end cutscene: reference study (2026-12-15)

Method: YouTube in the built-in browser, the `<video>` paused from JS and stepped by `currentTime` (0.5-1.2 s
steps), frames drawn into an overlay canvas contact sheet and screenshotted. No video or frames downloaded or kept;
these are text notes only.

## Sources studied
| Clip | What it gave us |
|---|---|
| World War Z, "Attacking the Chopper" (Paramount AU clip, 0:29) | flyby framing, dutch tilt, dust-filled frame, zombies hanging off the skids |
| World War Z, "Over the Wall" (Movieclips, 1:44) | the heli roaring past a near camera, the follow shot behind it, the zombie PILE (a heap climbing itself) |
| HH-60G rope-ladder water extraction, Cocoa Beach 2023 (USAviation, 2:37) | how a real rope ladder hangs + sways under a hover |
| Search for first-person ladder climbs (CoD / game cutscenes) | no clean first-person reference found; climb beats below come from common FPS scripted-sequence practice |

## Per beat
**1. The flyby (WWZ wall 62-63 s, chopper 5.9-7.4 s)**
- Camera low (1-2 m off the ground) and STILL; the heli crosses it in ~0.8-1.2 s, filling the frame at the
  closest point (rotor disc overhead cuts the top of the frame). Lens wide (~70-80 deg feel).
- It comes in banked hard: 20-30 deg roll, nose down ~10 deg at speed. The camera whip-pans after it with lag
  (it never leads the heli) and carries a ~5-10 deg dutch tilt.
- Dust + debris fill the lower third the moment the wash passes; a hard shake on the pass only (~0.3 s), then settles.
- Shot length 1.6-2.6 s; the next shot cuts as the heli leaves frame.

**2. The follow (WWZ wall 64-69 s)**
- Behind + above the heli's flank, the camera trails it with a soft spring: the heli drifts in frame as it banks
  (it is never locked dead centre). Long shot 3-5 s. Ground detail streaks under it; the crowd/lot rushes past below.
- The heli flares nose-up to stop (WWZ 7.4 s frame: ~15 deg nose-up, a wall of dust kicked forward).

**3. The ladder (Cocoa Beach 50-58 s)**
- A rope ladder hangs nearly plumb under a steady hover; the bottom 1/3 swings most (pendulum ~2 s period, a few
  degrees), plus small fast flutter in the wash. Spray / dust ring at the foot.
- When the heli drifts the ladder trails it by ~0.3-0.5 s.

**4. Zombie grab (WWZ chopper 7.4 s, WWZ wall 58-62 s)**
- What sells it: bodies DANGLING with legs loose while the arms hold, the machine lurching (a hard 0.2 s jolt) when
  the weight hits, and the rest of the horde still clawing up underneath (the heap reaching, not standing).
- The heap reads as a cone of bodies: low ones crouched/crushed, top ones stretched up with both arms.

**5. First-person climb (no direct reference; FPS scripted-sequence practice)**
- Hands enter from the bottom corners and reach ABOVE the eye line; each grab = a short pull (camera rises
  ~rung spacing over 0.4-0.5 s, eased), a small roll toward the pulling hand (2-4 deg) and a tiny FOV/kick at the grip.
- Look-downs are slow (0.6-0.8 s) with a small overshoot; the draw of a sidearm is ~0.4 s, aim settles 0.2-0.3 s,
  one or two shots, recoil kick ~3-5 deg.

## Decisions taken from this
- Shot 1 is a still, low camera, the heli crossing it in ~1 s at 25 deg bank with a lagging whip-pan + dutch.
- Shot 2 trails the heli's right flank on a spring; the heli rolls and flares in frame; the searchlight sweeps.
- The ladder stays the game's own ladder (World/EvacHeli) so its sway, rotor blur, downwash, sounds stay locked.
- The zombie on the ladder hangs by its arms, legs loose; the ladder jolts when it lands; the heap keeps clawing.
- Keep anims simple (user rule): procedural poses on local copies of the real zombie models, two-bone IK arms.
