Outbreak (Roblox co-op zombie survival, dark moody gas-station night map). A NEW zombie model: the SKELETON the round-20 boss THE HOLLOW raises out of the ground around itself (it is a necromancer now). New file `skeletons-kit.js`, in EXACTLY the same code format as this project's zombie kit 2 (the file with Feral / Armoured / Bloater / Boss): copy PAL, tools(), rig(), lit() verbatim from it and keep `export const KIT = {...}` with the function Skeleton.

Format rules (our converter turns every Box / Cylinder / Sphere into a Roblox Part):
- BoxGeometry, CylinderGeometry (equal radii), SphereGeometry ONLY. No CSG, no textures. Materials only via palette slots (M(slot)); colour overrides via tools(THREE, {Slot: 0xhex}). Add ONE new glowing slot 'Soul' (cold pale blue-white, emissive) for the eye lights; nothing else glows.
- 1 unit = 1 stud, Y up, forward = -Z. Use rig(T, 'Skeleton', D): the 15 R15 body-part groups, contents LOCAL to the group and filling roughly that part's D box (a group's bounds become its hitbox, so the bones must span the box: a thin bone in a big box is unfair to shoot). Nothing outside the 15 groups.
- D: the Walker's proportions so it moves and gets shot like a normal zombie: head [1.2,1.2,1.2], ut [1.9,1.6,1.0], lt [1.7,0.4,0.9], ua [0.9,1.2,0.9], la [0.85,1.2,0.85], hand [0.9,0.35,0.9], ul [0.9,1.2,0.9], ll [0.85,1.2,0.85], foot [0.9,0.35,1.2], legX 0.5, armA 0.28, neck -0.1, headZ -0.25 (head pushed a little forward, hunched).
- Same style and depth as the other zombies: chunky readable blocks, layered detail, ~100-150 parts. NOT "simple shapes", NOT a cartoon/Halloween skeleton: it has been in the ground for years.

Look:
- Bones: aged, yellowed grey-ivory (Bone slot, 2-3 tones: darker in the joints and recesses, dirt-brown stains), thick enough to read at 30 studs at night. Knobbed joint ends (sphere/box knuckles) at shoulders, elbows, knees, wrists, ankles; two parallel bones in each forearm and shin; a real pelvis.
- Skull: heavy brow, deep dark eye sockets with a small cold 'Soul' glow far back in each, a nose hole, cheekbones, a slack lower jaw hanging a little open with uneven teeth (some missing), a crack across the cranium.
- Torso: a ribcage of curved ribs (several stacked thin boxes per side, bent around a sternum) with dark gaps between them, a visible spine of vertebra blocks down the back, collarbones and shoulder blades.
- Story: risen from the dirt: clumps of dark earth stuck to the feet, shins and in the ribcage; dried dark sinew strips at a few joints; rags of an old burial shirt hanging from the shoulders (torn, dark cloth, not covering the ribs); a rusted belt buckle on the pelvis; one or two finger bones missing.
- Hands: long finger bones splayed like claws.

Show it next to a Walker for scale, with a turntable. Go ahead and build it now, in this order: helpers copied, then Skeleton, then the preview.
