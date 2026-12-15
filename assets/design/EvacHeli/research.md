# Evac heli: downwash, VFX + sound research (2026-12-15)

## How rotor downwash behaves (NASA NTRS outwash studies; Glasgow brownout thesis; Rovere et al.)
- Hover = a column of air driven straight down through the disc (induced velocity), contracting just under it, then
  near the ground it turns 90 deg into a radial WALL JET: a ring of fast air hugging the floor.
- Peak outwash sits at ~1.7-1.8 rotor radii from the centre whatever the height; it carries on out to ~2-3 diameters
  before it dies (3 D is the quoted safety distance). Right under the hub the air is slower / stagnant (a calm eye).
- Ground effect: under ~1 diameter of height the ground cushions the wash, outwash grows sharply as it descends;
  above ~1.5 D the ground barely sees it. So intensity = f(height): build it as the heli settles.
- Brownout: dust is lifted where the wall jet scours the ground, then the TIP VORTICES (rolling rings shed at the disc
  edge) curl it back up and recirculate it into a doughnut that rises round the aircraft. Grass flattens radially,
  water shows spray rings, litter/leaves tumble outwards, turbulence makes it gusty, never steady.
- The blade tips strobe light (nav/strobe flicker through the disc), and from the side the disc reads as a thin
  translucent blur, not blades.

## How game VFX artists build it (Unreal Niagara "brownout" packs, Roblox devforum dust effect, 3ds Max PFlow guides)
- A ground emitter ring under the rotor (raycast down from the hub), particles moving radially OUT and low, slowing
  with drag, rising a little at the rim (the vortex curl); emission tied to height (more as it descends).
- Layers: thin fast streaks near the floor (scour), billowing dust puffs rolling outward (body), a wide faint haze
  dome (atmosphere), tumbling debris bits (leaves/litter), a darker pressure/shadow patch under the centre.
- Exhaust: heat haze (refractive in engines; on Roblox a faint shimmer + soft grey smoke drifting with the wash).
- Rotor: blades fade out to a translucent disc with motion streaks at speed (a disc mesh/decal), tail disc too.
- Searchlight: a SpotLight plus a volumetric cone (layered additive beams, soft edges) that reads most in the dust.

## Sound (DICE BF4 heli write-up, CRIWARE heli tutorial, Designing Sound "practical 25")
- Far = dull low thump (blade-vortex interaction), no whine; closing = the slap sharpens and the turbine whine
  appears; overhead = continuous roar + wind/downwash; leaving = slap dulls again. Tone changes sell distance more
  than volume: crossfade a far-thump loop, a near blade loop and a downwash wind loop by distance.
- Layers: far rotor thump, near blades/slap, turbine (quiet: user dislikes turbine wind-ups), downwash wind roar.
  Loops of different lengths so they never phase. Doppler is done by the engine: don't add our own pitch curve.

## Design
- Server builds the anchored heli; ONE shared path function (Shared/Modules/HeliPath: t -> CFrame) from T0; the
  server pivots it only at stage keys, every client draws it per frame from the same curve (lessons: only anchored
  roots drawn from a shared curve) = smooth in co-op, late joiners on the right frame.
- Fly-in 18 s: 600 studs out at ~60 high over the trees, eased approach + bank, decelerate with nose-up flare,
  settle to a hover with bob (0.3 Hz) + slow yaw drift. Ladder 3 s into the hover, rung by rung.
- Downwash: ring emitters at r ~0.6-1.8 R round the floor hit point, streaks / puffs / haze / debris / dark patch,
  all x k(height): k = 0 above 120 studs over the ground, 1 at the hover. Camera shake + wind + a light push by the
  player's distance from the centre (none past 2.5 R).
Sources: ntrs.nasa.gov 20160006428, 20190001362; theses.gla.ac.uk/1783; designingsound.org BF4 heli (2014);
blog.criware.com/?p=4945; foro3d helicopter dust; devforum.roblox.com/t/2809676.
